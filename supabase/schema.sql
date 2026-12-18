-- ============================================================================
-- TAPBERKAH (MODE DEMO) - SUPABASE POSTGRESQL SCHEMA, RLS & ATOMIC RPC
-- Timezone referensi bisnis: Asia/Jakarta (GMT+7)
-- Catatan: Seluruh transaksi keuangan berstatus DEMO / SIMULASI.
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- 1. PROFILES (Pengguna & Admin; password tidak pernah disimpan plain-text)
CREATE TABLE IF NOT EXISTS profiles (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  full_name TEXT NOT NULL,
  phone TEXT NOT NULL UNIQUE,
  password_hash TEXT NOT NULL,
  phone_verified BOOLEAN NOT NULL DEFAULT FALSE,
  avatar_url TEXT DEFAULT '',
  referral_code TEXT NOT NULL UNIQUE,
  referred_by UUID REFERENCES profiles(id) ON DELETE SET NULL,
  role TEXT NOT NULL DEFAULT 'user' CHECK (role IN ('user', 'admin')),
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 2. MEMBERSHIP PACKAGES (5 Paket Keanggotaan + Referensi Gratis)
CREATE TABLE IF NOT EXISTS membership_packages (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  price BIGINT NOT NULL CHECK (price >= 0),
  daily_reward BIGINT NOT NULL CHECK (daily_reward >= 0),
  daily_tap_target INT NOT NULL DEFAULT 1000 CHECK (daily_tap_target > 0),
  duration_days INT NOT NULL DEFAULT 365 CHECK (duration_days > 0),
  withdraw_day INT NOT NULL CHECK (withdraw_day BETWEEN 1 AND 7), -- 1=Senin .. 5=Jumat, 6/7=Tutup
  is_popular BOOLEAN NOT NULL DEFAULT FALSE,
  description TEXT NOT NULL DEFAULT '',
  sort_order INT NOT NULL DEFAULT 0,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 3. USER MEMBERSHIPS (Maksimal 1 paket aktif per pengguna, masa aktif 365 hari)
CREATE TABLE IF NOT EXISTS user_memberships (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  package_id TEXT NOT NULL REFERENCES membership_packages(id),
  started_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  expires_at TIMESTAMPTZ NOT NULL,
  status TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'expired')),
  referral_bonus_processed BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_one_active_membership_per_user
  ON user_memberships (user_id)
  WHERE status = 'active';

-- 4. WALLETS (Pemisahan mutlak Saldo Reward, Referral, Event, dan Deposit DEMO)
CREATE TABLE IF NOT EXISTS wallets (
  user_id UUID PRIMARY KEY REFERENCES profiles(id) ON DELETE CASCADE,
  reward_balance BIGINT NOT NULL DEFAULT 0 CHECK (reward_balance >= 0),
  referral_balance BIGINT NOT NULL DEFAULT 0 CHECK (referral_balance >= 0),
  event_balance BIGINT NOT NULL DEFAULT 0 CHECK (event_balance >= 0),
  deposit_balance BIGINT NOT NULL DEFAULT 0 CHECK (deposit_balance >= 0),
  held_balance BIGINT NOT NULL DEFAULT 0 CHECK (held_balance >= 0),
  total_reward_earned BIGINT NOT NULL DEFAULT 0 CHECK (total_reward_earned >= 0),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 5. WALLET TRANSACTIONS (Ledger immutable, kode sekuensial PREFIX-YYYYMMDD-XXX)
CREATE TABLE IF NOT EXISTS wallet_transactions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  tx_code TEXT NOT NULL UNIQUE,
  user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  category TEXT NOT NULL CHECK (category IN ('reward', 'referral', 'event', 'deposit', 'withdraw', 'package')),
  amount BIGINT NOT NULL CHECK (amount > 0),
  direction TEXT NOT NULL CHECK (direction IN ('credit', 'debit')),
  status TEXT NOT NULL CHECK (status IN ('Pending', 'Completed', 'Failed', 'Rejected')),
  description TEXT NOT NULL,
  is_demo BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 6. DAILY MISSIONS (Anti-double-claim per tanggal per pengguna)
CREATE TABLE IF NOT EXISTS daily_missions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  mission_date DATE NOT NULL,
  tap_count INT NOT NULL DEFAULT 0 CHECK (tap_count >= 0),
  target_taps INT NOT NULL DEFAULT 1000 CHECK (target_taps > 0),
  reward_amount BIGINT NOT NULL DEFAULT 500 CHECK (reward_amount >= 0),
  is_claimed BOOLEAN NOT NULL DEFAULT FALSE,
  claimed_at TIMESTAMPTZ,
  streak_count INT NOT NULL DEFAULT 0,
  UNIQUE (user_id, mission_date)
);

-- 7. QRIS DEPOSITS (Simulasi QRIS DEMO)
CREATE TABLE IF NOT EXISTS qris_deposits (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  tx_code TEXT NOT NULL UNIQUE,
  user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  amount BIGINT NOT NULL CHECK (amount > 0),
  qris_payload TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'Pending' CHECK (status IN ('Pending', 'Checking', 'Paid', 'Failed', 'Expired')),
  is_demo BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  paid_at TIMESTAMPTZ
);

-- 8. WITHDRAW REQUESTS (1x/minggu sesuai jadwal hari paket)
CREATE TABLE IF NOT EXISTS withdraw_requests (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  tx_code TEXT NOT NULL UNIQUE,
  user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  package_id TEXT NOT NULL DEFAULT 'free',
  source_category TEXT NOT NULL CHECK (source_category IN ('reward', 'referral')),
  amount BIGINT NOT NULL CHECK (amount > 0),
  destination_info TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'Pending' CHECK (status IN ('Pending', 'Approved', 'Rejected', 'Completed')),
  admin_note TEXT DEFAULT '',
  week_key TEXT NOT NULL,
  is_demo BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  processed_at TIMESTAMPTZ
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_withdraw_once_per_week
  ON withdraw_requests (user_id, week_key)
  WHERE status <> 'Rejected';

-- 9. CHARITY EVENTS & CONTRIBUTIONS (Terpisah mutlak dari saldo reward/investasi)
CREATE TABLE IF NOT EXISTS charity_events (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  title TEXT NOT NULL,
  purpose TEXT NOT NULL,
  period_type TEXT NOT NULL CHECK (period_type IN ('weekly', 'monthly')),
  target_amount BIGINT NOT NULL CHECK (target_amount > 0),
  collected_amount BIGINT NOT NULL DEFAULT 0 CHECK (collected_amount >= 0),
  participant_count INT NOT NULL DEFAULT 0 CHECK (participant_count >= 0),
  start_date DATE NOT NULL,
  end_date DATE NOT NULL,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS charity_contributions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  tx_code TEXT NOT NULL UNIQUE,
  event_id UUID NOT NULL REFERENCES charity_events(id) ON DELETE CASCADE,
  user_id UUID REFERENCES profiles(id) ON DELETE SET NULL,
  amount BIGINT NOT NULL CHECK (amount > 0),
  is_simulated_growth BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 10. REFERRAL BONUSES (1 tingkat, 1x per pembelian paket pertama, anggaran promosi operator)
CREATE TABLE IF NOT EXISTS referral_bonuses (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  tx_code TEXT NOT NULL UNIQUE,
  referrer_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  referred_user_id UUID NOT NULL UNIQUE REFERENCES profiles(id) ON DELETE CASCADE,
  package_id TEXT NOT NULL,
  package_price BIGINT NOT NULL CHECK (package_price > 0),
  bonus_percent NUMERIC(5,2) NOT NULL DEFAULT 30.00,
  bonus_amount BIGINT NOT NULL CHECK (bonus_amount >= 0),
  funding_source TEXT NOT NULL DEFAULT 'Anggaran Promosi Operator',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 11. APP SETTINGS & ANNOUNCEMENTS
CREATE TABLE IF NOT EXISTS app_settings (
  key TEXT PRIMARY KEY,
  value JSONB NOT NULL,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS announcements (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  title TEXT NOT NULL,
  body TEXT NOT NULL,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================================================
-- GENERATOR NOMOR TRANSAKSI SEKUENSIAL ANTI-TABRAKAN (MAX + 1 + ADVISORY LOCK)
-- ============================================================================
CREATE OR REPLACE FUNCTION next_tx_code(p_prefix TEXT)
RETURNS TEXT
LANGUAGE plpgsql
AS $$
DECLARE
  v_date TEXT := TO_CHAR(NOW() AT TIME ZONE 'Asia/Jakarta', 'YYYYMMDD');
  v_pattern TEXT := p_prefix || '-' || v_date || '-%';
  v_max_seq INT := 0;
  v_seq INT;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtext(p_prefix || '-' || v_date));

  SELECT COALESCE(MAX(CAST(SPLIT_PART(tx_code, '-', 3) AS INT)), 0)
  INTO v_max_seq
  FROM (
    SELECT tx_code FROM wallet_transactions WHERE tx_code LIKE v_pattern
    UNION ALL
    SELECT tx_code FROM qris_deposits WHERE tx_code LIKE v_pattern
    UNION ALL
    SELECT tx_code FROM withdraw_requests WHERE tx_code LIKE v_pattern
    UNION ALL
    SELECT tx_code FROM charity_contributions WHERE tx_code LIKE v_pattern
    UNION ALL
    SELECT tx_code FROM referral_bonuses WHERE tx_code LIKE v_pattern
  ) all_codes;

  v_seq := v_max_seq + 1;
  RETURN p_prefix || '-' || v_date || '-' || LPAD(v_seq::TEXT, 3, '0');
END;
$$;

-- ============================================================================
-- RPC SERVER-SIDE: KLAIM MISI HARIAN (ANTI-DOUBLE-CLAIM)
-- ============================================================================
CREATE OR REPLACE FUNCTION rpc_claim_daily_mission(p_user_id UUID)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  v_today DATE := (NOW() AT TIME ZONE 'Asia/Jakarta')::DATE;
  v_mission daily_missions%ROWTYPE;
  v_tx_code TEXT;
BEGIN
  SELECT * INTO v_mission
  FROM daily_missions
  WHERE user_id = p_user_id AND mission_date = v_today
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Misi hari ini belum dimulai.';
  END IF;
  IF v_mission.is_claimed THEN
    RAISE EXCEPTION 'Reward misi hari ini sudah diklaim (anti-klaim ganda).';
  END IF;
  IF v_mission.tap_count < v_mission.target_taps THEN
    RAISE EXCEPTION 'Target tap harian belum terpenuhi (%/%).', v_mission.tap_count, v_mission.target_taps;
  END IF;

  UPDATE daily_missions
  SET is_claimed = TRUE, claimed_at = NOW()
  WHERE id = v_mission.id;

  UPDATE wallets
  SET reward_balance = reward_balance + v_mission.reward_amount,
      total_reward_earned = total_reward_earned + v_mission.reward_amount,
      updated_at = NOW()
  WHERE user_id = p_user_id;

  v_tx_code := next_tx_code('RWD');
  INSERT INTO wallet_transactions (tx_code, user_id, category, amount, direction, status, description, is_demo)
  VALUES (v_tx_code, p_user_id, 'reward', v_mission.reward_amount, 'credit', 'Completed',
          'Reward Misi Tap Harian (Mode DEMO)', TRUE);

  RETURN jsonb_build_object('ok', TRUE, 'tx_code', v_tx_code, 'reward_amount', v_mission.reward_amount);
END;
$$;

-- ============================================================================
-- RPC SERVER-SIDE: VERIFIKASI SIMULASI QRIS DEMO
-- ============================================================================
CREATE OR REPLACE FUNCTION rpc_verify_qris_deposit(p_tx_code TEXT, p_outcome TEXT DEFAULT 'Paid')
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  v_dep qris_deposits%ROWTYPE;
  v_ledger_code TEXT;
BEGIN
  SELECT * INTO v_dep FROM qris_deposits WHERE tx_code = p_tx_code FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Transaksi deposit QRIS tidak ditemukan.';
  END IF;
  IF v_dep.status = 'Paid' THEN
    RETURN jsonb_build_object('ok', TRUE, 'status', 'Paid', 'message', 'Sudah lunas sebelumnya.');
  END IF;
  IF p_outcome NOT IN ('Paid', 'Failed', 'Expired') THEN
    RAISE EXCEPTION 'Status hasil simulasi tidak valid.';
  END IF;

  UPDATE qris_deposits
  SET status = p_outcome,
      paid_at = CASE WHEN p_outcome = 'Paid' THEN NOW() ELSE NULL END
  WHERE id = v_dep.id;

  IF p_outcome = 'Paid' THEN
    UPDATE wallets
    SET deposit_balance = deposit_balance + v_dep.amount,
        updated_at = NOW()
    WHERE user_id = v_dep.user_id;

    v_ledger_code := next_tx_code('DEP');
    INSERT INTO wallet_transactions (tx_code, user_id, category, amount, direction, status, description, is_demo)
    VALUES (v_ledger_code, v_dep.user_id, 'deposit', v_dep.amount, 'credit', 'Completed',
            'Deposit QRIS Sample ' || p_tx_code || ' (Mode DEMO)', TRUE);
  END IF;

  RETURN jsonb_build_object('ok', TRUE, 'status', p_outcome);
END;
$$;

-- ============================================================================
-- RPC SERVER-SIDE: BELI PAKET KEANGGOTAAN (365 HARI) + BONUS REFERRAL 30%
-- ============================================================================
CREATE OR REPLACE FUNCTION rpc_purchase_package(p_user_id UUID, p_package_id TEXT)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  v_pkg membership_packages%ROWTYPE;
  v_wallet wallets%ROWTYPE;
  v_profile profiles%ROWTYPE;
  v_has_active INT;
  v_bonus_percent NUMERIC := 30;
  v_bonus_amount BIGINT;
  v_ref_exists INT;
  v_tx_pkg TEXT;
  v_tx_ref TEXT;
BEGIN
  SELECT * INTO v_pkg FROM membership_packages WHERE id = p_package_id;
  IF NOT FOUND OR v_pkg.price <= 0 THEN
    RAISE EXCEPTION 'Paket keanggotaan tidak valid.';
  END IF;

  SELECT COUNT(*) INTO v_has_active
  FROM user_memberships
  WHERE user_id = p_user_id AND status = 'active' AND expires_at > NOW();
  IF v_has_active > 0 THEN
    RAISE EXCEPTION 'Anda sudah memiliki 1 paket aktif. Setiap akun hanya boleh memiliki 1 paket aktif.';
  END IF;

  SELECT * INTO v_wallet FROM wallets WHERE user_id = p_user_id FOR UPDATE;
  IF v_wallet.deposit_balance < v_pkg.price THEN
    RAISE EXCEPTION 'Saldo Deposit DEMO tidak mencukupi untuk membeli paket %.', v_pkg.name;
  END IF;

  UPDATE wallets
  SET deposit_balance = deposit_balance - v_pkg.price,
      updated_at = NOW()
  WHERE user_id = p_user_id;

  INSERT INTO user_memberships (user_id, package_id, started_at, expires_at, status)
  VALUES (p_user_id, v_pkg.id, NOW(), NOW() + (v_pkg.duration_days || ' days')::INTERVAL, 'active');

  v_tx_pkg := next_tx_code('PKG');
  INSERT INTO wallet_transactions (tx_code, user_id, category, amount, direction, status, description, is_demo)
  VALUES (v_tx_pkg, p_user_id, 'package', v_pkg.price, 'debit', 'Completed',
          'Aktivasi Paket ' || v_pkg.name || ' (' || v_pkg.duration_days || ' hari - Mode DEMO)', TRUE);

  -- Cek bonus referral satu tingkat (1 kali per pengguna yang direferensikan)
  SELECT * INTO v_profile FROM profiles WHERE id = p_user_id;
  IF v_profile.referred_by IS NOT NULL AND v_profile.referred_by <> p_user_id THEN
    SELECT COUNT(*) INTO v_ref_exists FROM referral_bonuses WHERE referred_user_id = p_user_id;
    IF v_ref_exists = 0 THEN
      SELECT COALESCE((value->>'percent')::NUMERIC, 30) INTO v_bonus_percent
      FROM app_settings WHERE key = 'referral_config';

      v_bonus_amount := ROUND(v_pkg.price * (v_bonus_percent / 100.0));
      IF v_bonus_amount > 0 THEN
        v_tx_ref := next_tx_code('REF');
        INSERT INTO referral_bonuses (tx_code, referrer_id, referred_user_id, package_id, package_price, bonus_percent, bonus_amount)
        VALUES (v_tx_ref, v_profile.referred_by, p_user_id, v_pkg.id, v_pkg.price, v_bonus_percent, v_bonus_amount);

        UPDATE wallets
        SET referral_balance = referral_balance + v_bonus_amount,
            updated_at = NOW()
        WHERE user_id = v_profile.referred_by;

        INSERT INTO wallet_transactions (tx_code, user_id, category, amount, direction, status, description, is_demo)
        VALUES (next_tx_code('RFL'), v_profile.referred_by, 'referral', v_bonus_amount, 'credit', 'Completed',
                'Bonus Referral ' || v_bonus_percent || '% (Anggaran Promosi Operator - DEMO)', TRUE);
      END IF;
    END IF;
  END IF;

  RETURN jsonb_build_object('ok', TRUE, 'package_id', v_pkg.id, 'tx_code', v_tx_pkg);
END;
$$;

-- ============================================================================
-- DATA SEED AWAL (5 PAKET, SETTING WITHDRAW, EVENT AMAL, PENGUMUMAN)
-- ============================================================================
INSERT INTO membership_packages (id, name, price, daily_reward, daily_tap_target, duration_days, withdraw_day, is_popular, description, sort_order)
VALUES
  ('bronze', 'Bronze', 50000, 1000, 1000, 365, 2, FALSE, 'Paket pemula dengan masa aktif 1 tahun (365 hari) & jadwal tarik Selasa. Simulasi demo, tidak menjanjikan imbal hasil finansial.', 1),
  ('silver', 'Silver', 100000, 2500, 1000, 365, 3, FALSE, 'Reward misi harian lebih tinggi selama 1 tahun & jadwal tarik Rabu. Simulasi demo.', 2),
  ('gold', 'Gold', 250000, 5000, 1000, 365, 4, TRUE, 'Paket pilihan paling populer! Berlaku 1 tahun penuh dengan jadwal tarik Kamis. Simulasi demo.', 3),
  ('platinum', 'Platinum', 500000, 10000, 1000, 365, 5, FALSE, 'Reward harian simulasi Rp10.000/hari berlaku 1 tahun penuh & jadwal tarik Jumat.', 4),
  ('diamond', 'Diamond', 1000000, 20000, 1000, 365, 5, FALSE, 'Tier tertinggi berlaku 1 tahun penuh dengan jadwal tarik fleksibel hari kerja sesuai pengaturan Admin.', 5)
ON CONFLICT (id) DO NOTHING;

INSERT INTO app_settings (key, value)
VALUES
  ('withdraw_rules', '{"min_amount": 10000, "max_amount": 500000, "diamond_day": 5, "diamond_mode": "selected_workday"}'::jsonb),
  ('referral_config', '{"percent": 30, "funding_source": "Anggaran Promosi Operator"}'::jsonb),
  ('free_mission_config', '{"daily_reward": 500, "daily_tap_target": 1000, "withdraw_day": 1}'::jsonb)
ON CONFLICT (key) DO NOTHING;

INSERT INTO charity_events (title, purpose, period_type, target_amount, collected_amount, participant_count, start_date, end_date, is_active)
VALUES
  ('Paket Pangan Keluarga Dhuafa', 'Penyaluran sembako mingguan untuk keluarga prasejahtera di sekitar wilayah binaan.', 'weekly', 5000000, 2350000, 47, CURRENT_DATE - 3, CURRENT_DATE + 4, TRUE),
  ('Beasiswa Perlengkapan Sekolah', 'Pengadaan tas, buku, dan alat tulis untuk 100 siswa sekolah dasar.', 'monthly', 20000000, 8750000, 118, CURRENT_DATE - 10, CURRENT_DATE + 20, TRUE)
ON CONFLICT DO NOTHING;

INSERT INTO announcements (title, body, is_active)
VALUES
  ('Selamat Datang di TapBerkah (Mode DEMO)', 'Seluruh transaksi QRIS, saldo, reward misi, referral, dan penarikan berjalan dalam mode simulasi DEMO.', TRUE)
ON CONFLICT DO NOTHING;

-- Aktifkan RLS dasar
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE wallets ENABLE ROW LEVEL SECURITY;
ALTER TABLE wallet_transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE daily_missions ENABLE ROW LEVEL SECURITY;
ALTER TABLE qris_deposits ENABLE ROW LEVEL SECURITY;
ALTER TABLE withdraw_requests ENABLE ROW LEVEL SECURITY;
