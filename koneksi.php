<?php
/**
 * Koneksi database PDO (MySQL / PostgreSQL).
 */

// Polyfills untuk kompatibilitas lingkungan PHP < 8.0 (seperti PHP 7.4)
if (!function_exists('str_starts_with')) {
    function str_starts_with(string $haystack, string $needle): bool {
        return $needle === '' || strncmp($haystack, $needle, strlen($needle)) === 0;
    }
}
if (!function_exists('str_ends_with')) {
    function str_ends_with(string $haystack, string $needle): bool {
        return $needle === '' || $needle === substr($haystack, -strlen($needle));
    }
}
if (!function_exists('str_contains')) {
    function str_contains(string $haystack, string $needle): bool {
        return $needle === '' || strpos($haystack, $needle) !== false;
    }
}

// Membaca file .env jika ada di direktori root aplikasi
if (!function_exists('load_app_env')) {
    function load_app_env(): void {
        static $loaded = false;
        if ($loaded) {
            return;
        }
        $loaded = true;

        $envFile = __DIR__ . '/.env';
        if (!file_exists($envFile)) {
            return;
        }

        $lines = file($envFile, FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES);
        if ($lines === false) {
            return;
        }

        foreach ($lines as $line) {
            $line = trim($line);
            if ($line === '' || strpos($line, '#') === 0) {
                continue;
            }
            if (strpos($line, '=') !== false) {
                [$key, $value] = explode('=', $line, 2);
                $key = trim($key);
                $value = trim($value);
                if ((str_starts_with($value, '"') && str_ends_with($value, '"')) ||
                    (str_starts_with($value, "'") && str_ends_with($value, "'"))) {
                    $value = substr($value, 1, -1);
                }
                putenv("{$key}={$value}");
                $_ENV[$key] = $value;
                $_SERVER[$key] = $value;
            }
        }
    }
}

if (!function_exists('app_env')) {
    function app_env(string $key, $default = null) {
        load_app_env();
        if (isset($_ENV[$key]) && $_ENV[$key] !== '') {
            return $_ENV[$key];
        }
        if (isset($_SERVER[$key]) && $_SERVER[$key] !== '') {
            return $_SERVER[$key];
        }
        $val = getenv($key);
        if ($val !== false && $val !== '') {
            return $val;
        }
        return $default;
    }
}

load_app_env();

// Tanggal pengajuan dan validasi "tidak boleh di masa lalu" mengikuti waktu kantor.
date_default_timezone_set(app_env('APP_TIMEZONE', 'Asia/Jakarta'));

// --- KONFIGURASI DATABASE FLEKSIBEL (Mendukung Lokal & Hosting) ---
$databaseUrl = app_env('DATABASE_URL', '');
$db_options  = '';

if (!empty($databaseUrl)) {
    $dbParts = parse_url($databaseUrl);
    $db_driver   = $dbParts['scheme'] === 'mysql' ? 'mysql' : 'pgsql';
    $db_host     = $dbParts['host'] ?? '127.0.0.1';
    $db_port     = $dbParts['port'] ?? ($db_driver === 'mysql' ? '3306' : '5432');
    $db_name     = ltrim($dbParts['path'] ?? 'sipina', '/');
    $db_user     = rawurldecode($dbParts['user'] ?? 'postgres');
    $db_password = rawurldecode($dbParts['pass'] ?? 'postgres');

    // Database cloud seperti Neon mewajibkan SSL lewat parameter ?sslmode=require.
    parse_str($dbParts['query'] ?? '', $query);
    if (!empty($query['sslmode']) && preg_match('/^[a-z-]+$/', $query['sslmode'])) {
        $db_options .= ";sslmode={$query['sslmode']}";
    }

    if (preg_match('/^(ep-[a-z0-9-]+?)(?:-pooler)?\.[a-z0-9.-]+\.neon\.tech$/', $db_host, $neon)) {
        $db_options .= ";options='endpoint={$neon[1]}'";
    }
} else {
    $db_driver   = app_env('DB_DRIVER', 'mysql');
    $db_host     = app_env('DB_HOST', '127.0.0.1');
    $db_port     = app_env('DB_PORT', $db_driver === 'mysql' ? '3306' : '5432');
    $db_name     = app_env('DB_NAME', 'sipina');
    $db_user     = app_env('DB_USER', 'sipina_usr');
    $db_password = app_env('DB_PASSWORD', app_env('DB_PASS', ''));
}

function sipina_connect_pdo($driver, $host, $port, $name, $user, $password, $options = '') {
    $pdoOptions = [
        PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION,
        PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
        PDO::ATTR_EMULATE_PREPARES   => false,
    ];

    if ($driver === 'mysql') {
        $dsn = "mysql:host={$host};port={$port};dbname={$name};charset=utf8mb4";
        try {
            $pdo = new PDO($dsn, $user, $password, $pdoOptions);
        } catch (PDOException $pe) {
            if ($host === 'localhost') {
                $pdo = new PDO("mysql:host=127.0.0.1;port={$port};dbname={$name};charset=utf8mb4", $user, $password, $pdoOptions);
            } else {
                throw $pe;
            }
        }
        $pdo->exec("SET SESSION sql_mode = CONCAT_WS(',', @@sql_mode, 'ANSI_QUOTES')");
        return $pdo;
    } else {
        $dsn = "pgsql:host={$host};port={$port};dbname={$name}{$options}";
        return new PDO($dsn, $user, $password, $pdoOptions);
    }
}

try {
    try {
        $pdo = sipina_connect_pdo($db_driver, $db_host, $db_port, $db_name, $db_user, $db_password, $db_options);
    } catch (PDOException $primaryEx) {
        $candidates = [
            ['driver' => 'mysql', 'host' => '127.0.0.1', 'port' => '3306', 'name' => 'sipina', 'user' => $db_user, 'pass' => $db_password],
            ['driver' => 'mysql', 'host' => 'localhost', 'port' => '3306', 'name' => 'sipina', 'user' => $db_user, 'pass' => $db_password],
            ['driver' => 'mysql', 'host' => '127.0.0.1', 'port' => '3306', 'name' => 'binamarga', 'user' => 'root', 'pass' => ''],
            ['driver' => 'mysql', 'host' => '127.0.0.1', 'port' => '3306', 'name' => 'sipina', 'user' => 'root', 'pass' => ''],
            ['driver' => 'pgsql', 'host' => '127.0.0.1', 'port' => '5432', 'name' => 'binamarga', 'user' => 'postgres', 'pass' => 'postgres'],
        ];

        $connected = false;
        foreach ($candidates as $c) {
            try {
                $pdo = sipina_connect_pdo($c['driver'], $c['host'], $c['port'], $c['name'], $c['user'], $c['pass']);
                $db_driver = $c['driver'];
                $db_name = $c['name'];
                $connected = true;
                break;
            } catch (Throwable $t) {
                // coba candidate berikutnya
            }
        }

        if (!$connected) {
            throw $primaryEx;
        }
    }
} catch (PDOException $e) {
    error_log('Database Connection Error: ' . $e->getMessage());
    http_response_code(503);

    // Detail koneksi ditampilkan saat APP_DEBUG=1 atau bila ada parameter ?debug=1
    $isDebug = (app_env('APP_DEBUG') === '1' || (isset($_GET['debug']) && $_GET['debug'] === '1'));
    $detail = $isDebug
        ? ' (' . $e->getMessage() . ')'
        : '';

    if (defined('API_CONTEXT')) {
        header('Content-Type: application/json; charset=utf-8');
        die(json_encode([
            'success' => false,
            'message' => 'Layanan database sedang tidak tersedia.' . $detail,
        ]));
    }

    die('Layanan database sedang tidak tersedia. Silakan hubungi administrator sistem.' . htmlspecialchars($detail));
}

// Backward compatibility
$conn = $pdo;

// Auto-check & pastikan kolom 'role' ada pada tabel 'admin'
try {
    $driver = $pdo->getAttribute(PDO::ATTR_DRIVER_NAME);
    $hasRole = false;

    if ($driver === 'pgsql') {
        $checkCol = $pdo->query("SELECT column_name FROM information_schema.columns WHERE table_name = 'admin' AND column_name = 'role'");
        $hasRole = (bool)$checkCol->fetchColumn();
    } else {
        $checkCol = $pdo->query("SHOW COLUMNS FROM admin LIKE 'role'");
        $hasRole = (bool)$checkCol->fetch();
    }

    if (!$hasRole) {
        $pdo->exec("ALTER TABLE admin ADD COLUMN role VARCHAR(50) NOT NULL DEFAULT 'admin'");
        // Pastikan admin default pertama adalah super_admin
        if ($driver === 'pgsql') {
            $pdo->exec("UPDATE admin SET role = 'super_admin' WHERE id_admin = (SELECT id_admin FROM admin ORDER BY id_admin ASC LIMIT 1)");
        } else {
            $pdo->exec("UPDATE admin SET role = 'super_admin' ORDER BY id_admin ASC LIMIT 1");
        }
    }

    // Auto-check & pastikan kolom 'kapasitas' ada pada tabel 'kendaraan'
    $hasKap = false;
    if ($driver === 'pgsql') {
        $checkKap = $pdo->query("SELECT column_name FROM information_schema.columns WHERE table_name = 'kendaraan' AND column_name = 'kapasitas'");
        $hasKap = (bool)$checkKap->fetchColumn();
    } else {
        $checkKap = $pdo->query("SHOW COLUMNS FROM kendaraan LIKE 'kapasitas'");
        $hasKap = (bool)$checkKap->fetch();
    }
    if (!$hasKap) {
        $pdo->exec("ALTER TABLE kendaraan ADD COLUMN kapasitas VARCHAR(50) DEFAULT '5 Orang'");
    }

    // Auto-check & pastikan kolom 'bahan_bakar' ada pada tabel 'kendaraan'
    $hasBBM = false;
    if ($driver === 'pgsql') {
        $checkBBM = $pdo->query("SELECT column_name FROM information_schema.columns WHERE table_name = 'kendaraan' AND column_name = 'bahan_bakar'");
        $hasBBM = (bool)$checkBBM->fetchColumn();
    } else {
        $checkBBM = $pdo->query("SHOW COLUMNS FROM kendaraan LIKE 'bahan_bakar'");
        $hasBBM = (bool)$checkBBM->fetch();
    }
    if (!$hasBBM) {
        $pdo->exec("ALTER TABLE kendaraan ADD COLUMN bahan_bakar VARCHAR(50) DEFAULT 'Bensin / Pertamax'");
    }

    // Auto-check & pastikan kolom 'fasilitas' ada pada tabel 'ruangan'
    $hasFas = false;
    if ($driver === 'pgsql') {
        $checkFas = $pdo->query("SELECT column_name FROM information_schema.columns WHERE table_name = 'ruangan' AND column_name = 'fasilitas'");
        $hasFas = (bool)$checkFas->fetchColumn();
    } else {
        $checkFas = $pdo->query("SHOW COLUMNS FROM ruangan LIKE 'fasilitas'");
        $hasFas = (bool)$checkFas->fetch();
    }
    if (!$hasFas) {
        $pdo->exec("ALTER TABLE ruangan ADD COLUMN fasilitas VARCHAR(255) DEFAULT 'AC, Proyektor, Sound System, Meja & Kursi'");
    }
    // Auto-check & pastikan tabel sessions dan login_attempts tersedia (Multi-Driver)
    if ($driver === 'pgsql') {
        $pdo->exec("
            CREATE TABLE IF NOT EXISTS sessions (
                id VARCHAR(128) PRIMARY KEY,
                data TEXT NOT NULL,
                last_activity BIGINT NOT NULL
            );
            CREATE INDEX IF NOT EXISTS idx_sessions_last_activity ON sessions (last_activity);

            CREATE TABLE IF NOT EXISTS login_attempts (
                id SERIAL PRIMARY KEY,
                ip_address VARCHAR(45) NOT NULL,
                attempted_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
            );
            CREATE INDEX IF NOT EXISTS idx_login_attempts_ip ON login_attempts (ip_address, attempted_at);
        ");
    } else {
        $pdo->exec("
            CREATE TABLE IF NOT EXISTS `sessions` (
                `id` VARCHAR(128) NOT NULL PRIMARY KEY,
                `data` MEDIUMTEXT NOT NULL,
                `last_activity` BIGINT NOT NULL,
                INDEX `idx_sessions_last_activity` (`last_activity`)
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

            CREATE TABLE IF NOT EXISTS `login_attempts` (
                `id` INT AUTO_INCREMENT PRIMARY KEY,
                `ip_address` VARCHAR(45) NOT NULL,
                `attempted_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                INDEX `idx_login_attempts_ip` (`ip_address`, `attempted_at`)
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
        ");
    }
} catch (Throwable $e) {
    // Jika tabel belum ada atau permission terbatas, ditangani graceful
}

