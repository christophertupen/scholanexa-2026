import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/state/providers.dart';
import '../../core/config/app_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_avatar.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_card.dart';
import '../absensi/absensi_page.dart';

/// Tab akun versi awal: identitas siswa, pintasan, dan keluar.
///
/// Menu lain akan dilengkapi pada tahap berikutnya.
class AkunSiswaPage extends ConsumerWidget {
  const AkunSiswaPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;
    final nama = user?.displayName ?? 'Siswa';
    final kelas = user?.kelas;
    final nis = user?.nis;
    final keterangan = [
      if (kelas != null && kelas.isNotEmpty) kelas,
      if (nis != null && nis.isNotEmpty) 'NIS $nis',
    ].join(' • ');

    return SafeArea(
      bottom: false,
      child: ListView(
        key: const Key('siswa-akun-scroll'),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.lg,
          AppSpacing.page,
          AppSpacing.xxl,
        ),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Akun',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ),
              IconButton(
                onPressed: () => _comingSoon(context, 'Pengaturan akun'),
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.surface,
                  side: const BorderSide(color: AppColors.border),
                ),
                icon: const Icon(
                  Icons.settings_outlined,
                  size: 20,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxl),
          Center(
            child: Column(
              children: [
                AppAvatar(name: nama, size: 92, showOnlineDot: true),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  nama,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                if (keterangan.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs + 2),
                  Text(
                    keterangan,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _AkunRow(
                  icon: Icons.mail_outline_rounded,
                  color: AppColors.coral,
                  colorSoft: AppColors.coralSoft,
                  label: 'Ganti Email',
                  onTap: () => _comingSoon(context, 'Ganti email'),
                ),
                const Divider(height: 1),
                _AkunRow(
                  icon: Icons.fact_check_outlined,
                  color: AppColors.green,
                  colorSoft: AppColors.greenSoft,
                  label: 'Absensi',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const AbsensiSiswaPage(),
                    ),
                  ),
                ),
                const Divider(height: 1),
                _AkunRow(
                  icon: Icons.quiz_outlined,
                  color: AppColors.blue,
                  colorSoft: AppColors.blueSoft,
                  label: 'Bank Soal',
                  onTap: () => _comingSoon(context, 'Bank Soal'),
                ),
                const Divider(height: 1),
                _AkunRow(
                  icon: Icons.help_outline_rounded,
                  color: AppColors.amber,
                  colorSoft: AppColors.amberSoft,
                  label: 'Bantuan',
                  onTap: () => _comingSoon(context, 'Bantuan'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),
          AppButton(
            key: const Key('logout-button'),
            label: 'Keluar',
            variant: AppButtonVariant.danger,
            icon: Icons.logout_rounded,
            onPressed: () => ref.read(authControllerProvider.notifier).logout(),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            '${AppConfig.appName} v${AppConfig.appVersion}',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textTertiary,
                ),
          ),
        ],
      ),
    );
  }

  void _comingSoon(BuildContext context, String fitur) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('$fitur akan tersedia pada tahap berikutnya.'),
        ),
      );
  }
}

class _AkunRow extends StatelessWidget {
  const _AkunRow({
    required this.icon,
    required this.color,
    required this.colorSoft,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final Color colorSoft;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md + 2,
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: colorSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 18, color: color),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: AppColors.textTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
