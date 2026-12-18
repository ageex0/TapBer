# TapBerkah (Mode DEMO) — Daily Tap Mission, Wallet, Referral & Charity Event

Aplikasi Android **Flutter** + **Panel Admin Web** + **PHP REST API & MySQL** yang dikonfigurasi untuk domain **`https://tapber.fmatour.com`** dan database **`fmatourc_tapber`** di **Jagoan Hosting**.

---

## Struktur Proyek

- `hosting_bundle/` — Bundel siap pasang untuk server Jagoan Hosting (`tapber.fmatour.com`):
  - `index.html`, `styles.css`, `app.js`, `.htaccess` (Panel Admin Web)
  - `api/index.php`, `api/config.example.php`, `api/.htaccess` (PHP REST API)
  - `mysql_schema.sql` (Skema 13 tabel MySQL + seed awal untuk database `fmatourc_tapber`)
- `dist/tapber-fmatour-com-hosting.zip` — Arsip `.zip` siap upload ke cPanel File Manager.
- `tapberkah_app/` — Aplikasi Android Flutter yang terarah ke `https://tapber.fmatour.com/api` (dengan fallback Mode DEMO lokal bila offline).
- `prd.md` — Dokumen Spesifikasi Produk & Living Master Context.

---

## 1. Cara Setup Database MySQL (`fmatourc_tapber`) di Jagoan Hosting

1. Login ke **cPanel Jagoan Hosting** → buka **phpMyAdmin**.
2. Pada panel kiri, klik database **`fmatourc_tapber`**.
3. Buka tab **Import** → pilih berkas `hosting_bundle/mysql_schema.sql` (juga tersedia di dalam `.zip`) → klik **Import / Go**.
4. Pastikan 13 tabel beserta data awal (5 paket 365 hari, event amal, dan akun demo) berhasil masuk.

---

## 2. Cara Upload & Setting Koneksi di `tapber.fmatour.com`

1. Di cPanel, buka **File Manager** → masuk ke folder document root domain **`tapber.fmatour.com`** (biasanya `public_html/tapber.fmatour.com` atau sesuai pengaturan subdomain Anda).
2. Klik **Upload** → unggah `dist/tapber-fmatour-com-hosting.zip` → klik kanan → **Extract**.
3. Masuk ke folder `api/` → salin/ganti nama **`config.example.php`** menjadi **`config.php`**.
4. Klik kanan `config.php` → **Edit**, lalu isi:
   - `'db_pass' => 'PASSWORD_DATABASE_CPANEL_ANDA'` (atau set environment variable `TAPBER_DB_PASS`)
   - `'app_secret' => 'STRING_ACAK_PANJANG_UNIK'`
   - Pastikan `'db_name' => 'fmatourc_tapber'` dan `'db_user' => 'fmatourc_tapber'` (sudah terisi).
5. Buka `https://tapber.fmatour.com/api/health` di browser. Jika tampil `"db_connected": true`, API dan MySQL sudah terhubung!
6. Buka `https://tapber.fmatour.com/` dan login Admin dengan kredensial demo bawaan (`admin@tapberkah.demo` / `AdminDemo123!`).

---

## 3. Cara Build APK Android Publik (`tapberkah_app/`)

Aplikasi Flutter sudah disetel otomatis ke `https://tapber.fmatour.com/api` di `lib/core/config/app_config.dart` sehingga pengguna publik bisa langsung mendaftar dan memakai APK di HP mereka.

### Opsi A — Build APK Otomatis di Cloud (GitHub Actions, Tanpa Install Android Studio)
1. Upload/push repositori ini ke GitHub.
2. Buka tab **Actions** → pilih workflow **Build TapBerkah Android APK** → klik **Run workflow** (atau otomatis jalan saat push ke `main`/`master`).
3. Setelah selesai, unduh artefak **`tapberkah-demo-apk`** yang berisi file **`app-release.apk`** siap sebar ke publik.

### Opsi B — Build Lokal di PC Windows (Jika Flutter SDK Sudah Terpasang)
```powershell
cd tapberkah_app
.\build_apk.ps1
```
Hasilnya tersimpan di `tapberkah_app\build\app\outputs\flutter-apk\app-release.apk`.

*(Bila server API belum diaktifkan, aplikasi Android tetap berjalan penuh dalam Mode DEMO Sandbox lokal).*
