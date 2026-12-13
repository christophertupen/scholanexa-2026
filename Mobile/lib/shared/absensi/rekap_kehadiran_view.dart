import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/status_badge.dart';
import 'absensi_item.dart';

/// Rekap kehadiran siswa dalam satu periode, dipakai modul Siswa dan Orang Tua.
///
/// Menampilkan ringkasan status, filter bulan, rekap per mata pelajaran, dan
/// riwayat catatan terbaru. Data sudah difilter role oleh backend sehingga
/// widget ini cukup menerima daftar catatan milik satu siswa.
class RekapKehadiranView extends StatefulWidget {
  const RekapKehadiranView({
    super.key,
    required this.rows,
    this.header,
    this.keyPrefix = 'rekap',
    this.accent = AppColors.coral,
    this.tampilkanRincianMapel = true,
  });

  final List<AbsensiItem> rows;
  final Widget? header;

  /// Awalan key agar beberapa instans widget dapat diuji berdampingan.
  final String keyPrefix;

  /// Warna aksen pemilih periode dan indikator.
  final Color accent;

  final bool tampilkanRincianMapel;

  @override
  State<RekapKehadiranView> createState() => _RekapKehadiranViewState();
}

class _RekapKehadiranViewState extends State<RekapKehadiranView> {
  static const String _semua = 'semua';

  String _periode = _semua;

  bool _cocokPeriode(AbsensiItem row) {
    if (_periode == _semua) {
      return true;
    }

    final tanggal = row.tanggal;

    return tanggal != null && kunciBulan(tanggal) == _periode;
  }

  @override
  Widget build(BuildContext context) {
    final bulan = bulanTersediaAbsensi(widget.rows);
    final terpilih = widget.rows.where(_cocokPeriode).toList(growable: false);
    final rekap = RekapKehadiran.dari(terpilih);
    final riwayat = terpilih.where((row) => row.tanggal != null).toList()
      ..sort((a, b) => b.tanggal!.compareTo(a.tanggal!));

    return ListView(
      key: Key('${widget.keyPrefix}-scroll'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.lg,
        AppSpacing.page,
        AppSpacing.xxl,
      ),
      children: [
        if (widget.header != null) ...[
          widget.header!,
          const SizedBox(height: AppSpacing.lg),
        ],
        if (widget.rows.isEmpty)
          const EmptyState(
            icon: Icons.fact_check_outlined,
            title: 'Belum ada absensi',
            description:
                'Catatan kehadiran akan muncul setelah guru mengisi absensi.',
          )
        else ...[
          _RingkasanKehadiran(
            rekap: rekap,
            keyPrefix: widget.keyPrefix,
          ),
          const SizedBox(height: AppSpacing.md),
          _PemilihPeriode(
            bulanTersedia: bulan,
            terpilih: _periode,
            accent: widget.accent,
            keyPrefix: widget.keyPrefix,
            onPilih: (nilai) => setState(() => _periode = nilai),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (rekap.total == 0)
            const _KartuTanpaCatatan()
          else ...[
            if (widget.tampilkanRincianMapel) ...[
              _JudulBagian(
                title: 'Rekap per mata pelajaran',
                caption: '${rekap.perMapel.length} mata pelajaran',
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final mapel in rekap.perMapel) ...[
                _KartuMapel(
                  key: ValueKey(
                    '${widget.keyPrefix}-mapel-${mapel.mataPelajaran}',
                  ),
                  mapel: mapel,
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              const SizedBox(height: AppSpacing.xs),
            ],
            if (riwayat.isNotEmpty) ...[
              _JudulBagian(
                title: 'Riwayat kehadiran',
                caption: '${riwayat.length} catatan',
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final row in riwayat) ...[
                _KartuRiwayat(
                  key: ValueKey('${widget.keyPrefix}-riwayat-${row.id}'),
                  row: row,
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
            ],
          ],
        ],
      ],
    );
  }
}

class _RingkasanKehadiran extends StatelessWidget {
  const _RingkasanKehadiran({
    required this.rekap,
    required this.keyPrefix,
  });

  final RekapKehadiran rekap;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${rekap.total} catatan kehadiran',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
            StatusBadge(
              label: rekap.total == 0
                  ? 'Belum ada data'
                  : 'Hadir ${rekap.persen}%',
              tone: rekap.total == 0
                  ? StatusTone.neutral
                  : _tonePersen(rekap.persen),
              showDot: true,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            for (final status in StatusKehadiran.values) ...[
              Expanded(
                child: Container(
                  key: ValueKey('$keyPrefix-ringkasan-${status.apiValue}'),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: _warnaStatus(status).$2,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Column(
                    children: [
                      Text(
                        '${rekap.jumlah[status] ?? 0}',
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: _warnaStatus(status).$1,
                                ),
                      ),
                      Text(
                        status.label,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontSize: 10.5,
                              color: _warnaStatus(status).$1,
                            ),
                      ),
                    ],
                  ),
                ),
              ),
              if (status != StatusKehadiran.values.last)
                const SizedBox(width: AppSpacing.sm),
            ],
          ],
        ),
        if (rekap.total > 0) ...[
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              const Icon(
                Icons.event_available_outlined,
                size: 14,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                '${rekap.pertemuan} pertemuan',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _PemilihPeriode extends StatelessWidget {
  const _PemilihPeriode({
    required this.bulanTersedia,
    required this.terpilih,
    required this.accent,
    required this.keyPrefix,
    required this.onPilih,
  });

  final List<DateTime> bulanTersedia;
  final String terpilih;
  final Color accent;
  final String keyPrefix;
  final ValueChanged<String> onPilih;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _chip(
            key: '$keyPrefix-periode-semua',
            label: 'Semua',
            nilai: 'semua',
          ),
          for (final bulan in bulanTersedia) ...[
            const SizedBox(width: 8),
            _chip(
              key: '$keyPrefix-periode-${kunciBulan(bulan)}',
              label: AppFormatters.bulanTahun(bulan),
              nilai: kunciBulan(bulan),
            ),
          ],
        ],
      ),
    );
  }

  Widget _chip({
    required String key,
    required String label,
    required String nilai,
  }) {
    final aktif = terpilih == nilai;

    return ChoiceChip(
      key: Key(key),
      label: Text(label),
      selected: aktif,
      onSelected: (_) => onPilih(nilai),
      selectedColor: accent.withOpacity(0.12),
      labelStyle: TextStyle(
        color: aktif ? accent : AppColors.textSecondary,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _KartuMapel extends StatelessWidget {
  const _KartuMapel({super.key, required this.mapel});

  final RekapMapel mapel;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  mapel.mataPelajaran,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              StatusBadge(
                label: 'Hadir ${mapel.persen}%',
                tone: _tonePersen(mapel.persen),
                showDot: true,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              for (final status in StatusKehadiran.values) ...[
                Expanded(
                  child: _RincianStatus(
                    status: status,
                    jumlah: mapel.jumlah[status] ?? 0,
                  ),
                ),
                if (status != StatusKehadiran.values.last)
                  const SizedBox(width: AppSpacing.xs),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: LinearProgressIndicator(
              value: mapel.total == 0 ? 0 : mapel.hadir / mapel.total,
              minHeight: 6,
              backgroundColor: AppColors.surfaceMuted,
              valueColor: const AlwaysStoppedAnimation(AppColors.green),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${mapel.hadir} hadir dari ${mapel.total} catatan',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
          ),
        ],
      ),
    );
  }
}

class _KartuRiwayat extends StatelessWidget {
  const _KartuRiwayat({super.key, required this.row});

  final AbsensiItem row;

  @override
  Widget build(BuildContext context) {
    final tanggal = row.tanggal;
    final jam = [
      if (row.jamMulai?.isNotEmpty == true) row.jamMulai,
      if (row.jamSelesai?.isNotEmpty == true) row.jamSelesai,
    ].join('–');
    final catatan = row.keterangan?.trim();

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 4,
            height: 42,
            decoration: BoxDecoration(
              color: _warnaStatus(row.status).$1,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tanggal == null
                      ? 'Tanggal tidak diketahui'
                      : AppFormatters.tanggalPendek(tanggal),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    row.namaMapel,
                    if (jam.isNotEmpty) jam,
                  ].join(' • '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                      ),
                ),
                if (catatan != null && catatan.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    catatan,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 11,
                          color: AppColors.inkSoft,
                        ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          StatusBadge(
            label: row.status.label,
            tone: _warnaStatus(row.status).$3,
          ),
        ],
      ),
    );
  }
}

class _RincianStatus extends StatelessWidget {
  const _RincianStatus({required this.status, required this.jumlah});

  final StatusKehadiran status;
  final int jumlah;

  @override
  Widget build(BuildContext context) {
    final (color, soft, _) = _warnaStatus(status);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: soft,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Column(
        children: [
          Text(
            '$jumlah',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
          ),
          Text(
            status.label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 10,
                  color: color,
                ),
          ),
        ],
      ),
    );
  }
}

class _JudulBagian extends StatelessWidget {
  const _JudulBagian({required this.title, required this.caption});

  final String title;
  final String caption;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
        ),
        Text(
          caption,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
              ),
        ),
      ],
    );
  }
}

class _KartuTanpaCatatan extends StatelessWidget {
  const _KartuTanpaCatatan();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 18,
            color: AppColors.amberDeep,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'Belum ada absensi tersimpan pada periode ini. '
              'Pilih periode lain atau lihat seluruh catatan.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.amberDeep,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

(Color, Color, StatusTone) _warnaStatus(StatusKehadiran status) {
  return switch (status) {
    StatusKehadiran.hadir => (
        AppColors.green,
        AppColors.greenSoft,
        StatusTone.success,
      ),
    StatusKehadiran.sakit => (
        AppColors.amberDeep,
        AppColors.amberSoft,
        StatusTone.warning,
      ),
    StatusKehadiran.izin => (
        AppColors.blue,
        AppColors.blueSoft,
        StatusTone.info,
      ),
    StatusKehadiran.alpa => (
        AppColors.red,
        AppColors.redSoft,
        StatusTone.danger,
      ),
  };
}

StatusTone _tonePersen(int persen) {
  return switch (persen) {
    >= 80 => StatusTone.success,
    >= 60 => StatusTone.warning,
    _ => StatusTone.danger,
  };
}
