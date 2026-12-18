import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../services/app_repository.dart';
import '../../widgets/common_widgets.dart';

class _FloatingCoin {
  final int id;
  final double offsetX;
  final double startY;
  _FloatingCoin({required this.id, required this.offsetX, required this.startY});
}

class MissionTab extends StatefulWidget {
  final AppStateNotifier state;

  const MissionTab({super.key, required this.state});

  @override
  State<MissionTab> createState() => _MissionTabState();
}

class _MissionTabState extends State<MissionTab> with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  final List<_FloatingCoin> _coins = [];
  final Random _rng = Random();
  int _coinCounter = 0;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 110),
      lowerBound: 0.92,
      upperBound: 1.0,
      value: 1.0,
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _onPointerTap(PointerDownEvent event) async {
    final mission = widget.state.todayMission;
    if (mission.isClaimed) {
      showAppToast(context, 'Misi hari ini sudah selesai dan diklaim. Kembali besok ya!');
      return;
    }
    if (mission.isTargetReached) {
      showAppToast(context, 'Target 100 tap sudah tercapai! Tekan tombol Klaim Reward di bawah.');
      return;
    }

    // Cek sentuhan berada di dalam radius lingkaran (204x204 -> r=102)
    final dx = event.localPosition.dx - 102;
    final dy = event.localPosition.dy - 102;
    if (dx * dx + dy * dy > 102 * 102) return;

    if (!_pulseController.isAnimating) {
      _pulseController.reverse().then((_) {
        if (mounted) _pulseController.forward();
      });
    }

    if (widget.state.soundEnabled) {
      SystemSound.play(SystemSoundType.click);
      HapticFeedback.lightImpact();
    }

    final coinId = ++_coinCounter;
    setState(() {
      _coins.add(
        _FloatingCoin(
          id: coinId,
          offsetX: (dx * 0.65).clamp(-85.0, 85.0) + (_rng.nextDouble() - 0.5) * 24,
          startY: (dy * 0.35).clamp(-35.0, 35.0),
        ),
      );
    });

    Future.delayed(const Duration(milliseconds: 650), () {
      if (mounted) {
        setState(() => _coins.removeWhere((c) => c.id == coinId));
      }
    });

    await widget.state.incrementTap();
  }

  Future<void> _claimReward() async {
    final err = await widget.state.claimTodayMission();
    if (!mounted) return;
    if (err != null) {
      showAppToast(context, err, isError: true);
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Row(
          children: [
            Icon(Icons.verified_rounded, color: AppColors.gold, size: 28),
            SizedBox(width: 8),
            Text('Misi Harian Selesai!'),
          ],
        ),
        content: Text(
          'Selamat! Reward simulasi ${AppFormatters.rupiah(widget.state.currentDailyReward)} telah masuk ke Saldo Reward Anda (Mode DEMO). Misi akan otomatis diperbarui besok.',
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Mantap'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mission = widget.state.todayMission;
    final pkg = widget.state.currentPackage;
    final history = widget.state.missionHistory.reversed.toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 108),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Daily Tap Mission',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
                Text(
                  'Ketuk koin 100x — mendukung Multi-Tap beberapa jari sekaligus',
                  style: TextStyle(fontSize: 12.5, color: AppColors.textMuted),
                ),
              ],
            ),
            Row(
              children: [
                IconButton(
                  onPressed: () => widget.state.toggleSound(!widget.state.soundEnabled),
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.white,
                    side: const BorderSide(color: AppColors.border),
                  ),
                  icon: Icon(
                    widget.state.soundEnabled
                        ? Icons.volume_up_rounded
                        : Icons.volume_off_rounded,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 6),
                const DemoBadge(label: 'DEMO'),
              ],
            ),
          ],
        ),
        const SizedBox(height: 14),

        // INFO RINGKAS PAKET & STREAK
        Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Reward Harian', style: TextStyle(fontSize: 11.5, color: AppColors.textMuted)),
                    const SizedBox(height: 4),
                    Text(
                      AppFormatters.rupiah(mission.rewardAmount),
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.primary),
                    ),
                    Text(
                      pkg != null ? 'Paket ${pkg.name}' : 'Gratis (Maks Rp500)',
                      style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Streak Harian', style: TextStyle(fontSize: 11.5, color: AppColors.textMuted)),
                    const SizedBox(height: 4),
                    Text(
                      '${mission.streakCount} Hari',
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.gold),
                    ),
                    const Text('Konsistensi misi', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // LINGKARAN TAP UTAMA + PARTIKEL KOIN
        Container(
          padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 18),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              Text(
                '${AppFormatters.number(mission.tapCount)} / ${AppFormatters.number(mission.targetTaps)} Tap',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: mission.progress,
                  minHeight: 12,
                  backgroundColor: AppColors.surface,
                  valueColor: const AlwaysStoppedAnimation<Color>(AppColors.gold),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 240,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    ScaleTransition(
                      scale: _pulseController,
                      child: Listener(
                        behavior: HitTestBehavior.opaque,
                        onPointerDown: _onPointerTap,
                        child: Container(
                          width: 204,
                          height: 204,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const RadialGradient(
                              colors: [AppColors.primaryLight, AppColors.primary],
                            ),
                            border: Border.all(color: AppColors.gold, width: 6),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primary.withValues(alpha: 0.25),
                                blurRadius: 28,
                                offset: const Offset(0, 12),
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                mission.isClaimed
                                    ? Icons.check_circle_rounded
                                    : Icons.monetization_on_rounded,
                                size: 68,
                                color: AppColors.gold,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                mission.isClaimed
                                    ? 'SUDAH DIKLAIM'
                                    : (mission.isTargetReached ? 'TARGET TERCAPAI' : 'MULTI-TAP KOIN'),
                                style: const TextStyle(
                                  color: AppColors.white,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    ..._coins.map(
                      (coin) => TweenAnimationBuilder<double>(
                        key: ValueKey(coin.id),
                        tween: Tween(begin: 0, end: -90),
                        duration: const Duration(milliseconds: 620),
                        builder: (context, dy, child) {
                          final opacity = (1 - (dy.abs() / 90)).clamp(0.0, 1.0);
                          return Transform.translate(
                            offset: Offset(coin.offsetX, dy - 30),
                            child: Opacity(opacity: opacity, child: child),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.gold,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            '+1 Koin',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 12,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: (!mission.isTargetReached || mission.isClaimed) ? null : _claimReward,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: mission.isClaimed ? AppColors.surface : AppColors.gold,
                    foregroundColor: AppColors.primary,
                  ),
                  icon: Icon(
                    mission.isClaimed ? Icons.lock_rounded : Icons.card_giftcard_rounded,
                  ),
                  label: Text(
                    mission.isClaimed
                        ? 'Reward Hari Ini Sudah Diklaim'
                        : (mission.isTargetReached
                            ? 'Klaim Reward ${AppFormatters.rupiah(mission.rewardAmount)}'
                            : 'Butuh ${AppFormatters.number(mission.targetTaps - mission.tapCount)} Tap Lagi'),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Riwayat Misi Harian',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
        ),
        const SizedBox(height: 10),
        ...history.map(
          (m) => Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(m.missionDate, style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(
                      '${AppFormatters.number(m.tapCount)} / ${AppFormatters.number(m.targetTaps)} tap',
                      style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      AppFormatters.rupiah(m.rewardAmount),
                      style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary),
                    ),
                    const SizedBox(height: 4),
                    StatusPill(status: m.isClaimed ? 'Completed' : 'Pending'),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
