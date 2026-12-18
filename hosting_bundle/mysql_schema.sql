-- ============================================================================
-- TAPBERKAH (MODE DEMO) - SKEMA MYSQL / MARIADB UNTUK JAGOAN HOSTING
-- Database target : fmatourc_tapber
-- User target     : fmatourc_tapber
-- Domain          : https://tapber.fmatour.com
-- Cara pakai      : Pilih database fmatourc_tapber di phpMyAdmin -> Import file ini.
-- ============================================================================

SET NAMES utf8mb4;
SET time_zone = '+07:00';

-- 1. PROFILES
CREATE TABLE IF NOT EXISTS profiles (
  id CHAR(36) PRIMARY KEY,
  full_name VARCHAR(120) NOT NULL,
  phone VARCHAR(30) NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL,
  phone_verified TINYINT(1) NOT NULL DEFAULT 0,
  avatar_initials VARCHAR(8) NOT NULL DEFAULT 'TB',
  referral_code VARCHAR(32) NOT NULL UNIQUE,
  referred_by CHAR(36) NULL,
  role ENUM('user', 'admin') NOT NULL DEFAULT 'user',
  is_active TINYINT(1) NOT NULL DEFAULT 1,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_profiles_referrer FOREIGN KEY (referred_by) REFERENCES profiles(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 2. MEMBERSHIP PACKAGES
CREATE TABLE IF NOT EXISTS membership_packages (
  id VARCHAR(32) PRIMARY KEY,
  name VARCHAR(60) NOT NULL,
  price BIGINT NOT NULL,
  daily_reward BIGINT NOT NULL,
  daily_tap_target INT NOT NULL DEFAULT 100,
  duration_days INT NOT NULL DEFAULT 365,
  withdraw_day TINYINT NOT NULL,
  is_popular TINYINT(1) NOT NULL DEFAULT 0,
  description TEXT NOT NULL,
  sort_order INT NOT NULL DEFAULT 0,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 3. USER MEMBERSHIPS (1 paket aktif per akun, masa aktif 365 hari)
CREATE TABLE IF NOT EXISTS user_memberships (
  id CHAR(36) PRIMARY KEY,
  user_id CHAR(36) NOT NULL,
  package_id VARCHAR(32) NOT NULL,
  started_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  expires_at DATETIME NOT NULL,
  status ENUM('active', 'expired') NOT NULL DEFAULT 'active',
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_um_user_status (user_id, status),
  CONSTRAINT fk_um_user FOREIGN KEY (user_id) REFERENCES profiles(id) ON DELETE CASCADE,
  CONSTRAINT fk_um_pkg FOREIGN KEY (package_id) REFERENCES membership_packages(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 4. WALLETS
CREATE TABLE IF NOT EXISTS wallets (
  user_id CHAR(36) PRIMARY KEY,
  reward_balance BIGINT NOT NULL DEFAULT 0,
  referral_balance BIGINT NOT NULL DEFAULT 0,
  event_balance BIGINT NOT NULL DEFAULT 0,
  deposit_balance BIGINT NOT NULL DEFAULT 0,
  held_balance BIGINT NOT NULL DEFAULT 0,
  total_reward_earned BIGINT NOT NULL DEFAULT 0,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_wallets_user FOREIGN KEY (user_id) REFERENCES profiles(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 5. WALLET TRANSACTIONS
CREATE TABLE IF NOT EXISTS wallet_transactions (
  id CHAR(36) PRIMARY KEY,
  tx_code VARCHAR(40) NOT NULL UNIQUE,
  user_id CHAR(36) NOT NULL,
  category ENUM('reward', 'referral', 'event', 'deposit', 'withdraw', 'package') NOT NULL,
  amount BIGINT NOT NULL,
  direction ENUM('credit', 'debit') NOT NULL,
  status ENUM('Pending', 'Approved', 'Completed', 'Failed', 'Rejected') NOT NULL,
  description VARCHAR(255) NOT NULL,
  is_demo TINYINT(1) NOT NULL DEFAULT 1,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_wtx_user_date (user_id, created_at),
  CONSTRAINT fk_wtx_user FOREIGN KEY (user_id) REFERENCES profiles(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 6. DAILY MISSIONS (Anti-klaim ganda per tanggal, default 100 tap)
CREATE TABLE IF NOT EXISTS daily_missions (
  id CHAR(36) PRIMARY KEY,
  user_id CHAR(36) NOT NULL,
  mission_date DATE NOT NULL,
  tap_count INT NOT NULL DEFAULT 0,
  target_taps INT NOT NULL DEFAULT 100,
  reward_amount BIGINT NOT NULL DEFAULT 500,
  is_claimed TINYINT(1) NOT NULL DEFAULT 0,
  claimed_at DATETIME NULL,
  streak_count INT NOT NULL DEFAULT 0,
  UNIQUE KEY uq_mission_user_date (user_id, mission_date),
  CONSTRAINT fk_dm_user FOREIGN KEY (user_id) REFERENCES profiles(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 7. QRIS DEPOSITS
CREATE TABLE IF NOT EXISTS qris_deposits (
  id CHAR(36) PRIMARY KEY,
  tx_code VARCHAR(40) NOT NULL UNIQUE,
  user_id CHAR(36) NOT NULL,
  amount BIGINT NOT NULL,
  qris_payload VARCHAR(255) NOT NULL,
  status ENUM('Pending', 'Checking', 'Paid', 'Failed', 'Expired') NOT NULL DEFAULT 'Pending',
  is_demo TINYINT(1) NOT NULL DEFAULT 1,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  paid_at DATETIME NULL,
  CONSTRAINT fk_qris_user FOREIGN KEY (user_id) REFERENCES profiles(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 8. WITHDRAW REQUESTS
CREATE TABLE IF NOT EXISTS withdraw_requests (
  id CHAR(36) PRIMARY KEY,
  tx_code VARCHAR(40) NOT NULL UNIQUE,
  user_id CHAR(36) NOT NULL,
  package_id VARCHAR(32) NOT NULL DEFAULT 'free',
  source_category ENUM('reward', 'referral', 'event') NOT NULL,
  amount BIGINT NOT NULL,
  destination_info VARCHAR(160) NOT NULL,
  status ENUM('Pending', 'Approved', 'Rejected', 'Completed') NOT NULL DEFAULT 'Pending',
  admin_note VARCHAR(255) NOT NULL DEFAULT '',
  week_key VARCHAR(16) NOT NULL,
  is_demo TINYINT(1) NOT NULL DEFAULT 1,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  processed_at DATETIME NULL,
  INDEX idx_wd_user_week (user_id, week_key),
  CONSTRAINT fk_wd_user FOREIGN KEY (user_id) REFERENCES profiles(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 9. EVENT PROGRAMS & PARTICIPATIONS (Simulasi Mingguan & Bulanan Berbasis Tier Deposit)
CREATE TABLE IF NOT EXISTS event_programs (
  id CHAR(36) PRIMARY KEY,
  title VARCHAR(160) NOT NULL,
  description TEXT NOT NULL,
  period_type ENUM('weekly', 'monthly') NOT NULL,
  duration_days INT NOT NULL DEFAULT 7,
  min_deposit BIGINT NOT NULL DEFAULT 50000,
  total_pool BIGINT NOT NULL DEFAULT 0,
  participant_count INT NOT NULL DEFAULT 0,
  start_date DATE NOT NULL,
  end_date DATE NOT NULL,
  is_active TINYINT(1) NOT NULL DEFAULT 1,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS event_participations (
  id CHAR(36) PRIMARY KEY,
  tx_code VARCHAR(40) NOT NULL UNIQUE,
  event_id CHAR(36) NOT NULL,
  user_id CHAR(36) NOT NULL,
  participant_name VARCHAR(120) NOT NULL,
  principal_amount BIGINT NOT NULL,
  bonus_percent DECIMAL(5,2) NOT NULL,
  bonus_amount BIGINT NOT NULL,
  status ENUM('active', 'matured') NOT NULL DEFAULT 'active',
  maturity_at DATETIME NOT NULL,
  matured_at DATETIME NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_ep_event FOREIGN KEY (event_id) REFERENCES event_programs(id) ON DELETE CASCADE,
  CONSTRAINT fk_ep_user FOREIGN KEY (user_id) REFERENCES profiles(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 10. REFERRAL BONUSES
CREATE TABLE IF NOT EXISTS referral_bonuses (
  id CHAR(36) PRIMARY KEY,
  tx_code VARCHAR(40) NOT NULL UNIQUE,
  referrer_id CHAR(36) NOT NULL,
  referred_user_id CHAR(36) NOT NULL UNIQUE,
  package_id VARCHAR(32) NOT NULL,
  package_price BIGINT NOT NULL,
  bonus_percent DECIMAL(5,2) NOT NULL DEFAULT 30.00,
  bonus_amount BIGINT NOT NULL,
  funding_source VARCHAR(120) NOT NULL DEFAULT 'Anggaran Promosi Operator',
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_rb_referrer FOREIGN KEY (referrer_id) REFERENCES profiles(id) ON DELETE CASCADE,
  CONSTRAINT fk_rb_referred FOREIGN KEY (referred_user_id) REFERENCES profiles(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 11. APP SETTINGS & ANNOUNCEMENTS
CREATE TABLE IF NOT EXISTS app_settings (
  setting_key VARCHAR(64) PRIMARY KEY,
  setting_value TEXT NOT NULL,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS announcements (
  id CHAR(36) PRIMARY KEY,
  title VARCHAR(160) NOT NULL,
  body TEXT NOT NULL,
  is_active TINYINT(1) NOT NULL DEFAULT 1,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- DATA SEED AWAL (5 PAKET 365 HARI, AKUN DEMO, EVENT AMAL, PENGUMUMAN)
-- ============================================================================

INSERT INTO membership_packages (id, name, price, daily_reward, daily_tap_target, duration_days, withdraw_day, is_popular, description, sort_order)
VALUES
  ('bronze', 'Bronze', 50000, 1000, 100, 365, 2, 0, 'Paket pemula berlaku 1 tahun (365 hari) dengan jadwal tarik Selasa. Simulasi demo, tidak menjanjikan keuntungan finansial.', 1),
  ('silver', 'Silver', 100000, 2500, 100, 365, 3, 0, 'Reward misi harian simulasi Rp2.500/hari berlaku 1 tahun dengan jadwal tarik Rabu.', 2),
  ('gold', 'Gold', 250000, 5000, 100, 365, 4, 1, 'Paket paling populer! Berlaku 1 tahun penuh dengan reward simulasi Rp5.000/hari & tarik Kamis.', 3),
  ('platinum', 'Platinum', 500000, 10000, 100, 365, 5, 0, 'Reward simulasi Rp10.000/hari berlaku 1 tahun penuh dengan jadwal tarik Jumat.', 4),
  ('diamond', 'Diamond', 1000000, 20000, 100, 365, 5, 0, 'Tier tertinggi berlaku 1 tahun penuh dengan jadwal tarik khusus hari kerja pilihan Admin.', 5)
ON DUPLICATE KEY UPDATE name = VALUES(name), daily_tap_target = VALUES(daily_tap_target);

INSERT INTO app_settings (setting_key, setting_value)
VALUES
  ('withdraw_rules', '{"min_amount":10000,"max_amount":500000,"diamond_day":"5"}'),
  ('referral_config', '{"percent":30,"funding_source":"Anggaran Promosi Operator"}'),
  ('free_mission_config', '{"daily_reward":500,"daily_tap_target":100,"withdraw_day":1}'),
  ('event_tier_config', '{"weekly":[{"min":50000,"percent":5},{"min":250000,"percent":8},{"min":1000000,"percent":12}],"monthly":[{"min":50000,"percent":12},{"min":250000,"percent":20},{"min":1000000,"percent":30}]}')
ON DUPLICATE KEY UPDATE setting_value = VALUES(setting_value);

-- Hash SEED_SHA256 otomatis di-upgrade menjadi BCRYPT oleh PHP API saat login pertama kali
INSERT INTO profiles (id, full_name, phone, password_hash, phone_verified, avatar_initials, referral_code, referred_by, role, is_active)
VALUES
  ('usr-jayy-001', 'Jayy Pratama', '081122334455', 'SEED_SHA256:Demo123!', 1, 'JP', 'JAYY123', NULL, 'user', 1),
  ('usr-demo-002', 'Raka Mahendra', '081234567890', 'SEED_SHA256:Demo123!', 1, 'RM', 'RAKA789', 'usr-jayy-001', 'user', 1),
  ('usr-admin-001', 'Admin TapBerkah', 'admin@tapberkah.demo', 'SEED_SHA256:AdminDemo123!', 1, 'AD', 'ADMIN00', NULL, 'admin', 1)
ON DUPLICATE KEY UPDATE full_name = VALUES(full_name);

INSERT INTO wallets (user_id, reward_balance, referral_balance, event_balance, deposit_balance, held_balance, total_reward_earned)
VALUES
  ('usr-jayy-001', 32500, 45000, 0, 50000, 0, 32500),
  ('usr-demo-002', 25000, 15000, 20000, 150000, 0, 45000),
  ('usr-admin-001', 0, 0, 0, 0, 0, 0)
ON DUPLICATE KEY UPDATE user_id = VALUES(user_id);

INSERT INTO user_memberships (id, user_id, package_id, started_at, expires_at, status)
VALUES
  ('mem-demo-002', 'usr-demo-002', 'gold', DATE_SUB(NOW(), INTERVAL 4 DAY), DATE_ADD(NOW(), INTERVAL 361 DAY), 'active')
ON DUPLICATE KEY UPDATE status = VALUES(status);

INSERT INTO event_programs (id, title, description, period_type, duration_days, min_deposit, total_pool, participant_count, start_date, end_date, is_active)
VALUES
  ('evt-weekly-001', 'Event Sprint Mingguan (7 Hari)', 'Ikuti event berjangka 7 hari dengan persentase bonus simulasi bertingkat sesuai nominal deposit event (Mode DEMO).', 'weekly', 7, 50000, 3500000, 24, DATE_SUB(CURDATE(), INTERVAL 1 DAY), DATE_ADD(CURDATE(), INTERVAL 6 DAY), 1),
  ('evt-monthly-001', 'Event Eksklusif 1 Bulan (30 Hari)', 'Ikuti event berjangka 30 hari dengan persentase bonus simulasi lebih besar untuk nominal deposit yang lebih tinggi (Mode DEMO).', 'monthly', 30, 50000, 12500000, 41, DATE_SUB(CURDATE(), INTERVAL 2 DAY), DATE_ADD(CURDATE(), INTERVAL 28 DAY), 1)
ON DUPLICATE KEY UPDATE title = VALUES(title);

INSERT INTO event_participations (id, tx_code, event_id, user_id, participant_name, principal_amount, bonus_percent, bonus_amount, status, maturity_at)
VALUES
  ('ep-demo-001', 'EVT-20261217-001', 'evt-weekly-001', 'usr-demo-002', 'Raka Mahendra', 250000, 8.00, 20000, 'active', DATE_ADD(NOW(), INTERVAL 6 DAY))
ON DUPLICATE KEY UPDATE status = VALUES(status);

INSERT INTO announcements (id, title, body, is_active)
VALUES
  ('ann-1', 'Selamat Datang di TapBerkah (Mode DEMO)', 'Seluruh transaksi QRIS, saldo, reward misi, referral, dan penarikan berjalan dalam mode simulasi DEMO di tapber.fmatour.com.', 1),
  ('ann-2', 'Jadwal Penarikan Mingguan', 'Gratis: Senin, Bronze: Selasa, Silver: Rabu, Gold: Kamis, Platinum: Jumat. Akhir pekan tutup.', 1)
ON DUPLICATE KEY UPDATE title = VALUES(title);
