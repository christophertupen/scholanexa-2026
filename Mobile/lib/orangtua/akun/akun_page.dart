import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/pages/change_email_page.dart';
import '../../auth/state/providers.dart';
import '../../core/config/app_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_avatar.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_card.dart';
import '../anak/detail_anak_page.dart';
import '../models/orangtua_models.dart';
import '../state/orangtua_providers.dart';
import 'bantuan_page.dart';
import 'pengaturan_page.dart';

/// Tab akun orang tua: identitas, anak tertaut, bantuan, dan keluar.
class AkunOrtuPage extends ConsumerWidget {
  const AkunOrtuPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;
    final profil = ref.watch(ortuProfilProvider).valueOrNull;
    final nama = profil?.nama ?? user?.displayName ?? 'Orang Tua';
    final email = user?.email ?? '—';
    final anak = profil?.anak ?? const <AnakOrtu>[];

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
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    AppAvatar(name: nama, size: 92),
                    Positioned(
                      right: -2,
                      bottom: -2,
                      child: IconButton(
                        key: const Key('ortu-pengaturan'),
                        tooltip: 'Pengaturan akun',
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const PengaturanOrtuPage(),
                          ),
                        ),
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.coral,
                          foregroundColor: AppColors.white,
                          side: const BorderSide(
                            color: AppColors.white,
                            width: 2,
                          ),
                          minimumSize: const Size(34, 34),
                          padding: EdgeInsets.zero,
                        ),
                        icon: const Icon(Icons.edit_rounded, size: 16),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  nama,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: AppSpacing.xs + 2),
                Text(
                  email,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          _JudulAnak(jumlah: anak.length),
          const SizedBox(height: AppSpacing.sm),
          if (anak.isEmpty)
            const AppCard(
              child: Text('Belum ada anak tertaut. Hubungi admin sekolah.'),
            )
          else
            for (final item in anak) ...[
              _KartuAnak(anak: item),
              const SizedBox(height: AppSpacing.md),
            ],
          const SizedBox(height: AppSpacing.xs),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _AkunRow(
                  icon: Icons.mail_outline_rounded,
                  color: AppColors.coral,
                  colorSoft: AppColors.coralSoft,
                  label: 'Ganti Email',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const GantiEmailPage(),
                    ),
                  ),
                ),
                const Divider(height: 1),
                _AkunRow(
                  icon: Icons.help_outline_rounded,
                  color: AppColors.amber,
                  colorSoft: AppColors.amberSoft,
                  label: 'Bantuan',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const BantuanOrtuPage(),
                    ),
                  ),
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
}

class _JudulAnak extends StatelessWidget {
  const _JudulAnak({required this.jumlah});

  final int jumlah;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'ANAK TERHUBUNG',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Text(
          '$jumlah Terdaftar',
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.coral,
          ),
        ),
      ],
    );
  }
}

class _KartuAnak extends StatelessWidget {
  const _KartuAnak({required this.anak});

  final AnakOrtu anak;

  @override
  Widget build(BuildContext context) {
    final keterangan = [
      if (anak.kelas != null && anak.kelas!.isNotEmpty) anak.kelas!,
      if (anak.nis.isNotEmpty) 'NIS ${anak.nis}',
    ].join(' • ');

    return AppCard(
      key: Key('ortu-anak-${anak.siswaId}'),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => DetailAnakPage(anak: anak),
        ),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          AppAvatar(name: anak.nama, size: 44),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  anak.nama,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                ),
                if (keterangan.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    keterangan,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                  ),
                ],
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            size: 20,
            color: AppColors.textTertiary,
          ),
        ],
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
