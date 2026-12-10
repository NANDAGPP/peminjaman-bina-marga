-- ============================================================
-- Database: sipina (PostgreSQL Version)
-- DPU Bina Marga Jawa Timur System Database
-- Migrated from MySQL to PostgreSQL
-- ============================================================
-- Skrip instalasi baru. Seluruh tabel dihapus lalu dibuat ulang,
-- jadi JANGAN dijalankan pada database yang sudah berisi data.

-- Drop tables if exist (in correct order due to dependencies)
DROP TABLE IF EXISTS sessions CASCADE;
DROP TABLE IF EXISTS login_attempts CASCADE;
DROP TABLE IF EXISTS pengaduan CASCADE;
DROP TABLE IF EXISTS peminjaman CASCADE;
DROP TABLE IF EXISTS kendaraan CASCADE;
DROP TABLE IF EXISTS ruangan CASCADE;
DROP TABLE IF EXISTS "user" CASCADE;
DROP TABLE IF EXISTS admin CASCADE;

-- --------------------------------------------------------
-- Table structure for table "admin"
-- --------------------------------------------------------
CREATE TABLE admin (
    id_admin SERIAL PRIMARY KEY,
    username VARCHAR(100) NOT NULL,
    nip VARCHAR(50) NOT NULL UNIQUE,
    password VARCHAR(255) NOT NULL,
    foto VARCHAR(255) DEFAULT 'default.png',
    role VARCHAR(50) NOT NULL DEFAULT 'admin',
    CONSTRAINT uk_admin_username UNIQUE (username),
    CONSTRAINT chk_admin_role CHECK (role IN ('admin', 'super_admin'))
);

-- Seed default admin (Username: admin, Password: admin123)
INSERT INTO admin (id_admin, username, nip, password, foto, role) VALUES
(1, 'admin', '198001012005011001', '$2y$10$8/up4aKvlNzgoGG1T08c8ehbv1FAZ9ZFaiV0QSfWSCF0kcajYoy6i', 'default.png', 'super_admin')
ON CONFLICT (id_admin) DO NOTHING;

SELECT setval('admin_id_admin_seq', (SELECT COALESCE(MAX(id_admin), 0) FROM admin));

-- --------------------------------------------------------
-- Table structure for table "user"
-- --------------------------------------------------------
CREATE TABLE "user" (
    id_user SERIAL PRIMARY KEY,
    username VARCHAR(100) NOT NULL,
    nip VARCHAR(50) NOT NULL UNIQUE,
    no_hp VARCHAR(20) NOT NULL,
    password VARCHAR(255) NOT NULL,
    foto VARCHAR(255) DEFAULT 'default.png',
    CONSTRAINT uk_user_username UNIQUE (username)
);

-- --------------------------------------------------------
-- Table structure for table "ruangan"
-- --------------------------------------------------------
CREATE TABLE ruangan (
    id SERIAL PRIMARY KEY,
    id_ruangan INT DEFAULT NULL,
    nama VARCHAR(100) NOT NULL,
    lantai VARCHAR(50) NOT NULL,
    kode VARCHAR(50) NOT NULL,
    kapasitas INT NOT NULL,
    gambar VARCHAR(255) NOT NULL,
    status VARCHAR(50) DEFAULT 'Tersedia' CHECK (status IN ('Tersedia', 'Dipinjam', 'Maintenance')),
    last_edit TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    fasilitas VARCHAR(255) DEFAULT 'AC, Proyektor, Sound System, Meja & Kursi'
);

-- --------------------------------------------------------
-- Table structure for table "kendaraan"
-- --------------------------------------------------------
CREATE TABLE kendaraan (
    id_kendaraan SERIAL PRIMARY KEY,
    kategori VARCHAR(20) NOT NULL CHECK (kategori IN ('Mobil', 'Motor')),
    nama VARCHAR(100) NOT NULL,
    plat VARCHAR(20) NOT NULL,
    tipe VARCHAR(50) NOT NULL,
    tahun VARCHAR(10) NOT NULL,
    no_mesin VARCHAR(100) NOT NULL,
    no_rangka VARCHAR(100) NOT NULL,
    status VARCHAR(50) DEFAULT 'Tersedia' CHECK (status IN ('Tersedia', 'Dipinjam', 'Maintenance')),
    gambar VARCHAR(255) NOT NULL,
    kapasitas VARCHAR(50) DEFAULT '5 Orang',
    bahan_bakar VARCHAR(50) DEFAULT 'Bensin / Pertamax'
);

-- --------------------------------------------------------
-- Table structure for table "peminjaman"
-- --------------------------------------------------------
CREATE TABLE peminjaman (
    id_peminjaman SERIAL PRIMARY KEY,
    id_user INT NOT NULL,
    username VARCHAR(100) NOT NULL,
    jenis_aset VARCHAR(20) NOT NULL CHECK (jenis_aset IN ('Mobil', 'Motor', 'Ruangan')),
    id_aset INT NOT NULL,
    nama VARCHAR(100) NOT NULL,
    plat VARCHAR(50) DEFAULT '',
    tipe VARCHAR(50) DEFAULT '',
    kode VARCHAR(50) DEFAULT '',
    tanggal_mulai DATE NOT NULL,
    tanggal_selesai DATE NOT NULL,
    jam_mulai VARCHAR(20) NOT NULL,
    status_pengajuan VARCHAR(50) DEFAULT 'Diproses' CHECK (status_pengajuan IN ('Diproses', 'Disetujui', 'Ditolak', 'Dikembalikan', 'Dibatalkan')),
    alasan_penolakan TEXT DEFAULT NULL,
    CONSTRAINT chk_peminjaman_tanggal CHECK (tanggal_selesai >= tanggal_mulai),
    CONSTRAINT fk_peminjaman_id_user FOREIGN KEY (id_user) REFERENCES "user" (id_user) ON DELETE RESTRICT ON UPDATE CASCADE
);

-- Index for faster lookups on active bookings
CREATE INDEX idx_peminjaman_user_status ON peminjaman (id_user, status_pengajuan);
CREATE INDEX idx_peminjaman_aset_tanggal ON peminjaman (jenis_aset, id_aset, status_pengajuan, tanggal_mulai, tanggal_selesai);

-- --------------------------------------------------------
-- Table structure for table "pengaduan"
-- --------------------------------------------------------
CREATE TABLE pengaduan (
    id_pengaduan SERIAL PRIMARY KEY,
    id_user INT NOT NULL,
    nama VARCHAR(100) NOT NULL,
    nip VARCHAR(50) NOT NULL,
    keluhan TEXT NOT NULL,
    status VARCHAR(50) DEFAULT 'Belum',
    tanggal DATE NOT NULL,
    CONSTRAINT chk_pengaduan_status CHECK (status IN ('Belum', 'Diproses', 'Disetujui', 'Ditolak', 'Selesai', 'Ditanggapi')),
    CONSTRAINT fk_pengaduan_id_user FOREIGN KEY (id_user) REFERENCES "user" (id_user) ON DELETE RESTRICT ON UPDATE CASCADE
);

CREATE INDEX idx_pengaduan_user_id ON pengaduan (id_user);

-- --------------------------------------------------------
-- Table for login attempt rate limiting
-- --------------------------------------------------------
CREATE TABLE login_attempts (
    id SERIAL PRIMARY KEY,
    ip_address VARCHAR(45) NOT NULL,
    attempted_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_login_attempts_ip ON login_attempts (ip_address, attempted_at);

-- --------------------------------------------------------
-- Table for PHP sessions (dipakai saat SESSION_DRIVER=database)
-- --------------------------------------------------------
CREATE TABLE IF NOT EXISTS sessions (
    id VARCHAR(128) PRIMARY KEY,
    data TEXT NOT NULL,
    last_activity INTEGER NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_sessions_last_activity ON sessions (last_activity);
