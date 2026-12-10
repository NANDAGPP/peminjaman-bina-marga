-- Reset / Pengosongan Data Tabel (Super Admin admin/admin123 tetap dipertahankan)
-- Jalankan OPSI A untuk MySQL/MariaDB atau OPSI B untuk PostgreSQL.

-- OPSI A: UNTUK MYSQL / MARIADB
/*
SET FOREIGN_KEY_CHECKS = 0;

TRUNCATE TABLE peminjaman;
TRUNCATE TABLE pengaduan;
TRUNCATE TABLE kendaraan;
TRUNCATE TABLE ruangan;
TRUNCATE TABLE user;
TRUNCATE TABLE sessions;
TRUNCATE TABLE login_attempts;

-- Hapus semua admin selain Super Admin default
DELETE FROM admin WHERE id_admin != 1;

-- Pastikan akun Super Admin default tersedia
INSERT INTO admin (id_admin, username, nip, password, foto, role) VALUES
(1, 'admin', '198001012005011001', '$2y$10$8/up4aKvlNzgoGG1T08c8ehbv1FAZ9ZFaiV0QSfWSCF0kcajYoy6i', 'default.png', 'super_admin')
ON DUPLICATE KEY UPDATE username='admin', role='super_admin';

SET FOREIGN_KEY_CHECKS = 1;
*/

-- ------------------------------------------------------------
-- OPSI B: UNTUK POSTGRESQL (psql / pgAdmin / Supabase / Neon)
-- ------------------------------------------------------------
/*
TRUNCATE TABLE peminjaman, pengaduan, kendaraan, ruangan, "user", sessions, login_attempts RESTART IDENTITY CASCADE;

-- Hapus semua admin selain Super Admin default
DELETE FROM admin WHERE id_admin != 1;

-- Pastikan akun Super Admin default tersedia
INSERT INTO admin (id_admin, username, nip, password, foto, role) VALUES
(1, 'admin', '198001012005011001', '$2y$10$8/up4aKvlNzgoGG1T08c8ehbv1FAZ9ZFaiV0QSfWSCF0kcajYoy6i', 'default.png', 'super_admin')
ON CONFLICT (id_admin) DO NOTHING;

SELECT setval('admin_id_admin_seq', (SELECT COALESCE(MAX(id_admin), 0) FROM admin));
*/
