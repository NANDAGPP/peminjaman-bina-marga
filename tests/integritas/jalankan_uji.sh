#!/usr/bin/env bash
# Uji integritas data SIPINA (S1, K1-K5, migrasi A-D).
# BELUM DIJALANKAN saat dibuat; validasi dilakukan setelah migrasi di container uji diizinkan.
#
# Pakai:
#   source kredensial.local.sh   # berisi BASE_URL, ADMIN_USER/PASS, DB_* (tidak di-commit)
#   ./jalankan_uji.sh
set -u

BASE_URL="${BASE_URL:-http://localhost:8080}"
ADMIN_USER="${ADMIN_USER:-admin}"
ADMIN_PASS="${ADMIN_PASS:-admin123}"
DB_NAME="${DB_NAME:-sipina}"
DB_USER="${DB_USER:-sipina_usr}"
DB_PASS="${DB_PASS:-}"
DB_CONTAINER="${DB_CONTAINER:-sipina_test_db}"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
PASS=0; FAIL=0
STAMP="$(date +%s)"
LAST_BODY=""

say()  { printf '%s\n' "$*"; }
ok()   { PASS=$((PASS+1)); printf '  [LULUS] %s\n' "$*"; }
bad()  { FAIL=$((FAIL+1)); printf '  [GAGAL] %s\n' "$*"; }

jget() { # jget <json> <key>
  printf '%s' "$1" | python3 -c "import sys,json;
try:
    d=json.load(sys.stdin); print(d.get(sys.argv[1],''))
except Exception: print('')" "$2" 2>/dev/null
}

dbq() { # dbq "SQL" -> stdout
  docker exec -e MYSQL_PWD="$DB_PASS" "$DB_CONTAINER" \
    mariadb -N -B -u "$DB_USER" "$DB_NAME" -e "$1" 2>/dev/null
}

# GET /auth.php?action=me -> simpan cookie di $1, echo csrf_token
get_csrf() {
  local jar="$1" body
  body="$(curl -s -c "$jar" -b "$jar" "$BASE_URL/api/auth.php?action=me")"
  jget "$body" csrf_token
}

# login <jar> <role> <user> <pass> -> echo csrf_token baru; return !=0 bila gagal
login() {
  local jar="$1" role="$2" user="$3" pass="$4" csrf code body
  csrf="$(get_csrf "$jar")"
  body="$(curl -s -w '\n%{http_code}' -c "$jar" -b "$jar" \
    -H 'Content-Type: application/json' -H "X-CSRF-Token: $csrf" \
    -X POST "$BASE_URL/api/auth.php?action=login" \
    --data "{\"username\":\"$user\",\"password\":\"$pass\",\"role\":\"$role\"}")"
  code="$(printf '%s' "$body" | tail -n1)"
  body="$(printf '%s' "$body" | sed '$d')"
  [ "$code" = "200" ] || return 1
  jget "$body" csrf_token
}

# api_post <jar> <csrf> <url> <json> -> echo http_code; set LAST_BODY
api_post() {
  local jar="$1" csrf="$2" url="$3" data="$4" resp code
  resp="$(curl -s -w '\n%{http_code}' -c "$jar" -b "$jar" \
    -H 'Content-Type: application/json' -H "X-CSRF-Token: $csrf" \
    -X POST "$BASE_URL$url" --data "$data")"
  code="$(printf '%s' "$resp" | tail -n1)"
  LAST_BODY="$(printf '%s' "$resp" | sed '$d')"
  printf '%s' "$code"
}

# daftar pegawai baru -> echo id_user (lewat DB)
register_pegawai() {
  local jar="$1" uname="$2" nip="$3" pass="$4" csrf
  csrf="$(get_csrf "$jar")"
  curl -s -c "$jar" -b "$jar" -H 'Content-Type: application/json' -H "X-CSRF-Token: $csrf" \
    -X POST "$BASE_URL/api/auth.php?action=register" \
    --data "{\"nip\":\"$nip\",\"username\":\"$uname\",\"password\":\"$pass\",\"no_hp\":\"0800000000\"}" >/dev/null
  dbq "SELECT id_user FROM \`user\` WHERE nip='$nip' LIMIT 1;"
}

say "== Uji integritas SIPINA =="
if ! docker ps >/dev/null 2>&1; then
  say "Docker tidak berjalan. Nyalakan container uji lebih dulu."; exit 2
fi

# Sesi admin (super admin seed)
ADMIN_JAR="$TMP/admin.cookies"
ADMIN_CSRF="$(login "$ADMIN_JAR" admin "$ADMIN_USER" "$ADMIN_PASS")" || { say "Login admin gagal."; exit 2; }

DATES='"tanggal_mulai":"2027-06-01","tanggal_selesai":"2027-06-02","jam_mulai":"09:00"'
ASET_JENIS="Mobil"; ASET_ID=1

# ---------------------------------------------------------------------------
say "[1] Dua pengajuan bersamaan untuk aset & tanggal sama (dua pegawai)"
U1="uji_${STAMP}_a"; U2="uji_${STAMP}_b"
ID1="$(register_pegawai "$TMP/u1.cookies" "$U1" "91${STAMP}1" "pass12345")"
ID2="$(register_pegawai "$TMP/u2.cookies" "$U2" "91${STAMP}2" "pass12345")"
C1="$(login "$TMP/u1.cookies" user "$U1" pass12345)"
C2="$(login "$TMP/u2.cookies" user "$U2" pass12345)"
BODY="{\"jenis_aset\":\"$ASET_JENIS\",\"id_aset\":$ASET_ID,\"nama\":\"X\",$DATES}"
( api_post "$TMP/u1.cookies" "$C1" "/api/peminjaman.php?action=create" "$BODY" > "$TMP/r1" ) &
( api_post "$TMP/u2.cookies" "$C2" "/api/peminjaman.php?action=create" "$BODY" > "$TMP/r2" ) &
wait
R1="$(cat "$TMP/r1")"; R2="$(cat "$TMP/r2")"
say "    kode: $R1 / $R2"
okcount=0; [ "$R1" = "200" ] && okcount=$((okcount+1)); [ "$R2" = "200" ] && okcount=$((okcount+1))
c409=0; [ "$R1" = "409" ] && c409=$((c409+1)); [ "$R2" = "409" ] && c409=$((c409+1))
if [ "$okcount" = "1" ] && [ "$c409" = "1" ]; then ok "tepat satu sukses, satu 409"; else bad "harap satu 200 & satu 409, dapat $R1/$R2"; fi
# bersihkan peminjaman yang dibuat
for pid in $(dbq "SELECT id_peminjaman FROM peminjaman WHERE id_user IN ($ID1,$ID2);"); do
  api_post "$ADMIN_JAR" "$ADMIN_CSRF" "/api/peminjaman.php?action=delete" "{\"id_peminjaman\":$pid}" >/dev/null
done

# ---------------------------------------------------------------------------
say "[2] Menyetujui pengajuan Dibatalkan -> 409"
BODY="{\"jenis_aset\":\"$ASET_JENIS\",\"id_aset\":$ASET_ID,\"nama\":\"X\",$DATES}"
api_post "$TMP/u1.cookies" "$C1" "/api/peminjaman.php?action=create" "$BODY" >/dev/null
PID="$(dbq "SELECT id_peminjaman FROM peminjaman WHERE id_user=$ID1 ORDER BY id_peminjaman DESC LIMIT 1;")"
api_post "$TMP/u1.cookies" "$C1" "/api/peminjaman.php?action=cancel" "{\"id_peminjaman\":$PID}" >/dev/null
CODE="$(api_post "$ADMIN_JAR" "$ADMIN_CSRF" "/api/peminjaman.php?action=update_status" "{\"id_peminjaman\":$PID,\"status\":\"Disetujui\"}")"
[ "$CODE" = "409" ] && ok "approve Dibatalkan -> 409" || bad "approve Dibatalkan -> $CODE (harap 409)"
api_post "$ADMIN_JAR" "$ADMIN_CSRF" "/api/peminjaman.php?action=delete" "{\"id_peminjaman\":$PID}" >/dev/null

# ---------------------------------------------------------------------------
say "[3] Dua Diproses tumpang tindih (diinjeksi SQL) -> approve kedua 409"
dbq "INSERT INTO peminjaman (id_user,username,jenis_aset,id_aset,nama,tanggal_mulai,tanggal_selesai,jam_mulai,status_pengajuan)
     VALUES ($ID1,'$U1','$ASET_JENIS',$ASET_ID,'X','2027-07-01','2027-07-05','09:00','Diproses'),
            ($ID2,'$U2','$ASET_JENIS',$ASET_ID,'X','2027-07-03','2027-07-04','09:00','Diproses');"
read -r PA PB <<<"$(dbq "SELECT GROUP_CONCAT(id_peminjaman SEPARATOR ' ') FROM peminjaman WHERE id_aset=$ASET_ID AND tanggal_mulai>='2027-07-01' AND status_pengajuan='Diproses';")"
CA="$(api_post "$ADMIN_JAR" "$ADMIN_CSRF" "/api/peminjaman.php?action=update_status" "{\"id_peminjaman\":$PA,\"status\":\"Disetujui\"}")"
CB="$(api_post "$ADMIN_JAR" "$ADMIN_CSRF" "/api/peminjaman.php?action=update_status" "{\"id_peminjaman\":$PB,\"status\":\"Disetujui\"}")"
say "    kode: $CA / $CB"
if [ "$CA" = "200" ] && [ "$CB" = "409" ]; then ok "yang kedua ditolak 409"; else bad "harap 200 lalu 409, dapat $CA/$CB"; fi
for pid in $PA $PB; do api_post "$ADMIN_JAR" "$ADMIN_CSRF" "/api/peminjaman.php?action=delete" "{\"id_peminjaman\":$pid}" >/dev/null; done
dbq "UPDATE kendaraan SET status='Tersedia' WHERE id_kendaraan=$ASET_ID;"

# ---------------------------------------------------------------------------
say "[4] Pengajuan dengan id_aset tidak ada -> 404"
BODY="{\"jenis_aset\":\"$ASET_JENIS\",\"id_aset\":999999,\"nama\":\"X\",$DATES}"
CODE="$(api_post "$TMP/u1.cookies" "$C1" "/api/peminjaman.php?action=create" "$BODY")"
[ "$CODE" = "404" ] && ok "id_aset tak ada -> 404" || bad "id_aset tak ada -> $CODE (harap 404)"

# ---------------------------------------------------------------------------
say "[5] Registrasi username ganda -> 409 (bukan 500)"
JAR="$TMP/dup.cookies"; CS="$(get_csrf "$JAR")"
CODE="$(api_post "$JAR" "$CS" "/api/auth.php?action=register" "{\"nip\":\"91${STAMP}9\",\"username\":\"$U1\",\"password\":\"pass12345\",\"no_hp\":\"0800000000\"}")"
[ "$CODE" = "409" ] && ok "username ganda -> 409" || bad "username ganda -> $CODE (harap 409)"

# ---------------------------------------------------------------------------
say "[6] Hapus pegawai yang punya riwayat -> 409; data tetap ada"
dbq "INSERT INTO peminjaman (id_user,username,jenis_aset,id_aset,nama,tanggal_mulai,tanggal_selesai,jam_mulai,status_pengajuan)
     VALUES ($ID1,'$U1','$ASET_JENIS',$ASET_ID,'X','2027-08-01','2027-08-02','09:00','Diproses');"
CODE="$(api_post "$ADMIN_JAR" "$ADMIN_CSRF" "/api/users.php?action=delete" "{\"id\":$ID1}")"
STILL="$(dbq "SELECT COUNT(*) FROM \`user\` WHERE id_user=$ID1;")"
if [ "$CODE" = "409" ] && [ "$STILL" = "1" ]; then ok "hapus pegawai berriwayat -> 409 & data tetap"; else bad "dapat kode $CODE, baris tersisa $STILL (harap 409 & 1)"; fi
dbq "DELETE FROM peminjaman WHERE id_user=$ID1;"

# ---------------------------------------------------------------------------
say "[7] Hapus pegawai tanpa riwayat yang pernah diangkat admin -> admin ikut hilang, login admin gagal"
U3="uji_${STAMP}_c"; NIP3="91${STAMP}3"
ID3="$(register_pegawai "$TMP/u3.cookies" "$U3" "$NIP3" "pass12345")"
api_post "$ADMIN_JAR" "$ADMIN_CSRF" "/api/users.php?action=promote_to_admin" "{\"id\":$ID3}" >/dev/null
ADM_BEFORE="$(dbq "SELECT COUNT(*) FROM admin WHERE nip='$NIP3';")"
DCODE="$(api_post "$ADMIN_JAR" "$ADMIN_CSRF" "/api/users.php?action=delete" "{\"id\":$ID3}")"
ADM_AFTER="$(dbq "SELECT COUNT(*) FROM admin WHERE nip='$NIP3';")"
if login "$TMP/x.cookies" admin "$U3" pass12345 >/dev/null 2>&1; then LOGIN_ADM="bisa"; else LOGIN_ADM="gagal"; fi
if [ "$ADM_BEFORE" = "1" ] && [ "$DCODE" = "200" ] && [ "$ADM_AFTER" = "0" ] && [ "$LOGIN_ADM" = "gagal" ]; then
  ok "admin ikut terhapus & login admin gagal"
else
  bad "before=$ADM_BEFORE delcode=$DCODE after=$ADM_AFTER loginadmin=$LOGIN_ADM"
fi

# ---------------------------------------------------------------------------
say "[8] register_admin dengan kunci lama -> 403"
JAR="$TMP/ra.cookies"; CS="$(get_csrf "$JAR")"
for key in "ADMIN_BM_JATIM" "BINAMARGA_ADMIN_2026"; do
  CODE="$(api_post "$JAR" "$CS" "/api/auth.php?action=register_admin" "{\"nip\":\"92${STAMP}0\",\"username\":\"adm_$STAMP\",\"password\":\"pass12345\",\"secret_key\":\"$key\"}")"
  [ "$CODE" = "403" ] && ok "kunci $key -> 403" || bad "kunci $key -> $CODE (harap 403)"
  CS="$(get_csrf "$JAR")"
done

# ---------------------------------------------------------------------------
say "[9] Indeks terpasang"
IDX_P="$(dbq "SHOW INDEX FROM peminjaman;" | awk '{print $3}')"
IDX_A="$(dbq "SHOW INDEX FROM pengaduan;" | awk '{print $3}')"
for want in idx_peminjaman_user_status idx_peminjaman_aset_tanggal; do
  printf '%s\n' "$IDX_P" | grep -qx "$want" && ok "peminjaman punya $want" || bad "peminjaman tidak punya $want"
done
printf '%s\n' "$IDX_A" | grep -qx "idx_pengaduan_user_id" && ok "pengaduan punya idx_pengaduan_user_id" || bad "pengaduan tidak punya idx_pengaduan_user_id"

# ---------------------------------------------------------------------------
# Bersihkan pegawai uji yang tersisa (tanpa riwayat).
for pid in "$ID1" "$ID2"; do
  [ -n "$pid" ] && api_post "$ADMIN_JAR" "$ADMIN_CSRF" "/api/users.php?action=delete" "{\"id\":$pid}" >/dev/null
done

say ""
say "== Ringkasan: LULUS=$PASS, GAGAL=$FAIL =="
[ "$FAIL" = "0" ]
