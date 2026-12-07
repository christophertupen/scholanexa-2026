import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../Landingpage/models/user_profile.dart';
import '../../Landingpage/state/providers.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'app_avatar.dart';
import 'app_button.dart';
import 'app_card.dart';
import 'section_header.dart';
import 'status_badge.dart';

/// Beranda sementara per role untuk menguji sesi dan navigasi (Stage 3).
///
/// Akan digantikan beranda penuh pada Stage 4–6 dengan data dari backend.
class RoleHomePlaceholder extends ConsumerWidget {
  const RoleHomePlaceholder({
    super.key,
    required this.roleLabel,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.tabs,
    this.accent = AppColors.coral,
    this.accentSoft = AppColors.coralSoft,
  });

  final String roleLabel;
  final String title;
  final String subtitle;
  final IconData icon;
  final List<(IconData, String)> tabs;
  final Color accent;
  final Color accentSoft;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;
    final name = user?.displayName ?? 'Pengguna';
    final details = _detailsFor(user);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.lg,
                AppSpacing.page,
                AppSpacing.xxxl,
              ),
              children: [
                Row(
                  children: [
                    AppAvatar(name: name, size: 46, showOnlineDot: true),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Selamat datang,',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink,
                                ),
                          ),
                        ],
                      ),
                    ),
                    StatusBadge(label: roleLabel, tone: StatusTone.coral),
                  ],
                ),
                const SizedBox(height: AppSpacing.xxl),
                Text(
                  title,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: AppSpacing.xl),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: accentSoft,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    border: Border.all(color: accent.withOpacity(0.18)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        child: Icon(icon, color: accent, size: 22),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Fondasi navigasi siap',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.ink,
                                  ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Sesi $roleLabel terhubung ke backend. Menu di '
                              'bawah akan diisi pada tahap berikutnya.',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xxl),
                const SectionHeader(
                  title: 'Menu utama',
                  subtitle: 'Tahap berikutnya',
                ),
                const SizedBox(height: AppSpacing.md),
                AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (var index = 0; index < tabs.length; index++) ...[
                        if (index > 0) const Divider(height: 1),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.lg,
                            vertical: AppSpacing.md,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: accentSoft,
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.sm,
                                  ),
                                ),
                                child: Icon(
                                  tabs[index].$1,
                                  size: 18,
                                  color: accent,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Text(
                                  tabs[index].$2,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.ink,
                                      ),
                                ),
                              ),
                              const StatusBadge(label: 'Segera'),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xxl),
                const SectionHeader(
                  title: 'Sesi aktif',
                  subtitle: 'Data dari /api/auth/me',
                ),
                const SizedBox(height: AppSpacing.md),
                AppCard(
                  child: Column(
                    children: [
                      for (var index = 0; index < details.length; index++) ...[
                        if (index > 0) const Divider(height: 1),
                        _DetailRow(
                          label: details[index].$1,
                          value: details[index].$2,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xxl),
                AppButton(
                  key: const Key('logout-button'),
                  label: 'Keluar dari akun',
                  variant: AppButtonVariant.secondary,
                  icon: Icons.logout_rounded,
                  onPressed: () async {
                    await ref.read(authControllerProvider.notifier).logout();
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<(String, String)> _detailsFor(UserProfile? user) {
    if (user == null) {
      return const [];
    }

    final extra = switch (user.role) {
      UserRole.siswa => <(String, String)>[
          if (user.nis != null) ('NIS', user.nis!),
          if (user.kelas != null) ('Kelas', user.kelas!),
        ],
      UserRole.guru => <(String, String)>[
          if (user.nip != null) ('NIP', user.nip!),
          if (user.profil?.nomorTelepon != null)
            ('Telepon', user.profil!.nomorTelepon!),
        ],
      UserRole.orangTua => <(String, String)>[
          (
            'Anak',
            user.anak.isEmpty
                ? 'Belum tertaut'
                : user.anak.map((anak) => anak.displayName).join(', '),
          ),
        ],
      _ => const [],
    };

    return [
      ('Email', user.email),
      ...extra,
    ];
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm + 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 84,
            child: Text(label, style: Theme.of(context).textTheme.bodySmall),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
