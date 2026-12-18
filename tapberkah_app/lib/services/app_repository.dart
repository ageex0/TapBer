import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config/app_config.dart';
import '../core/utils/formatters.dart';
import '../core/utils/security.dart';
import '../models/app_models.dart';

class AppStateNotifier extends ChangeNotifier {
  static const String _storageKey = 'tapberkah_demo_state_v2';

  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  String? _authToken;
  bool _isServerSynced = false;
  bool get isServerSynced => _isServerSynced;

  UserProfile? _currentUser;
  UserProfile? get currentUser => _currentUser;

  final List<UserProfile> _registeredUsers = [];
  List<MembershipPackage> _packages = [];
  List<MembershipPackage> get packages => List.unmodifiable(_packages);

  UserMembership? _activeMembership;
  UserMembership? get activeMembership => _activeMembership;

  WalletModel _wallet = const WalletModel(
    rewardBalance: 0,
    referralBalance: 0,
    eventBalance: 0,
    depositBalance: 0,
    heldBalance: 0,
    totalRewardEarned: 0,
  );
  WalletModel get wallet => _wallet;

  final List<WalletTransaction> _transactions = [];
  List<WalletTransaction> get transactions => List.unmodifiable(_transactions);

  final List<DailyMissionRecord> _missionHistory = [];
  List<DailyMissionRecord> get missionHistory => List.unmodifiable(_missionHistory);

  final List<QrisDeposit> _qrisDeposits = [];
  List<QrisDeposit> get qrisDeposits => List.unmodifiable(_qrisDeposits);

  final List<WithdrawRequest> _withdrawRequests = [];
  List<WithdrawRequest> get withdrawRequests => List.unmodifiable(_withdrawRequests);

  final List<EventProgram> _eventPrograms = [];
  List<EventProgram> get eventPrograms => List.unmodifiable(_eventPrograms);

  final List<EventParticipation> _eventParticipations = [];
  List<EventParticipation> get eventParticipations => List.unmodifiable(_eventParticipations);

  Map<String, List<EventTierRule>> _eventTiers = {
    'weekly': const [
      EventTierRule(minDeposit: 50000, bonusPercent: 5),
      EventTierRule(minDeposit: 250000, bonusPercent: 8),
      EventTierRule(minDeposit: 1000000, bonusPercent: 12),
    ],
    'monthly': const [
      EventTierRule(minDeposit: 50000, bonusPercent: 12),
      EventTierRule(minDeposit: 250000, bonusPercent: 20),
      EventTierRule(minDeposit: 1000000, bonusPercent: 30),
    ],
  };
  Map<String, List<EventTierRule>> get eventTiers => _eventTiers;

  int _pendingTapBatch = 0;
  Timer? _tapSyncTimer;

  final List<ReferralBonusRecord> _referralBonuses = [];
  List<ReferralBonusRecord> get referralBonuses => List.unmodifiable(_referralBonuses);

  final List<AppAnnouncement> _announcements = [];
  List<AppAnnouncement> get announcements => List.unmodifiable(_announcements);

  WithdrawRuleConfig _withdrawRules = const WithdrawRuleConfig();
  WithdrawRuleConfig get withdrawRules => _withdrawRules;

  bool _soundEnabled = true;
  bool get soundEnabled => _soundEnabled;

  String? _pendingOtpCode;

  Future<void> initialize() async {
    if (_isInitialized) return;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);

    if (raw != null && raw.isNotEmpty) {
      _loadFromJson(jsonDecode(raw) as Map<String, dynamic>);
    } else {
      _seedInitialDemoData();
      await _persist();
    }

    if (AppConfig.isApiConfigured && _authToken != null && _authToken!.isNotEmpty) {
      await _tryRefreshBootstrapFromApi();
    }

    _ensureTodayMissionExists();
    _isInitialized = true;
    notifyListeners();
  }

  Future<Map<String, dynamic>?> _apiRequest(
    String route, {
    String method = 'GET',
    Map<String, dynamic>? body,
  }) async {
    if (!AppConfig.isApiConfigured) return null;
    final base = AppConfig.apiBaseUrl.replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.parse('$base/$route');
    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (_authToken != null && _authToken!.isNotEmpty) 'Authorization': 'Bearer $_authToken',
    };

    try {
      final res = method == 'POST'
          ? await http.post(uri, headers: headers, body: jsonEncode(body ?? {})).timeout(const Duration(seconds: 6))
          : await http.get(uri, headers: headers).timeout(const Duration(seconds: 6));

      final decoded = jsonDecode(res.body);
      if (decoded is Map<String, dynamic>) {
        if (res.statusCode >= 200 && res.statusCode < 300) {
          _isServerSynced = true;
          return decoded;
        }
        // Kode 503 CONFIG_MISSING berarti server belum dikonfigurasi -> fallback ke Demo Sandbox lokal
        if (res.statusCode == 503) return null;
        return decoded..['_httpErrorStatus'] = res.statusCode;
      }
    } catch (_) {
      // Offline atau domain belum aktif -> fallback mulus ke Demo Sandbox lokal
    }
    return null;
  }

  Future<bool> refreshFromServer() async {
    if (_authToken == null || _authToken!.isEmpty) return false;
    return _tryRefreshBootstrapFromApi();
  }

  Future<bool> _tryRefreshBootstrapFromApi() async {
    final res = await _apiRequest('user/bootstrap');
    if (res != null && res['ok'] == true && res['bootstrap'] is Map<String, dynamic>) {
      _applyServerBootstrap(res['bootstrap'] as Map<String, dynamic>);
      await _persist();
      notifyListeners();
      return true;
    }
    return false;
  }

  void _applyServerBootstrap(Map<String, dynamic> boot) {
    final u = boot['user'] as Map<String, dynamic>?;
    if (u != null) {
      _currentUser = UserProfile(
        id: u['id'] as String,
        fullName: u['full_name'] as String,
        phone: u['phone'] as String,
        passwordHash: '',
        phoneVerified: (u['phone_verified'] == 1 || u['phone_verified'] == true),
        referralCode: u['referral_code'] as String,
        referredByUserId: u['referred_by'] as String?,
        avatarInitials: u['avatar_initials'] as String? ?? 'TB',
        createdAt: DateTime.tryParse(u['created_at']?.toString() ?? '') ?? DateTime.now(),
      );
    }

    final pkgList = boot['packages'] as List<dynamic>?;
    if (pkgList != null && pkgList.isNotEmpty) {
      _packages = pkgList
          .map((e) => MembershipPackage(
                id: e['id'] as String,
                name: e['name'] as String,
                price: int.parse(e['price'].toString()),
                dailyReward: int.parse(e['daily_reward'].toString()),
                dailyTapTarget: int.parse(e['daily_tap_target'].toString()),
                durationDays: int.parse(e['duration_days'].toString()),
                withdrawDay: int.parse(e['withdraw_day'].toString()),
                isPopular: e['is_popular'] == 1 || e['is_popular'] == true,
                description: e['description'] as String? ?? '',
              ))
          .toList();
    }

    final mem = boot['activeMembership'] as Map<String, dynamic>?;
    _activeMembership = mem == null
        ? null
        : UserMembership(
            packageId: mem['package_id'] as String,
            packageName: mem['package_name'] as String,
            startedAt: DateTime.parse(mem['started_at'].toString()),
            expiresAt: DateTime.parse(mem['expires_at'].toString()),
          );

    final w = boot['wallet'] as Map<String, dynamic>?;
    if (w != null) {
      _wallet = WalletModel(
        rewardBalance: int.parse(w['reward_balance'].toString()),
        referralBalance: int.parse(w['referral_balance'].toString()),
        eventBalance: int.parse(w['event_balance'].toString()),
        depositBalance: int.parse(w['deposit_balance'].toString()),
        heldBalance: int.parse(w['held_balance'].toString()),
        totalRewardEarned: int.parse(w['total_reward_earned'].toString()),
      );
    }

    final txList = boot['transactions'] as List<dynamic>?;
    if (txList != null) {
      _transactions
        ..clear()
        ..addAll(txList.map((t) => WalletTransaction(
              txCode: t['tx_code'] as String,
              category: t['category'] as String,
              amount: int.parse(t['amount'].toString()),
              direction: t['direction'] as String,
              status: t['status'] as String,
              description: t['description'] as String,
              createdAt: DateTime.parse(t['created_at'].toString()),
            )));
    }

    final mList = boot['missions'] as List<dynamic>?;
    if (mList != null) {
      _missionHistory
        ..clear()
        ..addAll(mList.reversed.map((m) => DailyMissionRecord(
              missionDate: m['mission_date'].toString().substring(0, 10),
              tapCount: int.parse(m['tap_count'].toString()),
              targetTaps: int.parse(m['target_taps'].toString()),
              rewardAmount: int.parse(m['reward_amount'].toString()),
              isClaimed: m['is_claimed'] == 1 || m['is_claimed'] == true,
              streakCount: int.parse((m['streak_count'] ?? 0).toString()),
              claimedAt: m['claimed_at'] != null ? DateTime.tryParse(m['claimed_at'].toString()) : null,
            )));
    }

    final qList = boot['qrisDeposits'] as List<dynamic>?;
    if (qList != null) {
      _qrisDeposits
        ..clear()
        ..addAll(qList.map((q) => QrisDeposit(
              txCode: q['tx_code'] as String,
              amount: int.parse(q['amount'].toString()),
              status: q['status'] as String,
              qrisPayload: q['qris_payload'] as String,
              createdAt: DateTime.parse(q['created_at'].toString()),
              paidAt: q['paid_at'] != null ? DateTime.tryParse(q['paid_at'].toString()) : null,
            )));
    }

    final wdList = boot['withdrawRequests'] as List<dynamic>?;
    if (wdList != null) {
      _withdrawRequests
        ..clear()
        ..addAll(wdList.map((wd) => WithdrawRequest(
              txCode: wd['tx_code'] as String,
              packageName: wd['package_id'] as String,
              sourceCategory: wd['source_category'] as String,
              amount: int.parse(wd['amount'].toString()),
              destinationInfo: wd['destination_info'] as String,
              status: wd['status'] as String,
              weekKey: wd['week_key'] as String,
              createdAt: DateTime.parse(wd['created_at'].toString()),
            )));
    }

    final epList = boot['eventPrograms'] as List<dynamic>?;
    if (epList != null) {
      _eventPrograms
        ..clear()
        ..addAll(epList.map((ep) => EventProgram(
              id: ep['id'] as String,
              title: ep['title'] as String,
              description: ep['description'] as String,
              periodType: ep['period_type'] as String,
              durationDays: int.parse(ep['duration_days'].toString()),
              minDeposit: int.parse(ep['min_deposit'].toString()),
              totalPool: int.parse(ep['total_pool'].toString()),
              participantCount: int.parse(ep['participant_count'].toString()),
              startDate: DateTime.parse(ep['start_date'].toString()),
              endDate: DateTime.parse(ep['end_date'].toString()),
            )));
    }

    final partList = boot['eventParticipations'] as List<dynamic>?;
    if (partList != null) {
      _eventParticipations
        ..clear()
        ..addAll(partList.map((p) => EventParticipation(
              txCode: p['tx_code'] as String,
              eventId: p['event_id'] as String,
              eventTitle: p['event_title'] as String,
              periodType: p['period_type'] as String,
              principalAmount: int.parse(p['principal_amount'].toString()),
              bonusPercent: double.parse(p['bonus_percent'].toString()),
              bonusAmount: int.parse(p['bonus_amount'].toString()),
              status: p['status'] as String,
              maturityAt: DateTime.parse(p['maturity_at'].toString()),
              createdAt: DateTime.parse(p['created_at'].toString()),
            )));
    }

    final refList = boot['referralBonuses'] as List<dynamic>?;
    if (refList != null) {
      _referralBonuses
        ..clear()
        ..addAll(refList.map((r) => ReferralBonusRecord(
              txCode: r['tx_code'] as String,
              referredName: r['referred_name'] as String,
              packageName: r['package_name'] as String,
              packagePrice: int.parse(r['package_price'].toString()),
              bonusAmount: int.parse(r['bonus_amount'].toString()),
              createdAt: DateTime.parse(r['created_at'].toString()),
            )));
    }

    final annList = boot['announcements'] as List<dynamic>?;
    if (annList != null) {
      _announcements
        ..clear()
        ..addAll(annList.map((a) => AppAnnouncement(
              id: a['id'] as String,
              title: a['title'] as String,
              body: a['body'] as String,
              createdAt: DateTime.parse(a['created_at'].toString()),
            )));
    }

    final settings = boot['settings'] as Map<String, dynamic>?;
    if (settings != null) {
      final wdRules = settings['withdraw_rules'] as Map<String, dynamic>?;
      final refCfg = settings['referral_config'] as Map<String, dynamic>?;
      final tierCfg = settings['event_tier_config'] as Map<String, dynamic>?;
      _withdrawRules = WithdrawRuleConfig(
        minAmount: int.tryParse('${wdRules?['min_amount'] ?? 10000}') ?? 10000,
        maxAmount: int.tryParse('${wdRules?['max_amount'] ?? 500000}') ?? 500000,
        diamondDay: int.tryParse('${wdRules?['diamond_day'] ?? 5}') ?? DateTime.friday,
        referralBonusPercent: int.tryParse('${refCfg?['percent'] ?? 30}') ?? 30,
      );
      if (tierCfg != null) {
        _eventTiers = {
          'weekly': ((tierCfg['weekly'] as List<dynamic>?) ?? [])
              .map((e) => EventTierRule.fromJson(e as Map<String, dynamic>))
              .toList(),
          'monthly': ((tierCfg['monthly'] as List<dynamic>?) ?? [])
              .map((e) => EventTierRule.fromJson(e as Map<String, dynamic>))
              .toList(),
        };
      }
    }
  }

  void _seedInitialDemoData() {
    _packages = const [
      MembershipPackage(
        id: 'bronze',
        name: 'Bronze',
        price: 50000,
        dailyReward: 1000,
        dailyTapTarget: 100,
        durationDays: 365,
        withdrawDay: DateTime.tuesday,
        isPopular: false,
        description:
            'Paket pemula berlaku 1 tahun (365 hari) dengan jadwal tarik setiap Selasa. Reward bersifat simulasi demo, tidak menjanjikan keuntungan finansial.',
      ),
      MembershipPackage(
        id: 'silver',
        name: 'Silver',
        price: 100000,
        dailyReward: 2500,
        dailyTapTarget: 100,
        durationDays: 365,
        withdrawDay: DateTime.wednesday,
        isPopular: false,
        description:
            'Reward misi harian simulasi Rp2.500/hari selama 1 tahun penuh dengan jadwal tarik setiap Rabu.',
      ),
      MembershipPackage(
        id: 'gold',
        name: 'Gold',
        price: 250000,
        dailyReward: 5000,
        dailyTapTarget: 100,
        durationDays: 365,
        withdrawDay: DateTime.thursday,
        isPopular: true,
        description:
            'Paket paling populer! Reward misi harian simulasi Rp5.000/hari selama 1 tahun penuh dengan jadwal tarik setiap Kamis.',
      ),
      MembershipPackage(
        id: 'platinum',
        name: 'Platinum',
        price: 500000,
        dailyReward: 10000,
        dailyTapTarget: 100,
        durationDays: 365,
        withdrawDay: DateTime.friday,
        isPopular: false,
        description:
            'Reward misi harian simulasi Rp10.000/hari selama 1 tahun penuh dengan jadwal tarik setiap Jumat.',
      ),
      MembershipPackage(
        id: 'diamond',
        name: 'Diamond',
        price: 1000000,
        dailyReward: 20000,
        dailyTapTarget: 100,
        durationDays: 365,
        withdrawDay: DateTime.friday,
        isPopular: false,
        description:
            'Tier tertinggi berlaku 1 tahun penuh dengan reward simulasi Rp20.000/hari dan jadwal tarik khusus hari kerja pilihan Admin.',
      ),
    ];

    final jayyUser = UserProfile(
      id: 'usr-jayy-001',
      fullName: 'Jayy Pratama (Demo)',
      phone: '081122334455',
      passwordHash: SecurityUtils.hashPassword('Demo123!', phoneSalt: '081122334455'),
      phoneVerified: true,
      referralCode: 'JAYY123',
      avatarInitials: 'JP',
      createdAt: DateTime.now().subtract(const Duration(days: 15)),
    );

    final demoUser = UserProfile(
      id: 'usr-demo-002',
      fullName: 'Raka Mahendra',
      phone: AppConfig.demoPhone,
      passwordHash: SecurityUtils.hashPassword(
        AppConfig.demoPassword,
        phoneSalt: AppConfig.demoPhone,
      ),
      phoneVerified: true,
      referralCode: 'RAKA789',
      referredByUserId: jayyUser.id,
      referredByCode: jayyUser.referralCode,
      avatarInitials: 'RM',
      createdAt: DateTime.now().subtract(const Duration(days: 5)),
    );

    _registeredUsers
      ..clear()
      ..addAll([jayyUser, demoUser]);

    _currentUser = null;

    _activeMembership = UserMembership(
      packageId: 'gold',
      packageName: 'Gold',
      startedAt: DateTime.now().subtract(const Duration(days: 4)),
      expiresAt: DateTime.now().add(const Duration(days: 361)),
    );

    _wallet = const WalletModel(
      rewardBalance: 25000,
      referralBalance: 15000,
      eventBalance: 20000,
      depositBalance: 150000,
      heldBalance: 0,
      totalRewardEarned: 45000,
    );

    final now = DateTime.now();
    _transactions
      ..clear()
      ..addAll([
        WalletTransaction(
          txCode: 'DEP-20261215-001',
          category: 'deposit',
          amount: 250000,
          direction: 'credit',
          status: 'Completed',
          description: 'Deposit QRIS Sample (Mode DEMO)',
          createdAt: now.subtract(const Duration(days: 3, hours: 2)),
        ),
        WalletTransaction(
          txCode: 'PKG-20261215-001',
          category: 'package',
          amount: 250000,
          direction: 'debit',
          status: 'Completed',
          description: 'Aktivasi Paket Gold (365 Hari - Mode DEMO)',
          createdAt: now.subtract(const Duration(days: 3, hours: 1)),
        ),
        WalletTransaction(
          txCode: 'RWD-20261216-001',
          category: 'reward',
          amount: 5000,
          direction: 'credit',
          status: 'Completed',
          description: 'Reward Daily Tap Mission (Mode DEMO)',
          createdAt: now.subtract(const Duration(days: 2)),
        ),
        WalletTransaction(
          txCode: 'RFL-20261217-001',
          category: 'referral',
          amount: 15000,
          direction: 'credit',
          status: 'Completed',
          description: 'Bonus Referral 30% Anggaran Promosi (DEMO)',
          createdAt: now.subtract(const Duration(days: 1, hours: 5)),
        ),
      ]);

    _missionHistory
      ..clear()
      ..addAll([
        DailyMissionRecord(
          missionDate: AppFormatters.isoDateKey(now.subtract(const Duration(days: 2))),
          tapCount: 100,
          targetTaps: 100,
          rewardAmount: 5000,
          isClaimed: true,
          streakCount: 1,
          claimedAt: now.subtract(const Duration(days: 2)),
        ),
        DailyMissionRecord(
          missionDate: AppFormatters.isoDateKey(now.subtract(const Duration(days: 1))),
          tapCount: 100,
          targetTaps: 100,
          rewardAmount: 5000,
          isClaimed: true,
          streakCount: 2,
          claimedAt: now.subtract(const Duration(days: 1)),
        ),
        DailyMissionRecord(
          missionDate: AppFormatters.isoDateKey(now),
          tapCount: 35,
          targetTaps: 100,
          rewardAmount: 5000,
          isClaimed: false,
          streakCount: 2,
        ),
      ]);

    _eventPrograms
      ..clear()
      ..addAll([
        EventProgram(
          id: 'evt-weekly-001',
          title: 'Event Sprint Mingguan (7 Hari)',
          description:
              'Program event simulasi 7 hari. Semakin besar deposit partisipasi, semakin tinggi persentase bonus simulasi (anggaran promosi operator).',
          periodType: 'weekly',
          durationDays: 7,
          minDeposit: 50000,
          totalPool: 3500000,
          participantCount: 24,
          startDate: now.subtract(const Duration(days: 1)),
          endDate: now.add(const Duration(days: 6)),
        ),
        EventProgram(
          id: 'evt-monthly-001',
          title: 'Event Eksklusif 1 Bulan (30 Hari)',
          description:
              'Program event simulasi 30 hari dengan tier bonus persentase lebih tinggi sesuai besarnya deposit event (Mode DEMO).',
          periodType: 'monthly',
          durationDays: 30,
          minDeposit: 50000,
          totalPool: 12500000,
          participantCount: 41,
          startDate: now.subtract(const Duration(days: 2)),
          endDate: now.add(const Duration(days: 28)),
        ),
      ]);

    _eventParticipations
      ..clear()
      ..addAll([
        EventParticipation(
          txCode: 'EVT-20261217-001',
          eventId: 'evt-weekly-001',
          eventTitle: 'Event Sprint Mingguan (7 Hari)',
          periodType: 'weekly',
          principalAmount: 250000,
          bonusPercent: 8,
          bonusAmount: 20000,
          status: 'active',
          maturityAt: now.add(const Duration(days: 6)),
          createdAt: now.subtract(const Duration(days: 1)),
        ),
      ]);

    _referralBonuses
      ..clear()
      ..addAll([
        ReferralBonusRecord(
          txCode: 'REF-20261217-001',
          referredName: 'Nadia Putri (Demo)',
          packageName: 'Bronze',
          packagePrice: 50000,
          bonusAmount: 15000,
          createdAt: now.subtract(const Duration(days: 1, hours: 5)),
        ),
      ]);

    _announcements
      ..clear()
      ..addAll([
        AppAnnouncement(
          id: 'ann-1',
          title: 'Mode DEMO Aktif',
          body: 'Seluruh transaksi QRIS, reward misi, referral, dan penarikan di aplikasi ini adalah simulasi DEMO.',
          createdAt: now.subtract(const Duration(hours: 6)),
        ),
        AppAnnouncement(
          id: 'ann-2',
          title: 'Jadwal Penarikan Mingguan',
          body: 'Pengguna Gratis: Senin, Bronze: Selasa, Silver: Rabu, Gold: Kamis, Platinum: Jumat. Akhir pekan tutup.',
          createdAt: now.subtract(const Duration(days: 1)),
        ),
      ]);
  }

  String _nextSequentialCode(String prefix) {
    final todayDigits = AppFormatters.isoDateKey(DateTime.now()).replaceAll('-', '');
    final pattern = '$prefix-$todayDigits-';
    var maxSeq = 0;

    final allCodes = <String>[
      ..._transactions.map((e) => e.txCode),
      ..._qrisDeposits.map((e) => e.txCode),
      ..._withdrawRequests.map((e) => e.txCode),
      ..._eventParticipations.map((e) => e.txCode),
      ..._referralBonuses.map((e) => e.txCode),
    ];

    for (final code in allCodes) {
      if (code.startsWith(pattern)) {
        final part = code.substring(pattern.length);
        final parsed = int.tryParse(part) ?? 0;
        if (parsed > maxSeq) maxSeq = parsed;
      }
    }

    final next = maxSeq + 1;
    return '$pattern${next.toString().padLeft(3, '0')}';
  }

  MembershipPackage? get currentPackage {
    if (_activeMembership == null || !_activeMembership!.isActive) return null;
    for (final p in _packages) {
      if (p.id == _activeMembership!.packageId) return p;
    }
    return null;
  }

  int get currentDailyReward => currentPackage?.dailyReward ?? 500;
  int get currentDailyTapTarget => currentPackage?.dailyTapTarget ?? 100;

  DailyMissionRecord get todayMission {
    _ensureTodayMissionExists();
    final todayKey = AppFormatters.isoDateKey(DateTime.now());
    return _missionHistory.firstWhere((m) => m.missionDate == todayKey);
  }

  void _ensureTodayMissionExists() {
    final todayKey = AppFormatters.isoDateKey(DateTime.now());
    final idx = _missionHistory.indexWhere((m) => m.missionDate == todayKey);
    if (idx == -1) {
      final previousStreak = _missionHistory.isNotEmpty ? _missionHistory.last.streakCount : 0;
      _missionHistory.add(
        DailyMissionRecord(
          missionDate: todayKey,
          tapCount: 0,
          targetTaps: currentDailyTapTarget,
          rewardAmount: currentDailyReward,
          isClaimed: false,
          streakCount: previousStreak,
        ),
      );
    } else {
      final current = _missionHistory[idx];
      if (!current.isClaimed &&
          (current.targetTaps != currentDailyTapTarget || current.rewardAmount != currentDailyReward)) {
        _missionHistory[idx] = current.copyWith(
          targetTaps: currentDailyTapTarget,
          rewardAmount: currentDailyReward,
        );
      }
    }
  }

  // ==================== AUTHENTICATION ====================

  Future<String?> loginWithDemoAccount() async {
    return login(AppConfig.demoPhone, AppConfig.demoPassword);
  }

  Future<String?> login(String rawPhone, String password) async {
    final phone = SecurityUtils.normalizePhone(rawPhone);
    if (phone.length < 9 || password.isEmpty) {
      return 'Nomor HP dan password wajib diisi dengan benar.';
    }

    final apiRes = await _apiRequest('auth/login', method: 'POST', body: {
      'phone': phone,
      'password': password,
    });
    if (apiRes != null) {
      if (apiRes['ok'] == true) {
        _authToken = apiRes['token'] as String?;
        _applyServerBootstrap(apiRes['bootstrap'] as Map<String, dynamic>);
        await _persist();
        notifyListeners();
        return null;
      }
      if (apiRes['error'] != null) return apiRes['error'] as String;
    }

    final idx = _registeredUsers.indexWhere((u) => u.phone == phone);
    if (idx == -1) {
      return 'Nomor HP belum terdaftar. Silakan daftar akun baru atau gunakan Masuk Akun Demo.';
    }

    final user = _registeredUsers[idx];
    if (!SecurityUtils.verifyPassword(password, user.passwordHash, phoneSalt: phone)) {
      return 'Password tidak cocok.';
    }

    _currentUser = user;
    _ensureTodayMissionExists();
    await _persist();
    notifyListeners();
    return null;
  }

  Future<String?> register({
    required String fullName,
    required String rawPhone,
    required String password,
    required String confirmPassword,
    String? referralCodeInput,
  }) async {
    final name = fullName.trim();
    final phone = SecurityUtils.normalizePhone(rawPhone);
    final refCode = (referralCodeInput ?? '').trim().toUpperCase();

    if (name.length < 3) return 'Nama lengkap minimal 3 karakter.';
    if (phone.length < 9 || phone.length > 15) return 'Format nomor HP tidak valid.';
    if (password.length < 6) return 'Password minimal 6 karakter.';
    if (password != confirmPassword) return 'Konfirmasi password tidak sama.';

    final apiRes = await _apiRequest('auth/register', method: 'POST', body: {
      'full_name': name,
      'phone': phone,
      'password': password,
      'confirm_password': confirmPassword,
      'referral_code': refCode,
    });
    if (apiRes != null) {
      if (apiRes['ok'] == true) {
        _authToken = apiRes['token'] as String?;
        _applyServerBootstrap(apiRes['bootstrap'] as Map<String, dynamic>);
        await _persist();
        notifyListeners();
        return null;
      }
      if (apiRes['error'] != null) return apiRes['error'] as String;
    }

    if (_registeredUsers.any((u) => u.phone == phone)) {
      return 'Nomor HP sudah terdaftar. Satu nomor HP hanya untuk satu akun (anti-akun ganda).';
    }

    UserProfile? referrer;
    if (refCode.isNotEmpty) {
      final refIdx = _registeredUsers.indexWhere((u) => u.referralCode.toUpperCase() == refCode);
      if (refIdx == -1) {
        return 'Kode referral "$refCode" tidak ditemukan.';
      }
      referrer = _registeredUsers[refIdx];
    }

    final initials = name
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .take(2)
        .map((s) => s[0].toUpperCase())
        .join();

    final cleanPrefix = name.replaceAll(RegExp(r'[^A-Za-z]'), '').toUpperCase();
    final codePrefix = (cleanPrefix.length >= 4 ? cleanPrefix.substring(0, 4) : cleanPrefix.padRight(4, 'X'));
    final generatedCode = '$codePrefix${100 + _registeredUsers.length}';

    final newUser = UserProfile(
      id: 'usr-${DateTime.now().millisecondsSinceEpoch}',
      fullName: name,
      phone: phone,
      passwordHash: SecurityUtils.hashPassword(password, phoneSalt: phone),
      phoneVerified: false,
      referralCode: generatedCode,
      referredByUserId: referrer?.id,
      referredByCode: referrer?.referralCode,
      avatarInitials: initials.isEmpty ? 'TB' : initials,
      createdAt: DateTime.now(),
    );

    _registeredUsers.add(newUser);
    _currentUser = newUser;
    _activeMembership = null;
    _wallet = const WalletModel(
      rewardBalance: 0,
      referralBalance: 0,
      eventBalance: 0,
      depositBalance: 0,
      heldBalance: 0,
      totalRewardEarned: 0,
    );
    _transactions.clear();
    _qrisDeposits.clear();
    _withdrawRequests.clear();
    _referralBonuses.clear();
    _missionHistory.clear();
    _ensureTodayMissionExists();

    await _persist();
    notifyListeners();
    return null;
  }

  String generateDemoOtp() {
    _pendingOtpCode = '482910';
    return _pendingOtpCode!;
  }

  Future<String?> verifyPhoneOtp(String otp) async {
    if (_currentUser == null) return 'Sesi tidak aktif.';
    if (_isServerSynced) {
      final apiRes = await _apiRequest('auth/verify-otp', method: 'POST', body: {'otp': otp.trim()});
      if (apiRes != null && apiRes['ok'] != true) {
        return apiRes['error'] as String? ?? 'Gagal verifikasi OTP.';
      }
    } else if (otp.trim() != (_pendingOtpCode ?? '482910')) {
      return 'Kode OTP demo tidak sesuai (gunakan 482910).';
    }
    _replaceUser(_currentUser!.copyWith(phoneVerified: true));
    await _persist();
    notifyListeners();
    return null;
  }

  Future<String?> resetPasswordDemo({
    required String rawPhone,
    required String otp,
    required String newPassword,
  }) async {
    final phone = SecurityUtils.normalizePhone(rawPhone);
    final apiRes = await _apiRequest('auth/reset-password', method: 'POST', body: {
      'phone': phone,
      'otp': otp.trim(),
      'new_password': newPassword,
    });
    if (apiRes != null) {
      if (apiRes['ok'] == true) return null;
      if (apiRes['error'] != null) return apiRes['error'] as String;
    }

    final idx = _registeredUsers.indexWhere((u) => u.phone == phone);
    if (idx == -1) return 'Nomor HP tidak ditemukan.';
    if (otp.trim() != (_pendingOtpCode ?? '482910')) return 'Kode OTP demo tidak sesuai (482910).';
    if (newPassword.length < 6) return 'Password baru minimal 6 karakter.';

    final updated = _registeredUsers[idx].copyWith(
      passwordHash: SecurityUtils.hashPassword(newPassword, phoneSalt: phone),
    );
    _registeredUsers[idx] = updated;
    if (_currentUser?.id == updated.id) _currentUser = updated;
    await _persist();
    notifyListeners();
    return null;
  }

  Future<String?> updateProfile({required String fullName}) async {
    if (_currentUser == null) return 'Sesi tidak aktif.';
    final trimmed = fullName.trim();
    if (trimmed.length < 3) return 'Nama minimal 3 karakter.';
    if (_isServerSynced) {
      final apiRes = await _apiRequest('profile/update', method: 'POST', body: {'full_name': trimmed});
      if (apiRes != null && apiRes['ok'] != true) {
        return apiRes['error'] as String? ?? 'Gagal memperbarui profil.';
      }
    }
    final initials = trimmed
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .take(2)
        .map((s) => s[0].toUpperCase())
        .join();
    _replaceUser(_currentUser!.copyWith(fullName: trimmed, avatarInitials: initials));
    await _persist();
    notifyListeners();
    return null;
  }

  Future<String?> changePassword({
    required String oldPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    if (_currentUser == null) return 'Sesi tidak aktif.';
    if (newPassword.length < 6) return 'Password baru minimal 6 karakter.';
    if (newPassword != confirmPassword) return 'Konfirmasi password baru tidak sama.';
    if (_isServerSynced) {
      final apiRes = await _apiRequest('profile/password', method: 'POST', body: {
        'old_password': oldPassword,
        'new_password': newPassword,
      });
      if (apiRes != null && apiRes['ok'] != true) {
        return apiRes['error'] as String? ?? 'Gagal ubah password.';
      }
      return null;
    }
    if (!SecurityUtils.verifyPassword(oldPassword, _currentUser!.passwordHash, phoneSalt: _currentUser!.phone)) {
      return 'Password lama tidak sesuai.';
    }
    _replaceUser(
      _currentUser!.copyWith(
        passwordHash: SecurityUtils.hashPassword(newPassword, phoneSalt: _currentUser!.phone),
      ),
    );
    await _persist();
    notifyListeners();
    return null;
  }

  void _replaceUser(UserProfile updated) {
    _currentUser = updated;
    final idx = _registeredUsers.indexWhere((u) => u.id == updated.id);
    if (idx != -1) _registeredUsers[idx] = updated;
  }

  Future<void> logout() async {
    _currentUser = null;
    _authToken = null;
    _isServerSynced = false;
    await _persist();
    notifyListeners();
  }

  // ==================== DAILY TAP MISSION ====================

  Future<void> toggleSound(bool enabled) async {
    _soundEnabled = enabled;
    await _persist();
    notifyListeners();
  }

  Future<void> incrementTap({int amount = 1}) async {
    _ensureTodayMissionExists();
    final todayKey = AppFormatters.isoDateKey(DateTime.now());
    final idx = _missionHistory.indexWhere((m) => m.missionDate == todayKey);
    final current = _missionHistory[idx];
    if (current.isClaimed) return;

    final nextTaps = (current.tapCount + amount).clamp(0, current.targetTaps);
    final applied = nextTaps - current.tapCount;
    if (applied <= 0) return;

    _missionHistory[idx] = current.copyWith(tapCount: nextTaps);
    notifyListeners();

    if (_isServerSynced) {
      _pendingTapBatch += applied;
      _tapSyncTimer?.cancel();
      if (nextTaps >= current.targetTaps) {
        final flush = _pendingTapBatch;
        _pendingTapBatch = 0;
        await _apiRequest('mission/tap', method: 'POST', body: {'amount': flush});
      } else {
        _tapSyncTimer = Timer(const Duration(milliseconds: 400), () async {
          if (_pendingTapBatch <= 0) return;
          final flush = _pendingTapBatch;
          _pendingTapBatch = 0;
          await _apiRequest('mission/tap', method: 'POST', body: {'amount': flush});
        });
      }
    }
    await _persist();
  }

  Future<String?> claimTodayMission() async {
    if (_isServerSynced) {
      final apiRes = await _apiRequest('mission/claim', method: 'POST');
      if (apiRes != null) {
        if (apiRes['ok'] == true) {
          await _tryRefreshBootstrapFromApi();
          return null;
        }
        return apiRes['error'] as String? ?? 'Gagal klaim misi.';
      }
    }

    _ensureTodayMissionExists();
    final todayKey = AppFormatters.isoDateKey(DateTime.now());
    final idx = _missionHistory.indexWhere((m) => m.missionDate == todayKey);
    final mission = _missionHistory[idx];

    if (mission.isClaimed) {
      return 'Reward misi hari ini sudah diklaim (anti-klaim ganda).';
    }
    if (!mission.isTargetReached) {
      return 'Selesaikan ${mission.targetTaps - mission.tapCount} tap lagi untuk klaim reward.';
    }

    final reward = currentDailyReward;
    final txCode = _nextSequentialCode('RWD');

    _missionHistory[idx] = mission.copyWith(
      isClaimed: true,
      claimedAt: DateTime.now(),
      streakCount: mission.streakCount + 1,
      rewardAmount: reward,
    );

    _wallet = _wallet.copyWith(
      rewardBalance: _wallet.rewardBalance + reward,
      totalRewardEarned: _wallet.totalRewardEarned + reward,
    );

    _transactions.insert(
      0,
      WalletTransaction(
        txCode: txCode,
        category: 'reward',
        amount: reward,
        direction: 'credit',
        status: 'Completed',
        description: 'Reward Daily Tap Mission (${currentPackage?.name ?? 'Gratis'} - DEMO)',
        createdAt: DateTime.now(),
      ),
    );

    await _persist();
    notifyListeners();
    return null;
  }

  // ==================== QRIS DEMO DEPOSIT ====================

  Future<QrisDeposit> createQrisDeposit(int amount) async {
    if (_isServerSynced) {
      final apiRes = await _apiRequest('deposit/create', method: 'POST', body: {'amount': amount});
      if (apiRes != null && apiRes['ok'] == true) {
        final d = apiRes['deposit'] as Map<String, dynamic>;
        final dep = QrisDeposit(
          txCode: d['tx_code'] as String,
          amount: int.parse(d['amount'].toString()),
          status: d['status'] as String,
          qrisPayload: d['qris_payload'] as String,
          createdAt: DateTime.now(),
        );
        _qrisDeposits.insert(0, dep);
        await _persist();
        notifyListeners();
        return dep;
      }
    }

    final txCode = _nextSequentialCode('DEP');
    final dep = QrisDeposit(
      txCode: txCode,
      amount: amount,
      status: 'Pending',
      qrisPayload: '000201010212-TAPBERKAH-DEMO-$txCode-AMT-$amount',
      createdAt: DateTime.now(),
    );
    _qrisDeposits.insert(0, dep);
    await _persist();
    notifyListeners();
    return dep;
  }

  Future<QrisDeposit> simulateVerifyQrisDeposit(String txCode, {bool simulateSuccess = true}) async {
    final idx = _qrisDeposits.indexWhere((d) => d.txCode == txCode);
    if (idx == -1) {
      throw Exception('Transaksi QRIS tidak ditemukan.');
    }

    if (_qrisDeposits[idx].status == 'Paid') {
      return _qrisDeposits[idx];
    }

    _qrisDeposits[idx] = _qrisDeposits[idx].copyWith(status: 'Checking');
    notifyListeners();

    await Future<void>.delayed(const Duration(seconds: 2));

    if (_isServerSynced) {
      final apiRes = await _apiRequest('deposit/verify', method: 'POST', body: {
        'tx_code': txCode,
        'outcome': simulateSuccess ? 'Paid' : 'Failed',
      });
      if (apiRes != null && apiRes['ok'] == true) {
        await _tryRefreshBootstrapFromApi();
        return _qrisDeposits.firstWhere((d) => d.txCode == txCode, orElse: () => _qrisDeposits[idx]);
      }
    }

    if (simulateSuccess) {
      final paid = _qrisDeposits[idx].copyWith(status: 'Paid', paidAt: DateTime.now());
      _qrisDeposits[idx] = paid;
      _wallet = _wallet.copyWith(depositBalance: _wallet.depositBalance + paid.amount);
      _transactions.insert(
        0,
        WalletTransaction(
          txCode: _nextSequentialCode('TRX'),
          category: 'deposit',
          amount: paid.amount,
          direction: 'credit',
          status: 'Completed',
          description: 'Deposit QRIS Sample ${paid.txCode} (Mode DEMO)',
          createdAt: DateTime.now(),
        ),
      );
    } else {
      final failed = _qrisDeposits[idx].copyWith(status: 'Failed');
      _qrisDeposits[idx] = failed;
      _transactions.insert(
        0,
        WalletTransaction(
          txCode: _nextSequentialCode('TRX'),
          category: 'deposit',
          amount: failed.amount,
          direction: 'credit',
          status: 'Failed',
          description: 'Simulasi Deposit QRIS Gagal ${failed.txCode} (DEMO)',
          createdAt: DateTime.now(),
        ),
      );
    }

    await _persist();
    notifyListeners();
    return _qrisDeposits[idx];
  }

  // ==================== MEMBERSHIP PACKAGES (365 HARI) ====================

  Future<String?> purchasePackage(MembershipPackage pkg) async {
    if (_currentUser == null) return 'Silakan login terlebih dahulu.';
    if (_isServerSynced) {
      final apiRes = await _apiRequest('packages/purchase', method: 'POST', body: {'package_id': pkg.id});
      if (apiRes != null) {
        if (apiRes['ok'] == true) {
          await _tryRefreshBootstrapFromApi();
          return null;
        }
        return apiRes['error'] as String? ?? 'Gagal aktivasi paket.';
      }
    }

    if (_activeMembership != null && _activeMembership!.isActive) {
      return 'Anda sudah memiliki paket aktif (${_activeMembership!.packageName}). Setiap akun hanya dapat memiliki 1 paket aktif.';
    }
    if (_wallet.depositBalance < pkg.price) {
      return 'Saldo Deposit DEMO belum cukup (${AppFormatters.rupiah(_wallet.depositBalance)}). Lakukan Deposit QRIS Demo terlebih dahulu.';
    }

    _wallet = _wallet.copyWith(depositBalance: _wallet.depositBalance - pkg.price);
    final now = DateTime.now();
    _activeMembership = UserMembership(
      packageId: pkg.id,
      packageName: pkg.name,
      startedAt: now,
      expiresAt: now.add(Duration(days: pkg.durationDays)),
    );

    _transactions.insert(
      0,
      WalletTransaction(
        txCode: _nextSequentialCode('PKG'),
        category: 'package',
        amount: pkg.price,
        direction: 'debit',
        status: 'Completed',
        description: 'Aktivasi Paket ${pkg.name} (${pkg.durationDays} hari - Mode DEMO)',
        createdAt: now,
      ),
    );

    _ensureTodayMissionExists();

    if (_currentUser!.referredByUserId != null &&
        _currentUser!.referredByUserId != _currentUser!.id &&
        _referralBonuses.every((r) => r.referredName != _currentUser!.fullName)) {
      final bonus = (pkg.price * (_withdrawRules.referralBonusPercent / 100)).round();
      _referralBonuses.insert(
        0,
        ReferralBonusRecord(
          txCode: _nextSequentialCode('REF'),
          referredName: _currentUser!.fullName,
          packageName: pkg.name,
          packagePrice: pkg.price,
          bonusAmount: bonus,
          createdAt: now,
        ),
      );
    }

    await _persist();
    notifyListeners();
    return null;
  }

  // ==================== WITHDRAW TERJADWAL ====================

  int get eligibleWithdrawWeekday {
    final pkg = currentPackage;
    if (pkg == null) return DateTime.monday;
    if (pkg.id == 'diamond') return _withdrawRules.diamondDay;
    return pkg.withdrawDay;
  }

  bool get isTodayEligibleForWithdraw => DateTime.now().weekday == eligibleWithdrawWeekday;

  bool get hasWithdrawnThisWeek {
    final wk = AppFormatters.weekKey(DateTime.now());
    return _withdrawRequests.any((w) => w.weekKey == wk && w.status != 'Rejected');
  }

  Duration timeUntilNextWithdrawWindow() {
    final now = DateTime.now();
    final targetDay = eligibleWithdrawWeekday;
    var daysUntil = (targetDay - now.weekday + 7) % 7;
    if (daysUntil == 0 && !isTodayEligibleForWithdraw) {
      daysUntil = 7;
    }
    if (daysUntil == 0) return Duration.zero;
    final nextDate = DateTime(now.year, now.month, now.day).add(Duration(days: daysUntil));
    return nextDate.difference(now);
  }

  Future<String?> submitWithdraw({
    required String sourceCategory,
    required int amount,
    required String destinationInfo,
  }) async {
    if (_isServerSynced) {
      final apiRes = await _apiRequest('withdraw/request', method: 'POST', body: {
        'source_category': sourceCategory,
        'amount': amount,
        'destination_info': destinationInfo,
      });
      if (apiRes != null) {
        if (apiRes['ok'] == true) {
          await _tryRefreshBootstrapFromApi();
          return null;
        }
        return apiRes['error'] as String? ?? 'Gagal mengajukan penarikan.';
      }
    }

    if (!isTodayEligibleForWithdraw) {
      return 'Penarikan untuk paket ${currentPackage?.name ?? 'Gratis'} hanya tersedia setiap hari ${AppFormatters.dayName(eligibleWithdrawWeekday)}.';
    }
    if (hasWithdrawnThisWeek) {
      return 'Anda sudah mengajukan penarikan minggu ini (batas 1x per minggu).';
    }
    if (amount < _withdrawRules.minAmount || amount > _withdrawRules.maxAmount) {
      return 'Nominal harus antara ${AppFormatters.rupiah(_withdrawRules.minAmount)} s.d. ${AppFormatters.rupiah(_withdrawRules.maxAmount)}.';
    }
    if (destinationInfo.trim().length < 5) {
      return 'Masukkan tujuan pencairan simulasi (contoh: DANA/Bank Demo).';
    }

    final available = sourceCategory == 'referral'
        ? _wallet.referralBalance
        : (sourceCategory == 'event' ? _wallet.eventBalance : _wallet.rewardBalance);
    if (amount > available) {
      return 'Saldo $sourceCategory tersedia tidak mencukupi.';
    }

    if (sourceCategory == 'referral') {
      _wallet = _wallet.copyWith(
        referralBalance: _wallet.referralBalance - amount,
        heldBalance: _wallet.heldBalance + amount,
      );
    } else if (sourceCategory == 'event') {
      _wallet = _wallet.copyWith(
        eventBalance: _wallet.eventBalance - amount,
        heldBalance: _wallet.heldBalance + amount,
      );
    } else {
      _wallet = _wallet.copyWith(
        rewardBalance: _wallet.rewardBalance - amount,
        heldBalance: _wallet.heldBalance + amount,
      );
    }

    final txCode = _nextSequentialCode('WD');
    final now = DateTime.now();
    _withdrawRequests.insert(
      0,
      WithdrawRequest(
        txCode: txCode,
        packageName: currentPackage?.name ?? 'Gratis',
        sourceCategory: sourceCategory,
        amount: amount,
        destinationInfo: destinationInfo.trim(),
        status: 'Pending',
        weekKey: AppFormatters.weekKey(now),
        createdAt: now,
      ),
    );

    _transactions.insert(
      0,
      WalletTransaction(
        txCode: _nextSequentialCode('TRX'),
        category: 'withdraw',
        amount: amount,
        direction: 'debit',
        status: 'Pending',
        description: 'Penarikan Simulasi $txCode ($sourceCategory - DEMO)',
        createdAt: now,
      ),
    );

    await _persist();
    notifyListeners();
    return null;
  }

  // ==================== EVENT BERJANGKA (MINGGUAN & BULANAN) ====================

  double resolveEventBonusPercent(String periodType, int amount) {
    final tiers = List<EventTierRule>.from(_eventTiers[periodType] ?? const [])
      ..sort((a, b) => a.minDeposit.compareTo(b.minDeposit));
    var percent = 0.0;
    for (final t in tiers) {
      if (amount >= t.minDeposit) {
        percent = t.bonusPercent;
      }
    }
    return percent;
  }

  Future<String?> joinEvent({
    required String eventId,
    required int amount,
    required String sourceCategory,
  }) async {
    if (_isServerSynced) {
      final apiRes = await _apiRequest('event/join', method: 'POST', body: {
        'event_id': eventId,
        'amount': amount,
        'source_category': sourceCategory,
      });
      if (apiRes != null) {
        if (apiRes['ok'] == true) {
          await _tryRefreshBootstrapFromApi();
          return null;
        }
        return apiRes['error'] as String? ?? 'Gagal mengikuti event.';
      }
    }

    final evtIdx = _eventPrograms.indexWhere((e) => e.id == eventId);
    if (evtIdx == -1) return 'Program event tidak ditemukan.';
    final evt = _eventPrograms[evtIdx];
    if (amount < evt.minDeposit) {
      return 'Minimal deposit event adalah ${AppFormatters.rupiah(evt.minDeposit)}.';
    }

    final bonusPercent = resolveEventBonusPercent(evt.periodType, amount);
    if (bonusPercent <= 0) {
      return 'Nominal belum memenuhi tier minimal event.';
    }
    final bonusAmount = (amount * (bonusPercent / 100)).round();

    if (sourceCategory == 'event') {
      if (_wallet.eventBalance < amount) return 'Saldo Event tidak mencukupi.';
      _wallet = _wallet.copyWith(eventBalance: _wallet.eventBalance - amount);
    } else {
      if (_wallet.depositBalance < amount) {
        return 'Saldo Deposit DEMO tidak cukup. Lakukan Deposit QRIS Demo terlebih dahulu.';
      }
      _wallet = _wallet.copyWith(depositBalance: _wallet.depositBalance - amount);
    }

    _eventPrograms[evtIdx] = evt.copyWith(
      totalPool: evt.totalPool + amount,
      participantCount: evt.participantCount + 1,
    );

    final now = DateTime.now();
    final txCode = _nextSequentialCode('EVT');
    _eventParticipations.insert(
      0,
      EventParticipation(
        txCode: txCode,
        eventId: evt.id,
        eventTitle: evt.title,
        periodType: evt.periodType,
        principalAmount: amount,
        bonusPercent: bonusPercent,
        bonusAmount: bonusAmount,
        status: 'active',
        maturityAt: now.add(Duration(days: evt.durationDays)),
        createdAt: now,
      ),
    );

    _transactions.insert(
      0,
      WalletTransaction(
        txCode: _nextSequentialCode('TRX'),
        category: 'event',
        amount: amount,
        direction: 'debit',
        status: 'Completed',
        description: 'Ikut ${evt.title} (+${bonusPercent.toStringAsFixed(0)}% Simulasi - DEMO)',
        createdAt: now,
      ),
    );

    await _persist();
    notifyListeners();
    return null;
  }

  Future<String?> simulateEventMaturity(String txCode) async {
    if (_isServerSynced) {
      final apiRes = await _apiRequest('event/simulate-mature', method: 'POST', body: {'tx_code': txCode});
      if (apiRes != null) {
        if (apiRes['ok'] == true) {
          await _tryRefreshBootstrapFromApi();
          return null;
        }
        return apiRes['error'] as String? ?? 'Gagal simulasi jatuh tempo.';
      }
    }

    final idx = _eventParticipations.indexWhere((p) => p.txCode == txCode);
    if (idx == -1) return 'Partisipasi tidak ditemukan.';
    final part = _eventParticipations[idx];
    if (part.status == 'matured') return 'Sudah jatuh tempo sebelumnya.';

    final totalReturn = part.totalReturn;
    _eventParticipations[idx] = part.copyWith(status: 'matured');
    _wallet = _wallet.copyWith(eventBalance: _wallet.eventBalance + totalReturn);

    _transactions.insert(
      0,
      WalletTransaction(
        txCode: _nextSequentialCode('EVR'),
        category: 'event',
        amount: totalReturn,
        direction: 'credit',
        status: 'Completed',
        description:
            'Jatuh Tempo Simulasi ${part.eventTitle} (+${part.bonusPercent.toStringAsFixed(0)}% Anggaran Promosi DEMO)',
        createdAt: DateTime.now(),
      ),
    );

    await _persist();
    notifyListeners();
    return null;
  }

  // ==================== PERSISTENCE ====================

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    final map = {
      'authToken': _authToken,
      'currentUser': _currentUser?.toJson(),
      'registeredUsers': _registeredUsers.map((e) => e.toJson()).toList(),
      'packages': _packages.map((e) => e.toJson()).toList(),
      'activeMembership': _activeMembership?.toJson(),
      'wallet': _wallet.toJson(),
      'transactions': _transactions.map((e) => e.toJson()).toList(),
      'missionHistory': _missionHistory.map((e) => e.toJson()).toList(),
      'qrisDeposits': _qrisDeposits.map((e) => e.toJson()).toList(),
      'withdrawRequests': _withdrawRequests.map((e) => e.toJson()).toList(),
      'eventPrograms': _eventPrograms.map((e) => e.toJson()).toList(),
      'eventParticipations': _eventParticipations.map((e) => e.toJson()).toList(),
      'referralBonuses': _referralBonuses.map((e) => e.toJson()).toList(),
      'announcements': _announcements.map((e) => e.toJson()).toList(),
      'soundEnabled': _soundEnabled,
    };
    await prefs.setString(_storageKey, jsonEncode(map));
  }

  void _loadFromJson(Map<String, dynamic> map) {
    _authToken = map['authToken'] as String?;
    _currentUser = map['currentUser'] != null
        ? UserProfile.fromJson(map['currentUser'] as Map<String, dynamic>)
        : null;

    _registeredUsers
      ..clear()
      ..addAll(((map['registeredUsers'] as List<dynamic>?) ?? [])
          .map((e) => UserProfile.fromJson(e as Map<String, dynamic>)));

    _packages = ((map['packages'] as List<dynamic>?) ?? [])
        .map((e) => MembershipPackage.fromJson(e as Map<String, dynamic>))
        .toList();

    _activeMembership = map['activeMembership'] != null
        ? UserMembership.fromJson(map['activeMembership'] as Map<String, dynamic>)
        : null;

    if (map['wallet'] != null) {
      _wallet = WalletModel.fromJson(map['wallet'] as Map<String, dynamic>);
    }

    _transactions
      ..clear()
      ..addAll(((map['transactions'] as List<dynamic>?) ?? [])
          .map((e) => WalletTransaction.fromJson(e as Map<String, dynamic>)));

    _missionHistory
      ..clear()
      ..addAll(((map['missionHistory'] as List<dynamic>?) ?? [])
          .map((e) => DailyMissionRecord.fromJson(e as Map<String, dynamic>)));

    _qrisDeposits
      ..clear()
      ..addAll(((map['qrisDeposits'] as List<dynamic>?) ?? [])
          .map((e) => QrisDeposit.fromJson(e as Map<String, dynamic>)));

    _withdrawRequests
      ..clear()
      ..addAll(((map['withdrawRequests'] as List<dynamic>?) ?? [])
          .map((e) => WithdrawRequest.fromJson(e as Map<String, dynamic>)));

    _eventPrograms
      ..clear()
      ..addAll(((map['eventPrograms'] as List<dynamic>?) ?? [])
          .map((e) => EventProgram.fromJson(e as Map<String, dynamic>)));

    _eventParticipations
      ..clear()
      ..addAll(((map['eventParticipations'] as List<dynamic>?) ?? [])
          .map((e) => EventParticipation.fromJson(e as Map<String, dynamic>)));

    _referralBonuses
      ..clear()
      ..addAll(((map['referralBonuses'] as List<dynamic>?) ?? [])
          .map((e) => ReferralBonusRecord.fromJson(e as Map<String, dynamic>)));

    _announcements
      ..clear()
      ..addAll(((map['announcements'] as List<dynamic>?) ?? [])
          .map((e) => AppAnnouncement.fromJson(e as Map<String, dynamic>)));

    _soundEnabled = map['soundEnabled'] as bool? ?? true;
  }

  Future<void> resetAllDemoData() async {
    _seedInitialDemoData();
    _currentUser = _registeredUsers.last;
    _authToken = null;
    _isServerSynced = false;
    _ensureTodayMissionExists();
    await _persist();
    notifyListeners();
  }
}
