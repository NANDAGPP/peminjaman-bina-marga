# Uji Integritas Data SIPINA (tests/integritas)

Skrip untuk membuktikan perbaikan S1 dan K1–K5 serta migrasi A–D pada container uji.

> STATUS: skrip ini **belum dijalankan** (Docker belum menyala saat perbaikan dibuat,
> dan migrasi di container uji menunggu izin). Validasi dilakukan bersama saat migrasi dijalankan.

## Prasyarat

1. Container berjalan: `docker compose -f ../../docker-compose.yml up -d` (dari root repo: `Downloads/Sipina`).
2. Skema terbaru sudah termuat dan **migrasi A–D sudah diterapkan** (lihat `migrasi/2026-12-03_integritas_data.sql`).
3. `ADMIN_SECRET_KEY` tidak perlu diisi untuk uji ini (uji S1 justru membuktikan penolakan).

## Kredensial (JANGAN di-commit)

Skrip membaca kredensial dari environment. Salin dan isi berkas lokal yang diabaikan Git:

```bash
cp kredensial.contoh.sh kredensial.local.sh   # lalu edit nilainya
source kredensial.local.sh
./jalankan_uji.sh
```

Variabel: `BASE_URL`, `ADMIN_USER`, `ADMIN_PASS` (super admin seed), `DB_NAME`, `DB_USER`, `DB_PASS`
(untuk `docker exec` ke `sipina_test_db` saat menyiapkan fixture dan memeriksa indeks).

## Yang dibuktikan

| # | Skenario | Harapan |
|---|---|---|
| 1 | Dua POST pengajuan bersamaan, aset & tanggal sama (dua pegawai) | tepat satu sukses, satu 409 |
| 2 | Menyetujui pengajuan `Dibatalkan` | 409 |
| 3 | Menyetujui dua `Diproses` tumpang tindih (diinjeksi via SQL) | yang kedua 409 |
| 4 | Pengajuan dengan `id_aset` tidak ada | 404 |
| 5 | Registrasi username ganda | 409 (bukan 500) |
| 6 | Hapus pegawai yang punya riwayat | 409; data pegawai tetap ada |
| 7 | Hapus pegawai tanpa riwayat yang pernah diangkat admin | baris admin ikut hilang; login admin gagal |
| 8 | `register_admin` dengan `ADMIN_BM_JATIM` / `BINAMARGA_ADMIN_2026` | 403 |
| 9 | `SHOW INDEX` peminjaman & pengaduan | memuat `idx_peminjaman_user_status`, `idx_peminjaman_aset_tanggal`, `idx_pengaduan_user_id` |
