<?php
// Salin berkas ini menjadi "config.php" di folder /api pada cPanel Jagoan Hosting,
// lalu isi 'db_pass' (atau set environment variable TAPBER_DB_PASS di cPanel).
// Berkas ini diblokir dari akses HTTP oleh api/.htaccess.

return [
    'db_host' => 'localhost',
    'db_name' => 'fmatourc_tapber',
    'db_user' => 'fmatourc_tapber',
    'db_pass' => getenv('TAPBER_DB_PASS') ?: '', // <-- ISI PASSWORD DATABASE fmatourc_tapber DI cPANEL
    'app_secret' => getenv('TAPBER_APP_SECRET') ?: 'TAPBERKAH-FMATOUR-SECRET-UBAH-INI-2026',
    'allowed_origins' => [
        'https://tapber.fmatour.com',
        'http://tapber.fmatour.com',
    ],
    'timezone' => 'Asia/Jakarta',
];
