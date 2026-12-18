import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/app_models.dart';
import '../../services/app_repository.dart';
import '../../widgets/common_widgets.dart';

class DepositQrisScreen extends StatefulWidget {
  final AppStateNotifier state;
  final int? presetAmount;

  const DepositQrisScreen({super.key, required this.state, this.presetAmount});

  @override
  State<DepositQrisScreen> createState() => _DepositQrisScreenState();
}

class _DepositQrisScreenState extends State<DepositQrisScreen> {
  static const _presets = [50000, 100000, 250000, 500000, 1000000];
  int? _selectedPreset = 50000;
  bool _isCustom = false;
  final _customCtrl = TextEditingController();

  QrisDeposit? _activeDeposit;
  bool _isVerifying = false;

  @override
  void initState() {
    super.initState();
    if (widget.presetAmount != null) {
      if (_presets.contains(widget.presetAmount)) {
        _selectedPreset = widget.presetAmount;
      } else {
        _isCustom = true;
        _selectedPreset = null;
        _customCtrl.text = widget.presetAmount.toString();
      }
    }
  }

  @override
  void dispose() {
    _customCtrl.dispose();
    super.dispose();
  }

  int get _chosenAmount {
    if (_isCustom) {
      return int.tryParse(_customCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    }
    return _selectedPreset ?? 0;
  }

  Future<void> _generateQris() async {
    final amount = _chosenAmount;
    if (amount < 10000) {
      showAppToast(context, 'Minimal nominal deposit simulasi adalah Rp10.000.', isError: true);
      return;
    }
    final dep = await widget.state.createQrisDeposit(amount);
    if (!mounted) return;
    setState(() => _activeDeposit = dep);
  }

  Future<void> _verifySimulation({required bool simulateSuccess}) async {
    if (_activeDeposit == null || _isVerifying) return;
    setState(() => _isVerifying = true);
    try {
      final updated = await widget.state.simulateVerifyQrisDeposit(
        _activeDeposit!.txCode,
        simulateSuccess: simulateSuccess,
      );
      if (!mounted) return;
      setState(() => _activeDeposit = updated);
      if (updated.status == 'Paid') {
        showAppToast(
          context,
          'Simulasi QRIS berhasil! ${AppFormatters.rupiah(updated.amount)} masuk ke Saldo Deposit DEMO.',
        );
      } else {
        showAppToast(
          context,
          'Simulasi verifikasi status: ${updated.status}.',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _isVerifying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final latestDeposit = _activeDeposit == null
        ? null
        : widget.state.qrisDeposits.firstWhere(
            (d) => d.txCode == _activeDeposit!.txCode,
            orElse: () => _activeDeposit!,
          );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Deposit QRIS (DEMO)'),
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
          if (latestDeposit == null) ...[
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
                    'Pilih Nominal Deposit Simulasi',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Mode DEMO: tidak terhubung ke bank atau payment gateway sungguhan.',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      ..._presets.map((val) {
                        final selected = !_isCustom && _selectedPreset == val;
                        return ChoiceChip(
                          label: Text(AppFormatters.rupiah(val)),
                          selected: selected,
                          selectedColor: AppColors.primary,
                          labelStyle: TextStyle(
                            color: selected ? AppColors.white : AppColors.textDark,
                            fontWeight: FontWeight.w700,
                          ),
                          onSelected: (_) => setState(() {
                            _isCustom = false;
                            _selectedPreset = val;
                          }),
                        );
                      }),
                      ChoiceChip(
                        label: const Text('Nominal Lainnya'),
                        selected: _isCustom,
                        selectedColor: AppColors.primary,
                        labelStyle: TextStyle(
                          color: _isCustom ? AppColors.white : AppColors.textDark,
                          fontWeight: FontWeight.w700,
                        ),
                        onSelected: (_) => setState(() {
                          _isCustom = true;
                          _selectedPreset = null;
                        }),
                      ),
                    ],
                  ),
                  if (_isCustom) ...[
                    const SizedBox(height: 14),
                    TextField(
                      controller: _customCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Masukkan Nominal (Rp)',
                        hintText: 'Contoh: 75000',
                        prefixText: 'Rp ',
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _generateQris,
                      icon: const Icon(Icons.qr_code_2_rounded),
                      label: const Text('Lanjut ke Halaman Pembayaran QRIS'),
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Nomor Transaksi', style: TextStyle(fontSize: 11.5, color: AppColors.textMuted)),
                          Text(latestDeposit.txCode, style: const TextStyle(fontWeight: FontWeight.w800)),
                        ],
                      ),
                      StatusPill(status: latestDeposit.status),
                    ],
                  ),
                  const Divider(height: 24),
                  const Text('Nominal Pembayaran (DEMO)', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                  const SizedBox(height: 4),
                  Text(
                    AppFormatters.rupiah(latestDeposit.amount),
                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: AppColors.primary),
                  ),
                  const SizedBox(height: 16),
                  QrisSampleWidget(
                    payload: latestDeposit.qrisPayload,
                    txCode: latestDeposit.txCode,
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.goldSoft,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Text(
                      'QRIS ini adalah PLACEHOLDER DEMO. Menekan tombol konfirmasi akan menjalankan simulasi pengecekan status server terlebih dahulu (tidak langsung otomatis berhasil tanpa proses status).',
                      style: TextStyle(fontSize: 11.5, color: AppColors.textDark),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (latestDeposit.status == 'Pending' || latestDeposit.status == 'Checking') ...[
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _isVerifying ? null : () => _verifySimulation(simulateSuccess: true),
                        icon: _isVerifying
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.white),
                              )
                            : const Icon(Icons.verified_rounded),
                        label: Text(
                          _isVerifying
                              ? 'Memeriksa Status Simulasi...'
                              : 'Konfirmasi Pembayaran (Simulasi Sukses)',
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: _isVerifying ? null : () => _verifySimulation(simulateSuccess: false),
                        child: const Text('Uji Skenario Pembayaran Gagal'),
                      ),
                    ),
                  ] else ...[
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => setState(() => _activeDeposit = null),
                        child: const Text('Buat Deposit Simulasi Baru'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),
          const Text(
            'Riwayat Deposit QRIS Simulasi',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          ),
          const SizedBox(height: 10),
          if (widget.state.qrisDeposits.isEmpty)
            const Text('Belum ada riwayat deposit QRIS.', style: TextStyle(color: AppColors.textMuted))
          else
            ...widget.state.qrisDeposits.map(
              (d) => Container(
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
                        Text(d.txCode, style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text(
                          AppFormatters.dateTime(d.createdAt),
                          style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(AppFormatters.rupiah(d.amount), style: const TextStyle(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 4),
                        StatusPill(status: d.status),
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
