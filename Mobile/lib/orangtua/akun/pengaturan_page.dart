import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/pages/forgot_password_page.dart';
import '../../auth/state/providers.dart';
import '../../core/config/app_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/section_header.dart';
import '../state/orangtua_providers.dart';

/// Pengaturan akun orang tua: ringkasan akun, anak tertaut, dan keamanan.
class PengaturanOrtuPage extends ConsumerWidget {
  const PengaturanOrtuPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;
    final profil = ref.watch(ortuProfilProvider).valueOrNull;
    final anak = profil?.anak ?? const [];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Pengaturan Akun'),
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        child: ListView(
          key: const Key('pengaturan-ortu-scroll'),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.lg,
            AppSpacing.page,
            AppSpacing.xxl,
          ),
          children: [
            const SectionHeader(title: 'Informasi Akun'),
            const SizedBox(height: AppSpacing.sm),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _InfoRow(label: 'Nama', value: user?.displayName ?? '—'),
                  const Divider(height: 1),
                  _InfoRow(label: 'Email', value: user?.email ?? '—'),
                  const Divider(height: 1),
                  _InfoRow(label: 'Jumlah Anak', value: '${anak.length} anak'),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            const SectionHeader(title: 'Anak Tertaut'),
            const SizedBox(height: AppSpacing.sm),
            AppCard(
              padding: EdgeInsets.zero,
              child: anak.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(AppSpacing.lg),
                      child: Text(
                        'Belum ada anak tertaut. Hubungi admin sekolah.',
                      ),
                    )
                  : Column(
                      children: [
                        for (var i = 0; i < anak.length; i++) ...[
                          if (i > 0) const Divider(height: 1),
                          _AnakRow(
                            nama: anak[i].nama,
                            nis: anak[i].nis,
                            kelas: anak[i].kelas,
                          ),
                        ],
                      ],
                    ),
            ),
            const SizedBox(height: AppSpacing.xl),
            const SectionHeader(title: 'Keamanan'),
            const SizedBox(height: AppSpacing.sm),
            AppCard(
              padding: EdgeInsets.zero,
              child: ListTile(
                key: const Key('pengaturan-ortu-ubah-sandi'),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.xs,
                ),
                leading: Container(
                  width: 38,
                  height: 38,
                  decoration: const BoxDecoration(
                    color: AppColors.coralSoft,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.lock_outline_rounded,
                    size: 18,
                    color: AppColors.coral,
                  ),
                ),
                title: Text(
                  'Atur Ulang Kata Sandi',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                ),
                subtitle: const Text('Kode OTP dikirim ke email terdaftar.'),
                trailing: const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textTertiary,
                ),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const ForgotPasswordPage(),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            const SectionHeader(title: 'Tentang Aplikasi'),
            const SizedBox(height: AppSpacing.sm),
            const AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _InfoRow(label: 'Aplikasi', value: AppConfig.appName),
                  Divider(height: 1),
                  _InfoRow(label: 'Versi', value: AppConfig.appVersion),
                  Divider(height: 1),
                  _InfoRow(label: 'Sekolah', value: AppConfig.schoolName),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnakRow extends StatelessWidget {
  const _AnakRow({required this.nama, required this.nis, this.kelas});

  final String nama;
  final String nis;
  final String? kelas;

  @override
  Widget build(BuildContext context) {
    final keterangan = [
      if (kelas != null && kelas!.isNotEmpty) kelas!,
      if (nis.isNotEmpty) 'NIS $nis',
    ].join(' • ');

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              nama,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Text(
            keterangan,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md + 2,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
