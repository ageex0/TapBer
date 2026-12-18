<?php
declare(strict_types=1);

// ============================================================================
// TAPBERKAH (MODE DEMO) - PHP REST API UNTUK JAGOAN HOSTING (MYSQL fmatourc_tapber)
// ============================================================================

header('Content-Type: application/json; charset=utf-8');

$configPath = __DIR__ . '/config.php';
$examplePath = __DIR__ . '/config.example.php';
$config = file_exists($configPath) ? require $configPath : require $examplePath;

date_default_timezone_set($config['timezone'] ?? 'Asia/Jakarta');

$origin = $_SERVER['HTTP_ORIGIN'] ?? '';
$allowedOrigins = $config['allowed_origins'] ?? ['https://tapber.fmatour.com'];
if ($origin !== '' && (in_array($origin, $allowedOrigins, true) || str_contains($origin, 'localhost'))) {
    header('Access-Control-Allow-Origin: ' . $origin);
} else {
    header('Access-Control-Allow-Origin: *');
}
header('Access-Control-Allow-Headers: Content-Type, Authorization');
header('Access-Control-Allow-Methods: GET, POST, OPTIONS');

if (($_SERVER['REQUEST_METHOD'] ?? 'GET') === 'OPTIONS') {
    http_response_code(204);
    exit;
}

function respond(int $status, array $payload): void
{
    http_response_code($status);
    echo json_encode($payload, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
    exit;
}

function readJsonBody(): array
{
    $raw = file_get_contents('php://input');
    if (!$raw) {
        return [];
    }
    $decoded = json_decode($raw, true);
    return is_array($decoded) ? $decoded : [];
}

function normalizePhone(string $raw): string
{
    $trimmed = trim($raw);
    if (str_contains($trimmed, '@')) {
        return strtolower($trimmed);
    }
    $digits = preg_replace('/[^0-9]/', '', $trimmed) ?? '';
    if (str_starts_with($digits, '62')) {
        return '0' . substr($digits, 2);
    }
    return $digits;
}

function uuidv4(): string
{
    $data = random_bytes(16);
    $data[6] = chr((ord($data[6]) & 0x0f) | 0x40);
    $data[8] = chr((ord($data[8]) & 0x3f) | 0x80);
    return vsprintf('%s%s-%s-%s-%s-%s%s%s', str_split(bin2hex($data), 4));
}

function getDb(array $config): PDO
{
    if (!file_exists(__DIR__ . '/config.php')) {
        respond(503, [
            'ok' => false,
            'code' => 'CONFIG_MISSING',
            'error' => 'File api/config.php belum dibuat di cPanel. Salin api/config.example.php menjadi api/config.php dan isi db_pass.',
        ]);
    }
    $dsn = sprintf(
        'mysql:host=%s;dbname=%s;charset=utf8mb4',
        $config['db_host'],
        $config['db_name']
    );
    try {
        return new PDO($dsn, $config['db_user'], $config['db_pass'], [
            PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
        ]);
    } catch (Throwable $e) {
        respond(503, [
            'ok' => false,
            'code' => 'DB_CONNECTION_ERROR',
            'error' => 'Gagal terhubung ke database MySQL ' . $config['db_name'] . '.',
        ]);
    }
}

function makeToken(array $user, string $secret): string
{
    $payload = base64_encode(json_encode([
        'sub' => $user['id'],
        'role' => $user['role'],
        'exp' => time() + (86400 * 7),
    ]));
    $sig = hash_hmac('sha256', $payload, $secret);
    return $payload . '.' . $sig;
}

function requireAuth(PDO $pdo, array $config, ?string $requiredRole = null): array
{
    $auth = $_SERVER['HTTP_AUTHORIZATION'] ?? '';
    if (!preg_match('/Bearer\s+(.+)/i', $auth, $m)) {
        respond(401, ['ok' => false, 'error' => 'Sesi login diperlukan.']);
    }
    $parts = explode('.', trim($m[1]));
    if (count($parts) !== 2) {
        respond(401, ['ok' => false, 'error' => 'Token tidak valid.']);
    }
    [$payloadB64, $sig] = $parts;
    $expected = hash_hmac('sha256', $payloadB64, $config['app_secret'] ?? 'secret');
    if (!hash_equals($expected, $sig)) {
        respond(401, ['ok' => false, 'error' => 'Tanda tangan token tidak valid.']);
    }
    $data = json_decode(base64_decode($payloadB64) ?: '', true);
    if (!is_array($data) || ($data['exp'] ?? 0) < time()) {
        respond(401, ['ok' => false, 'error' => 'Sesi berakhir, silakan login ulang.']);
    }
    $stmt = $pdo->prepare('SELECT * FROM profiles WHERE id = ? LIMIT 1');
    $stmt->execute([$data['sub']]);
    $user = $stmt->fetch();
    if (!$user || !(int)$user['is_active']) {
        respond(403, ['ok' => false, 'error' => 'Akun tidak aktif atau tidak ditemukan.']);
    }
    if ($requiredRole !== null && $user['role'] !== $requiredRole) {
        respond(403, ['ok' => false, 'error' => 'Akses khusus Admin.']);
    }
    return $user;
}

function nextTxCode(PDO $pdo, string $prefix): string
{
    $date = date('Ymd');
    $pattern = $prefix . '-' . $date . '-%';
    $sql = "SELECT COALESCE(MAX(CAST(SUBSTRING_INDEX(tx_code, '-', -1) AS UNSIGNED)), 0) AS max_seq
            FROM (
              SELECT tx_code FROM wallet_transactions WHERE tx_code LIKE ?
              UNION ALL
              SELECT tx_code FROM qris_deposits WHERE tx_code LIKE ?
              UNION ALL
              SELECT tx_code FROM withdraw_requests WHERE tx_code LIKE ?
              UNION ALL
              SELECT tx_code FROM event_participations WHERE tx_code LIKE ?
              UNION ALL
              SELECT tx_code FROM referral_bonuses WHERE tx_code LIKE ?
            ) t";
    $stmt = $pdo->prepare($sql);
    $stmt->execute([$pattern, $pattern, $pattern, $pattern, $pattern]);
    $maxSeq = (int)($stmt->fetch()['max_seq'] ?? 0);
    return sprintf('%s-%s-%03d', $prefix, $date, $maxSeq + 1);
}

function verifyAndUpgradeSeedPassword(PDO $pdo, array $user, string $rawPass): bool
{
    $stored = (string)$user['password_hash'];
    if (str_starts_with($stored, 'SEED_SHA256:')) {
        $expectedRaw = substr($stored, strlen('SEED_SHA256:'));
        if (hash_equals($expectedRaw, $rawPass)) {
            $newHash = password_hash($rawPass, PASSWORD_BCRYPT);
            $up = $pdo->prepare('UPDATE profiles SET password_hash = ? WHERE id = ?');
            $up->execute([$newHash, $user['id']]);
            return true;
        }
        return false;
    }
    return password_verify($rawPass, $stored);
}

function ensureTodayMission(PDO $pdo, string $userId): array
{
    $today = date('Y-m-d');
    $stmt = $pdo->prepare('SELECT * FROM daily_missions WHERE user_id = ? AND mission_date = ? LIMIT 1');
    $stmt->execute([$userId, $today]);
    $mission = $stmt->fetch();

    $pkgStmt = $pdo->prepare(
        "SELECT mp.* FROM user_memberships um
         JOIN membership_packages mp ON mp.id = um.package_id
         WHERE um.user_id = ? AND um.status = 'active' AND um.expires_at > NOW()
         LIMIT 1"
    );
    $pkgStmt->execute([$userId]);
    $activePkg = $pkgStmt->fetch();

    $freeRow = $pdo->query("SELECT setting_value FROM app_settings WHERE setting_key = 'free_mission_config'")->fetch();
    $freeCfg = $freeRow ? json_decode($freeRow['setting_value'], true) : ['daily_reward' => 500, 'daily_tap_target' => 100];
    $targetTaps = $activePkg ? (int)$activePkg['daily_tap_target'] : (int)($freeCfg['daily_tap_target'] ?? 100);
    $rewardAmount = $activePkg ? (int)$activePkg['daily_reward'] : (int)($freeCfg['daily_reward'] ?? 500);

    if (!$mission) {
        $prevStmt = $pdo->prepare('SELECT streak_count FROM daily_missions WHERE user_id = ? ORDER BY mission_date DESC LIMIT 1');
        $prevStmt->execute([$userId]);
        $prev = $prevStmt->fetch();
        $streak = $prev ? (int)$prev['streak_count'] : 0;

        $id = uuidv4();
        $ins = $pdo->prepare(
            'INSERT INTO daily_missions (id, user_id, mission_date, tap_count, target_taps, reward_amount, is_claimed, streak_count)
             VALUES (?, ?, ?, 0, ?, ?, 0, ?)'
        );
        $ins->execute([$id, $userId, $today, $targetTaps, $rewardAmount, $streak]);
        $stmt->execute([$userId, $today]);
        $mission = $stmt->fetch();
    } elseif (!(int)$mission['is_claimed'] && ((int)$mission['target_taps'] !== $targetTaps || (int)$mission['reward_amount'] !== $rewardAmount)) {
        $upd = $pdo->prepare('UPDATE daily_missions SET target_taps = ?, reward_amount = ? WHERE id = ?');
        $upd->execute([$targetTaps, $rewardAmount, $mission['id']]);
        $mission['target_taps'] = $targetTaps;
        $mission['reward_amount'] = $rewardAmount;
    }

    return $mission;
}

function buildUserBootstrap(PDO $pdo, array $user): array
{
    $uid = $user['id'];
    ensureTodayMission($pdo, $uid);

    $packages = $pdo->query('SELECT * FROM membership_packages ORDER BY sort_order ASC')->fetchAll();

    $memStmt = $pdo->prepare(
        "SELECT um.*, mp.name AS package_name FROM user_memberships um
         JOIN membership_packages mp ON mp.id = um.package_id
         WHERE um.user_id = ? AND um.status = 'active' AND um.expires_at > NOW()
         LIMIT 1"
    );
    $memStmt->execute([$uid]);
    $activeMembership = $memStmt->fetch() ?: null;

    $wStmt = $pdo->prepare('SELECT * FROM wallets WHERE user_id = ? LIMIT 1');
    $wStmt->execute([$uid]);
    $wallet = $wStmt->fetch();

    $txStmt = $pdo->prepare('SELECT * FROM wallet_transactions WHERE user_id = ? ORDER BY created_at DESC LIMIT 100');
    $txStmt->execute([$uid]);
    $transactions = $txStmt->fetchAll();

    $mStmt = $pdo->prepare('SELECT * FROM daily_missions WHERE user_id = ? ORDER BY mission_date DESC LIMIT 30');
    $mStmt->execute([$uid]);
    $missions = $mStmt->fetchAll();

    $qStmt = $pdo->prepare('SELECT * FROM qris_deposits WHERE user_id = ? ORDER BY created_at DESC LIMIT 30');
    $qStmt->execute([$uid]);
    $qrisDeposits = $qStmt->fetchAll();

    $wdStmt = $pdo->prepare('SELECT * FROM withdraw_requests WHERE user_id = ? ORDER BY created_at DESC LIMIT 30');
    $wdStmt->execute([$uid]);
    $withdrawRequests = $wdStmt->fetchAll();

    $eventPrograms = $pdo->query('SELECT * FROM event_programs WHERE is_active = 1 ORDER BY duration_days ASC, created_at DESC')->fetchAll();

    $epStmt = $pdo->prepare(
        'SELECT ep.*, ev.title AS event_title, ev.period_type
         FROM event_participations ep
         JOIN event_programs ev ON ev.id = ep.event_id
         WHERE ep.user_id = ?
         ORDER BY ep.created_at DESC LIMIT 30'
    );
    $epStmt->execute([$uid]);
    $eventParticipations = $epStmt->fetchAll();

    $refStmt = $pdo->prepare(
        'SELECT rb.*, p.full_name AS referred_name, mp.name AS package_name
         FROM referral_bonuses rb
         JOIN profiles p ON p.id = rb.referred_user_id
         JOIN membership_packages mp ON mp.id = rb.package_id
         WHERE rb.referrer_id = ? ORDER BY rb.created_at DESC'
    );
    $refStmt->execute([$uid]);
    $referralBonuses = $refStmt->fetchAll();

    $announcements = $pdo->query('SELECT * FROM announcements WHERE is_active = 1 ORDER BY created_at DESC LIMIT 10')->fetchAll();

    $settingsRows = $pdo->query('SELECT setting_key, setting_value FROM app_settings')->fetchAll();
    $settings = [];
    foreach ($settingsRows as $r) {
        $settings[$r['setting_key']] = json_decode($r['setting_value'], true);
    }

    unset($user['password_hash']);

    return [
        'user' => $user,
        'packages' => $packages,
        'activeMembership' => $activeMembership,
        'wallet' => $wallet,
        'transactions' => $transactions,
        'missions' => $missions,
        'qrisDeposits' => $qrisDeposits,
        'withdrawRequests' => $withdrawRequests,
        'eventPrograms' => $eventPrograms,
        'eventParticipations' => $eventParticipations,
        'referralBonuses' => $referralBonuses,
        'announcements' => $announcements,
        'settings' => $settings,
    ];
}

// ============================================================================
// ROUTING
// ============================================================================
$method = $_SERVER['REQUEST_METHOD'] ?? 'GET';
$route = $_GET['route'] ?? '';
if ($route === '') {
    $uriPath = parse_url($_SERVER['REQUEST_URI'] ?? '/', PHP_URL_PATH) ?? '/';
    $route = preg_replace('#^.*/api/?#', '', $uriPath) ?? '';
}
$route = trim($route, '/');

if ($route === '' || $route === 'health') {
    $dbConnected = false;
    $dbMessage = 'Siap';
    if (file_exists(__DIR__ . '/config.php')) {
        try {
            $pdo = getDb($config);
            $pdo->query('SELECT 1');
            $dbConnected = true;
        } catch (Throwable $e) {
            $dbMessage = 'Gagal koneksi DB';
        }
    } else {
        $dbMessage = 'api/config.php belum dibuat';
    }
    respond(200, [
        'ok' => true,
        'mode' => 'DEMO',
        'domain' => 'tapber.fmatour.com',
        'database' => $config['db_name'],
        'db_connected' => $dbConnected,
        'message' => $dbMessage,
    ]);
}

$pdo = getDb($config);
$body = readJsonBody();

// -------------------- AUTH ROUTES --------------------
if ($method === 'POST' && $route === 'auth/login') {
    $phone = normalizePhone((string)($body['phone'] ?? ''));
    $password = (string)($body['password'] ?? '');
    if ($phone === '' || $password === '') {
        respond(422, ['ok' => false, 'error' => 'Nomor HP/ID dan password wajib diisi.']);
    }
    $stmt = $pdo->prepare('SELECT * FROM profiles WHERE phone = ? LIMIT 1');
    $stmt->execute([$phone]);
    $user = $stmt->fetch();
    if (!$user || !verifyAndUpgradeSeedPassword($pdo, $user, $password)) {
        respond(401, ['ok' => false, 'error' => 'Kredensial tidak valid.']);
    }
    if (!(int)$user['is_active']) {
        respond(403, ['ok' => false, 'error' => 'Akun dinonaktifkan oleh Admin.']);
    }
    $token = makeToken($user, $config['app_secret'] ?? 'secret');
    respond(200, [
        'ok' => true,
        'token' => $token,
        'bootstrap' => buildUserBootstrap($pdo, $user),
    ]);
}

if ($method === 'POST' && $route === 'auth/register') {
    $fullName = trim((string)($body['full_name'] ?? ''));
    $phone = normalizePhone((string)($body['phone'] ?? ''));
    $password = (string)($body['password'] ?? '');
    $confirm = (string)($body['confirm_password'] ?? '');
    $refInput = strtoupper(trim((string)($body['referral_code'] ?? '')));

    if (strlen($fullName) < 3) respond(422, ['ok' => false, 'error' => 'Nama lengkap minimal 3 karakter.']);
    if (strlen($phone) < 9 || strlen($phone) > 16) respond(422, ['ok' => false, 'error' => 'Format nomor HP tidak valid.']);
    if (strlen($password) < 6) respond(422, ['ok' => false, 'error' => 'Password minimal 6 karakter.']);
    if ($password !== $confirm) respond(422, ['ok' => false, 'error' => 'Konfirmasi password tidak cocok.']);

    $chk = $pdo->prepare('SELECT id FROM profiles WHERE phone = ? LIMIT 1');
    $chk->execute([$phone]);
    if ($chk->fetch()) {
        respond(409, ['ok' => false, 'error' => 'Nomor HP sudah terdaftar (1 akun per nomor HP).']);
    }

    $referredBy = null;
    if ($refInput !== '') {
        $refStmt = $pdo->prepare('SELECT id FROM profiles WHERE UPPER(referral_code) = ? LIMIT 1');
        $refStmt->execute([$refInput]);
        $refUser = $refStmt->fetch();
        if (!$refUser) {
            respond(422, ['ok' => false, 'error' => 'Kode referral tidak ditemukan.']);
        }
        $referredBy = $refUser['id'];
    }

    $userId = uuidv4();
    $cleanPrefix = strtoupper(preg_replace('/[^A-Za-z]/', '', $fullName) ?? 'USER');
    $refCode = str_pad(substr($cleanPrefix, 0, 4), 4, 'X') . random_int(100, 999);
    $words = preg_split('/\s+/', $fullName) ?: ['TB'];
    $initials = strtoupper(substr($words[0] ?? 'T', 0, 1) . substr($words[1] ?? '', 0, 1));
    $hash = password_hash($password, PASSWORD_BCRYPT);

    $pdo->beginTransaction();
    try {
        $ins = $pdo->prepare(
            'INSERT INTO profiles (id, full_name, phone, password_hash, phone_verified, avatar_initials, referral_code, referred_by, role, is_active)
             VALUES (?, ?, ?, ?, 0, ?, ?, ?, \'user\', 1)'
        );
        $ins->execute([$userId, $fullName, $phone, $hash, $initials ?: 'TB', $refCode, $referredBy]);

        $wIns = $pdo->prepare('INSERT INTO wallets (user_id) VALUES (?)');
        $wIns->execute([$userId]);
        $pdo->commit();
    } catch (Throwable $e) {
        $pdo->rollBack();
        respond(500, ['ok' => false, 'error' => 'Gagal membuat akun baru.']);
    }

    $uStmt = $pdo->prepare('SELECT * FROM profiles WHERE id = ?');
    $uStmt->execute([$userId]);
    $newUser = $uStmt->fetch();
    $token = makeToken($newUser, $config['app_secret'] ?? 'secret');
    respond(201, ['ok' => true, 'token' => $token, 'bootstrap' => buildUserBootstrap($pdo, $newUser)]);
}

if ($method === 'POST' && $route === 'auth/reset-password') {
    $phone = normalizePhone((string)($body['phone'] ?? ''));
    $otp = trim((string)($body['otp'] ?? ''));
    $newPass = (string)($body['new_password'] ?? '');
    if ($otp !== '482910') respond(422, ['ok' => false, 'error' => 'Kode OTP demo harus 482910.']);
    if (strlen($newPass) < 6) respond(422, ['ok' => false, 'error' => 'Password baru minimal 6 karakter.']);

    $stmt = $pdo->prepare('UPDATE profiles SET password_hash = ? WHERE phone = ?');
    $stmt->execute([password_hash($newPass, PASSWORD_BCRYPT), $phone]);
    if ($stmt->rowCount() === 0) respond(404, ['ok' => false, 'error' => 'Nomor HP tidak ditemukan.']);
    respond(200, ['ok' => true, 'message' => 'Password berhasil diperbarui.']);
}

// -------------------- USER ROUTES --------------------
if ($method === 'GET' && $route === 'user/bootstrap') {
    $user = requireAuth($pdo, $config);
    respond(200, ['ok' => true, 'bootstrap' => buildUserBootstrap($pdo, $user)]);
}

if ($method === 'POST' && $route === 'auth/verify-otp') {
    $user = requireAuth($pdo, $config);
    if (trim((string)($body['otp'] ?? '')) !== '482910') {
        respond(422, ['ok' => false, 'error' => 'Kode OTP demo harus 482910.']);
    }
    $pdo->prepare('UPDATE profiles SET phone_verified = 1 WHERE id = ?')->execute([$user['id']]);
    respond(200, ['ok' => true]);
}

if ($method === 'POST' && $route === 'profile/update') {
    $user = requireAuth($pdo, $config);
    $fullName = trim((string)($body['full_name'] ?? ''));
    if (strlen($fullName) < 3) respond(422, ['ok' => false, 'error' => 'Nama minimal 3 karakter.']);
    $words = preg_split('/\s+/', $fullName) ?: ['TB'];
    $initials = strtoupper(substr($words[0] ?? 'T', 0, 1) . substr($words[1] ?? '', 0, 1));
    $pdo->prepare('UPDATE profiles SET full_name = ?, avatar_initials = ? WHERE id = ?')
        ->execute([$fullName, $initials ?: 'TB', $user['id']]);
    respond(200, ['ok' => true]);
}

if ($method === 'POST' && $route === 'profile/password') {
    $user = requireAuth($pdo, $config);
    $oldPass = (string)($body['old_password'] ?? '');
    $newPass = (string)($body['new_password'] ?? '');
    if (!verifyAndUpgradeSeedPassword($pdo, $user, $oldPass)) {
        respond(422, ['ok' => false, 'error' => 'Password lama tidak sesuai.']);
    }
    if (strlen($newPass) < 6) respond(422, ['ok' => false, 'error' => 'Password baru minimal 6 karakter.']);
    $pdo->prepare('UPDATE profiles SET password_hash = ? WHERE id = ?')
        ->execute([password_hash($newPass, PASSWORD_BCRYPT), $user['id']]);
    respond(200, ['ok' => true]);
}

if ($method === 'POST' && $route === 'mission/tap') {
    $user = requireAuth($pdo, $config);
    $delta = max(1, min(200, (int)($body['amount'] ?? 1)));
    $mission = ensureTodayMission($pdo, $user['id']);
    if ((int)$mission['is_claimed']) {
        respond(409, ['ok' => false, 'error' => 'Misi hari ini sudah diklaim.']);
    }
    $nextTap = min((int)$mission['target_taps'], (int)$mission['tap_count'] + $delta);
    $pdo->prepare('UPDATE daily_missions SET tap_count = ? WHERE id = ?')->execute([$nextTap, $mission['id']]);
    respond(200, ['ok' => true, 'tap_count' => $nextTap, 'target_taps' => (int)$mission['target_taps']]);
}

if ($method === 'POST' && $route === 'mission/claim') {
    $user = requireAuth($pdo, $config);
    $today = date('Y-m-d');
    $pdo->beginTransaction();
    try {
        $stmt = $pdo->prepare('SELECT * FROM daily_missions WHERE user_id = ? AND mission_date = ? FOR UPDATE');
        $stmt->execute([$user['id'], $today]);
        $m = $stmt->fetch();
        if (!$m) throw new RuntimeException('Misi hari ini belum dimulai.');
        if ((int)$m['is_claimed']) throw new RuntimeException('Reward misi hari ini sudah diklaim (anti-klaim ganda).');
        if ((int)$m['tap_count'] < (int)$m['target_taps']) throw new RuntimeException('Target tap belum terpenuhi.');

        $reward = (int)$m['reward_amount'];
        $pdo->prepare('UPDATE daily_missions SET is_claimed = 1, claimed_at = NOW(), streak_count = streak_count + 1 WHERE id = ?')
            ->execute([$m['id']]);
        $pdo->prepare('UPDATE wallets SET reward_balance = reward_balance + ?, total_reward_earned = total_reward_earned + ? WHERE user_id = ?')
            ->execute([$reward, $reward, $user['id']]);

        $txCode = nextTxCode($pdo, 'RWD');
        $pdo->prepare(
            "INSERT INTO wallet_transactions (id, tx_code, user_id, category, amount, direction, status, description, is_demo)
             VALUES (?, ?, ?, 'reward', ?, 'credit', 'Completed', 'Reward Daily Tap Mission (Mode DEMO)', 1)"
        )->execute([uuidv4(), $txCode, $user['id'], $reward]);

        $pdo->commit();
        respond(200, ['ok' => true, 'tx_code' => $txCode, 'reward' => $reward]);
    } catch (Throwable $e) {
        $pdo->rollBack();
        respond(409, ['ok' => false, 'error' => $e->getMessage()]);
    }
}

if ($method === 'POST' && $route === 'deposit/create') {
    $user = requireAuth($pdo, $config);
    $amount = (int)($body['amount'] ?? 0);
    if ($amount < 10000) respond(422, ['ok' => false, 'error' => 'Minimal deposit simulasi Rp10.000.']);
    $txCode = nextTxCode($pdo, 'DEP');
    $payload = '000201010212-TAPBERKAH-DEMO-' . $txCode . '-AMT-' . $amount;
    $pdo->prepare(
        "INSERT INTO qris_deposits (id, tx_code, user_id, amount, qris_payload, status, is_demo)
         VALUES (?, ?, ?, ?, ?, 'Pending', 1)"
    )->execute([uuidv4(), $txCode, $user['id'], $amount, $payload]);
    respond(201, [
        'ok' => true,
        'deposit' => ['tx_code' => $txCode, 'amount' => $amount, 'qris_payload' => $payload, 'status' => 'Pending'],
    ]);
}

if ($method === 'POST' && $route === 'deposit/verify') {
    $user = requireAuth($pdo, $config);
    $txCode = trim((string)($body['tx_code'] ?? ''));
    $outcome = ($body['outcome'] ?? 'Paid') === 'Failed' ? 'Failed' : 'Paid';

    $pdo->beginTransaction();
    try {
        $stmt = $pdo->prepare('SELECT * FROM qris_deposits WHERE tx_code = ? AND user_id = ? FOR UPDATE');
        $stmt->execute([$txCode, $user['id']]);
        $dep = $stmt->fetch();
        if (!$dep) throw new RuntimeException('Transaksi QRIS tidak ditemukan.');
        if ($dep['status'] === 'Paid') {
            $pdo->commit();
            respond(200, ['ok' => true, 'status' => 'Paid']);
        }
        $pdo->prepare('UPDATE qris_deposits SET status = ?, paid_at = IF(? = \'Paid\', NOW(), NULL) WHERE id = ?')
            ->execute([$outcome, $outcome, $dep['id']]);

        if ($outcome === 'Paid') {
            $pdo->prepare('UPDATE wallets SET deposit_balance = deposit_balance + ? WHERE user_id = ?')
                ->execute([(int)$dep['amount'], $user['id']]);
            $pdo->prepare(
                "INSERT INTO wallet_transactions (id, tx_code, user_id, category, amount, direction, status, description, is_demo)
                 VALUES (?, ?, ?, 'deposit', ?, 'credit', 'Completed', ?, 1)"
            )->execute([uuidv4(), nextTxCode($pdo, 'TRX'), $user['id'], (int)$dep['amount'], 'Deposit QRIS Sample ' . $txCode . ' (Mode DEMO)']);
        } else {
            $pdo->prepare(
                "INSERT INTO wallet_transactions (id, tx_code, user_id, category, amount, direction, status, description, is_demo)
                 VALUES (?, ?, ?, 'deposit', ?, 'credit', 'Failed', ?, 1)"
            )->execute([uuidv4(), nextTxCode($pdo, 'TRX'), $user['id'], (int)$dep['amount'], 'Simulasi Deposit QRIS Gagal ' . $txCode]);
        }
        $pdo->commit();
        respond(200, ['ok' => true, 'status' => $outcome]);
    } catch (Throwable $e) {
        $pdo->rollBack();
        respond(409, ['ok' => false, 'error' => $e->getMessage()]);
    }
}

if ($method === 'POST' && $route === 'packages/purchase') {
    $user = requireAuth($pdo, $config);
    $pkgId = trim((string)($body['package_id'] ?? ''));
    $pdo->beginTransaction();
    try {
        $pStmt = $pdo->prepare('SELECT * FROM membership_packages WHERE id = ? LIMIT 1');
        $pStmt->execute([$pkgId]);
        $pkg = $pStmt->fetch();
        if (!$pkg) throw new RuntimeException('Paket tidak ditemukan.');

        $chk = $pdo->prepare("SELECT id FROM user_memberships WHERE user_id = ? AND status = 'active' AND expires_at > NOW() LIMIT 1");
        $chk->execute([$user['id']]);
        if ($chk->fetch()) throw new RuntimeException('Anda sudah memiliki 1 paket aktif.');

        $wStmt = $pdo->prepare('SELECT * FROM wallets WHERE user_id = ? FOR UPDATE');
        $wStmt->execute([$user['id']]);
        $wallet = $wStmt->fetch();
        if ((int)$wallet['deposit_balance'] < (int)$pkg['price']) {
            throw new RuntimeException('Saldo Deposit DEMO belum cukup.');
        }

        $pdo->prepare('UPDATE wallets SET deposit_balance = deposit_balance - ? WHERE user_id = ?')
            ->execute([(int)$pkg['price'], $user['id']]);

        $days = (int)$pkg['duration_days'];
        $pdo->prepare(
            "INSERT INTO user_memberships (id, user_id, package_id, started_at, expires_at, status)
             VALUES (?, ?, ?, NOW(), DATE_ADD(NOW(), INTERVAL ? DAY), 'active')"
        )->execute([uuidv4(), $user['id'], $pkg['id'], $days]);

        $pdo->prepare(
            "INSERT INTO wallet_transactions (id, tx_code, user_id, category, amount, direction, status, description, is_demo)
             VALUES (?, ?, ?, 'package', ?, 'debit', 'Completed', ?, 1)"
        )->execute([uuidv4(), nextTxCode($pdo, 'PKG'), $user['id'], (int)$pkg['price'], 'Aktivasi Paket ' . $pkg['name'] . ' (' . $days . ' hari - DEMO)']);

        if (!empty($user['referred_by']) && $user['referred_by'] !== $user['id']) {
            $rChk = $pdo->prepare('SELECT id FROM referral_bonuses WHERE referred_user_id = ? LIMIT 1');
            $rChk->execute([$user['id']]);
            if (!$rChk->fetch()) {
                $cfgRow = $pdo->query("SELECT setting_value FROM app_settings WHERE setting_key = 'referral_config'")->fetch();
                $refCfg = $cfgRow ? json_decode($cfgRow['setting_value'], true) : ['percent' => 30];
                $pct = (float)($refCfg['percent'] ?? 30);
                $bonus = (int)round(((int)$pkg['price']) * ($pct / 100.0));
                if ($bonus > 0) {
                    $pdo->prepare(
                        'INSERT INTO referral_bonuses (id, tx_code, referrer_id, referred_user_id, package_id, package_price, bonus_percent, bonus_amount)
                         VALUES (?, ?, ?, ?, ?, ?, ?, ?)'
                    )->execute([uuidv4(), nextTxCode($pdo, 'REF'), $user['referred_by'], $user['id'], $pkg['id'], (int)$pkg['price'], $pct, $bonus]);
                    $pdo->prepare('UPDATE wallets SET referral_balance = referral_balance + ? WHERE user_id = ?')
                        ->execute([$bonus, $user['referred_by']]);
                    $pdo->prepare(
                        "INSERT INTO wallet_transactions (id, tx_code, user_id, category, amount, direction, status, description, is_demo)
                         VALUES (?, ?, ?, 'referral', ?, 'credit', 'Completed', ?, 1)"
                    )->execute([uuidv4(), nextTxCode($pdo, 'RFL'), $user['referred_by'], $bonus, 'Bonus Referral ' . $pct . '% (Anggaran Promosi Operator - DEMO)']);
                }
            }
        }
        $pdo->commit();
        respond(200, ['ok' => true]);
    } catch (Throwable $e) {
        $pdo->rollBack();
        respond(409, ['ok' => false, 'error' => $e->getMessage()]);
    }
}

if ($method === 'POST' && $route === 'withdraw/request') {
    $user = requireAuth($pdo, $config);
    $rawSource = (string)($body['source_category'] ?? 'reward');
    $source = in_array($rawSource, ['reward', 'referral', 'event'], true) ? $rawSource : 'reward';
    $amount = (int)($body['amount'] ?? 0);
    $dest = trim((string)($body['destination_info'] ?? ''));
    if (strlen($dest) < 5) respond(422, ['ok' => false, 'error' => 'Tujuan pencairan minimal 5 karakter.']);

    $pdo->beginTransaction();
    try {
        $cfgRow = $pdo->query("SELECT setting_value FROM app_settings WHERE setting_key = 'withdraw_rules'")->fetch();
        $rules = $cfgRow ? json_decode($cfgRow['setting_value'], true) : ['min_amount' => 10000, 'max_amount' => 500000, 'diamond_day' => '5'];

        $memStmt = $pdo->prepare(
            "SELECT mp.* FROM user_memberships um
             JOIN membership_packages mp ON mp.id = um.package_id
             WHERE um.user_id = ? AND um.status = 'active' AND um.expires_at > NOW() LIMIT 1"
        );
        $memStmt->execute([$user['id']]);
        $pkg = $memStmt->fetch();

        $pkgId = $pkg ? $pkg['id'] : 'free';
        $allowedDay = $pkg ? ($pkg['id'] === 'diamond' ? (int)($rules['diamond_day'] ?? 5) : (int)$pkg['withdraw_day']) : 1;
        $todayNum = (int)date('N'); // 1=Senin .. 7=Minggu
        if ($todayNum !== $allowedDay) {
            throw new RuntimeException('Jadwal penarikan paket Anda tidak tersedia hari ini.');
        }

        $weekKey = date('o-\WW');
        $wkChk = $pdo->prepare("SELECT id FROM withdraw_requests WHERE user_id = ? AND week_key = ? AND status <> 'Rejected' LIMIT 1");
        $wkChk->execute([$user['id'], $weekKey]);
        if ($wkChk->fetch()) throw new RuntimeException('Batas penarikan 1x per minggu sudah terpakai.');

        if ($amount < (int)$rules['min_amount'] || $amount > (int)$rules['max_amount']) {
            throw new RuntimeException('Nominal di luar batas minimal/maksimal Admin.');
        }

        $wStmt = $pdo->prepare('SELECT * FROM wallets WHERE user_id = ? FOR UPDATE');
        $wStmt->execute([$user['id']]);
        $wallet = $wStmt->fetch();
        $col = $source === 'referral' ? 'referral_balance' : ($source === 'event' ? 'event_balance' : 'reward_balance');
        if ((int)$wallet[$col] < $amount) throw new RuntimeException('Saldo tidak mencukupi.');

        $pdo->prepare("UPDATE wallets SET $col = $col - ?, held_balance = held_balance + ? WHERE user_id = ?")
            ->execute([$amount, $amount, $user['id']]);

        $wdCode = nextTxCode($pdo, 'WD');
        $pdo->prepare(
            "INSERT INTO withdraw_requests (id, tx_code, user_id, package_id, source_category, amount, destination_info, status, week_key, is_demo)
             VALUES (?, ?, ?, ?, ?, ?, ?, 'Pending', ?, 1)"
        )->execute([uuidv4(), $wdCode, $user['id'], $pkgId, $source, $amount, $dest, $weekKey]);

        $pdo->prepare(
            "INSERT INTO wallet_transactions (id, tx_code, user_id, category, amount, direction, status, description, is_demo)
             VALUES (?, ?, ?, 'withdraw', ?, 'debit', 'Pending', ?, 1)"
        )->execute([uuidv4(), nextTxCode($pdo, 'TRX'), $user['id'], $amount, 'Penarikan Simulasi ' . $wdCode . ' (' . $source . ' - DEMO)']);

        $pdo->commit();
        respond(201, ['ok' => true, 'tx_code' => $wdCode]);
    } catch (Throwable $e) {
        $pdo->rollBack();
        respond(409, ['ok' => false, 'error' => $e->getMessage()]);
    }
}

function resolveEventBonusPercent(array $tierConfig, string $periodType, int $amount): float
{
    $tiers = $tierConfig[$periodType] ?? [];
    usort($tiers, fn($a, $b) => (int)$a['min'] <=> (int)$b['min']);
    $percent = 0.0;
    foreach ($tiers as $t) {
        if ($amount >= (int)$t['min']) {
            $percent = (float)$t['percent'];
        }
    }
    return $percent;
}

if ($method === 'POST' && $route === 'event/join') {
    $user = requireAuth($pdo, $config);
    $eventId = trim((string)($body['event_id'] ?? ''));
    $amount = (int)($body['amount'] ?? 0);
    $source = ($body['source_category'] ?? 'deposit') === 'event' ? 'event' : 'deposit';

    $pdo->beginTransaction();
    try {
        $eStmt = $pdo->prepare('SELECT * FROM event_programs WHERE id = ? AND is_active = 1 FOR UPDATE');
        $eStmt->execute([$eventId]);
        $evt = $eStmt->fetch();
        if (!$evt) throw new RuntimeException('Program event tidak ditemukan.');
        if ($amount < (int)$evt['min_deposit']) {
            throw new RuntimeException('Minimal deposit event adalah Rp' . number_format((int)$evt['min_deposit'], 0, ',', '.') . '.');
        }

        $tierRow = $pdo->query("SELECT setting_value FROM app_settings WHERE setting_key = 'event_tier_config'")->fetch();
        $tierCfg = $tierRow ? json_decode($tierRow['setting_value'], true) : [
            'weekly' => [['min' => 50000, 'percent' => 5], ['min' => 250000, 'percent' => 8], ['min' => 1000000, 'percent' => 12]],
            'monthly' => [['min' => 50000, 'percent' => 12], ['min' => 250000, 'percent' => 20], ['min' => 1000000, 'percent' => 30]],
        ];
        $bonusPercent = resolveEventBonusPercent($tierCfg, (string)$evt['period_type'], $amount);
        if ($bonusPercent <= 0) {
            throw new RuntimeException('Nominal belum memenuhi tier minimal event.');
        }
        $bonusAmount = (int)round($amount * ($bonusPercent / 100.0));

        $wStmt = $pdo->prepare('SELECT * FROM wallets WHERE user_id = ? FOR UPDATE');
        $wStmt->execute([$user['id']]);
        $wallet = $wStmt->fetch();
        $col = $source === 'event' ? 'event_balance' : 'deposit_balance';
        if ((int)$wallet[$col] < $amount) throw new RuntimeException('Saldo tidak mencukupi.');

        $pdo->prepare("UPDATE wallets SET $col = $col - ? WHERE user_id = ?")->execute([$amount, $user['id']]);
        $pdo->prepare('UPDATE event_programs SET total_pool = total_pool + ?, participant_count = participant_count + 1 WHERE id = ?')
            ->execute([$amount, $evt['id']]);

        $txCode = nextTxCode($pdo, 'EVT');
        $days = (int)$evt['duration_days'];
        $pdo->prepare(
            "INSERT INTO event_participations (id, tx_code, event_id, user_id, participant_name, principal_amount, bonus_percent, bonus_amount, status, maturity_at)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, 'active', DATE_ADD(NOW(), INTERVAL ? DAY))"
        )->execute([uuidv4(), $txCode, $evt['id'], $user['id'], $user['full_name'], $amount, $bonusPercent, $bonusAmount, $days]);

        $pdo->prepare(
            "INSERT INTO wallet_transactions (id, tx_code, user_id, category, amount, direction, status, description, is_demo)
             VALUES (?, ?, ?, 'event', ?, 'debit', 'Completed', ?, 1)"
        )->execute([uuidv4(), nextTxCode($pdo, 'TRX'), $user['id'], $amount, 'Ikut ' . $evt['title'] . ' (' . $bonusPercent . '% Simulasi - DEMO)']);

        $pdo->commit();
        respond(201, ['ok' => true, 'tx_code' => $txCode, 'bonus_percent' => $bonusPercent, 'bonus_amount' => $bonusAmount]);
    } catch (Throwable $e) {
        $pdo->rollBack();
        respond(409, ['ok' => false, 'error' => $e->getMessage()]);
    }
}

if ($method === 'POST' && $route === 'event/simulate-mature') {
    $user = requireAuth($pdo, $config);
    $txCode = trim((string)($body['tx_code'] ?? ''));

    $pdo->beginTransaction();
    try {
        $stmt = $pdo->prepare('SELECT ep.*, ev.title AS event_title FROM event_participations ep JOIN event_programs ev ON ev.id = ep.event_id WHERE ep.tx_code = ? AND ep.user_id = ? FOR UPDATE');
        $stmt->execute([$txCode, $user['id']]);
        $part = $stmt->fetch();
        if (!$part) throw new RuntimeException('Data partisipasi event tidak ditemukan.');
        if ($part['status'] === 'matured') {
            $pdo->commit();
            respond(200, ['ok' => true, 'message' => 'Sudah jatuh tempo sebelumnya.']);
        }

        $totalReturn = (int)$part['principal_amount'] + (int)$part['bonus_amount'];
        $pdo->prepare("UPDATE event_participations SET status = 'matured', matured_at = NOW() WHERE id = ?")->execute([$part['id']]);
        $pdo->prepare('UPDATE wallets SET event_balance = event_balance + ? WHERE user_id = ?')->execute([$totalReturn, $user['id']]);
        $pdo->prepare(
            "INSERT INTO wallet_transactions (id, tx_code, user_id, category, amount, direction, status, description, is_demo)
             VALUES (?, ?, ?, 'event', ?, 'credit', 'Completed', ?, 1)"
        )->execute([
            uuidv4(),
            nextTxCode($pdo, 'EVR'),
            $user['id'],
            $totalReturn,
            'Jatuh Tempo Simulasi ' . $part['event_title'] . ' (+' . $part['bonus_percent'] . '% Anggaran Promosi DEMO)',
        ]);

        $pdo->commit();
        respond(200, ['ok' => true, 'total_return' => $totalReturn]);
    } catch (Throwable $e) {
        $pdo->rollBack();
        respond(409, ['ok' => false, 'error' => $e->getMessage()]);
    }
}

// -------------------- ADMIN ROUTES --------------------
if ($method === 'GET' && $route === 'admin/dashboard') {
    requireAuth($pdo, $config, 'admin');

    $users = $pdo->query(
        "SELECT p.id, p.full_name AS name, p.phone, p.referral_code AS referralCode, p.is_active AS active,
                COALESCE(um.package_id, 'free') AS packageId,
                COALESCE(w.reward_balance, 0) AS rewardBalance,
                COALESCE(w.referral_balance, 0) AS referralBalance
         FROM profiles p
         LEFT JOIN wallets w ON w.user_id = p.id
         LEFT JOIN user_memberships um ON um.user_id = p.id AND um.status = 'active' AND um.expires_at > NOW()
         WHERE p.role = 'user'
         ORDER BY p.created_at DESC"
    )->fetchAll();

    foreach ($users as &$u) {
        $u['active'] = (bool)$u['active'];
        $u['rewardBalance'] = (int)$u['rewardBalance'];
        $u['referralBalance'] = (int)$u['referralBalance'];
    }

    $packages = $pdo->query(
        'SELECT id, name, price, daily_reward AS dailyReward, daily_tap_target AS dailyTapTarget,
                duration_days AS durationDays, withdraw_day AS withdrawDay, is_popular AS isPopular
         FROM membership_packages ORDER BY sort_order ASC'
    )->fetchAll();
    foreach ($packages as &$p) {
        $p['price'] = (int)$p['price'];
        $p['dailyReward'] = (int)$p['dailyReward'];
        $p['dailyTapTarget'] = (int)$p['dailyTapTarget'];
        $p['durationDays'] = (int)$p['durationDays'];
        $p['withdrawDay'] = (int)$p['withdrawDay'];
        $p['isPopular'] = (bool)$p['isPopular'];
    }

    $withdraws = $pdo->query(
        "SELECT wr.tx_code AS txCode, p.full_name AS userName, wr.package_id AS packageName,
                wr.amount, wr.destination_info AS dest, wr.status
         FROM withdraw_requests wr
         JOIN profiles p ON p.id = wr.user_id
         ORDER BY wr.created_at DESC"
    )->fetchAll();
    foreach ($withdraws as &$w) {
        $w['amount'] = (int)$w['amount'];
    }

    $transactions = $pdo->query(
        "SELECT wt.tx_code AS txCode, p.full_name AS userName, wt.category, wt.amount, wt.status,
                wt.description AS `desc`, DATE_FORMAT(wt.created_at, '%Y-%m-%d %H:%i') AS `time`
         FROM wallet_transactions wt
         JOIN profiles p ON p.id = wt.user_id
         ORDER BY wt.created_at DESC LIMIT 200"
    )->fetchAll();
    foreach ($transactions as &$t) {
        $t['amount'] = (int)$t['amount'];
    }

    $eventPrograms = $pdo->query(
        'SELECT id, title, period_type AS period, duration_days AS durationDays, min_deposit AS minDeposit,
                total_pool AS totalPool, participant_count AS participants, description
         FROM event_programs WHERE is_active = 1 ORDER BY duration_days ASC, created_at DESC'
    )->fetchAll();
    foreach ($eventPrograms as &$ep) {
        $ep['durationDays'] = (int)$ep['durationDays'];
        $ep['minDeposit'] = (int)$ep['minDeposit'];
        $ep['totalPool'] = (int)$ep['totalPool'];
        $ep['participants'] = (int)$ep['participants'];
    }

    $referralLedger = $pdo->query(
        'SELECT rb.tx_code AS txCode, p1.full_name AS referrer, p2.full_name AS referred,
                mp.name AS pkg, rb.bonus_amount AS bonus
         FROM referral_bonuses rb
         JOIN profiles p1 ON p1.id = rb.referrer_id
         JOIN profiles p2 ON p2.id = rb.referred_user_id
         JOIN membership_packages mp ON mp.id = rb.package_id
         ORDER BY rb.created_at DESC'
    )->fetchAll();

    $announcements = $pdo->query('SELECT id, title, body, is_active AS active FROM announcements ORDER BY created_at DESC')->fetchAll();

    $wdCfgRow = $pdo->query("SELECT setting_value FROM app_settings WHERE setting_key = 'withdraw_rules'")->fetch();
    $refCfgRow = $pdo->query("SELECT setting_value FROM app_settings WHERE setting_key = 'referral_config'")->fetch();
    $tierCfgRow = $pdo->query("SELECT setting_value FROM app_settings WHERE setting_key = 'event_tier_config'")->fetch();
    $wdCfg = $wdCfgRow ? json_decode($wdCfgRow['setting_value'], true) : [];
    $refCfg = $refCfgRow ? json_decode($refCfgRow['setting_value'], true) : [];
    $tierCfg = $tierCfgRow ? json_decode($tierCfgRow['setting_value'], true) : [];

    respond(200, [
        'ok' => true,
        'data' => [
            'users' => $users,
            'packages' => $packages,
            'withdraws' => $withdraws,
            'transactions' => $transactions,
            'eventPrograms' => $eventPrograms,
            'referralLedger' => $referralLedger,
            'announcements' => $announcements,
            'eventTiers' => $tierCfg,
            'settings' => [
                'minWithdraw' => (int)($wdCfg['min_amount'] ?? 10000),
                'maxWithdraw' => (int)($wdCfg['max_amount'] ?? 500000),
                'diamondDay' => (string)($wdCfg['diamond_day'] ?? '5'),
                'referralPercent' => (int)($refCfg['percent'] ?? 30),
            ],
        ],
    ]);
}

if ($method === 'POST' && $route === 'admin/users/toggle') {
    requireAuth($pdo, $config, 'admin');
    $uid = (string)($body['user_id'] ?? '');
    $pdo->prepare('UPDATE profiles SET is_active = 1 - is_active WHERE id = ?')->execute([$uid]);
    respond(200, ['ok' => true]);
}

if ($method === 'POST' && $route === 'admin/packages/save') {
    requireAuth($pdo, $config, 'admin');
    $id = (string)($body['id'] ?? '');
    $isPop = !empty($body['isPopular']) ? 1 : 0;
    if ($isPop === 1) {
        $pdo->exec('UPDATE membership_packages SET is_popular = 0');
    }
    $pdo->prepare(
        'UPDATE membership_packages
         SET price = ?, daily_reward = ?, daily_tap_target = ?, duration_days = ?, withdraw_day = ?, is_popular = ?
         WHERE id = ?'
    )->execute([
        (int)$body['price'],
        (int)$body['dailyReward'],
        (int)$body['dailyTapTarget'],
        (int)$body['durationDays'],
        (int)$body['withdrawDay'],
        $isPop,
        $id,
    ]);
    respond(200, ['ok' => true]);
}

if ($method === 'POST' && $route === 'admin/withdraws/config') {
    requireAuth($pdo, $config, 'admin');
    $json = json_encode([
        'min_amount' => (int)($body['minWithdraw'] ?? 10000),
        'max_amount' => (int)($body['maxWithdraw'] ?? 500000),
        'diamond_day' => (string)($body['diamondDay'] ?? '5'),
    ]);
    $pdo->prepare("REPLACE INTO app_settings (setting_key, setting_value) VALUES ('withdraw_rules', ?)")->execute([$json]);
    respond(200, ['ok' => true]);
}

if ($method === 'POST' && $route === 'admin/withdraws/process') {
    requireAuth($pdo, $config, 'admin');
    $txCode = (string)($body['txCode'] ?? '');
    $nextStatus = (string)($body['status'] ?? '');
    if (!in_array($nextStatus, ['Approved', 'Completed', 'Rejected'], true)) {
        respond(422, ['ok' => false, 'error' => 'Status tidak valid.']);
    }

    $pdo->beginTransaction();
    try {
        $stmt = $pdo->prepare('SELECT * FROM withdraw_requests WHERE tx_code = ? FOR UPDATE');
        $stmt->execute([$txCode]);
        $wd = $stmt->fetch();
        if (!$wd) throw new RuntimeException('Data withdraw tidak ditemukan.');

        if ($nextStatus === 'Rejected' && $wd['status'] !== 'Rejected') {
            $col = $wd['source_category'] === 'referral' ? 'referral_balance' : ($wd['source_category'] === 'event' ? 'event_balance' : 'reward_balance');
            $pdo->prepare("UPDATE wallets SET $col = $col + ?, held_balance = GREATEST(0, held_balance - ?) WHERE user_id = ?")
                ->execute([(int)$wd['amount'], (int)$wd['amount'], $wd['user_id']]);
        } elseif ($nextStatus === 'Completed' && $wd['status'] !== 'Completed') {
            $pdo->prepare('UPDATE wallets SET held_balance = GREATEST(0, held_balance - ?) WHERE user_id = ?')
                ->execute([(int)$wd['amount'], $wd['user_id']]);
        }

        $pdo->prepare('UPDATE withdraw_requests SET status = ?, processed_at = NOW() WHERE id = ?')
            ->execute([$nextStatus, $wd['id']]);
        $pdo->commit();
        respond(200, ['ok' => true]);
    } catch (Throwable $e) {
        $pdo->rollBack();
        respond(409, ['ok' => false, 'error' => $e->getMessage()]);
    }
}

if ($method === 'POST' && $route === 'admin/events/create') {
    requireAuth($pdo, $config, 'admin');
    $period = ($body['period'] ?? 'weekly') === 'monthly' ? 'monthly' : 'weekly';
    $days = $period === 'monthly' ? 30 : 7;
    $pdo->prepare(
        'INSERT INTO event_programs (id, title, description, period_type, duration_days, min_deposit, start_date, end_date, is_active)
         VALUES (?, ?, ?, ?, ?, ?, CURDATE(), DATE_ADD(CURDATE(), INTERVAL ? DAY), 1)'
    )->execute([
        uuidv4(),
        trim((string)$body['title']),
        trim((string)$body['description']),
        $period,
        $days,
        max(10000, (int)($body['minDeposit'] ?? 50000)),
        $days,
    ]);
    respond(201, ['ok' => true]);
}

if ($method === 'POST' && $route === 'admin/events/delete') {
    requireAuth($pdo, $config, 'admin');
    $pdo->prepare('UPDATE event_programs SET is_active = 0 WHERE id = ?')->execute([(string)($body['id'] ?? '')]);
    respond(200, ['ok' => true]);
}

if ($method === 'POST' && $route === 'admin/events/tiers') {
    requireAuth($pdo, $config, 'admin');
    $json = json_encode($body['tiers'] ?? []);
    $pdo->prepare("REPLACE INTO app_settings (setting_key, setting_value) VALUES ('event_tier_config', ?)")->execute([$json]);
    respond(200, ['ok' => true]);
}

if ($method === 'POST' && $route === 'admin/referral/config') {
    requireAuth($pdo, $config, 'admin');
    $pct = max(0, min(80, (int)($body['referralPercent'] ?? 30)));
    $json = json_encode(['percent' => $pct, 'funding_source' => 'Anggaran Promosi Operator']);
    $pdo->prepare("REPLACE INTO app_settings (setting_key, setting_value) VALUES ('referral_config', ?)")->execute([$json]);
    respond(200, ['ok' => true]);
}

if ($method === 'POST' && $route === 'admin/announcements/create') {
    requireAuth($pdo, $config, 'admin');
    $pdo->prepare('INSERT INTO announcements (id, title, body, is_active) VALUES (?, ?, ?, 1)')
        ->execute([uuidv4(), trim((string)$body['title']), trim((string)$body['body'])]);
    respond(201, ['ok' => true]);
}

if ($method === 'POST' && $route === 'admin/announcements/delete') {
    requireAuth($pdo, $config, 'admin');
    $pdo->prepare('DELETE FROM announcements WHERE id = ?')->execute([(string)($body['id'] ?? '')]);
    respond(200, ['ok' => true]);
}

respond(404, ['ok' => false, 'error' => 'Endpoint tidak ditemukan: ' . $route]);
