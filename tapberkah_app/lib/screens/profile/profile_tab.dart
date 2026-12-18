import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../services/app_repository.dart';
import '../../widgets/common_widgets.dart';
import '../membership/packages_screen.dart';

class ProfileTab extends StatelessWidget {
  final AppStateNotifier state;

  const ProfileTab({super.key, required this.state});

  Future<void> _openEditProfile(BuildContext context) async {
    final nameCtrl = TextEditingController(text: state.currentUser!.fullName);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('Edit Profil'),
        content: TextField(
          controller: nameCtrl,
          decoration: const InputDecoration(labelText: 'Nama Lengkap'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              final err = await state.updateProfile(fullName: nameCtrl.text);
              if (!ctx.mounted) return;
              if (err != null) {
                showAppToast(context, err, isError: true);
              } else {
                Navigator.pop(ctx);
                showAppToast(context, 'Profil diperbarui.');
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  Future<void> _openVerifyPhone(BuildContext context) async {
    final otpCtrl = TextEditingController();
    final demoOtp = state.generateDemoOtp();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('Verifikasi Nomor HP (DEMO)'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Kode OTP simulasi: $demoOtp', style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            TextField(
              controller: otpCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Masukkan Kode OTP'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              final err = await state.verifyPhoneOtp(otpCtrl.text);
              if (!ctx.mounted) return;
              if (err != null) {
                showAppToast(context, err, isError: true);
              } else {
                Navigator.pop(ctx);
                showAppToast(context, 'Nomor HP berhasil diverifikasi!');
              }
            },
            child: const Text('Verifikasi'),
          ),
        ],
      ),
    );
  }

  Future<void> _openChangePassword(BuildContext context) async {
    final oldCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('Ubah Password'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: oldCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Password Lama')),
              const SizedBox(height: 10),
              TextField(controller: newCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Password Baru')),
              const SizedBox(height: 10),
              TextField(controller: confCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Konfirmasi Password Baru')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              final err = await state.changePassword(
                oldPassword: oldCtrl.text,
                newPassword: newCtrl.text,
                confirmPassword: confCtrl.text,
              );
              if (!ctx.mounted) return;
              if (err != null) {
                showAppToast(context, err, isError: true);
              } else {
                Navigator.pop(ctx);
                showAppToast(context, 'Password berhasil diubah.');
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = state.currentUser!;
    final membership = state.activeMembership;
    final pkg = state.currentPackage;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 108),
      children: [
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Profil & Referral', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            DemoBadge(),
          ],
        ),
        const SizedBox(height: 14),

        // PROFIL PENGGUNA
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: AppColors.primary,
                child: Text(
                  user.avatarInitials,
                  style: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.w900, fontSize: 18),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user.fullName, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                    Text(user.phone, style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          user.phoneVerified ? Icons.verified_rounded : Icons.pending_rounded,
                          size: 15,
                          color: user.phoneVerified ? AppColors.success : AppColors.warning,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          user.phoneVerified ? 'Nomor HP Terverifikasi' : 'Belum Verifikasi OTP',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: user.phoneVerified ? AppColors.success : AppColors.warning,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => _openEditProfile(context),
                icon: const Icon(Icons.edit_outlined, color: AppColors.primary),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // STATUS PAKET KEANGGOTAAN
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pkg != null ? 'Paket ${pkg.name} Aktif' : 'Pengguna Gratis',
                      style: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.w800, fontSize: 16),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      membership != null && membership.isActive
                          ? 'Sisa masa aktif: ${membership.remainingDays} hari (berlaku 1 tahun)'
                          : 'Upgrade ke Bronze–Diamond untuk reward harian lebih besar',
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ),
              ElevatedButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => PackagesScreen(state: state)),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.gold,
                  foregroundColor: AppColors.primary,
                ),
                child: const Text('Kelola Paket'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // PROGRAM REFERRAL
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
                  const Text('Program Referral (30%)', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  Text(
                    AppFormatters.rupiah(state.wallet.referralBalance),
                    style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      user.referralCode,
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, letterSpacing: 1.2),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: user.referralCode));
                        showAppToast(context, 'Kode referral ${user.referralCode} disalin!');
                      },
                      icon: const Icon(Icons.copy_rounded, size: 18),
                      label: const Text('Salin Kode'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Ketentuan Transparan: Bonus simulasi 30% dihitung 1x saat teman membeli paket pertamanya, bersumber dari anggaran promosi operator (bukan setoran pengguna lain). Tidak berlaku referral sendiri atau sistem berjenjang.',
                style: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
              ),
              if (state.referralBonuses.isNotEmpty) ...[
                const Divider(height: 22),
                const Text('Riwayat Bonus Referral', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                const SizedBox(height: 8),
                ...state.referralBonuses.map(
                  (r) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('${r.referredName} • ${r.packageName}', style: const TextStyle(fontSize: 12.5)),
                        Text(
                          '+${AppFormatters.rupiah(r.bonusAmount)}',
                          style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.success),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // PENGATURAN AKUN
        Container(
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              if (!user.phoneVerified)
                ListTile(
                  leading: const Icon(Icons.sms_outlined, color: AppColors.primary),
                  title: const Text('Verifikasi Nomor HP'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _openVerifyPhone(context),
                ),
              ListTile(
                leading: const Icon(Icons.person_outline_rounded, color: AppColors.primary),
                title: const Text('Edit Profil'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _openEditProfile(context),
              ),
              ListTile(
                leading: const Icon(Icons.lock_outline_rounded, color: AppColors.primary),
                title: const Text('Ubah Password'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _openChangePassword(context),
              ),
              SwitchListTile(
                secondary: const Icon(Icons.volume_up_outlined, color: AppColors.primary),
                title: const Text('Efek Suara Tap Misi'),
                value: state.soundEnabled,
                onChanged: (v) => state.toggleSound(v),
              ),
              ListTile(
                leading: Icon(
                  state.isServerSynced ? Icons.cloud_done_rounded : Icons.cloud_off_rounded,
                  color: state.isServerSynced ? AppColors.success : AppColors.textMuted,
                ),
                title: Text(
                  state.isServerSynced
                      ? 'Terhubung Live: tapber.fmatour.com'
                      : 'Mode Sandbox Lokal (Offline)',
                ),
                subtitle: const Text('Ketuk untuk sinkronisasi ulang dari server'),
                onTap: () async {
                  final ok = await state.refreshFromServer();
                  if (!context.mounted) return;
                  showAppToast(
                    context,
                    ok
                        ? 'Data disinkronkan dengan server tapber.fmatour.com.'
                        : 'Server belum aktif atau akun masih di Mode Sandbox lokal.',
                    isError: !ok,
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.refresh_rounded, color: AppColors.warning),
                title: const Text('Reset Data Simulasi Demo'),
                onTap: () async {
                  await state.resetAllDemoData();
                  if (!context.mounted) return;
                  showAppToast(context, 'Data simulasi DEMO telah direset ke kondisi awal.');
                },
              ),
              ListTile(
                leading: const Icon(Icons.logout_rounded, color: AppColors.danger),
                title: const Text('Keluar Akun (Logout)', style: TextStyle(color: AppColors.danger)),
                onTap: () => state.logout(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
