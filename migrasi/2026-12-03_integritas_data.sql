-- ============================================================================
-- Migrasi integritas data SIPINA untuk basis data yang SUDAH BERJALAN
-- Tanggal: 2026-12-03  |  Dokumen: CD-3 Subbab 3.5 (Tabel 3.17)
-- Target utama: MariaDB 10.11 (container sipina_test_db).
-- Catatan PostgreSQL ada di bagian paling bawah.
--
-- ATURAN PAKAI (WAJIB):
--   1. Skrip ini TIDAK dijalankan otomatis. Jalankan manual, satu bagian demi bagian.
--   2. Backup lebih dulu:
--        docker exec sipina_test_db mariadb-dump -u <user> -p <db> > backup_sebelum_migrasi.sql
--   3. Sebelum setiap ALTER, jalankan kueri PEMERIKSAAN di atasnya. Teruskan ke ALTER
--      HANYA bila hasilnya sesuai ("harus 0 baris" / "harus kosong"). Bila ada data
--      yang melanggar, perbaiki datanya dulu; jangan paksa ALTER.
--   4. Urutan wajib: A -> B -> C -> D.
--   5. Bagian D (FOREIGN KEY) hanya dijalankan SETELAH perbaikan kode K4 dan K5 aktif,
--      karena setelah FK ada, hapus pegawai yang punya riwayat akan ditolak basis data.
-- ============================================================================


-- ----------------------------------------------------------------------------
-- BAGIAN A: INDEKS (aman, tidak mengubah perilaku; boleh dijalankan kapan saja)
-- ----------------------------------------------------------------------------
-- Pemeriksaan: lihat indeks yang sudah ada supaya tidak membuat duplikat.
--   SHOW INDEX FROM peminjaman;
--   SHOW INDEX FROM pengaduan;

CREATE INDEX IF NOT EXISTS idx_peminjaman_user_status
    ON peminjaman (id_user, status_pengajuan);

CREATE INDEX IF NOT EXISTS idx_peminjaman_aset_tanggal
    ON peminjaman (jenis_aset, id_aset, status_pengajuan, tanggal_mulai, tanggal_selesai);

CREATE INDEX IF NOT EXISTS idx_pengaduan_user_id
    ON pengaduan (id_user);


-- ----------------------------------------------------------------------------
-- BAGIAN B: CHECK CONSTRAINT
-- ----------------------------------------------------------------------------

-- B1. peminjaman: tanggal_selesai tidak boleh sebelum tanggal_mulai.
-- PEMERIKSAAN (harus 0):
--   SELECT COUNT(*) FROM peminjaman WHERE tanggal_selesai < tanggal_mulai;
ALTER TABLE peminjaman
    ADD CONSTRAINT chk_peminjaman_tanggal CHECK (tanggal_selesai >= tanggal_mulai);

-- B2. pengaduan: status harus salah satu nilai yang dikenal kode.
-- PEMERIKSAAN (harus kosong / 0 baris):
--   SELECT DISTINCT status FROM pengaduan
--    WHERE status NOT IN ('Belum','Diproses','Disetujui','Ditolak','Selesai','Ditanggapi');
ALTER TABLE pengaduan
    ADD CONSTRAINT chk_pengaduan_status
    CHECK (status IN ('Belum', 'Diproses', 'Disetujui', 'Ditolak', 'Selesai', 'Ditanggapi'));

-- B3. admin: role harus 'admin' atau 'super_admin'.
-- PEMERIKSAAN (harus kosong):
--   SELECT DISTINCT role FROM admin WHERE role NOT IN ('admin','super_admin');
ALTER TABLE admin
    ADD CONSTRAINT chk_admin_role CHECK (role IN ('admin', 'super_admin'));


-- ----------------------------------------------------------------------------
-- BAGIAN C: UNIQUE (username)
-- ----------------------------------------------------------------------------
-- Prasyarat kode: K4 harus aktif supaya pelanggaran UNIQUE MariaDB (errno 1062)
-- dibalas 409, bukan 500.

-- C1. user.username unik.
-- PEMERIKSAAN (harus kosong):
--   SELECT username, COUNT(*) FROM `user` GROUP BY username HAVING COUNT(*) > 1;
ALTER TABLE `user` ADD CONSTRAINT uk_user_username UNIQUE (username);

-- C2. admin.username unik.
-- PEMERIKSAAN (harus kosong):
--   SELECT username, COUNT(*) FROM admin GROUP BY username HAVING COUNT(*) > 1;
ALTER TABLE admin ADD CONSTRAINT uk_admin_username UNIQUE (username);


-- ----------------------------------------------------------------------------
-- BAGIAN D: FOREIGN KEY (jalankan paling akhir, setelah K4 dan K5 aktif)
-- ----------------------------------------------------------------------------
-- Catatan: peminjaman.id_aset TIDAK diberi FK karena polimorfik
-- (merujuk kendaraan atau ruangan bergantung jenis_aset).
--
-- PEMERIKSAAN baris yatim (keduanya harus 0 baris):
--   SELECT p.id_peminjaman FROM peminjaman p
--     LEFT JOIN `user` u ON u.id_user = p.id_user WHERE u.id_user IS NULL;
--   SELECT a.id_pengaduan FROM pengaduan a
--     LEFT JOIN `user` u ON u.id_user = a.id_user WHERE u.id_user IS NULL;
-- Bila ada baris yatim: putuskan dulu (hapus, atau arahkan ke pegawai yang benar).

-- D1. peminjaman.id_user -> user.id_user
ALTER TABLE peminjaman
    ADD CONSTRAINT fk_peminjaman_id_user FOREIGN KEY (id_user)
    REFERENCES `user` (id_user) ON DELETE RESTRICT ON UPDATE CASCADE;

-- D2. pengaduan.id_user -> user.id_user
ALTER TABLE pengaduan
    ADD CONSTRAINT fk_pengaduan_id_user FOREIGN KEY (id_user)
    REFERENCES `user` (id_user) ON DELETE RESTRICT ON UPDATE CASCADE;


-- ============================================================================
-- PADANAN POSTGRESQL (bila basis data berjalan memakai PostgreSQL)
-- ============================================================================
-- Ganti backtick `user` dengan "user", dan CREATE INDEX IF NOT EXISTS tetap sama.
-- Kueri pemeriksaan sama. ALTER-nya:
--   CREATE INDEX IF NOT EXISTS idx_peminjaman_user_status ON peminjaman (id_user, status_pengajuan);
--   CREATE INDEX IF NOT EXISTS idx_peminjaman_aset_tanggal ON peminjaman (jenis_aset, id_aset, status_pengajuan, tanggal_mulai, tanggal_selesai);
--   CREATE INDEX IF NOT EXISTS idx_pengaduan_user_id ON pengaduan (id_user);
--   ALTER TABLE peminjaman ADD CONSTRAINT chk_peminjaman_tanggal CHECK (tanggal_selesai >= tanggal_mulai);
--   ALTER TABLE pengaduan ADD CONSTRAINT chk_pengaduan_status CHECK (status IN ('Belum','Diproses','Disetujui','Ditolak','Selesai','Ditanggapi'));
--   ALTER TABLE admin ADD CONSTRAINT chk_admin_role CHECK (role IN ('admin','super_admin'));
--   ALTER TABLE "user" ADD CONSTRAINT uk_user_username UNIQUE (username);
--   ALTER TABLE admin ADD CONSTRAINT uk_admin_username UNIQUE (username);
--   ALTER TABLE peminjaman ADD CONSTRAINT fk_peminjaman_id_user FOREIGN KEY (id_user) REFERENCES "user" (id_user) ON DELETE RESTRICT ON UPDATE CASCADE;
--   ALTER TABLE pengaduan ADD CONSTRAINT fk_pengaduan_id_user FOREIGN KEY (id_user) REFERENCES "user" (id_user) ON DELETE RESTRICT ON UPDATE CASCADE;
