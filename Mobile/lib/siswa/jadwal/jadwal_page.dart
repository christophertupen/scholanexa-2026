import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/state/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/status_badge.dart';
import '../../shared/models/jadwal_item.dart';
import '../state/jadwal_providers.dart';
import '../widgets/mapel_visual.dart';

/// Tab Jadwal siswa: pemilih hari dalam satu pekan dan daftar mata pelajaran
/// dari GraphQL `jadwal(hari:)`.
class JadwalSiswaPage extends ConsumerStatefulWidget {
  const JadwalSiswaPage({super.key});

  @override
  ConsumerState<JadwalSiswaPage> createState() => _JadwalSiswaPageState();
}

class _JadwalSiswaPageState extends ConsumerState<JadwalSiswaPage> {
  late final DateTime _hariIni;
  late String _hariTerpilih;

  @override
  void initState() {
    super.initState();
    _hariIni = DateTime.now();
    _hariTerpilih = namaHariIndonesia(_hariIni);
  }

  /// Senin sampai Sabtu pada pekan berjalan; Minggu ditambahkan bila hari ini
  /// Minggu agar pengguna tetap bisa melihat jadwal hari tersebut.
  List<DateTime> get _tanggalTampil {
    final senin = DateTime(_hariIni.year, _hariIni.month, _hariIni.day)
        .subtract(Duration(days: _hariIni.weekday - 1));
    final tanggal = [
      for (var index = 0; index < 6; index++) senin.add(Duration(days: index)),
    ];

    if (_hariIni.weekday == DateTime.sunday) {
      tanggal.add(senin.add(const Duration(days: 6)));
    }

    return tanggal;
  }

  Future<void> _muatUlang() async {
    final provider = jadwalHariProvider(_hariTerpilih);
    ref.invalidate(provider);

    try {
      await ref.read(provider.future);
    } catch (_) {
      // Pesan kegagalan sudah ditampilkan oleh kartu jadwal.
    }
  }

  void _pilihHari(String hari) {
    if (hari == _hariTerpilih) {
      return;
    }

    setState(() => _hariTerpilih = hari);
  }

  Future<void> _bukaFilterHari() async {
    final dipilih = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.xl),
        ),
      ),
      builder: (context) {
        final textTheme = Theme.of(context).textTheme;

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.lg,
              AppSpacing.page,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pilih Hari',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                for (final tanggal in _tanggalTampil)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      child: Text(
                        '${tanggal.day}',
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    title: Text(AppFormatters.namaHari(tanggal)),
                    subtitle: Text(AppFormatters.tanggalPendek(tanggal)),
                    trailing: _hariTerpilih == namaHariIndonesia(tanggal)
                        ? const Icon(
                            Icons.check_circle_rounded,
                            color: AppColors.coral,
                          )
                        : null,
                    onTap: () => Navigator.of(context).pop(
                      namaHariIndonesia(tanggal),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );

    if (dipilih != null) {
      _pilihHari(dipilih);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    final jadwal = ref.watch(jadwalHariProvider(_hariTerpilih));
    final hariIni = namaHariIndonesia(_hariIni);
    final tanggalTerpilih = _tanggalTampil.firstWhere(
      (tanggal) => namaHariIndonesia(tanggal) == _hariTerpilih,
      orElse: () => _hariIni,
    );
    final kelas = user?.kelas;

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: AppColors.coral,
        onRefresh: _muatUlang,
        child: ListView(
          key: const Key('siswa-jadwal-scroll'),
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.lg,
            AppSpacing.page,
            AppSpacing.xxl,
          ),
          children: [
            _Header(kelas: kelas, onFilter: _bukaFilterHari),
            const SizedBox(height: AppSpacing.xl),
            _DaySelector(
              tanggal: _tanggalTampil,
              hariIni: hariIni,
              terpilih: _hariTerpilih,
              onPilih: _pilihHari,
            ),
            const SizedBox(height: AppSpacing.xl),
            _RingkasanHari(
              tanggal: tanggalTerpilih,
              hariIni: _hariTerpilih == hariIni,
              jumlah: jadwal.valueOrNull?.length,
              memuat: jadwal.isLoading,
            ),
            const SizedBox(height: AppSpacing.md),
            jadwal.when(
              loading: () => const _JadwalLoading(),
              error: (_, __) => _JadwalError(
                onRetry: () => ref.invalidate(
                  jadwalHariProvider(_hariTerpilih),
                ),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return const _JadwalEmpty();
                }

                return Column(
                  key: const Key('jadwal-list'),
                  children: [
                    for (var index = 0; index < items.length; index++) ...[
                      if (index > 0) const SizedBox(height: AppSpacing.sm + 2),
                      _JadwalCard(
                        item: items[index],
                        isToday: _hariTerpilih == hariIni,
                      ),
                    ],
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

class _Header extends StatelessWidget {
  const _Header({required this.kelas, required this.onFilter});

  final String? kelas;
  final VoidCallback onFilter;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final kelasLabel =
        kelas != null && kelas!.isNotEmpty ? ' • Kelas $kelas' : '';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Jadwal Pelajaran',
                key: const Key('jadwal-title'),
                style: textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: AppSpacing.xs + 2),
              Text(
                'Tahun Ajaran ${AppFormatters.tahunAjaran(DateTime.now())}'
                '$kelasLabel',
                style: textTheme.bodySmall,
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Material(
          color: AppColors.surface,
          shape: const CircleBorder(
            side: BorderSide(color: AppColors.border),
          ),
          child: InkWell(
            key: const Key('jadwal-filter'),
            customBorder: const CircleBorder(),
            onTap: onFilter,
            child: const Padding(
              padding: EdgeInsets.all(11),
              child: Icon(
                Icons.tune_rounded,
                size: 20,
                color: AppColors.ink,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DaySelector extends StatelessWidget {
  const _DaySelector({
    required this.tanggal,
    required this.hariIni,
    required this.terpilih,
    required this.onPilih,
  });

  final List<DateTime> tanggal;
  final String hariIni;
  final String terpilih;
  final ValueChanged<String> onPilih;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var index = 0; index < tanggal.length; index++) ...[
          if (index > 0) const SizedBox(width: AppSpacing.sm - 2),
          Expanded(
            child: _DayChip(
              tanggal: tanggal[index],
              selected: namaHariIndonesia(tanggal[index]) == terpilih,
              isToday: namaHariIndonesia(tanggal[index]) == hariIni,
              onTap: () => onPilih(namaHariIndonesia(tanggal[index])),
            ),
          ),
        ],
      ],
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({
    required this.tanggal,
    required this.selected,
    required this.isToday,
    required this.onTap,
  });

  final DateTime tanggal;
  final bool selected;
  final bool isToday;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final warnaLabel =
        selected ? AppColors.white.withOpacity(0.72) : AppColors.textTertiary;
    final warnaTanggal = selected ? AppColors.white : AppColors.ink;

    return Material(
      color: selected ? AppColors.navy : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        side: BorderSide(
          color: selected
              ? AppColors.navy
              : isToday
                  ? AppColors.coral.withOpacity(0.5)
                  : AppColors.border,
        ),
      ),
      child: InkWell(
        key: Key('jadwal-hari-${namaHariIndonesia(tanggal)}'),
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Column(
            children: [
              Text(
                AppFormatters.hariSingkat(tanggal),
                maxLines: 1,
                style: textTheme.labelSmall?.copyWith(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                  color: warnaLabel,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '${tanggal.day}',
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: warnaTanggal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RingkasanHari extends StatelessWidget {
  const _RingkasanHari({
    required this.tanggal,
    required this.hariIni,
    required this.jumlah,
    required this.memuat,
  });

  final DateTime tanggal;
  final bool hariIni;
  final int? jumlah;
  final bool memuat;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final jumlahLabel = jumlah == null
        ? memuat
            ? 'Memuat jadwal...'
            : 'Jadwal belum tersedia'
        : '$jumlah Mata Pelajaran';
    final label = [
      if (hariIni) 'Hari Ini',
      AppFormatters.namaHari(tanggal),
    ].join(', ');

    return Row(
      children: [
        Expanded(
          child: Text(
            '$label • $jumlahLabel',
            style: textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.inkSoft,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(
          'Minggu ke-${AppFormatters.mingguKe(tanggal)}',
          style: textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.coral,
          ),
        ),
      ],
    );
  }
}

class _JadwalCard extends StatelessWidget {
  const _JadwalCard({required this.item, required this.isToday});

  final JadwalItem item;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final visual = mapelVisual(item.mataPelajaran);
    final status = statusJadwal(
      jamMulai: item.jamMulai,
      jamSelesai: item.jamSelesai,
      sekarang: DateTime.now(),
    );
    final berlangsung = isToday && status == StatusJadwal.berlangsung;
    final keterangan = [
      '${item.jamMulai} - ${item.jamSelesai}',
      if (item.ruang != null && item.ruang!.isNotEmpty) item.ruang!,
    ].join(' • ');

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md + 2),
      border: Border.all(
        color: berlangsung ? AppColors.coral : AppColors.border,
        width: berlangsung ? 1.4 : 1,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _JamBlok(
            jam: item.jamMulai,
            icon: visual.$1,
            foreground: visual.$2,
            background: visual.$3,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Flexible(
                      child: Text(
                        item.mataPelajaran,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    if (berlangsung) ...[
                      const SizedBox(width: 5),
                      Container(
                        margin: const EdgeInsets.only(top: 5),
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: AppColors.coral,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  keterangan,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                if (item.guru.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    item.guru,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      fontSize: 11,
                      color: AppColors.textTertiary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          _StatusJadwal(
            item: item,
            isToday: isToday,
            status: status,
          ),
        ],
      ),
    );
  }
}

class _JamBlok extends StatelessWidget {
  const _JamBlok({
    required this.jam,
    required this.icon,
    required this.foreground,
    required this.background,
  });

  final String jam;
  final IconData icon;
  final Color foreground;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 58,
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        children: [
          Icon(icon, size: 19, color: foreground),
          const SizedBox(height: 4),
          Text(
            jam,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: foreground,
                ),
          ),
        ],
      ),
    );
  }
}

class _StatusJadwal extends StatelessWidget {
  const _StatusJadwal({
    required this.item,
    required this.isToday,
    required this.status,
  });

  final JadwalItem item;
  final bool isToday;
  final StatusJadwal status;

  @override
  Widget build(BuildContext context) {
    if (!isToday) {
      return StatusBadge(
        label: '${item.jamMulai} WIB',
        tone: StatusTone.info,
      );
    }

    return switch (status) {
      StatusJadwal.selesai => const StatusBadge(
          label: 'Selesai',
          tone: StatusTone.success,
        ),
      StatusJadwal.berlangsung => const StatusBadge(
          label: 'Berlangsung',
          tone: StatusTone.warning,
          showDot: true,
        ),
      StatusJadwal.akanDatang => StatusBadge(
          label: '${item.jamMulai} WIB',
          tone: StatusTone.info,
        ),
    };
  }
}

class _JadwalLoading extends StatelessWidget {
  const _JadwalLoading();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        children: [
          const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              color: AppColors.coral,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Text(
            'Memuat jadwal...',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _JadwalError extends StatelessWidget {
  const _JadwalError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      border: Border.all(color: AppColors.red.withOpacity(0.2)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            size: 22,
            color: AppColors.red,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Jadwal belum bisa dimuat.',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Periksa koneksi lalu coba lagi.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.xs),
                TextButton(
                  key: const Key('jadwal-coba-lagi'),
                  onPressed: onRetry,
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 30),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text('Coba lagi'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _JadwalEmpty extends StatelessWidget {
  const _JadwalEmpty();

  @override
  Widget build(BuildContext context) {
    return const AppCard(
      child: EmptyState(
        title: 'Tidak ada jadwal.',
        description: 'Belum ada mata pelajaran pada hari ini.',
        icon: Icons.event_busy_outlined,
      ),
    );
  }
}
