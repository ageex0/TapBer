# PRODUCT REQUIREMENTS DOCUMENT (PRD) — TAPBERKAH (MODE DEMO)

> Dokumen ini disusun sesuai standar **ZettBOT Core v4.1**. Seluruh penulisan kode aplikasi menunggu persetujuan eksplisit pengguna (`OKE TERAPKAN`).

---

# ZONA ATAS: SPESIFIKASI KEBUTUHAN PRODUK (BLUEPRINT AWAL)

## 1. Nama Projek & Problem Statement

- **Nama Aplikasi:** **TapBerkah** *(nama sementara, mudah diganti di konfigurasi tema & manifest)*
- **Konsep Utama:** Aplikasi Android modern bertema *Daily Tap Mission & Reward* dalam **Mode DEMO** yang menggabungkan permainan misi tap harian, sistem 5 paket keanggotaan berjenjang, dompet digital multi-kategori, program donasi *Charity Event*, simulasi deposit QRIS, penarikan terjadwal per paket, program referral satu tingkat, serta Panel Admin Web terpisah.
- **Problem Statement:** Pengguna membutuhkan platform simulasi interaksi harian (*gamified mission*) dengan pencatatan saldo yang transparan, terpisah secara akuntansi (Reward, Referral, Event, dan Deposit Transaksi), anti-manipulasi, dan memiliki kontrol penuh di sisi Admin—dengan seluruh fitur keuangan diberi label **DEMO** secara tegas sebelum integrasi legalitas dan *payment gateway* resmi.

---

## 2. Peran Pengguna (User Roles)

| Peran | Deskripsi | Hak Akses Utama |
|---|---|---|
| **Pengguna Gratis** | Pengguna terdaftar tanpa membeli paket keanggotaan | Misi harian gratis (maksimal reward simulasi Rp500/hari), jadwal withdraw **Senin** (1x/minggu), partisipasi Charity Event, kode referral pribadi |
| **Pengguna Premium** | Pengguna dengan 1 paket aktif (*Bronze, Silver, Gold, Platinum, atau Diamond*) berlaku **1 tahun (365 hari)** | Reward misi harian sesuai paket, jadwal withdraw sesuai hari paket, streak bonus harian, seluruh fitur wallet & event |
| **Admin** | Pengelola sistem melalui **Panel Admin Web Terpisah** | Manajemen pengguna, CRUD 5 paket (harga, reward, masa aktif, target tap), aturan withdraw (jadwal, min/max, approval), event amal, persentase referral, pengumuman, statistik & grafik, ekspor CSV |

---

## 3. Arsitektur & Lingkungan Kerja

### A. Stack Teknologi
- **Aplikasi Pengguna (Android Mobile-First):** **Flutter (Dart)** — struktur modular per fitur (`auth`, `home`, `mission`, `membership`, `wallet`, `event`, `profile`), animasi koin halus, kontrol efek suara tap, navigasi kapsul 5 tab (*Home, Mission, Wallet, Event, Profile*).
- **Panel Admin Terpisah (Web Responsif PC & HP):** **Web Admin Dashboard** (HTML5, CSS3 Modern Fintech, JavaScript ES6 Modular, SVG/Canvas Charts) yang terhubung ke database **Supabase** yang sama (serta memiliki mode sandbox lokal untuk uji instan di browser).
- **Backend & Database:** **Supabase (PostgreSQL + Auth + Row Level Security + Database RPC / Edge Functions)** untuk validasi sisi server, pencatatan transaksi *append-only* yang tidak bisa dimanipulasi klien, anti-double-claim, dan penguncian transaksi atomik.
- **Mode Demo Dual-Engine:** Aplikasi Flutter dan Panel Admin Web dibekali **Demo Sandbox Engine** sehingga 100% tombol, alur login, misi tap, QRIS demo, withdraw, referral, charity event, dan CRUD admin langsung berfungsi sejak awal meski kredensial Supabase belum diisi; begitu `SUPABASE_URL` dan `SUPABASE_ANON_KEY` diisi, sistem otomatis beroperasi penuh ke backend Supabase.

### B. Desain Visual & Referensi UI
Menggabungkan tata letak & palet gambar referensi pengguna dengan aksen fintech:
- **Palet Utama:**
  - Deep Teal-Navy (`#033236`) — navigasi kapsul bawah, kartu saldo utama, tombol aksi primer, teks utama.
  - Pure White (`#FFFFFF`) — kartu konten bersudut halus (*rounded 20–24px*).
  - Soft Surface (`#F6F6F6`) & Latar Soft Mint-White halus — latar belakang halaman & input form.
  - Aksen Gold (`#D4AF37` / `#E5B842`) — ikon koin tap, lencana paket populer/VIP, highlight reward.
- **Standar UI Anti-AI:**
  - Ikon vektor tajam/minimalis (tanpa emoji berlebihan).
  - Tata letak dashboard Grid 2–3 kolom yang ringkas (anti-tumpuk vertikal berlebihan).
  - Bottom Navigation berbentuk kapsul gelap `#033236` dengan tab aktif berkapsul putih `#FFFFFF` (5 menu: **Home, Mission, Wallet, Event, Profile**).
  - Label **DEMO** tampil konsisten pada seluruh fitur finansial (Deposit, Withdraw, Paket, Saldo).

### C. Radar Batasan Teknis (*Technical Reality Check*)
1. **Flutter SDK di Mesin Lokal:** Saat ini Flutter/Dart SDK belum terpasang di komputer kerja (`PATH` belum mendeteksi `flutter`). Solusi: Seluruh proyek Flutter disusun bersih sesuai standar `pubspec.yaml` & folder `lib/`, dilengkapi panduan instalasi Flutter SDK / build APK (termasuk opsi build via GitHub Actions/Codemagic), sedangkan **Panel Admin Web** bisa langsung dibuka dan diuji di browser.
2. **Keamanan Pembayaran & QRIS Demo:** Tombol konfirmasi pada halaman QRIS Demo **tidak** langsung meluluskan pembayaran. Sistem menerapkan simulasi status server-side (`PENDING` → `CHECKING` → `PAID`/`EXPIRED`/`FAILED`) dengan kode QR berlabel tegas **QRIS SAMPLE - MODE DEMO**.
3. **Kepatuhan Akuntansi & Legalitas:**
   - Dana **Charity Event** terpisah total dari Saldo Reward dan Saldo Referral, tidak menjanjikan imbal hasil apa pun.
   - Bonus **Referral 30%** bersifat satu tingkat (non-MLM/tidak berjenjang), dihitung 1x per pembelian paket pertama yang memenuhi syarat, dan dicatat bersumber dari **anggaran promosi operator**.
   - **Paket Keanggotaan** secara tegas tidak menjanjikan keuntungan finansial yang dijamin (seluruh angka reward berstatus simulasi demo).

---

## 4. Alur Kerja Aplikasi (User Flow)

1. **Autentikasi & Onboarding:**
   - Pengguna membuka aplikasi (Mode DEMO aktif). Tersedia tombol **Masuk Akun Demo Instan** atau Login/Register manual.
   - **Register:** Nama lengkap, Nomor HP, Password (di-hash aman), Konfirmasi Password, Kode Referral (opsional). Dilanjutkan simulasi Verifikasi Nomor HP (OTP Demo).
   - **Login:** Nomor HP + Password, fitur Lupa Password (reset via OTP Demo).
2. **Dashboard Home:**
   - Header: Logo **TapBerkah**, nama & foto profil pengguna, tombol notifikasi (pengumuman Admin & status transaksi), badge status **DEMO**.
   - Kartu Saldo utama: Total Saldo Tersedia + tombol **Deposit** & **Withdraw**.
   - Kartu Daily Tap Mission: Progress bar (`tapSaatIni / targetTap`), estimasi reward harian sesuai paket, tombol **Mulai Misi**.
   - Ringkasan Grid 2–3 kolom: Paket Keanggotaan aktif, Charity Event unggulan, Referral Program (kode unik + tombol salin), Riwayat Transaksi terbaru.
3. **Daily Tap Mission (Tab Mission):**
   - Lingkaran interaktif besar di tengah layar dengan ikon koin/tangan.
   - Setiap tap memunculkan animasi koin melayang + efek suara (bisa On/Off via toggle) + *haptic feedback*.
   - Counter real-time, progress bar, dan target tap (default awal: **1.000 tap**, dapat diubah Admin).
   - Saat target tercapai: validasi server anti-double-claim → notifikasi misi selesai → reward simulasi masuk ke **Saldo Reward** + **Streak Harian** bertambah → riwayat misi tersimpan → reset otomatis di hari berikutnya (`Asia/Jakarta`).
4. **Sistem 5 Paket Keanggotaan:**
   - Pengguna melihat perbandingan 5 paket + ketentuan transparan (masa aktif **1 tahun / 365 hari**, 1 paket aktif per akun, tidak ada jaminan keuntungan finansial).
   - Paket **Gold** (atau yang ditandai Admin) memiliki lencana khusus **Paling Populer**.
   - Pembelian paket menggunakan **Saldo Deposit** (hasil top-up QRIS Demo) atau langsung melalui checkout QRIS Demo.
   - Jika pengguna membeli paket untuk pertama kali dan terdaftar melalui kode referral valid, sistem otomatis mengkreditkan bonus simulasi **30%** (dari anggaran promosi operator) ke **Saldo Referral** pemilik kode (1x transaksi paket).
5. **Digital Wallet & Transaksi (Tab Wallet):**
   - Menampilkan 3 kategori saldo utama + saldo transaksi deposit:
     1. **Saldo Reward** (hasil Daily Tap Mission + Streak)
     2. **Saldo Referral** (hasil bonus promosi referral 30%)
     3. **Saldo Event** (alokasi khusus kontribusi/aktivitas event, terpisah dari reward)
     4. **Saldo Deposit (DEMO)** (hasil top-up QRIS Demo untuk membeli paket atau berkontribusi di Charity Event)
   - Menampilkan Ringkasan: Total Saldo Dapat Ditarik, Saldo Tersedia, Saldo Tertahan (menunggu proses withdraw), Total Reward Diperoleh.
   - Tombol aksi: **Deposit**, **Withdraw**, **Riwayat Transaksi** (filter: Semua, Deposit, Penarikan, Reward, Referral, Event).
6. **Deposit via QRIS Demo:**
   - Pilih nominal: `Rp50.000`, `Rp100.000`, `Rp250.000`, `Rp500.000`, `Rp1.000.000`, atau **Nominal Lainnya**.
   - Halaman pembayaran menampilkan: QRIS Sample bertuliskan **DEMO**, nominal, nomor transaksi sekuensial (`DEP-YYYYMMDD-XXX`), status (`PENDING`), dan tombol **Konfirmasi Pembayaran (Simulasi)**.
   - Menekan tombol konfirmasi memicu pengecekan status simulasi server (bukan langsung sukses sepihak) sebelum berubah ke `PAID` / `FAILED`.
7. **Withdraw / Penarikan Terjadwal:**
   - Menampilkan jadwal penarikan pengguna saat ini sesuai paket + **Countdown** menuju hari penarikan berikutnya.
   - Aturan jadwal default:
     - **Senin:** Pengguna Gratis | **Selasa:** Bronze | **Rabu:** Silver | **Kamis:** Gold | **Jumat:** Platinum | **Sabtu & Minggu:** Tidak ada penarikan.
     - **Diamond:** Jadwal khusus fleksibel 1 hari kerja (Senin–Jumat) yang diatur Admin (atau sistem antrean prioritas).
   - Validasi ketat: hanya bisa ajukan di hari yang sesuai, maksimal 1x/minggu, nominal sesuai batas min/max Admin, saldo tersedia mencukupi → saldo dipindah ke **Saldo Tertahan** dengan status `Pending`. Admin memproses status: `Pending` → `Approved` → `Completed` (atau `Rejected` yang mengembalikan dana ke saldo tersedia).
8. **Charity Event (Tab Event):**
   - Pilihan filter periode: **Mingguan** & **Bulanan**.
   - Menampilkan: Nama event, tujuan penggalangan dana, target dana, total terkumpul, jumlah peserta, periode, riwayat kontribusi, serta tombol **Simulasi Pertumbuhan Dana (Demo)** & tombol **Kontribusi Sukarela**.
   - Catatan kepatuhan: Dana amal dipisah mutlak dari saldo reward/investasi dan tidak menjanjikan keuntungan.
9. **Profile & Referral (Tab Profile):**
   - Info profil, paket aktif & sisa masa aktif (dalam hari dari 365 hari), kode referral unik (misal `JAYY123`), riwayat bonus referral & ketentuan transparan.
   - Menu: Edit Profil, Verifikasi No. HP, Ubah Password, Pengaturan Suara Tap, Logout.
10. **Panel Admin Web Terpisah:**
    - Login khusus Admin.
    - Dashboard Grafik (6 metrik utama): Total Pengguna, Pengguna Aktif, Total Deposit Simulasi, Total Reward, Total Referral, Aktivitas Harian.
    - Modul manajemen: Pengguna, 5 Paket (harga, reward, masa aktif, target tap, badge populer), Jadwal & Batas Withdraw + Approval penarikan, Transaksi & QRIS, Charity Event, Referral (% bonus & audit), Pengumuman Aplikasi, serta Ekspor CSV.

---

## 5. Desain Basis Data (Supabase / PostgreSQL)

> Seluruh tabel menerapkan *Row Level Security (RLS)* dan fungsi RPC server-side sehingga saldo tidak pernah dihitung atau diubah langsung oleh aplikasi klien. Penomoran transaksi menggunakan pola `PREFIX-YYYYMMDD-XXX` berbasis `MAX + 1` di dalam transaksi database terkunci.

| Nama Tabel | Kolom Utama & Tipe Data | Contoh Isi Data |
|---|---|---|
| `profiles` | `id` (uuid PK), `full_name` (text), `phone` (text unique), `password_hash` (text), `phone_verified` (boolean), `avatar_url` (text), `referral_code` (text unique), `referred_by` (uuid nullable), `role` (text: `user`/`admin`), `is_active` (boolean), `created_at` (timestamptz) | `full_name: "Budi Santoso"`, `phone: "081234567890"`, `referral_code: "BUDI123"`, `role: "user"` |
| `membership_packages` | `id` (text PK), `name` (text), `price` (bigint), `daily_reward` (bigint), `daily_tap_target` (int), `duration_days` (int), `withdraw_day` (int 1-7 / text), `is_popular` (boolean), `description` (text), `sort_order` (int) | `id: "bronze"`, `name: "Bronze"`, `price: 50000`, `daily_reward: 1000`, `daily_tap_target: 1000`, `duration_days: 365`, `withdraw_day: 2` |
| `user_memberships` | `id` (uuid PK), `user_id` (uuid FK), `package_id` (text FK), `started_at` (timestamptz), `expires_at` (timestamptz), `status` (text: `active`/`expired`), `referral_bonus_processed` (boolean) | `package_id: "gold"`, `duration: 365 hari`, `status: "active"` |
| `wallets` | `user_id` (uuid PK/FK), `reward_balance` (bigint), `referral_balance` (bigint), `event_balance` (bigint), `deposit_balance` (bigint), `held_balance` (bigint), `total_reward_earned` (bigint), `updated_at` (timestamptz) | `reward_balance: 25000`, `referral_balance: 15000`, `event_balance: 10000`, `deposit_balance: 100000`, `held_balance: 0` |
| `wallet_transactions` | `id` (uuid PK), `tx_code` (text unique), `user_id` (uuid FK), `category` (text: `reward`/`referral`/`event`/`deposit`/`withdraw`/`package`), `amount` (bigint), `direction` (text: `credit`/`debit`), `status` (text: `Pending`/`Completed`/`Failed`/`Rejected`), `description` (text), `is_demo` (boolean), `created_at` (timestamptz) | `tx_code: "TRX-20261218-001"`, `category: "reward"`, `amount: 5000`, `status: "Completed"`, `is_demo: true` |
| `daily_missions` | `id` (uuid PK), `user_id` (uuid FK), `mission_date` (date), `tap_count` (int), `target_taps` (int), `reward_amount` (bigint), `is_claimed` (boolean), `claimed_at` (timestamptz), `streak_count` (int) | `mission_date: "2026-12-18"`, `tap_count: 1000`, `target_taps: 1000`, `is_claimed: true` |
| `qris_deposits` | `id` (uuid PK), `tx_code` (text unique), `user_id` (uuid FK), `amount` (bigint), `qris_payload` (text), `status` (text: `Pending`/`Checking`/`Paid`/`Failed`/`Expired`), `is_demo` (boolean), `created_at` (timestamptz), `paid_at` (timestamptz) | `tx_code: "DEP-20261218-001"`, `amount: 100000`, `qris_payload: "DEMO-QRIS-TAPBERKAH-001"`, `status: "Paid"` |
| `withdraw_requests` | `id` (uuid PK), `tx_code` (text unique), `user_id` (uuid FK), `package_id` (text), `source_category` (text: `reward`/`referral`), `amount` (bigint), `destination_info` (text), `status` (text: `Pending`/`Approved`/`Rejected`/`Completed`), `admin_note` (text), `week_key` (text), `created_at` (timestamptz) | `tx_code: "WD-20261218-001"`, `amount: 50000`, `status: "Pending"`, `week_key: "2026-W51"` |
| `charity_events` | `id` (uuid PK), `title` (text), `purpose` (text), `period_type` (text: `weekly`/`monthly`), `target_amount` (bigint), `collected_amount` (bigint), `participant_count` (int), `start_date` (date), `end_date` (date), `is_active` (boolean) | `title: "Bantuan Pendidikan Anak"`, `period_type: "monthly"`, `target_amount: 10000000`, `collected_amount: 4250000` |
| `charity_contributions` | `id` (uuid PK), `tx_code` (text unique), `event_id` (uuid FK), `user_id` (uuid FK), `amount` (bigint), `is_simulated_growth` (boolean), `created_at` (timestamptz) | `tx_code: "CHR-20261218-001"`, `amount: 25000`, `is_simulated_growth: false` |
| `referral_bonuses` | `id` (uuid PK), `tx_code` (text unique), `referrer_id` (uuid FK), `referred_user_id` (uuid FK unique), `package_id` (text), `package_price` (bigint), `bonus_percent` (numeric), `bonus_amount` (bigint), `funding_source` (text), `created_at` (timestamptz) | `bonus_percent: 30`, `bonus_amount: 15000`, `funding_source: "Anggaran Promosi Operator"` |
| `app_settings` | `key` (text PK), `value` (jsonb), `updated_at` (timestamptz) | `key: "withdraw_rules"`, `value: {"min": 10000, "max": 500000, "diamond_day": 5}` |
| `announcements` | `id` (uuid PK), `title` (text), `body` (text), `is_active` (boolean), `created_at` (timestamptz) | `title: "Mode DEMO Aktif"`, `body: "Seluruh transaksi bersifat simulasi."` |

---

## 6. Aturan Validasi & Logika Khusus

1. **Paket Keanggotaan (Data Awal):**
   - Gratis: Harga Rp0 | Reward Harian Maksimal Rp500 | Jadwal Withdraw: Senin | Target Tap: 1.000.
   - Bronze: Harga Rp50.000 | Reward Harian Rp1.000 | Masa Aktif: **365 hari (1 tahun)** | Jadwal Withdraw: Selasa.
   - Silver: Harga Rp100.000 | Reward Harian Rp2.500 | Masa Aktif: **365 hari (1 tahun)** | Jadwal Withdraw: Rabu.
   - Gold (*Paling Populer*): Harga Rp250.000 | Reward Harian Rp5.000 | Masa Aktif: **365 hari (1 tahun)** | Jadwal Withdraw: Kamis.
   - Platinum: Harga Rp500.000 | Reward Harian Rp10.000 | Masa Aktif: **365 hari (1 tahun)** | Jadwal Withdraw: Jumat.
   - Diamond: Harga Rp1.000.000 | Reward Harian Rp20.000 | Masa Aktif: **365 hari (1 tahun)** | Jadwal Withdraw: Hari kerja pilihan Admin (default: Jumat / Fleksibel Senin–Jumat).
   - Pengguna hanya dapat memiliki **1 paket aktif** pada satu waktu; seluruh parameter dapat diubah oleh Admin.
2. **Misi Harian (Anti-Double-Claim):**
   - 1 pengguna maksimal klaim **1x per tanggal** (`UNIQUE (user_id, mission_date)`).
   - Jika `is_claimed == true`, tombol klaim dinonaktifkan dan server menolak klaim ulang.
   - Reset otomatis terjadi saat tanggal kalender berganti (`Asia/Jakarta`, GMT+7).
3. **Deposit QRIS Demo:**
   - Wajib menampilkan tanda **DEMO** pada barcode & ringkasan pembayaran.
   - Saat pengguna menekan tombol konfirmasi pembayaran, status masuk ke fase simulasi verifikasi (`Checking`) selama beberapa detik sebelum server simulasi menetapkan `Paid` (atau `Failed` pada skenario uji gagal) agar tidak dianggap berhasil sepihak.
4. **Penarikan Saldo (Withdraw):**
   - Maksimal **1x per minggu kalender** per pengguna (`week_key`).
   - Hari aktif harus cocok dengan jadwal hari paket pengguna (Sabtu & Minggu ditutup untuk reguler).
   - Nominal wajib memenuhi `min_withdraw <= amount <= max_withdraw` yang diatur Admin dan `<= saldo tersedia` (Reward/Referral).
5. **Sistem Referral:**
   - Wajib cek `referred_by != user_id` (anti-referral diri sendiri).
   - Hanya 1 tingkat (anti-MLM/berjenjang).
   - Bonus `persentase_referral` (default `30%`) hanya dipicu **1 kali** untuk pembelian paket pertama pengguna yang direferensikan (`referred_user_id` unik di `referral_bonuses`).
   - Sumber bonus dijelaskan transparan berasal dari anggaran promosi operator.
6. **Keamanan & Privasi:**
   - Password wajib di-hash (Supabase Auth / SHA-256 + salt pada mode lokal demo), dilarang disimpan dalam plain text.
   - Pencatatan riwayat transaksi bersifat *immutable* di database.

---

## 7. Rencana Antarmuka (UI/UX Blueprint)

### A. Aplikasi Android Flutter (Pengguna)
- **Auth Module:** Login (No. HP + Password + Tombol Masuk Akun Demo), Register (+ Kode Referral opsional), Verifikasi No. HP (OTP Demo), Lupa Password.
- **Bottom Navigation Bar Kapsul (`#033236`):** 5 Tab — **Home**, **Mission**, **Wallet**, **Event**, **Profile**.
- **Tab 1 — Home (Dashboard):** Header logo + nama + notifikasi + foto profil + badge DEMO; Kartu Saldo Utama + tombol Deposit & Withdraw; Kartu Daily Tap Mission + progress + tombol Mulai Misi; Grid ringkas Paket Keanggotaan, Charity Event, Program Referral, & Transaksi Terbaru.
- **Tab 2 — Mission (Daily Tap Mission):** Lingkaran tap besar di tengah dengan ikon koin/tangan, partikel animasi koin terbang tiap tap, toggle suara On/Off, counter real-time, progress bar, kartu Streak Harian, riwayat misi harian, & modal klaim misi selesai.
- **Sub-halaman Paket Keanggotaan:** 5 kartu paket bergaya premium, badge *Paling Populer* di Gold, disclaimer tidak menjanjikan keuntungan finansial, detail masa aktif 365 hari, & checkout paket.
- **Tab 3 — Wallet (Digital Wallet):** Kartu saldo total & 3+1 kategori (Saldo Reward, Saldo Referral, Saldo Event, Saldo Deposit DEMO), info Saldo Tersedia & Saldo Tertahan, Total Reward, tombol Deposit / Withdraw / Riwayat Lengkap.
  - **Sub-halaman Deposit QRIS Demo:** Pilihan nominal cepat + custom, QRIS placeholder berlabel DEMO, nomor transaksi, status real-time, simulasi konfirmasi.
  - **Sub-halaman Withdraw Terjadwal:** Countdown hari penarikan, indikator hari aktif sesuai paket, form pengajuan, dan daftar riwayat status (`Pending`, `Approved`, `Rejected`, `Completed`).
- **Tab 4 — Event (Charity Event):** Filter Mingguan / Bulanan, kartu event (target, terkumpul, progress, jumlah peserta, periode), tombol Kontribusi Sukarela, tombol Simulasi Pertumbuhan Dana (Demo), riwayat kontribusi, serta banner tegas pemisahan dana amal.
- **Tab 5 — Profile:** Info akun, paket aktif & sisa hari, kode referral & riwayat bonus 30%, Edit Profil, Ubah Password, Verifikasi No. HP, Logout.

### B. Panel Admin Web Terpisah (Responsif PC & HP)
- **Sidebar / Navigasi Pintar:** Overview & Grafik, Pengguna, 5 Paket Keanggotaan, Transaksi & QRIS, Jadwal & Approval Withdraw, Charity Event, Referral & Pengumuman.
- **6 Grafik Statistik:** Total Pengguna, Pengguna Aktif, Total Deposit Simulasi, Total Reward, Total Referral, Aktivitas Tap Harian.
- **Kontrol Penuh Admin:** Edit harga/reward/target tap/masa aktif/badge populer 5 paket, atur jadwal withdraw & jadwal khusus Diamond + min/max nominal, Approve/Reject/Complete permintaan penarikan, CRUD Charity Event, atur persentase referral, kelola pengumuman, & **Ekspor CSV**.

---

## 8. Kriteria Pengujian (Acceptance Checklist)

- [ ] Login, Register (dengan & tanpa kode referral), Verifikasi No. HP, Lupa Password, Edit Profil, dan Ubah Password berjalan tanpa error.
- [ ] Seluruh fitur keuangan menampilkan label **DEMO** dan menggunakan QRIS sample bertuliskan DEMO.
- [ ] Daily Tap Mission menghasilkan animasi koin, suara dapat dimatikan/dinyalakan, progress tersimpan, dan tidak dapat diklaim ganda pada hari yang sama.
- [ ] Pembelian paket aktif selama 365 hari (1 tahun), hanya 1 paket aktif per pengguna, dan bonus referral 30% masuk 1x ke pemilik kode referral.
- [ ] Digital Wallet memisahkan Saldo Reward, Saldo Referral, Saldo Event, dan Saldo Deposit secara akurat serta memperbarui riwayat transaksi dengan tanggal, waktu, nominal, dan status.
- [ ] Withdraw hanya terbuka di hari sesuai paket (dengan countdown) dan memindahkan nominal ke Saldo Tertahan hingga diproses Admin.
- [ ] Charity Event menampilkan periode Mingguan/Bulanan, simulasi pertumbuhan dana, dan terpisah tegas dari saldo reward/investasi.
- [ ] Admin Dashboard Web dapat mengubah paket, jadwal withdraw, approval penarikan, charity event, persentase referral, pengumuman, menampilkan 6 grafik, dan ekspor CSV.

---

# ZONA BAWAH: MASTER CONTEXT & LOGIKA SISTEM TERKINI (LIVING CONTEXT)

### 1. Status Arsitektur & Lingkungan Aktif
- **Fase:** Terintegrasi dengan Target Jagoan Hosting (`https://tapber.fmatour.com`).
- **Backend Aktif:** **PHP 8+ REST API + MySQL/MariaDB** (Database: `fmatourc_tapber`, User: `fmatourc_tapber`, Host: `localhost`) — berkas di `hosting_bundle/api/` dan `hosting_bundle/mysql_schema.sql`.
- **Komponen Tersedia:**
  - `hosting_bundle/` & `dist/tapber-fmatour-com-hosting.zip` — Bundel siap extract ke root `tapber.fmatour.com` (Panel Admin Web + PHP REST API `/api` + `mysql_schema.sql` + `.htaccess`).
  - `tapberkah_app/` — Aplikasi Android Flutter terhubung ke `https://tapber.fmatour.com/api` (dengan fallback Mode DEMO Sandbox lokal).
  - `admin_web/` — Panel Admin Web **khusus PC/Laptop** (6 grafik SVG grid 3×2, manajemen pengguna, 5 paket, jadwal & approval withdraw, transaksi, charity event, referral, pengumuman, & Ekspor CSV Pengguna/Withdraw/Transaksi).
  - `.github/workflows/build-apk.yml` & `tapberkah_app/build_apk.ps1` — Jalur build otomatis `app-release.apk` (Cloud GitHub Actions & Lokal Windows).
  - `README.md` — Panduan import phpMyAdmin `fmatourc_tapber`, setting `api/config.php`, & build APK Flutter.

### 2. Skema Tabel Database Terkini (MySQL `fmatourc_tapber`)
- `profiles`, `membership_packages`, `user_memberships`, `wallets`, `wallet_transactions`, `daily_missions`, `qris_deposits`, `withdraw_requests`, `event_programs`, `event_participations`, `referral_bonuses`, `app_settings`, `announcements`.

### 3. Logika Bisnis & Formula Hitung Terkini
- **Masa Aktif Paket:** `365 hari` (1 tahun) sejak tanggal aktivasi paket, disertai tabel kalkulasi estimasi reward simulasi **Per Hari, Per Minggu (×7), Per Bulan (×30), dan Per Tahun (×365)** (Mode DEMO, tidak dijamin).
- **Daily Tap Mission:** Target default **`100 tap/hari`** dengan dukungan **Multi-Tap** (beberapa jari bersamaan) + batching sinkronisasi ke API. Reward: Gratis Rp500 | Bronze Rp1.000 | Silver Rp2.500 | Gold Rp5.000 | Platinum Rp10.000 | Diamond Rp20.000.
- **Event Simulasi (Mingguan 7h & Bulanan 30h):** Menggantikan Dana Amal. Persentase bonus simulasi bertingkat sesuai besarnya deposit event (`Rp50rb+: 5% / 12%`, `Rp250rb+: 8% / 20%`, `Rp1jt+: 12% / 30%`, dapat diubah Admin). Hasil jatuh tempo simulasi masuk ke **Saldo Event** (anggaran promosi operator Mode DEMO, bukan investasi resmi).
- **Bonus Referral:** `30% × harga paket` untuk pembelian paket pertama pengguna yang direferensikan (1 tingkat, non-MLM, sumber anggaran promosi operator).
- **Jadwal Withdraw:** Senin (Gratis), Selasa (Bronze), Rabu (Silver), Kamis (Gold), Jumat (Platinum), Sabtu–Minggu (Tutup), Diamond (1 hari kerja sesuai pengaturan Admin). Sumber saldo: Reward, Referral, & Saldo Event. Batas: 1x per minggu kalender.

### 4. Log Pembaruan Resmi
- `2026-12-18`: Inisialisasi `ZettBOT.md` dan penyusunan PRD awal v1.0 berdasarkan wawancara 6 poin dengan pengguna.
- `2026-12-18`: Implementasi awal aplikasi Android Flutter, Panel Admin Web, dan integrasi MySQL `fmatourc_tapber` (`https://tapber.fmatour.com`).
- `2026-12-18`: Penyiapan workflow build APK publik (`.github/workflows/build-apk.yml` & `build_apk.ps1`), indikator sinkronisasi server di Flutter, serta optimalisasi Panel Admin Web khusus PC (grid 3×2 & Ekspor CSV per modul).
- `2026-12-18`: Revisi 3 fitur utama — kalkulasi estimasi reward paket (Harian/Mingguan/Bulanan/Tahunan), Daily Tap Mission `100 tap` dengan dukungan **Multi-Tap**, dan penggantian Dana Amal menjadi **Event Simulasi** (Mingguan/Bulanan dengan tier bonus bertingkat berbasis deposit) di SQL, API PHP, Flutter, dan Admin PC.
