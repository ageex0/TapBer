import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/app_models.dart';
import '../../services/app_repository.dart';
import '../../widgets/common_widgets.dart';
import '../wallet/deposit_qris_screen.dart';

class EventTab extends StatefulWidget {
  final AppStateNotifier state;

  const EventTab({super.key, required this.state});

  @override
  State<EventTab> createState() => _EventTabState();
}

class _EventTabState extends State<EventTab> {
  String _periodFilter = 'all';

  Future<void> _openJoinEventDialog(EventProgram evt) async {
    final amountCtrl = TextEditingController(text: evt.minDeposit.toString());
    String source = widget.state.wallet.depositBalance >= evt.minDeposit
        ? 'deposit'
        : (widget.state.wallet.eventBalance >= evt.minDeposit ? 'event' : 'deposit');

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final parsedAmount = int.tryParse(amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
          final bonusPct = widget.state.resolveEventBonusPercent(evt.periodType, parsedAmount);
          final bonusEst = (parsedAmount * (bonusPct / 100)).round();

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
            title: const Text('Ikut Event Simulasi (DEMO)'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(evt.title, style: const TextStyle(fontWeight: FontWeight.w800)),
                  Text(
                    'Durasi: ${evt.durationDays} hari (${evt.periodType == 'weekly' ? 'Mingguan' : 'Bulanan'})',
                    style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: source,
                    decoration: const InputDecoration(labelText: 'Sumber Saldo'),
                    items: [
                      DropdownMenuItem(
                        value: 'deposit',
                        child: Text('Saldo Deposit (${AppFormatters.rupiah(widget.state.wallet.depositBalance)})'),
                      ),
                      DropdownMenuItem(
                        value: 'event',
                        child: Text('Saldo Event (${AppFormatters.rupiah(widget.state.wallet.eventBalance)})'),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) setModalState(() => source = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: amountCtrl,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setModalState(() {}),
                    decoration: InputDecoration(
                      labelText: 'Nominal Deposit Event (Min ${AppFormatters.rupiah(evt.minDeposit)})',
                      prefixText: 'Rp ',
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [50000, 250000, 1000000]
                        .map(
                          (preset) => ActionChip(
                            label: Text(AppFormatters.rupiah(preset)),
                            onPressed: () {
                              amountCtrl.text = preset.toString();
                              setModalState(() {});
                            },
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.mintSoft,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tier Bonus Terpilih: +${bonusPct.toStringAsFixed(0)}%',
                          style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary),
                        ),
                        Text(
                          'Estimasi Bonus Simulasi: ${AppFormatters.rupiah(bonusEst)}',
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                        ),
                        Text(
                          'Total Kembali Simulasi: ${AppFormatters.rupiah(parsedAmount + bonusEst)}',
                          style: const TextStyle(fontSize: 12.5, color: AppColors.success, fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Disclaimer: Simulasi DEMO bersumber dari anggaran promosi operator, bukan produk investasi resmi dan tidak menjamin keuntungan riil.',
                    style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
              ElevatedButton(
                onPressed: () async {
                  final err = await widget.state.joinEvent(
                    eventId: evt.id,
                    amount: parsedAmount,
                    sourceCategory: source,
                  );
                  if (!ctx.mounted) return;
                  if (err != null) {
                    showAppToast(context, err, isError: true);
                    if (err.contains('Saldo Deposit DEMO tidak cukup')) {
                      Navigator.pop(ctx);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => DepositQrisScreen(state: widget.state, presetAmount: parsedAmount),
                        ),
                      );
                    }
                  } else {
                    Navigator.pop(ctx);
                    showAppToast(
                      context,
                      'Berhasil ikut ${evt.title} (+${bonusPct.toStringAsFixed(0)}% Simulasi DEMO)!',
                    );
                  }
                },
                child: const Text('Ikut Event'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final events = widget.state.eventPrograms.where((e) {
      if (_periodFilter == 'all') return true;
      return e.periodType == _periodFilter;
    }).toList();

    final weeklyTiers = widget.state.eventTiers['weekly'] ?? const [];
    final monthlyTiers = widget.state.eventTiers['monthly'] ?? const [];

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 108),
      children: [
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'EVENT SIMULASI',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: 0.4),
            ),
            DemoBadge(label: 'EVENT DEMO'),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.goldSoft,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.gold.withValues(alpha: 0.45)),
          ),
          child: const Text(
            'Ketentuan Event (Mode DEMO): Semakin besar deposit partisipasi event, semakin tinggi persentase bonus simulasi yang diperoleh (Mingguan 7 hari & Bulanan 30 hari). Bonus berasal dari anggaran promosi operator dalam simulasi demo, bukan investasi resmi.',
            style: TextStyle(fontSize: 12, color: AppColors.textDark),
          ),
        ),
        const SizedBox(height: 12),

        // TABEL TIER PERSENTASE BERDASARKAN DEPOSIT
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
                'Skema Persentase Bonus Berdasarkan Deposit',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _TierColumn(title: 'Per Minggu (7h)', tiers: weeklyTiers),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _TierColumn(title: 'Per Bulan (30h)', tiers: monthlyTiers),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        Row(
          children: [
            _PeriodChip(
              label: 'Semua',
              selected: _periodFilter == 'all',
              onTap: () => setState(() => _periodFilter = 'all'),
            ),
            const SizedBox(width: 8),
            _PeriodChip(
              label: 'Mingguan',
              selected: _periodFilter == 'weekly',
              onTap: () => setState(() => _periodFilter = 'weekly'),
            ),
            const SizedBox(width: 8),
            _PeriodChip(
              label: '1 Bulan',
              selected: _periodFilter == 'monthly',
              onTap: () => setState(() => _periodFilter = 'monthly'),
            ),
          ],
        ),
        const SizedBox(height: 14),

        ...events.map(
          (evt) => Container(
            margin: const EdgeInsets.only(bottom: 14),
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
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.goldSoft,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        evt.periodType == 'weekly' ? 'Periode Mingguan (7 Hari)' : 'Periode 1 Bulan (30 Hari)',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF7C5E08),
                        ),
                      ),
                    ),
                    Text(
                      '${evt.participantCount} Peserta',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(evt.title, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(evt.description, style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted)),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Total Pool: ${AppFormatters.rupiah(evt.totalPool)}',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: AppColors.primary),
                    ),
                    Text(
                      'Min: ${AppFormatters.rupiah(evt.minDeposit)}',
                      style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => _openJoinEventDialog(evt),
                    child: const Text('Ikut Event Sekarang'),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Partisipasi Event Saya',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
        ),
        const SizedBox(height: 10),
        if (widget.state.eventParticipations.isEmpty)
          const Text('Anda belum mengikuti event.', style: TextStyle(color: AppColors.textMuted))
        else
          ...widget.state.eventParticipations.map(
            (p) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(p.eventTitle, style: const TextStyle(fontWeight: FontWeight.w700)),
                      ),
                      StatusPill(status: p.status == 'matured' ? 'Completed' : 'Pending'),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Deposit: ${AppFormatters.rupiah(p.principalAmount)} • Bonus +${p.bonusPercent.toStringAsFixed(0)}% (${AppFormatters.rupiah(p.bonusAmount)})',
                    style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Total Hasil Simulasi: ${AppFormatters.rupiah(p.totalReturn)} • Jatuh Tempo: ${AppFormatters.dateOnly(p.maturityAt)}',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary),
                  ),
                  if (p.status != 'matured') ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () async {
                          final err = await widget.state.simulateEventMaturity(p.txCode);
                          if (!context.mounted) return;
                          if (err != null) {
                            showAppToast(context, err, isError: true);
                          } else {
                            showAppToast(
                              context,
                              'Simulasi jatuh tempo selesai! ${AppFormatters.rupiah(p.totalReturn)} masuk ke Saldo Event.',
                            );
                          }
                        },
                        child: const Text('Simulasi Jatuh Tempo & Cairkan ke Saldo Event (DEMO)'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _TierColumn extends StatelessWidget {
  final String title;
  final List<EventTierRule> tiers;

  const _TierColumn({required this.title, required this.tiers});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: AppColors.primary)),
          const SizedBox(height: 6),
          ...tiers.map(
            (t) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('≥ ${AppFormatters.rupiah(t.minDeposit)}', style: const TextStyle(fontSize: 11)),
                  Text(
                    '+${t.bonusPercent.toStringAsFixed(0)}%',
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: AppColors.success),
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

class _PeriodChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _PeriodChip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: AppColors.primary,
      labelStyle: TextStyle(
        color: selected ? AppColors.white : AppColors.textDark,
        fontWeight: FontWeight.w600,
      ),
      onSelected: (_) => onTap(),
    );
  }
}
