import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/loading_view.dart';
import '../../core/widgets/status_badge.dart';
import '../models/orangtua_models.dart';
import '../state/orangtua_providers.dart';
import '../widgets/ortu_header.dart';
import 'detail_anak_page.dart';

/// Tab Anak: daftar anak tertaut, dipilih untuk melihat jadwal dan nilai.
class AnakOrtuPage extends ConsumerWidget {
  const AnakOrtuPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profil = ref.watch(ortuProfilProvider);

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const OrtuHeader(
            title: 'Anak',
            subtitle: 'Pilih anak untuk melihat jadwal dan nilai.',
          ),
          Expanded(
            child: profil.when(
              loading: () => const LoadingView(message: 'Memuat data anak...'),
              error: (error, _) => Center(
                child: EmptyState(
                  icon: Icons.cloud_off_rounded,
                  title: 'Data belum dapat dimuat',
                  description: 'Periksa koneksi lalu coba lagi.',
                  action: OutlinedButton.icon(
                    onPressed: () => ref.invalidate(ortuProfilProvider),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Coba lagi'),
                  ),
                ),
              ),
              data: (data) {
                if (data.anak.isEmpty) {
                  return const Center(
                    child: EmptyState(
                      icon: Icons.family_restroom_rounded,
                      title: 'Belum ada anak tertaut',
                      description:
                          'Hubungi admin sekolah untuk menautkan akun anak Anda.',
                    ),
                  );
                }

                return RefreshIndicator(
                  color: AppColors.purple,
                  onRefresh: () async {
                    ref.invalidate(ortuProfilProvider);
                    await ref.read(ortuProfilProvider.future);
                  },
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.page,
                      0,
                      AppSpacing.page,
                      AppSpacing.xxl,
                    ),
                    itemCount: data.anak.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, index) => _KartuAnak(
                      anak: data.anak[index],
                      onTap: () {
                        ref.read(anakTerpilihProvider.notifier).state =
                            data.anak[index];

                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                DetailAnakPage(anak: data.anak[index]),
                          ),
                        );
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _KartuAnak extends StatelessWidget {
  const _KartuAnak({required this.anak, required this.onTap});

  final AnakOrtu anak;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      child: Row(
        children: [
          const CircleAvatar(
            radius: 24,
            backgroundColor: AppColors.purpleSoft,
            child: Icon(
              Icons.child_care_rounded,
              color: AppColors.purple,
              size: 24,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  anak.nama,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  'NIS ${anak.nis}'
                  '${anak.kelas == null ? '' : ' • ${anak.kelas}'}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 11.5,
                      ),
                ),
              ],
            ),
          ),
          if (anak.kelas?.isNotEmpty == true)
            StatusBadge(label: anak.kelas!, tone: StatusTone.purple),
          const SizedBox(width: AppSpacing.xs),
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
