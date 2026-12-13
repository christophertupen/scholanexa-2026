import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/status_badge.dart';
import '../models/guru_models.dart';
import '../state/guru_providers.dart';
import '../widgets/guru_header.dart';

/// Rekap kehadiran seluruh siswa pada satu jadwal mengajar.
///
/// Data diambil dari riwayat `GET /api/absensi?jadwal_id=...`, lalu dihitung
/// per siswa untuk periode yang dipilih (semua data atau satu bulan).
class RekapAbsensiGuruPage extends ConsumerStatefulWidget {
  const RekapAbsensiGuruPage({super.key, required this.jadwal});

  final JadwalGuru jadwal;

  @override
  ConsumerState<RekapAbsensiGuruPage> createState() =>
      _RekapAbsensiGuruPageState();
}

class _RekapAbsensiGuruPageState extends ConsumerState<RekapAbsensiGuruPage> {
  static const String _semua = 'semua';

  String _periode = _semua;

  static String _kunciBulan(DateTime value) {
    final bulan = value.month.toString().padLeft(2, '0');

    return '${value.year}-$bulan';
  }

  @override
  Widget build(BuildContext context) {
    final siswa = ref.watch(siswaPerKelasProvider(widget.jadwal.kelas.id));
    final absensi = ref.watch(riwayatAbsensiGuruProvider(widget.jadwal.id));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Rekap Absensi'),
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        actions: [
          IconButton(
            key: const Key('rekap-muat-ulang'),
            tooltip: 'Muat ulang',
            onPressed: () {
              ref.invalidate(siswaPerKelasProvider(widget.jadwal.kelas.id));
              ref.invalidate(riwayatAbsensiGuruProvider(widget.jadwal.id));
            },
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.blue,
        onRefresh: () async {
          ref.invalidate(siswaPerKelasProvider(widget.jadwal.kelas.id));
          ref.invalidate(riwayatAbsensiGuruProvider(widget.jadwal.id));

          await ref.read(
            riwayatAbsensiGuruProvider(widget.jadwal.id).future,
          );
        },
        child: _isi(siswa, absensi),
      ),
    );
  }

  Widget _isi(
    AsyncValue<List<SiswaRingkasGuru>> siswa,
    AsyncValue<List<AbsensiGuru>> absensi,
  ) {
    if (siswa.isLoading || absensi.isLoading) {
      return ListView(
        children: const [
          SizedBox(height: 120),
          Center(
            child: CircularProgressIndicator(color: AppColors.blue),
          ),
        ],
      );
    }

    if (siswa.hasError) {
      return ListView(
        children: [
          GuruErrorState(
            message: 'Daftar siswa belum dapat dimuat.',
            onRetry: () => ref.invalidate(
              siswaPerKelasProvider(widget.jadwal.kelas.id),
            ),
          ),
        ],
      );
    }

    if (absensi.hasError) {
      return ListView(
        children: [
          GuruErrorState(
            message: 'Riwayat absensi belum dapat dimuat.',
            onRetry: () => ref.invalidate(
              riwayatAbsensiGuruProvider(widget.jadwal.id),
            ),
          ),
        ],
      );
    }

    final daftarSiswa = siswa.requireValue;
    final riwayat = absensi.requireValue;
    final bulanTersedia = _bulanTersedia(riwayat);
    final terpilih = riwayat.where(_cocokPeriode).toList(growable: false);

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.sm,
        AppSpacing.page,
        AppSpacing.xxl,
      ),
      children: [
        _KartuJadwal(jadwal: widget.jadwal),
        const SizedBox(height: AppSpacing.md),
        _RingkasanPeriode(rows: terpilih),
        const SizedBox(height: AppSpacing.md),
        _PemilihPeriode(
          bulanTersedia: bulanTersedia,
          terpilih: _periode,
          onPilih: (nilai) => setState(() => _periode = nilai),
        ),
        const SizedBox(height: AppSpacing.md),
        if (daftarSiswa.isEmpty)
          const AppCard(child: Text('Belum ada siswa pada kelas ini.'))
        else ...[
          if (terpilih.isEmpty)
            AppCard(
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
                      'Rekap tetap menampilkan seluruh siswa dengan nilai nol.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.amberDeep,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          if (terpilih.isEmpty) const SizedBox(height: AppSpacing.sm),
          for (final row in daftarSiswa) ...[
            _KartuRekapSiswa(
              key: ValueKey('rekap-siswa-${row.id}'),
              siswa: row,
              rows: terpilih.where((item) => item.siswaId == row.id),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ],
      ],
    );
  }

  List<DateTime> _bulanTersedia(List<AbsensiGuru> rows) {
    final bulan = <String, DateTime>{};

    for (final row in rows) {
      final tanggal = row.tanggal;

      if (tanggal == null) {
        continue;
      }

      bulan[_kunciBulan(tanggal)] = DateTime(tanggal.year, tanggal.month);
    }

    final hasil = bulan.values.toList(growable: false)
      ..sort((a, b) => b.compareTo(a));

    return hasil;
  }

  bool _cocokPeriode(AbsensiGuru row) {
    if (_periode == _semua) {
      return true;
    }

    final tanggal = row.tanggal;

    return tanggal != null && _kunciBulan(tanggal) == _periode;
  }
}

class _PemilihPeriode extends StatelessWidget {
  const _PemilihPeriode({
    required this.bulanTersedia,
    required this.terpilih,
    required this.onPilih,
  });

  final List<DateTime> bulanTersedia;
  final String terpilih;
  final ValueChanged<String> onPilih;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          ChoiceChip(
            key: const Key('rekap-periode-semua'),
            label: const Text('Semua'),
            selected: terpilih == _RekapAbsensiGuruPageState._semua,
            onSelected: (_) => onPilih(_RekapAbsensiGuruPageState._semua),
            selectedColor: AppColors.blueSoft,
            labelStyle: TextStyle(
              color: terpilih == _RekapAbsensiGuruPageState._semua
                  ? AppColors.blue
                  : AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          for (final bulan in bulanTersedia) ...[
            const SizedBox(width: 8),
            ChoiceChip(
              key: Key(
                'rekap-periode-${bulan.year}-${bulan.month.toString().padLeft(2, '0')}',
              ),
              label: Text(AppFormatters.bulanTahun(bulan)),
              selected:
                  terpilih == _RekapAbsensiGuruPageState._kunciBulan(bulan),
              onSelected: (_) =>
                  onPilih(_RekapAbsensiGuruPageState._kunciBulan(bulan)),
              selectedColor: AppColors.blueSoft,
              labelStyle: TextStyle(
                color: terpilih == _RekapAbsensiGuruPageState._kunciBulan(bulan)
                    ? AppColors.blue
                    : AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RingkasanPeriode extends StatelessWidget {
  const _RingkasanPeriode({required this.rows});

  final List<AbsensiGuru> rows;

  @override
  Widget build(BuildContext context) {
    final jumlah = <StatusKehadiranGuru, int>{
      for (final status in StatusKehadiranGuru.values) status: 0,
    };

    for (final row in rows) {
      jumlah[row.status] = (jumlah[row.status] ?? 0) + 1;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${rows.length} catatan kehadiran',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
            Text(
              '${_jumlahPertemuan(rows)} pertemuan',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            for (final status in StatusKehadiranGuru.values) ...[
              Expanded(
                child: _KotakRingkasan(
                  status: status,
                  jumlah: jumlah[status] ?? 0,
                ),
              ),
              if (status != StatusKehadiranGuru.values.last)
                const SizedBox(width: AppSpacing.sm),
            ],
          ],
        ),
      ],
    );
  }

  int _jumlahPertemuan(List<AbsensiGuru> rows) {
    final tanggal = <String>{};

    for (final row in rows) {
      final nilai = row.tanggal;

      if (nilai != null) {
        tanggal.add('${nilai.year}-${nilai.month}-${nilai.day}');
      }
    }

    return tanggal.length;
  }
}

class _KotakRingkasan extends StatelessWidget {
  const _KotakRingkasan({required this.status, required this.jumlah});

  final StatusKehadiranGuru status;
  final int jumlah;

  @override
  Widget build(BuildContext context) {
    final (color, soft) = _warnaStatus(status);

    return Container(
      key: ValueKey('rekap-ringkasan-${status.apiValue}'),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: soft,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        children: [
          Text(
            '$jumlah',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
          ),
          Text(
            status.label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 10.5,
                  color: color,
                ),
          ),
        ],
      ),
    );
  }
}

class _KartuRekapSiswa extends StatelessWidget {
  const _KartuRekapSiswa({
    super.key,
    required this.siswa,
    required this.rows,
  });

  final SiswaRingkasGuru siswa;
  final Iterable<AbsensiGuru> rows;

  @override
  Widget build(BuildContext context) {
    final jumlah = <StatusKehadiranGuru, int>{
      for (final status in StatusKehadiranGuru.values) status: 0,
    };
    var total = 0;

    for (final row in rows) {
      jumlah[row.status] = (jumlah[row.status] ?? 0) + 1;
      total++;
    }

    final hadir = jumlah[StatusKehadiranGuru.hadir] ?? 0;
    final persen = total == 0 ? 0 : ((hadir / total) * 100).round();
    final (tone, _) = switch (persen) {
      >= 80 => (StatusTone.success, AppColors.green),
      >= 60 => (StatusTone.warning, AppColors.amberDeep),
      _ => (StatusTone.danger, AppColors.red),
    };

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(
                  color: AppColors.navySoft,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  AppFormatters.inisial(siswa.nama),
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy,
                      ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      siswa.nama,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    Text(
                      siswa.nis.isEmpty ? 'NIS -' : 'NIS ${siswa.nis}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                    ),
                  ],
                ),
              ),
              StatusBadge(
                label: total == 0 ? 'Belum ada data' : 'Hadir $persen%',
                tone: total == 0 ? StatusTone.neutral : tone,
                showDot: true,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              for (final status in StatusKehadiranGuru.values) ...[
                Expanded(
                  child: _RincianStatus(
                    status: status,
                    jumlah: jumlah[status] ?? 0,
                  ),
                ),
                if (status != StatusKehadiranGuru.values.last)
                  const SizedBox(width: AppSpacing.xs),
              ],
            ],
          ),
          if (total > 0) ...[
            const SizedBox(height: AppSpacing.sm),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              child: LinearProgressIndicator(
                value: hadir / total,
                minHeight: 6,
                backgroundColor: AppColors.surfaceMuted,
                valueColor: const AlwaysStoppedAnimation(AppColors.green),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              '$hadir hadir dari $total catatan',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RincianStatus extends StatelessWidget {
  const _RincianStatus({required this.status, required this.jumlah});

  final StatusKehadiranGuru status;
  final int jumlah;

  @override
  Widget build(BuildContext context) {
    final (color, soft) = _warnaStatus(status);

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

class _KartuJadwal extends StatelessWidget {
  const _KartuJadwal({required this.jadwal});

  final JadwalGuru jadwal;

  @override
  Widget build(BuildContext context) {
    return AppCard(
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
              Icons.insights_rounded,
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
                  '${jadwal.mataPelajaran.nama} • ${jadwal.kelas.namaKelas}',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${jadwal.jamMulai}–${jadwal.jamSelesai}'
                  '${jadwal.ruang == null ? '' : ' • ${jadwal.ruang}'}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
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

(Color, Color) _warnaStatus(StatusKehadiranGuru status) {
  return switch (status) {
    StatusKehadiranGuru.hadir => (AppColors.green, AppColors.greenSoft),
    StatusKehadiranGuru.sakit => (AppColors.amberDeep, AppColors.amberSoft),
    StatusKehadiranGuru.izin => (AppColors.blue, AppColors.blueSoft),
    StatusKehadiranGuru.alpa => (AppColors.red, AppColors.redSoft),
  };
}
