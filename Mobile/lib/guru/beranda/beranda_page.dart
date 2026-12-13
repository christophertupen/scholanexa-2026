import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/status_badge.dart';
import '../models/guru_models.dart';
import '../absensi/absensi_page.dart';
import '../state/guru_providers.dart';
import '../widgets/guru_header.dart';

/// Beranda Guru: sapaan, jadwal hari ini, ringkasan, dan tugas terbaru.
class BerandaGuruPage extends ConsumerWidget {
  const BerandaGuruPage({super.key, required this.onOpenTab});

  final ValueChanged<int> onOpenTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profil = ref.watch(guruProfilProvider);
    final jadwal = ref.watch(jadwalGuruProvider);
    final tugas = ref.watch(tugasGuruProvider);
    final pengumpulan = ref.watch(pengumpulanTugasProvider(null));
    final kelas = ref.watch(kelasDiampuProvider);

    Future<void> refresh() async {
      ref.invalidate(guruProfilProvider);
      ref.invalidate(jadwalGuruProvider);
      ref.invalidate(tugasGuruProvider);
      ref.invalidate(pengumpulanTugasProvider(null));
      ref.invalidate(kelasDiampuProvider);
      await Future.wait([
        ref.read(guruProfilProvider.future),
        ref.read(jadwalGuruProvider.future),
      ]);
    }

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: refresh,
        color: AppColors.blue,
        child: ListView(
          padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
          children: [
            profil.when(
              loading: () => const _KartuSapaan(nama: 'Memuat...', nip: ''),
              error: (_, __) => const _KartuSapaan(nama: 'Guru', nip: ''),
              data: (data) => _KartuSapaan(
                nama: data.nama,
                nip: data.nip,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
              child: Row(
                children: [
                  Expanded(
                    child: GuruStatCard(
                      label: 'Kelas diampu',
                      value: kelas.maybeWhen(
                        data: (rows) => '${rows.length}',
                        orElse: () => '—',
                      ),
                      icon: Icons.groups_2_outlined,
                      color: AppColors.blue,
                      softColor: AppColors.blueSoft,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: GuruStatCard(
                      label: 'Tugas dibuat',
                      value: tugas.maybeWhen(
                        data: (rows) => '${rows.length}',
                        orElse: () => '—',
                      ),
                      icon: Icons.assignment_outlined,
                      color: AppColors.coral,
                      softColor: AppColors.coralSoft,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: GuruStatCard(
                      label: 'Belum dinilai',
                      value: pengumpulan.maybeWhen(
                        data: (rows) =>
                            '${rows.where((row) => !row.dinilai).length}',
                        orElse: () => '—',
                      ),
                      icon: Icons.pending_actions_outlined,
                      color: AppColors.amber,
                      softColor: AppColors.amberSoft,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            _BagianJudul(
              title: 'Jadwal Hari Ini',
              actionLabel: 'Lihat semua',
              onAction: () => onOpenTab(1),
            ),
            const SizedBox(height: AppSpacing.sm),
            jadwal.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(horizontal: AppSpacing.page),
                child: LinearProgressIndicator(minHeight: 2),
              ),
              error: (error, _) => Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: AppSpacing.page),
                child: Text(
                  'Jadwal belum dapat dimuat.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              data: (rows) {
                final hariIni = _namaHari(DateTime.now());
                final hariIniRows = rows
                    .where((row) => row.hari.toLowerCase() == hariIni)
                    .toList(growable: false);

                if (hariIniRows.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(horizontal: AppSpacing.page),
                    child: AppCard(
                      child: Row(
                        children: [
                          Icon(
                            Icons.free_breakfast_outlined,
                            color: AppColors.textTertiary,
                          ),
                          SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              'Tidak ada jadwal mengajar hari ini.',
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return Column(
                  children: [
                    for (final row in hariIniRows)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.page,
                          0,
                          AppSpacing.page,
                          AppSpacing.sm,
                        ),
                        child: _KartuJadwal(
                          row: row,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => AbsensiGuruPage(jadwal: row),
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            _BagianJudul(
              title: 'Tugas Terbaru',
              actionLabel: 'Kelola',
              onAction: () => onOpenTab(2),
            ),
            const SizedBox(height: AppSpacing.sm),
            tugas.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(horizontal: AppSpacing.page),
                child: LinearProgressIndicator(minHeight: 2),
              ),
              error: (error, _) => Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: AppSpacing.page),
                child: Text(
                  'Tugas belum dapat dimuat.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              data: (rows) {
                if (rows.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(horizontal: AppSpacing.page),
                    child: AppCard(
                      child: Text('Belum ada tugas yang dibuat.'),
                    ),
                  );
                }

                return Column(
                  children: [
                    for (final row in rows.take(3))
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.page,
                          0,
                          AppSpacing.page,
                          AppSpacing.sm,
                        ),
                        child: AppCard(
                          onTap: () => onOpenTab(2),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: AppColors.coralSoft,
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.md),
                                ),
                                child: const Icon(
                                  Icons.assignment_outlined,
                                  size: 20,
                                  color: AppColors.coralDark,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      row.judul,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${row.kelas} • ${row.mataPelajaran}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(fontSize: 11.5),
                                    ),
                                  ],
                                ),
                              ),
                              if (row.deadline != null)
                                StatusBadge(
                                  label: AppFormatters.tanggalPendek(
                                    row.deadline!.toLocal(),
                                  ),
                                  tone: StatusTone.neutral,
                                ),
                            ],
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _KartuSapaan extends StatelessWidget {
  const _KartuSapaan({required this.nama, required this.nip});

  final String nama;
  final String nip;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.lg,
        AppSpacing.page,
        0,
      ),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        gradient: AppColors.navyGradient,
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: const BoxDecoration(
              color: Colors.white24,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.co_present_rounded,
              color: AppColors.white,
              size: 26,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Selamat datang,',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.white70,
                      ),
                ),
                Text(
                  nama,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: AppColors.white,
                        fontWeight: FontWeight.w800,
                      ),
                ),
                if (nip.isNotEmpty)
                  Text(
                    'NIP $nip',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.white60,
                          fontSize: 11,
                        ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BagianJudul extends StatelessWidget {
  const _BagianJudul({
    required this.title,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
            ),
          ),
          TextButton(
            onPressed: onAction,
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }
}

class _KartuJadwal extends StatelessWidget {
  const _KartuJadwal({required this.row, required this.onTap});

  final JadwalGuru row;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: AppColors.blueSoft,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: const Icon(
              Icons.schedule_rounded,
              size: 22,
              color: AppColors.blue,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  row.mataPelajaran.nama,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${row.kelas.namaKelas} • ${row.jamMulai}–${row.jamSelesai}'
                  '${row.ruang == null ? '' : ' • ${row.ruang}'}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 11.5,
                      ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            size: 18,
            color: AppColors.textTertiary,
          ),
        ],
      ),
    );
  }
}

String _namaHari(DateTime date) {
  const hari = [
    'senin',
    'selasa',
    'rabu',
    'kamis',
    'jumat',
    'sabtu',
    'minggu',
  ];

  return hari[date.weekday - 1];
}
