import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../services/app_repository.dart';
import '../../widgets/common_widgets.dart';
import '../membership/packages_screen.dart';
import '../wallet/deposit_qris_screen.dart';
import '../wallet/withdraw_screen.dart';

class HomeTab extends StatelessWidget {
  final AppStateNotifier state;
  final ValueChanged<int> onSwitchTab;

  const HomeTab({
    super.key,
    required this.state,
    required this.onSwitchTab,
  });

  void _openNotifications(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Notifikasi & Pengumuman',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
                DemoBadge(),
              ],
            ),
            const SizedBox(height: 14),
            ...state.announcements.map(
              (a) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(a.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(a.body, style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = state.currentUser!;
    final mission = state.todayMission;
    final pkg = state.currentPackage;
    final wallet = state.wallet;
    final topEvent = state.eventPrograms.isNotEmpty ? state.eventPrograms.first : null;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 108),
      children: [
        // HEADER: Logo, Nama Pengguna, Notifikasi, Foto Profil
        Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.touch_app_rounded, color: AppColors.gold, size: 22),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        AppConfig.appName,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const DemoBadge(label: 'DEMO'),
                    ],
                  ),
                  Text(
                    'Halo, ${user.fullName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: () => _openNotifications(context),
              style: IconButton.styleFrom(
                backgroundColor: AppColors.white,
                side: const BorderSide(color: AppColors.border),
              ),
              icon: const Icon(Icons.notifications_none_rounded, color: AppColors.primary),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () => onSwitchTab(4),
              child: CircleAvatar(
                radius: 21,
                backgroundColor: AppColors.primary,
                child: Text(
                  user.avatarInitials,
                  style: const TextStyle(
                    color: AppColors.gold,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // KARTU SALDO UTAMA
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.22),
                blurRadius: 22,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Total Saldo Tersedia (DEMO)',
                    style: TextStyle(color: Colors.white70, fontSize: 12.5),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      pkg != null ? 'Paket ${pkg.name}' : 'Pengguna Gratis',
                      style: const TextStyle(
                        color: AppColors.gold,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                AppFormatters.rupiah(wallet.totalAvailableBalance),
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Siap ditarik (Reward + Referral + Event): ${AppFormatters.rupiah(wallet.withdrawableBalance)}',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => DepositQrisScreen(state: state)),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.gold,
                        foregroundColor: AppColors.primary,
                      ),
                      icon: const Icon(Icons.qr_code_2_rounded, size: 19),
                      label: const Text('Deposit'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => WithdrawScreen(state: state)),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.white,
                        foregroundColor: AppColors.primary,
                      ),
                      icon: const Icon(Icons.outbox_rounded, size: 19),
                      label: const Text('Withdraw'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // KARTU DAILY TAP MISSION
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.touch_app_rounded, color: AppColors.primary, size: 20),
                      SizedBox(width: 8),
                      Text(
                        'Daily Tap Mission',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.goldSoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Reward ${AppFormatters.rupiah(mission.rewardAmount)}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF7C5E08),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: mission.progress,
                  minHeight: 10,
                  backgroundColor: AppColors.surface,
                  valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Progress: ${AppFormatters.number(mission.tapCount)} / ${AppFormatters.number(mission.targetTaps)} tap',
                    style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted),
                  ),
                  ElevatedButton(
                    onPressed: () => onSwitchTab(1),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    ),
                    child: Text(mission.isClaimed ? 'Selesai' : 'Mulai Misi'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // GRID 2 KOLOM: PAKET KEANGGOTAAN & EVENT SIMULASI
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => PackagesScreen(state: state)),
                ),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.workspace_premium_rounded, color: AppColors.gold, size: 24),
                      const SizedBox(height: 10),
                      const Text(
                        'Paket Keanggotaan',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        pkg != null
                            ? '${pkg.name} • ${state.activeMembership!.remainingDays} hari tersisa'
                            : 'Lihat 5 paket (1 tahun)',
                        style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: GestureDetector(
                onTap: () => onSwitchTab(3),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.event_available_rounded, color: AppColors.primary, size: 24),
                      const SizedBox(height: 10),
                      const Text(
                        'Event Simulasi',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        topEvent != null
                            ? 'Pool ${AppFormatters.rupiah(topEvent.totalPool)} (${topEvent.durationDays}h)'
                            : 'Mingguan & 1 Bulan',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // REFERRAL PROGRAM CARD
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.mintSoft,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              const Icon(Icons.card_giftcard_rounded, color: AppColors.primary, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kode Referral: ${user.referralCode}',
                      style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary),
                    ),
                    const Text(
                      'Bonus promosi 30% (1x pembelian paket teman, sumber anggaran operator)',
                      style: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: user.referralCode));
                  showAppToast(context, 'Kode referral ${user.referralCode} disalin!');
                },
                icon: const Icon(Icons.copy_rounded, color: AppColors.primary),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // RIWAYAT TRANSAKSI TERBARU
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Riwayat Transaksi Terbaru',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
            TextButton(
              onPressed: () => onSwitchTab(2),
              child: const Text('Lihat Semua'),
            ),
          ],
        ),
        if (state.transactions.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Text(
              'Belum ada transaksi simulasi.',
              style: TextStyle(color: AppColors.textMuted),
            ),
          )
        else
          ...state.transactions.take(3).map(
                (tx) => Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(tx.description, style: const TextStyle(fontWeight: FontWeight.w600)),
                            const SizedBox(height: 3),
                            Text(
                              '${tx.txCode} • ${AppFormatters.dateTime(tx.createdAt)}',
                              style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${tx.direction == 'credit' ? '+' : '-'}${AppFormatters.rupiah(tx.amount)}',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: tx.direction == 'credit' ? AppColors.success : AppColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 4),
                          StatusPill(status: tx.status),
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
