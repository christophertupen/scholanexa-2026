import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/state/providers.dart';
import '../../core/config/app_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_avatar.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_card.dart';
import '../state/orangtua_providers.dart';

/// Tab akun orang tua: identitas, jumlah anak, dan keluar.
class AkunOrtuPage extends ConsumerWidget {
  const AkunOrtuPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;
    final profil = ref.watch(ortuProfilProvider).valueOrNull;
    final nama = profil?.nama ?? user?.displayName ?? 'Orang Tua';
    final jumlahAnak = profil?.anak.length ?? 0;

    return SafeArea(
      bottom: false,
      child: ListView(
        key: const Key('ortu-akun-scroll'),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.lg,
          AppSpacing.page,
          AppSpacing.xxl,
        ),
        children: [
          Text(
            'Akun',
            style: Theme.of(context).textTheme.headlineMedium,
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
                const SizedBox(height: AppSpacing.xs + 2),
                Text(
                  jumlahAnak == 0
                      ? 'Belum ada anak tertaut'
                      : '$jumlahAnak anak tertaut',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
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
                  onTap: () => _pesan(context, 'Ganti email'),
                ),
                const Divider(height: 1),
                _AkunRow(
                  icon: Icons.help_outline_rounded,
                  color: AppColors.amber,
                  colorSoft: AppColors.amberSoft,
                  label: 'Bantuan',
                  onTap: () => _pesan(context, 'Bantuan'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),
          AppButton(
            key: const Key('ortu-logout-button'),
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

  void _pesan(BuildContext context, String fitur) {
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
