-- Database: binamarga
-- DPU Bina Marga Jawa Timur System Database

CREATE DATABASE IF NOT EXISTS `binamarga` DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE `binamarga`;

-- --------------------------------------------------------
-- Table structure for table `admin`
-- --------------------------------------------------------
CREATE TABLE IF NOT EXISTS `admin` (
  `id_admin` INT AUTO_INCREMENT PRIMARY KEY,
  `username` VARCHAR(100) NOT NULL,
  `nip` VARCHAR(50) NOT NULL UNIQUE,
  `password` VARCHAR(255) NOT NULL,
  `foto` VARCHAR(255) DEFAULT 'default.png',
  `role` VARCHAR(50) NOT NULL DEFAULT 'admin'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Seed default admin (Username: admin, Password: admin123)
-- Hash password mendukung BCRYPT ($2y$10$8/up4aKvlNzgoGG1T08c8ehbv1FAZ9ZFaiV0QSfWSCF0kcajYoy6i)
INSERT INTO `admin` (`id_admin`, `username`, `nip`, `password`, `foto`, `role`) VALUES
(1, 'admin', '198001012005011001', '$2y$10$8/up4aKvlNzgoGG1T08c8ehbv1FAZ9ZFaiV0QSfWSCF0kcajYoy6i', 'default.png', 'super_admin')
ON DUPLICATE KEY UPDATE `username`=VALUES(`username`), `role`=VALUES(`role`);

-- --------------------------------------------------------
-- Table structure for table `user`
-- --------------------------------------------------------
CREATE TABLE IF NOT EXISTS `user` (
  `id_user` INT AUTO_INCREMENT PRIMARY KEY,
  `username` VARCHAR(100) NOT NULL,
  `nip` VARCHAR(50) NOT NULL UNIQUE,
  `no_hp` VARCHAR(20) NOT NULL,
  `password` VARCHAR(255) NOT NULL,
  `foto` VARCHAR(255) DEFAULT 'default.png'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- --------------------------------------------------------
-- Table structure for table `ruangan`
-- --------------------------------------------------------
CREATE TABLE IF NOT EXISTS `ruangan` (
  `id` INT AUTO_INCREMENT PRIMARY KEY,
  `id_ruangan` INT DEFAULT NULL,
  `nama` VARCHAR(100) NOT NULL,
  `lantai` VARCHAR(50) NOT NULL,
  `kode` VARCHAR(50) NOT NULL,
  `kapasitas` INT NOT NULL,
  `gambar` VARCHAR(255) NOT NULL,
  `status` ENUM('Tersedia', 'Dipinjam', 'Maintenance') DEFAULT 'Tersedia',
  `last_edit` DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `fasilitas` VARCHAR(255) DEFAULT 'AC, Proyektor, Sound System, Meja & Kursi'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- --------------------------------------------------------
-- Table structure for table `kendaraan`
-- --------------------------------------------------------
CREATE TABLE IF NOT EXISTS `kendaraan` (
  `id_kendaraan` INT AUTO_INCREMENT PRIMARY KEY,
  `kategori` ENUM('Mobil', 'Motor') NOT NULL,
  `nama` VARCHAR(100) NOT NULL,
  `plat` VARCHAR(20) NOT NULL,
  `tipe` VARCHAR(50) NOT NULL,
  `tahun` VARCHAR(10) NOT NULL,
  `no_mesin` VARCHAR(100) NOT NULL,
  `no_rangka` VARCHAR(100) NOT NULL,
  `status` ENUM('Tersedia', 'Dipinjam', 'Maintenance') DEFAULT 'Tersedia',
  `gambar` VARCHAR(255) NOT NULL,
  `kapasitas` VARCHAR(50) DEFAULT '5 Orang',
  `bahan_bakar` VARCHAR(50) DEFAULT 'Bensin / Pertamax'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- --------------------------------------------------------
-- Table structure for table `peminjaman`
-- --------------------------------------------------------
CREATE TABLE IF NOT EXISTS `peminjaman` (
  `id_peminjaman` INT AUTO_INCREMENT PRIMARY KEY,
  `id_user` INT NOT NULL,
  `username` VARCHAR(100) NOT NULL,
  `jenis_aset` ENUM('Mobil', 'Motor', 'Ruangan') NOT NULL,
  `id_aset` INT NOT NULL,
  `nama` VARCHAR(100) NOT NULL,
  `plat` VARCHAR(50) DEFAULT '',
  `tipe` VARCHAR(50) DEFAULT '',
  `kode` VARCHAR(50) DEFAULT '',
  `tanggal_mulai` DATE NOT NULL,
  `tanggal_selesai` DATE NOT NULL,
  `jam_mulai` VARCHAR(20) NOT NULL,
  `status_pengajuan` ENUM('Diproses', 'Disetujui', 'Ditolak', 'Dikembalikan', 'Dibatalkan') DEFAULT 'Diproses',
  `alasan_penolakan` TEXT DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- --------------------------------------------------------
-- Table structure for table `pengaduan`
-- --------------------------------------------------------
CREATE TABLE IF NOT EXISTS `pengaduan` (
  `id_pengaduan` INT AUTO_INCREMENT PRIMARY KEY,
  `id_user` INT NOT NULL,
  `nama` VARCHAR(100) NOT NULL,
  `nip` VARCHAR(50) NOT NULL,
  `keluhan` TEXT NOT NULL,
  `status` VARCHAR(50) DEFAULT 'Belum',
  `tanggal` DATE NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- --------------------------------------------------------
-- Table structure for table `login_attempts`
-- --------------------------------------------------------
CREATE TABLE IF NOT EXISTS `login_attempts` (
  `id` INT AUTO_INCREMENT PRIMARY KEY,
  `ip_address` VARCHAR(45) NOT NULL,
  `attempted_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX `idx_login_attempts_ip` (`ip_address`, `attempted_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- --------------------------------------------------------
-- Table structure for table `sessions`
-- --------------------------------------------------------
CREATE TABLE IF NOT EXISTS `sessions` (
  `id` VARCHAR(128) NOT NULL PRIMARY KEY,
  `data` MEDIUMTEXT NOT NULL,
  `last_activity` BIGINT NOT NULL,
  INDEX `idx_sessions_last_activity` (`last_activity`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
