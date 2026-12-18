import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../services/app_repository.dart';
import '../../widgets/common_widgets.dart';

class WithdrawScreen extends StatefulWidget {
  final AppStateNotifier state;

  const WithdrawScreen({super.key, required this.state});

  @override
  State<WithdrawScreen> createState() => _WithdrawScreenState();
}

class _WithdrawScreenState extends State<WithdrawScreen> {
  String _sourceCategory = 'reward';
  final _amountCtrl = TextEditingController();
  final _destCtrl = TextEditingController(text: 'DANA Demo - 081234567890');
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _amountCtrl.dispose();
    _destCtrl.dispose();
    super.dispose();
  }

  String _formatDuration(Duration d) {
    if (d <= Duration.zero) return 'Terbuka Hari Ini';
    final days = d.inDays;
    final hours = d.inHours % 24;
    final mins = d.inMinutes % 60;
    final secs = d.inSeconds % 60;
    return '${days}h ${hours.toString().padLeft(2, '0')}j ${mins.toString().padLeft(2, '0')}m ${secs.toString().padLeft(2, '0')}d';
  }

  Future<void> _submitWithdraw() async {
    final amount = int.tryParse(_amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    final err = await widget.state.submitWithdraw(
      sourceCategory: _sourceCategory,
      amount: amount,
      destinationInfo: _destCtrl.text,
    );
    if (!mounted) return;
    if (err != null) {
      showAppToast(context, err, isError: true);
    } else {
      _amountCtrl.clear();
      showAppToast(context, 'Permintaan penarikan simulasi (Pending) berhasil dikirim!');
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final pkgName = state.currentPackage?.name ?? 'Pengguna Gratis';
    final eligibleDayName = AppFormatters.dayName(state.eligibleWithdrawWeekday);
    final isOpenToday = state.isTodayEligibleForWithdraw;
    final countdown = state.timeUntilNextWithdrawWindow();
    final rules = state.withdrawRules;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Withdraw Simulasi'),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: Center(child: DemoBadge()),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Jadwal Anda ($pkgName): Setiap $eligibleDayName',
                  style: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  isOpenToday ? 'PENARIKAN TERBUKA HARI INI' : 'Countdown Menuju Jadwal Penarikan',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 4),
                Text(
                  _formatDuration(countdown),
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Batas: 1x/minggu • Min ${AppFormatters.rupiah(rules.minAmount)} • Maks ${AppFormatters.rupiah(rules.maxAmount)} • Mode DEMO (tidak mengirim uang sungguhan)',
                  style: const TextStyle(color: Colors.white70, fontSize: 11.5),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // FORM WITHDRAW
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
                const Text(
                  'Ajukan Penarikan Simulasi',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: Text('Reward (${AppFormatters.rupiah(state.wallet.rewardBalance)})'),
                      selected: _sourceCategory == 'reward',
                      selectedColor: AppColors.primary,
                      labelStyle: TextStyle(
                        fontSize: 11.5,
                        color: _sourceCategory == 'reward' ? AppColors.white : AppColors.textDark,
                      ),
                      onSelected: (_) => setState(() => _sourceCategory = 'reward'),
                    ),
                    ChoiceChip(
                      label: Text('Referral (${AppFormatters.rupiah(state.wallet.referralBalance)})'),
                      selected: _sourceCategory == 'referral',
                      selectedColor: AppColors.primary,
                      labelStyle: TextStyle(
                        fontSize: 11.5,
                        color: _sourceCategory == 'referral' ? AppColors.white : AppColors.textDark,
                      ),
                      onSelected: (_) => setState(() => _sourceCategory = 'referral'),
                    ),
                    ChoiceChip(
                      label: Text('Saldo Event (${AppFormatters.rupiah(state.wallet.eventBalance)})'),
                      selected: _sourceCategory == 'event',
                      selectedColor: AppColors.primary,
                      labelStyle: TextStyle(
                        fontSize: 11.5,
                        color: _sourceCategory == 'event' ? AppColors.white : AppColors.textDark,
                      ),
                      onSelected: (_) => setState(() => _sourceCategory = 'event'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Nominal Penarikan (Rp)',
                    prefixText: 'Rp ',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _destCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Tujuan Pencairan Simulasi',
                    hintText: 'Contoh: BCA / DANA Demo',
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: (!isOpenToday || state.hasWithdrawnThisWeek) ? null : _submitWithdraw,
                    child: Text(
                      state.hasWithdrawnThisWeek
                          ? 'Kuota Penarikan Minggu Ini Terpakai (1x/Minggu)'
                          : (isOpenToday
                              ? 'Ajukan Penarikan Simulasi'
                              : 'Hanya Tersedia Hari $eligibleDayName'),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // TABEL JADWAL PENARIKAN
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Jadwal Penarikan Mingguan per Paket',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                _ScheduleRow('Senin', 'Pengguna Tanpa Paket (Gratis)'),
                _ScheduleRow('Selasa', 'Bronze'),
                _ScheduleRow('Rabu', 'Silver'),
                _ScheduleRow('Kamis', 'Gold'),
                _ScheduleRow('Jumat', 'Platinum'),
                _ScheduleRow('Khusus Admin', 'Diamond (${AppFormatters.dayName(rules.diamondDay)})'),
                _ScheduleRow('Sabtu & Minggu', 'Tidak ada penarikan'),
              ],
            ),
          ),
          const SizedBox(height: 16),

          const Text(
            'Riwayat Permintaan Penarikan',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          ),
          const SizedBox(height: 10),
          if (state.withdrawRequests.isEmpty)
            const Text('Belum ada permintaan penarikan.', style: TextStyle(color: AppColors.textMuted))
          else
            ...state.withdrawRequests.map(
              (w) => Container(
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
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${w.txCode} (${w.sourceCategory})', style: const TextStyle(fontWeight: FontWeight.w700)),
                          Text(
                            '${w.destinationInfo} • ${AppFormatters.dateTime(w.createdAt)}',
                            style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(AppFormatters.rupiah(w.amount), style: const TextStyle(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 4),
                        StatusPill(status: w.status),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ScheduleRow extends StatelessWidget {
  final String day;
  final String tier;

  const _ScheduleRow(this.day, this.tier);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(day, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
          Text(tier, style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
        ],
      ),
    );
  }
}
