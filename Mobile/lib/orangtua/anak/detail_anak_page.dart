import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/models/jadwal_item.dart';
import '../../shared/models/nilai_semester_item.dart';
import '../../shared/absensi/rekap_kehadiran_view.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/loading_view.dart';
import '../../core/widgets/status_badge.dart';
import '../models/orangtua_models.dart';
import '../state/orangtua_providers.dart';

/// Detail satu anak: jadwal, nilai semester, dan rekap absensi.
class DetailAnakPage extends ConsumerStatefulWidget {
  const DetailAnakPage({super.key, required this.anak});

  final AnakOrtu anak;

  @override
  ConsumerState<DetailAnakPage> createState() => _DetailAnakPageState();
}

class _DetailAnakPageState extends ConsumerState<DetailAnakPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tab = TabController(length: 3, vsync: this);

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(widget.anak.nama),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.ink,
        bottom: TabBar(
          controller: _tab,
          labelColor: AppColors.purple,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: AppColors.purple,
          tabs: const [
            Tab(text: 'Jadwal'),
            Tab(text: 'Nilai'),
            Tab(text: 'Absensi'),
          ],
        ),
      ),
      body: SafeArea(
        child: TabBarView(
          controller: _tab,
          children: [
            _TabJadwal(siswaId: widget.anak.siswaId),
            _TabNilai(siswaId: widget.anak.siswaId),
            _TabAbsensi(siswaId: widget.anak.siswaId),
          ],
        ),
      ),
    );
  }
}

class _TabJadwal extends ConsumerWidget {
  const _TabJadwal({required this.siswaId});

  final int siswaId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jadwal = ref.watch(jadwalAnakProvider(siswaId));

    return jadwal.when(
      loading: () => const LoadingView(message: 'Memuat jadwal...'),
      error: (error, _) => Center(
        child: EmptyState(
          icon: Icons.cloud_off_rounded,
          title: 'Jadwal belum dapat dimuat',
          action: OutlinedButton.icon(
            onPressed: () => ref.invalidate(jadwalAnakProvider(siswaId)),
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Coba lagi'),
          ),
        ),
      ),
      data: (rows) {
        if (rows.isEmpty) {
          return const Center(
            child: EmptyState(
              icon: Icons.event_busy_outlined,
              title: 'Belum ada jadwal',
              description: 'Jadwal kelas anak belum diatur.',
            ),
          );
        }

        final perHari = <String, List<JadwalItem>>{};
        for (final row in rows) {
          perHari.putIfAbsent(row.hari.toLowerCase(), () => []).add(row);
        }

        const urutan = [
          'senin',
          'selasa',
          'rabu',
          'kamis',
          'jumat',
          'sabtu',
          'minggu',
        ];

        return RefreshIndicator(
          color: AppColors.purple,
          onRefresh: () async {
            ref.invalidate(jadwalAnakProvider(siswaId));
            await ref.read(jadwalAnakProvider(siswaId).future);
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.lg,
              AppSpacing.page,
              AppSpacing.xxl,
            ),
            children: [
              for (final hari in urutan)
                if (perHari.containsKey(hari)) ...[
                  Text(
                    _labelHari(hari),
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  for (final row
                      in perHari[hari]!
                        ..sort((a, b) => a.jamMulai.compareTo(b.jamMulai)))
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: AppCard(
                        child: Row(
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  row.jamMulai,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(fontWeight: FontWeight.w800),
                                ),
                                Text(
                                  row.jamSelesai,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(fontSize: 11),
                                ),
                              ],
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Container(
                              width: 2,
                              height: 40,
                              color: AppColors.purple.withOpacity(0.3),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    row.mataPelajaran,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                  ),
                                  if (row.guru.isNotEmpty || row.ruang != null)
                                    Text(
                                      [
                                        if (row.guru.isNotEmpty) row.guru,
                                        if (row.ruang != null) row.ruang!,
                                      ].join(' • '),
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(fontSize: 11.5),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: AppSpacing.md),
                ],
            ],
          ),
        );
      },
    );
  }

  static String _labelHari(String hari) {
    if (hari.isEmpty) {
      return hari;
    }

    return '${hari[0].toUpperCase()}${hari.substring(1)}';
  }
}

class _TabNilai extends ConsumerWidget {
  const _TabNilai({required this.siswaId});

  final int siswaId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nilai = ref.watch(nilaiAnakProvider(siswaId));

    return nilai.when(
      loading: () => const LoadingView(message: 'Memuat nilai...'),
      error: (error, _) => Center(
        child: EmptyState(
          icon: Icons.cloud_off_rounded,
          title: 'Nilai belum dapat dimuat',
          action: OutlinedButton.icon(
            onPressed: () => ref.invalidate(nilaiAnakProvider(siswaId)),
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Coba lagi'),
          ),
        ),
      ),
      data: (rows) {
        if (rows.isEmpty) {
          return const Center(
            child: EmptyState(
              icon: Icons.bar_chart_rounded,
              title: 'Belum ada nilai',
              description: 'Nilai semester akan muncul setelah guru input.',
            ),
          );
        }

        final ringkasan = RingkasanNilai.dari(rows);

        return RefreshIndicator(
          color: AppColors.purple,
          onRefresh: () async {
            ref.invalidate(nilaiAnakProvider(siswaId));
            await ref.read(nilaiAnakProvider(siswaId).future);
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.lg,
              AppSpacing.page,
              AppSpacing.xxl,
            ),
            children: [
              AppCard(
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.greenSoft,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      child: const Icon(
                        Icons.insights_rounded,
                        color: AppColors.green,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Rata-rata nilai',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(fontSize: 11.5),
                          ),
                          Text(
                            AppFormatters.nilai(ringkasan.rataRata),
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.ink,
                                ),
                          ),
                        ],
                      ),
                    ),
                    StatusBadge(
                      label: 'Predikat ${ringkasan.predikat}',
                      tone: StatusTone.success,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              for (final row in rows)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: _KartuNilai(row: row),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _TabAbsensi extends ConsumerWidget {
  const _TabAbsensi({required this.siswaId});

  final int siswaId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final absensi = ref.watch(absensiAnakProvider(siswaId));

    return absensi.when(
      loading: () => const LoadingView(message: 'Memuat absensi...'),
      error: (error, _) => Center(
        child: EmptyState(
          icon: Icons.cloud_off_rounded,
          title: 'Absensi belum dapat dimuat',
          action: OutlinedButton.icon(
            onPressed: () => ref.invalidate(absensiAnakProvider(siswaId)),
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Coba lagi'),
          ),
        ),
      ),
      data: (rows) => RefreshIndicator(
        color: AppColors.purple,
        onRefresh: () async {
          ref.invalidate(absensiAnakProvider(siswaId));
          await ref.read(absensiAnakProvider(siswaId).future);
        },
        child: RekapKehadiranView(
          rows: rows,
          keyPrefix: 'ortu-$siswaId',
          accent: AppColors.purple,
        ),
      ),
    );
  }
}

class _KartuNilai extends StatelessWidget {
  const _KartuNilai({required this.row});

  final NilaiSemesterItem row;

  @override
  Widget build(BuildContext context) {
    final nilai = row.nilai;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  row.mataPelajaran,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              StatusBadge(
                label: AppFormatters.angka(nilai ?? 0),
                tone: (nilai ?? 0) >= 75
                    ? StatusTone.success
                    : StatusTone.warning,
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            [
              row.labelSemester,
              if (row.guru != null && row.guru!.isNotEmpty) row.guru!,
            ].join(' • '),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 11.5,
                ),
          ),
          if (row.catatanGuru?.trim().isNotEmpty == true) ...[
            const SizedBox(height: AppSpacing.sm),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Text(
                row.catatanGuru!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 11.5,
                    ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
