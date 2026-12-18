import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/app_models.dart';
import '../../services/app_repository.dart';
import '../../widgets/common_widgets.dart';
import '../wallet/deposit_qris_screen.dart';

class PackagesScreen extends StatelessWidget {
  final AppStateNotifier state;

  const PackagesScreen({super.key, required this.state});

  Future<void> _confirmPurchase(BuildContext context, MembershipPackage pkg) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text('Aktivasi Paket ${pkg.name} (DEMO)'),
        content: Text(
          'Harga simulasi: ${AppFormatters.rupiah(pkg.price)}\n'
          'Masa aktif: ${pkg.durationDays} hari (1 tahun)\n'
          'Reward harian simulasi: ${AppFormatters.rupiah(pkg.dailyReward)}/hari\n'
          'Jadwal withdraw: ${AppFormatters.dayName(pkg.withdrawDay)}\n\n'
          'Catatan: Paket ini adalah simulasi DEMO dan tidak menjanjikan keuntungan finansial yang dijamin.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Aktifkan Sekarang'),
          ),
        ],
      ),
    );

    if (confirm != true || !context.mounted) return;
    final err = await state.purchasePackage(pkg);
    if (!context.mounted) return;

    if (err != null) {
      showAppToast(context, err, isError: true);
      if (err.contains('Saldo Deposit DEMO belum cukup')) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => DepositQrisScreen(state: state, presetAmount: pkg.price),
          ),
        );
      }
    } else {
      showAppToast(context, 'Paket ${pkg.name} berhasil diaktifkan selama ${pkg.durationDays} hari!');
    }
  }

  @override
  Widget build(BuildContext context) {
    final activePkg = state.activeMembership;

    return Scaffold(
      appBar: AppBar(
        title: const Text('5 Paket Keanggotaan'),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: Center(child: DemoBadge(label: 'DEMO')),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.mintSoft,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Saldo Deposit DEMO Anda: ${AppFormatters.rupiah(state.wallet.depositBalance)}',
                  style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Ketentuan: Maksimal 1 paket aktif per akun. Masa aktif seluruh paket adalah 1 tahun (365 hari). Tidak menjanjikan keuntungan finansial yang dijamin.',
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ...state.packages.map((pkg) {
            final isOwned = activePkg != null && activePkg.isActive && activePkg.packageId == pkg.id;
            return Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: pkg.isPopular ? AppColors.primary : AppColors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: pkg.isPopular ? AppColors.gold : AppColors.border,
                  width: pkg.isPopular ? 2 : 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        pkg.name,
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                          color: pkg.isPopular ? AppColors.white : AppColors.textDark,
                        ),
                      ),
                      if (pkg.isPopular)
                        const DemoBadge(label: 'PALING POPULER', dark: true)
                      else if (isOwned)
                        const DemoBadge(label: 'PAKET AKTIF'),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    AppFormatters.rupiah(pkg.price),
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: pkg.isPopular ? AppColors.gold : AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    pkg.description,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: pkg.isPopular ? Colors.white70 : AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: pkg.isPopular
                          ? Colors.white.withValues(alpha: 0.1)
                          : AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Kalkulasi Estimasi Reward Simulasi (DEMO)',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: pkg.isPopular ? AppColors.gold : AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: _CalcCell(
                                label: 'Per Hari',
                                value: AppFormatters.rupiah(pkg.dailyReward),
                                dark: pkg.isPopular,
                              ),
                            ),
                            Expanded(
                              child: _CalcCell(
                                label: 'Per Minggu (7h)',
                                value: AppFormatters.rupiah(pkg.dailyReward * 7),
                                dark: pkg.isPopular,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: _CalcCell(
                                label: 'Per Bulan (30h)',
                                value: AppFormatters.rupiah(pkg.dailyReward * 30),
                                dark: pkg.isPopular,
                              ),
                            ),
                            Expanded(
                              child: _CalcCell(
                                label: 'Per Tahun (365h)',
                                value: AppFormatters.rupiah(pkg.dailyReward * pkg.durationDays),
                                dark: pkg.isPopular,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Simulasi jika misi ${pkg.dailyTapTarget} tap diselesaikan tiap hari (tidak dijamin).',
                          style: TextStyle(
                            fontSize: 10.5,
                            color: pkg.isPopular ? Colors.white60 : AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _ChipInfo(
                        text: 'Reward ${AppFormatters.rupiah(pkg.dailyReward)}/hari',
                        dark: pkg.isPopular,
                      ),
                      _ChipInfo(
                        text: 'Aktif ${pkg.durationDays} Hari (1 Tahun)',
                        dark: pkg.isPopular,
                      ),
                      _ChipInfo(
                        text: pkg.id == 'diamond'
                            ? 'Tarik: Khusus Admin (${AppFormatters.dayName(state.withdrawRules.diamondDay)})'
                            : 'Tarik: ${AppFormatters.dayName(pkg.withdrawDay)}',
                        dark: pkg.isPopular,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isOwned ? null : () => _confirmPurchase(context, pkg),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: pkg.isPopular ? AppColors.gold : AppColors.primary,
                        foregroundColor: pkg.isPopular ? AppColors.primary : AppColors.white,
                      ),
                      child: Text(isOwned ? 'Sedang Aktif' : 'Pilih Paket ${pkg.name}'),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _CalcCell extends StatelessWidget {
  final String label;
  final String value;
  final bool dark;

  const _CalcCell({required this.label, required this.value, required this.dark});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            color: dark ? Colors.white70 : AppColors.textMuted,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            color: dark ? AppColors.white : AppColors.primary,
          ),
        ),
      ],
    );
  }
}

class _ChipInfo extends StatelessWidget {
  final String text;
  final bool dark;

  const _ChipInfo({required this.text, required this.dark});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: dark ? Colors.white.withValues(alpha: 0.14) : AppColors.surface,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: dark ? AppColors.white : AppColors.textDark,
        ),
      ),
    );
  }
}
