import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../services/app_repository.dart';
import '../../widgets/common_widgets.dart';
import 'deposit_qris_screen.dart';
import 'withdraw_screen.dart';

class WalletTab extends StatefulWidget {
  final AppStateNotifier state;

  const WalletTab({super.key, required this.state});

  @override
  State<WalletTab> createState() => _WalletTabState();
}

class _WalletTabState extends State<WalletTab> {
  String _selectedFilter = 'all';

  @override
  Widget build(BuildContext context) {
    final wallet = widget.state.wallet;
    final filteredTx = widget.state.transactions.where((t) {
      if (_selectedFilter == 'all') return true;
      return t.category == _selectedFilter;
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 108),
      children: [
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Digital Wallet',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            DemoBadge(label: 'WALLET DEMO'),
          ],
        ),
        const SizedBox(height: 14),

        // RINGKASAN TOTAL SALDO
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Total Seluruh Saldo (DEMO)',
                style: TextStyle(color: Colors.white70, fontSize: 12.5),
              ),
              const SizedBox(height: 6),
              Text(
                AppFormatters.rupiah(wallet.totalAllBalance),
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 27,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _MiniStat(
                      label: 'Saldo Tersedia',
                      value: AppFormatters.rupiah(wallet.totalAvailableBalance),
                    ),
                  ),
                  Expanded(
                    child: _MiniStat(
                      label: 'Saldo Tertahan',
                      value: AppFormatters.rupiah(wallet.heldBalance),
                    ),
                  ),
                  Expanded(
                    child: _MiniStat(
                      label: 'Total Reward',
                      value: AppFormatters.rupiah(wallet.totalRewardEarned),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => DepositQrisScreen(state: widget.state)),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.gold,
                        foregroundColor: AppColors.primary,
                      ),
                      icon: const Icon(Icons.qr_code_2_rounded, size: 18),
                      label: const Text('Deposit'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => WithdrawScreen(state: widget.state)),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.white,
                        foregroundColor: AppColors.primary,
                      ),
                      icon: const Icon(Icons.outbox_rounded, size: 18),
                      label: const Text('Withdraw'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 3 KATEGORI SALDO + DEPOSIT TERPISAH (GRID 2 KOLOM)
        Row(
          children: [
            Expanded(
              child: _CategoryWalletCard(
                title: 'Saldo Reward',
                amount: AppFormatters.rupiah(wallet.rewardBalance),
                subtitle: 'Dari Daily Tap Mission',
                icon: Icons.stars_rounded,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _CategoryWalletCard(
                title: 'Saldo Referral',
                amount: AppFormatters.rupiah(wallet.referralBalance),
                subtitle: 'Bonus promosi 30%',
                icon: Icons.group_add_rounded,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _CategoryWalletCard(
                title: 'Saldo Event',
                amount: AppFormatters.rupiah(wallet.eventBalance),
                subtitle: 'Hasil Event Mingguan/Bulanan',
                icon: Icons.event_available_rounded,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _CategoryWalletCard(
                title: 'Saldo Deposit',
                amount: AppFormatters.rupiah(wallet.depositBalance),
                subtitle: 'QRIS Demo / Paket',
                icon: Icons.account_balance_wallet_rounded,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // FILTER RIWAYAT TRANSAKSI
        const Text(
          'Riwayat Transaksi (Deposit, Penarikan & Reward)',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _FilterChipItem(
                label: 'Semua',
                selected: _selectedFilter == 'all',
                onTap: () => setState(() => _selectedFilter = 'all'),
              ),
              _FilterChipItem(
                label: 'Deposit',
                selected: _selectedFilter == 'deposit',
                onTap: () => setState(() => _selectedFilter = 'deposit'),
              ),
              _FilterChipItem(
                label: 'Penarikan',
                selected: _selectedFilter == 'withdraw',
                onTap: () => setState(() => _selectedFilter = 'withdraw'),
              ),
              _FilterChipItem(
                label: 'Reward',
                selected: _selectedFilter == 'reward',
                onTap: () => setState(() => _selectedFilter = 'reward'),
              ),
              _FilterChipItem(
                label: 'Referral',
                selected: _selectedFilter == 'referral',
                onTap: () => setState(() => _selectedFilter = 'referral'),
              ),
              _FilterChipItem(
                label: 'Event',
                selected: _selectedFilter == 'event',
                onTap: () => setState(() => _selectedFilter = 'event'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (filteredTx.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: const Text(
              'Belum ada transaksi pada kategori ini.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textMuted),
            ),
          )
        else
          ...filteredTx.map(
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
                        const SizedBox(height: 4),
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

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;

  const _MiniStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white60, fontSize: 10.5)),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(color: AppColors.white, fontWeight: FontWeight.w700, fontSize: 12.5),
        ),
      ],
    );
  }
}

class _CategoryWalletCard extends StatelessWidget {
  final String title;
  final String amount;
  final String subtitle;
  final IconData icon;

  const _CategoryWalletCard({
    required this.title,
    required this.amount,
    required this.subtitle,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary, size: 22),
          const SizedBox(height: 8),
          Text(title, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
          const SizedBox(height: 2),
          Text(amount, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(subtitle, style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted)),
        ],
      ),
    );
  }
}

class _FilterChipItem extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChipItem({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        selectedColor: AppColors.primary,
        labelStyle: TextStyle(
          color: selected ? AppColors.white : AppColors.textDark,
          fontWeight: FontWeight.w600,
        ),
        onSelected: (_) => onTap(),
      ),
    );
  }
}
