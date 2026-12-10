-- Database Schema for SIPINA
-- DPU Bina Marga Jawa Timur System Database

-- Opsional (hanya jika membuat database baru di server lokal):
-- CREATE DATABASE IF NOT EXISTS `sipina` DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
-- USE `sipina`;

-- --------------------------------------------------------
-- Table structure for table `admin`
-- --------------------------------------------------------
CREATE TABLE IF NOT EXISTS `admin` (
  `id_admin` INT AUTO_INCREMENT PRIMARY KEY,
  `username` VARCHAR(100) NOT NULL,
  `nip` VARCHAR(50) NOT NULL UNIQUE,
  `password` VARCHAR(255) NOT NULL,
  `foto` VARCHAR(255) DEFAULT 'default.png',
  `role` VARCHAR(50) NOT NULL DEFAULT 'admin',
  UNIQUE KEY `uk_admin_username` (`username`),
  CONSTRAINT `chk_admin_role` CHECK (`role` IN ('admin', 'super_admin'))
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
  `foto` VARCHAR(255) DEFAULT 'default.png',
  UNIQUE KEY `uk_user_username` (`username`)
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

-- Seed data for `ruangan`
INSERT INTO `ruangan` (`id`, `nama`, `lantai`, `kode`, `kapasitas`, `gambar`, `status`, `fasilitas`) VALUES
(1, 'R. RAPAT B', 'Lantai 2', 'B.2.130.115', 40, '/images/rapatb.png', 'Tersedia', 'AC, Proyektor, Sound System'),
(2, 'R. RAPAT K', 'Lantai 2', 'A.2.350.225', 15, '/images/rapatk.png', 'Dipinjam', 'Meja Konferensi, TV Display, AC'),
(3, 'R. DISKUSI', 'Lantai 3', 'B.3.131.116', 10, '/images/diskusi.png', 'Dipinjam', 'Smart Board, AC, Kursi Ergonomis'),
(4, 'R. AVI', 'Lantai 1', 'C.1.339.467', 100, '/images/avi.png', 'Tersedia', 'Panggung, Mic Wireless, Proyektor Ganda'),
(5, 'R. WEB', 'Lantai 2', 'C.2.755.911', 50, '/images/web.png', 'Tersedia', 'Koneksi LAN, Meja Komputer, AC'),
(6, 'PANDHAWA', 'Lantai 3', 'A.3.550.458', 350, '/images/pandhawa.png', 'Dipinjam', 'Auditorium Utama, Lighting, Tata Suara Profesional'),
(7, 'LAP.TENNIS', 'Outdoor Gedung Utama', 'B.1.120.111', 4, '/images/tennis.png', 'Dipinjam', 'Net Lapangan, Penerangan Malam'),
(8, 'LAB', 'Lantai 1', 'A.1.250.222', 10, '/images/lab.png', 'Tersedia', 'Komputer Desain, Server Lokal, AC'),
(9, 'AULA', 'Lantai 3', 'C.3.321.756', 300, '/images/aula.png', 'Maintenance', 'Aula Serbaguna, Proyektor, Panggung Utama')
ON DUPLICATE KEY UPDATE `nama` = VALUES(`nama`);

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

-- Seed data for `kendaraan`
INSERT INTO `kendaraan` (`id_kendaraan`, `kategori`, `nama`, `plat`, `tipe`, `tahun`, `status`, `gambar`, `kapasitas`, `bahan_bakar`, `no_mesin`, `no_rangka`) VALUES
(1, 'Mobil', 'PORSCHE', 'L 333 NT0', 'PORSCHE 911 GT3 RS', '2024', 'Tersedia', '/images/porsche.png', '2 Orang', 'Bensin / Pertamax', 'MESIN-PORSCHE', 'RANGKA-PORSCHE'),
(2, 'Mobil', 'CAMRY', 'L 333 NYE', 'TOYOTA CAMRY 2.5 V', '2023', 'Maintenance', '/images/camry.png', '2 Orang', 'Bensin / Pertamax', 'MESIN-CAMRY', 'RANGKA-CAMRY'),
(3, 'Mobil', 'ZENIX', 'L 333 SBI', 'TOYOTA INNOVA ZENIX HYBRID', '2024', 'Dipinjam', '/images/zenix.png', '2 Orang', 'Bensin / Pertamax', 'MESIN-ZENIX', 'RANGKA-ZENIX'),
(4, 'Mobil', 'REBORN', 'L 000 GJY', 'INNOVA REBORN VENTURER', '2024', 'Dipinjam', '/images/reborn.png', '5 Orang', 'Bensin / Pertamax', 'MESIN-REBORN', 'RANGKA-REBORN'),
(5, 'Mobil', 'G CLASS', 'L 123 YRH', 'MERCEDES-BENZ G CLASS G 63', '2024', 'Tersedia', '/images/gclass.png', '2 Orang', 'Bensin / Pertamax', 'MESIN-GCLASS', 'RANGKA-GCLASS'),
(6, 'Mobil', 'AUDI', 'L 444 RYY', 'AUDI R8 V10 PERFORMANCE', '2023', 'Maintenance', '/images/audi.png', '2 Orang', 'Bensin / Pertamax', 'MESIN-AUDI', 'RANGKA-AUDI'),
(7, 'Mobil', 'DENZA D9', 'L 188 BUD', 'BYD DENZA D9 EV VIP', '2024', 'Tersedia', '/images/denza.png', '2 Orang', 'Listrik', 'MESIN-DENZA', 'RANGKA-DENZA'),
(8, 'Mobil', 'IONIC 5', 'L 111 NTH', 'HYUNDAI IONIQ 5 SIGNATURE', '2024', 'Tersedia', '/images/ionic.png', '2 Orang', 'Listrik', 'MESIN-IONIC', 'RANGKA-IONIC'),
(9, 'Mobil', 'S CLASS', 'L 333 KNG', 'MERCEDES-BENZ S CLASS S 450', '2023', 'Dipinjam', '/images/sclass.png', '2 Orang', 'Bensin / Pertamax', 'MESIN-SCLASS', 'RANGKA-SCLASS'),
(10, 'Motor', 'SUPRA 125', 'L 276 TYN', 'HONDA SUPRA X 125 HELM IN', '2021', 'Dipinjam', '/images/supra.png', '2 Orang', 'Bensin / Pertamax', 'MESIN-SUPRA', 'RANGKA-SUPRA'),
(11, 'Motor', 'VARIO 120', 'L 736 NDU', 'HONDA VARIO 125 CBS-ISS', '2023', 'Tersedia', '/images/vario.png', '2 Orang', 'Bensin / Pertamax', 'MESIN-VARIO', 'RANGKA-VARIO'),
(12, 'Motor', 'NMAX', 'L 5821 BM', 'YAMAHA NMAX 155 CONNECTED', '2023', 'Tersedia', '/images/nmax.png', '2 Orang', 'Bensin / Pertamax', 'MESIN-NMAX', 'RANGKA-NMAX'),
(13, 'Motor', 'PCX 160', 'L 837 NHD', 'HONDA PCX 160 ABS', '2023', 'Tersedia', '/images/pcx.png', '2 Orang', 'Bensin / Pertamax', 'MESIN-PCX', 'RANGKA-PCX'),
(14, 'Motor', 'BEAT EsP', 'L 837 KSD', 'HONDA BEAT DELUXE ESP', '2023', 'Tersedia', '/images/beat.png', '2 Orang', 'Bensin / Pertamax', 'MESIN-BEAT', 'RANGKA-BEAT'),
(15, 'Motor', 'SCOOPY', 'L 326 KSJ', 'HONDA SCOOPY PRESTIGE', '2022', 'Maintenance', '/images/scoopy.png', '2 Orang', 'Bensin / Pertamax', 'MESIN-SCOOPY', 'RANGKA-SCOOPY'),
(16, 'Motor', 'VERZA', 'L 539 YDB', 'HONDA CB150 VERZA', '2022', 'Dipinjam', '/images/verza.png', '2 Orang', 'Bensin / Pertamax', 'MESIN-VERZA', 'RANGKA-VERZA'),
(17, 'Motor', 'CB 150 R', 'L 736 NXU', 'HONDA CB150R STREETFIRE', '2023', 'Tersedia', '/images/cb150r.png', '2 Orang', 'Bensin / Pertamax', 'MESIN-CB150R', 'RANGKA-CB150R'),
(18, 'Motor', 'VIXION', 'L 983 NMJ', 'YAMAHA ALL NEW VIXION R', '2022', 'Tersedia', '/images/vixion.png', '2 Orang', 'Bensin / Pertamax', 'MESIN-VIXION', 'RANGKA-VIXION')
ON DUPLICATE KEY UPDATE `nama` = VALUES(`nama`);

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
  `alasan_penolakan` TEXT DEFAULT NULL,
  KEY `idx_peminjaman_user_status` (`id_user`, `status_pengajuan`),
  KEY `idx_peminjaman_aset_tanggal` (`jenis_aset`, `id_aset`, `status_pengajuan`, `tanggal_mulai`, `tanggal_selesai`),
  CONSTRAINT `chk_peminjaman_tanggal` CHECK (`tanggal_selesai` >= `tanggal_mulai`),
  CONSTRAINT `fk_peminjaman_id_user` FOREIGN KEY (`id_user`) REFERENCES `user` (`id_user`) ON DELETE RESTRICT ON UPDATE CASCADE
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
  `tanggal` DATE NOT NULL,
  KEY `idx_pengaduan_user_id` (`id_user`),
  CONSTRAINT `chk_pengaduan_status` CHECK (`status` IN ('Belum', 'Diproses', 'Disetujui', 'Ditolak', 'Selesai', 'Ditanggapi')),
  CONSTRAINT `fk_pengaduan_id_user` FOREIGN KEY (`id_user`) REFERENCES `user` (`id_user`) ON DELETE RESTRICT ON UPDATE CASCADE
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
