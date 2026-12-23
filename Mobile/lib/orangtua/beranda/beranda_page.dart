import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/loading_view.dart';
import '../../core/widgets/status_badge.dart';
import '../../shared/models/jadwal_item.dart';
import '../../shared/models/nilai_semester_item.dart';
import '../models/orangtua_models.dart';
import '../../shared/models/tagihan_item.dart';
import '../state/orangtua_providers.dart';
import '../widgets/ortu_header.dart';

/// Beranda Orang Tua: ringkasan anak, jadwal hari ini, dan rata-rata nilai.
class BerandaOrtuPage extends ConsumerWidget {
  const BerandaOrtuPage({super.key, required this.onOpenTab});

  final ValueChanged<int> onOpenTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profil = ref.watch(ortuProfilProvider);

    return SafeArea(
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

          final terpilih = ref.watch(anakTerpilihProvider);
          final anak = data.anak.firstWhere(
            (item) => item.siswaId == terpilih?.siswaId,
            orElse: () => data.anak.first,
          );

          return RefreshIndicator(
            color: AppColors.purple,
            onRefresh: () async {
              ref.invalidate(ortuProfilProvider);
              ref.invalidate(jadwalAnakProvider(anak.siswaId));
              ref.invalidate(nilaiAnakProvider(anak.siswaId));
              ref.invalidate(tagihanOrtuProvider);
              await Future.wait([
                _abaikanGagal(ref.read(ortuProfilProvider.future)),
                _abaikanGagal(
                    ref.read(jadwalAnakProvider(anak.siswaId).future)),
                _abaikanGagal(ref.read(nilaiAnakProvider(anak.siswaId).future)),
                _abaikanGagal(ref.read(tagihanOrtuProvider.future)),
              ]);
            },
            child: ListView(
              padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
              children: [
                _KartuSapaan(nama: data.nama),
                if (data.anak.length > 1) ...[
                  const SizedBox(height: AppSpacing.lg),
                  _PemilihAnak(
                    anak: data.anak,
                    terpilih: anak,
                    onPilih: (item) =>
                        ref.read(anakTerpilihProvider.notifier).state = item,
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                _RingkasanAnak(anak: anak),
                const SizedBox(height: AppSpacing.lg),
                _TagihanSekolah(
                  siswaId: anak.siswaId,
                  onOpen: () => onOpenTab(2),
                ),
                const SizedBox(height: AppSpacing.lg),
                _BagianJudul(
                  title: 'Jadwal Hari Ini',
                  actionLabel: 'Lihat anak',
                  onAction: () => onOpenTab(1),
                ),
                const SizedBox(height: AppSpacing.sm),
                _JadwalHariIni(siswaId: anak.siswaId),
                const SizedBox(height: AppSpacing.lg),
                _BagianJudul(
                  title: 'Nilai Terbaru',
                  actionLabel: 'Lihat semua',
                  onAction: () => onOpenTab(1),
                ),
                const SizedBox(height: AppSpacing.sm),
                _NilaiTerbaru(siswaId: anak.siswaId),
              ],
            ),
          );
        },
      ),
    );
  }

  static Future<void> _abaikanGagal(Future<Object?> future) async {
    try {
      await future;
    } catch (_) {}
  }
}

class _KartuSapaan extends StatelessWidget {
  const _KartuSapaan({required this.nama});

  final String nama;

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
        gradient: const LinearGradient(
          colors: [AppColors.purple, Color(0xFF9B7BFF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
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
              Icons.family_restroom_rounded,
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
                Text(
                  'Pantau jadwal dan nilai anak Anda.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.white70,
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

class _PemilihAnak extends StatelessWidget {
  const _PemilihAnak({
    required this.anak,
    required this.terpilih,
    required this.onPilih,
  });

  final List<AnakOrtu> anak;
  final AnakOrtu terpilih;
  final ValueChanged<AnakOrtu> onPilih;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 38,
      child: ListView.separated(
        key: const Key('ortu-pemilih-anak'),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
        scrollDirection: Axis.horizontal,
        itemCount: anak.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final item = anak[index];

          return ChoiceChip(
            label: Text(item.nama),
            selected: item.siswaId == terpilih.siswaId,
            onSelected: (_) => onPilih(item),
            selectedColor: AppColors.purpleSoft,
            labelStyle: TextStyle(
              color: item.siswaId == terpilih.siswaId
                  ? AppColors.purple
                  : AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          );
        },
      ),
    );
  }
}

class _RingkasanAnak extends ConsumerWidget {
  const _RingkasanAnak({required this.anak});

  final AnakOrtu anak;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nilaiAsync = ref.watch(nilaiAnakProvider(anak.siswaId));
    final jadwalAsync = ref.watch(jadwalAnakProvider(anak.siswaId));

    final ringkasan = nilaiAsync.maybeWhen(
      data: RingkasanNilai.dari,
      orElse: () => null,
    );
    final hariIni = namaHariIndonesia(DateTime.now());
    final jumlahJadwal = jadwalAsync.maybeWhen(
      data: (rows) =>
          rows.where((row) => row.hari.toLowerCase() == hariIni).length,
      orElse: () => null,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  anak.nama,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                ),
              ),
              if (anak.kelas?.isNotEmpty == true)
                StatusBadge(
                  label: anak.kelas!,
                  tone: StatusTone.purple,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: OrtuStatCard(
                  label: 'Rata-rata nilai',
                  value: AppFormatters.nilai(ringkasan?.rataRata),
                  icon: Icons.insights_rounded,
                  color: AppColors.green,
                  softColor: AppColors.greenSoft,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: OrtuStatCard(
                  label: 'Mata pelajaran',
                  value: ringkasan == null ? '—' : '${ringkasan.jumlah}',
                  icon: Icons.menu_book_rounded,
                  color: AppColors.blue,
                  softColor: AppColors.blueSoft,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: OrtuStatCard(
                  label: 'Jadwal hari ini',
                  value: jumlahJadwal == null ? '—' : '$jumlahJadwal',
                  icon: Icons.calendar_month_rounded,
                  color: AppColors.coral,
                  softColor: AppColors.coralSoft,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TagihanSekolah extends ConsumerWidget {
  const _TagihanSekolah({required this.siswaId, required this.onOpen});

  final int siswaId;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(tagihanOrtuProvider);
    final belum = async.maybeWhen(
      data: (rows) => rows
          .where((item) => item.siswaId == siswaId && !item.lunas)
          .toList(growable: false),
      orElse: () => const <TagihanItem>[],
    );
    final total = belum.fold<int>(0, (jumlah, item) => jumlah + item.nominal);
    final lunas = async.hasValue && belum.isEmpty;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      child: AppCard(
        onTap: onOpen,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Tagihan Sekolah',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      StatusBadge(
                        label: lunas ? 'Lunas' : 'Belum Dibayar',
                        tone: lunas ? StatusTone.success : StatusTone.warning,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    async.isLoading ? 'Memuat...' : AppFormatters.rupiah(total),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: AppColors.navy,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Lihat Tagihan',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.white,
                    ),
                  ),
                  SizedBox(width: 4),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 16,
                    color: AppColors.white,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _JadwalHariIni extends ConsumerWidget {
  const _JadwalHariIni({required this.siswaId});

  final int siswaId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jadwal = ref.watch(jadwalAnakProvider(siswaId));

    return jadwal.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(horizontal: AppSpacing.page),
        child: LinearProgressIndicator(minHeight: 2),
      ),
      error: (error, _) => const Padding(
        padding: EdgeInsets.symmetric(horizontal: AppSpacing.page),
        child: AppCard(child: Text('Jadwal belum dapat dimuat.')),
      ),
      data: (rows) {
        final hariIni = namaHariIndonesia(DateTime.now());
        final tampil = rows
            .where((row) => row.hari.toLowerCase() == hariIni)
            .toList(growable: false)
          ..sort((a, b) => a.jamMulai.compareTo(b.jamMulai));

        if (tampil.isEmpty) {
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
                  Expanded(child: Text('Tidak ada jadwal hari ini.')),
                ],
              ),
            ),
          );
        }

        return Column(
          children: [
            for (final row in tampil)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  0,
                  AppSpacing.page,
                  AppSpacing.sm,
                ),
                child: _KartuJadwal(row: row),
              ),
          ],
        );
      },
    );
  }
}

class _KartuJadwal extends StatelessWidget {
  const _KartuJadwal({required this.row});

  final JadwalItem row;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: AppColors.purpleSoft,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: const Icon(
              Icons.schedule_rounded,
              size: 22,
              color: AppColors.purple,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  row.mataPelajaran,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${row.jamMulai}–${row.jamSelesai}'
                  '${row.ruang == null ? '' : ' • ${row.ruang}'}'
                  '${row.guru.isEmpty ? '' : ' • ${row.guru}'}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 11.5,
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

class _NilaiTerbaru extends ConsumerWidget {
  const _NilaiTerbaru({required this.siswaId});

  final int siswaId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nilai = ref.watch(nilaiAnakProvider(siswaId));

    return nilai.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(horizontal: AppSpacing.page),
        child: LinearProgressIndicator(minHeight: 2),
      ),
      error: (error, _) => const Padding(
        padding: EdgeInsets.symmetric(horizontal: AppSpacing.page),
        child: AppCard(child: Text('Nilai belum dapat dimuat.')),
      ),
      data: (rows) {
        if (rows.isEmpty) {
          return const Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.page),
            child: AppCard(
              child: Text('Belum ada nilai yang dipublikasikan.'),
            ),
          );
        }

        return Column(
          children: [
            for (final item in rows.take(3))
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  0,
                  AppSpacing.page,
                  AppSpacing.sm,
                ),
                child: _KartuNilai(row: item),
              ),
          ],
        );
      },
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
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  row.mataPelajaran,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  row.labelSemester,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 11.5,
                      ),
                ),
              ],
            ),
          ),
          StatusBadge(
            label: AppFormatters.angka(nilai ?? 0),
            tone: (nilai ?? 0) >= 75 ? StatusTone.success : StatusTone.warning,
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
          TextButton(onPressed: onAction, child: Text(actionLabel)),
        ],
      ),
    );
  }
}
