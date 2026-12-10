<?php
// Di server hosting/production, tampilkan frontend index.html
if (file_exists(__DIR__ . '/index.html')) {
    readfile(__DIR__ . '/index.html');
    exit;
}

// Fallback pengembangan lokal jika menggunakan Vite dev server
header("Location: http://localhost:5173/");
exit;

