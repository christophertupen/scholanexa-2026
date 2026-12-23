import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_error_dialog.dart';
import '../models/guru_models.dart';
import '../state/guru_providers.dart';
import 'rekap_absensi_page.dart';

/// Input absensi siswa untuk satu jadwal mengajar pada tanggal tertentu.
class AbsensiGuruPage extends ConsumerStatefulWidget {
  const AbsensiGuruPage({super.key, required this.jadwal});

  final JadwalGuru jadwal;

  @override
  ConsumerState<AbsensiGuruPage> createState() => _AbsensiGuruPageState();
}

class _AbsensiGuruPageState extends ConsumerState<AbsensiGuruPage> {
  static const List<String> _namaHari = [
    'senin',
    'selasa',
    'rabu',
    'kamis',
    'jumat',
    'sabtu',
    'minggu',
  ];

  late DateTime _tanggal;
  final Map<int, StatusKehadiranGuru> _status = {};
  final Map<int, String> _catatan = {};
  String? _prefillUntuk;
  bool _menyimpan = false;

  @override
  void initState() {
    super.initState();
    _tanggal = _tanggalAwal();
  }

  /// Tanggal terakhir yang jatuh pada hari jadwal (termasuk hari ini).
  DateTime _tanggalAwal() {
    final sekarang = _tanggalSaja(DateTime.now());
    final target = _namaHari.indexOf(widget.jadwal.hari.toLowerCase());

    if (target < 0) {
      return sekarang;
    }

    final selisih = (sekarang.weekday - (target + 1)) % 7;

    return sekarang.subtract(Duration(days: selisih));
  }

  String get _kunci => '${widget.jadwal.id}-${_tanggalApi(_tanggal)}';

  bool get _tanggalCocok =>
      _namaHari[_tanggal.weekday - 1] == widget.jadwal.hari.toLowerCase();

  static DateTime _tanggalSaja(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  static String _tanggalApi(DateTime value) {
    String dua(int angka) => angka.toString().padLeft(2, '0');

    return '${value.year}-${dua(value.month)}-${dua(value.day)}';
  }

  void _terapkanPrefill(List<AbsensiGuru> rows) {
    if (_prefillUntuk == _kunci) {
      return;
    }

    _prefillUntuk = _kunci;

    final status = <int, StatusKehadiranGuru>{};
    final catatan = <int, String>{};

    for (final row in rows) {
      status[row.siswaId] = row.status;

      final isi = row.keterangan?.trim() ?? '';

      if (isi.isNotEmpty) {
        catatan[row.siswaId] = isi;
      }
    }

    setState(() {
      _status
        ..clear()
        ..addAll(status);
      _catatan
        ..clear()
        ..addAll(catatan);
    });
  }

  Future<void> _pilihTanggal() async {
    final sekarang = DateTime.now();
    final hasil = await showDatePicker(
      context: context,
      initialDate: _tanggal,
      firstDate: DateTime(sekarang.year - 1),
      lastDate: DateTime(sekarang.year + 1),
    );

    if (hasil == null || !mounted) {
      return;
    }

    setState(() {
      _tanggal = _tanggalSaja(hasil);
      _prefillUntuk = null;
      _status.clear();
      _catatan.clear();
    });
  }

  void _tandaiSemuaHadir(List<SiswaRingkasGuru> siswa) {
    setState(() {
      _catatan.clear();

      for (final row in siswa) {
        _status[row.id] = StatusKehadiranGuru.hadir;
      }
    });
  }

  Future<void> _simpan(List<SiswaRingkasGuru> siswa) async {
    if (_menyimpan || siswa.isEmpty) {
      return;
    }

    final items = [
      for (final row in siswa)
        AbsensiItemGuru(
          siswaId: row.id,
          status: _status[row.id] ?? StatusKehadiranGuru.hadir,
          keterangan: _catatan[row.id],
        ),
    ];

    setState(() => _menyimpan = true);

    try {
      await ref.read(guruRepositoryProvider).simpanAbsensiBulk(
            jadwalId: widget.jadwal.id,
            tanggal: _tanggal,
            items: items,
          );
      ref.invalidate(
        absensiGuruProvider(
          (jadwalId: widget.jadwal.id, tanggal: _tanggal),
        ),
      );

      if (mounted) {
        _pesan('Absensi berhasil disimpan.', sukses: true);
      }
    } on ApiException catch (error) {
      if (mounted) {
        _pesan(error.message);
      }
    } catch (_) {
      if (mounted) {
        _pesan('Absensi gagal disimpan. Coba lagi.');
      }
    } finally {
      if (mounted) {
        setState(() => _menyimpan = false);
      }
    }
  }

  void _pesan(String teks, {bool sukses = false}) {
    if (!sukses) {
      showAppErrorDialog(context, title: 'Absensi Gagal Disimpan', message: teks);
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(teks)));
  }

  @override
  Widget build(BuildContext context) {
    final param = (jadwalId: widget.jadwal.id, tanggal: _tanggal);
    final siswaAsync = ref.watch(siswaPerKelasProvider(widget.jadwal.kelas.id));

    ref.listen(absensiGuruProvider(param), (_, next) {
      next.whenData(_terapkanPrefill);
    });

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Isi Absensi'),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.ink,
        actions: [
          IconButton(
            key: const Key('absensi-rekap'),
            tooltip: 'Rekap absensi',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => RekapAbsensiGuruPage(jadwal: widget.jadwal),
              ),
            ),
            icon: const Icon(Icons.insights_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: siswaAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.blue),
          ),
          error: (error, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.page),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.cloud_off_rounded,
                    size: 36,
                    color: AppColors.textTertiary,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const Text('Daftar siswa belum dapat dimuat.'),
                  const SizedBox(height: AppSpacing.md),
                  OutlinedButton.icon(
                    onPressed: () => ref.invalidate(
                      siswaPerKelasProvider(widget.jadwal.kelas.id),
                    ),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Coba lagi'),
                  ),
                ],
              ),
            ),
          ),
          data: (siswa) => _isiSiswa(context, siswa),
        ),
      ),
    );
  }

  Widget _isiSiswa(BuildContext context, List<SiswaRingkasGuru> siswa) {
    final ringkasan = <StatusKehadiranGuru, int>{
      for (final status in StatusKehadiranGuru.values) status: 0,
    };

    for (final row in siswa) {
      final status = _status[row.id] ?? StatusKehadiranGuru.hadir;
      ringkasan[status] = (ringkasan[status] ?? 0) + 1;
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.lg,
        AppSpacing.page,
        AppSpacing.xxl,
      ),
      children: [
        _KartuJadwal(jadwal: widget.jadwal),
        const SizedBox(height: AppSpacing.md),
        AppCard(
          onTap: _pilihTanggal,
          child: Row(
            children: [
              const Icon(Icons.event_outlined, color: AppColors.blue),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppFormatters.hariSingkat(_tanggal),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                    ),
                    Text(
                      AppFormatters.tanggalLengkap(_tanggal),
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textTertiary,
              ),
            ],
          ),
        ),
        if (!_tanggalCocok) ...[
          const SizedBox(height: AppSpacing.sm),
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
                    'Jadwal ini berlangsung pada ${_labelHari(widget.jadwal.hari)}. '
                    'Pastikan tanggal yang dipilih tetap sesuai.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.amberDeep,
                        ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            for (final status in StatusKehadiranGuru.values) ...[
              Expanded(
                child: _KotakRingkasan(
                  status: status,
                  jumlah: ringkasan[status] ?? 0,
                ),
              ),
              if (status != StatusKehadiranGuru.values.last)
                const SizedBox(width: AppSpacing.sm),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: Text(
                '${siswa.length} siswa',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
            TextButton.icon(
              onPressed: siswa.isEmpty ? null : () => _tandaiSemuaHadir(siswa),
              icon: const Icon(Icons.done_all_rounded, size: 18),
              label: const Text('Semua hadir'),
            ),
          ],
        ),
        if (siswa.isEmpty)
          const AppCard(
            child: Text('Belum ada siswa pada kelas ini.'),
          )
        else
          for (final row in siswa) ...[
            _KartuSiswa(
              siswa: row,
              status: _status[row.id] ?? StatusKehadiranGuru.hadir,
              catatan: _catatan[row.id] ?? '',
              catatanKey: ValueKey('catatan-${row.id}-$_prefillUntuk'),
              onStatus: (status) => setState(() {
                _status[row.id] = status;

                if (status == StatusKehadiranGuru.hadir) {
                  _catatan.remove(row.id);
                }
              }),
              onCatatan: (value) => _catatan[row.id] = value,
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        const SizedBox(height: AppSpacing.md),
        AppButton(
          label: 'Simpan Absensi',
          icon: Icons.save_outlined,
          loading: _menyimpan,
          onPressed: siswa.isEmpty ? null : () => _simpan(siswa),
        ),
      ],
    );
  }

  static String _labelHari(String hari) {
    if (hari.isEmpty) {
      return hari;
    }

    return '${hari[0].toUpperCase()}${hari.substring(1)}';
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
              Icons.menu_book_rounded,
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
                  jadwal.mataPelajaran.nama,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${jadwal.kelas.namaKelas} • ${jadwal.jamMulai}–${jadwal.jamSelesai}'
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

class _KotakRingkasan extends StatelessWidget {
  const _KotakRingkasan({required this.status, required this.jumlah});

  final StatusKehadiranGuru status;
  final int jumlah;

  @override
  Widget build(BuildContext context) {
    final (color, soft) = switch (status) {
      StatusKehadiranGuru.hadir => (AppColors.green, AppColors.greenSoft),
      StatusKehadiranGuru.sakit => (AppColors.amberDeep, AppColors.amberSoft),
      StatusKehadiranGuru.izin => (AppColors.blue, AppColors.blueSoft),
      StatusKehadiranGuru.alpa => (AppColors.red, AppColors.redSoft),
    };

    return Container(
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

class _KartuSiswa extends StatelessWidget {
  const _KartuSiswa({
    required this.siswa,
    required this.status,
    required this.catatan,
    required this.catatanKey,
    required this.onStatus,
    required this.onCatatan,
  });

  final SiswaRingkasGuru siswa;
  final StatusKehadiranGuru status;
  final String catatan;
  final Key catatanKey;
  final ValueChanged<StatusKehadiranGuru> onStatus;
  final ValueChanged<String> onCatatan;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: AppColors.navySoft,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  AppFormatters.inisial(siswa.nama),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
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
                      'NIS ${siswa.nis}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              for (final pilihan in StatusKehadiranGuru.values)
                ChoiceChip(
                  label: Text(pilihan.label),
                  selected: pilihan == status,
                  onSelected: (_) => onStatus(pilihan),
                  visualDensity: VisualDensity.compact,
                  selectedColor: _warna(pilihan).withOpacity(0.14),
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight:
                        pilihan == status ? FontWeight.w700 : FontWeight.w500,
                    color: pilihan == status
                        ? _warna(pilihan)
                        : AppColors.textSecondary,
                  ),
                ),
            ],
          ),
          if (status != StatusKehadiranGuru.hadir) ...[
            const SizedBox(height: AppSpacing.sm),
            TextFormField(
              key: catatanKey,
              initialValue: catatan,
              onChanged: onCatatan,
              maxLength: 255,
              decoration: const InputDecoration(
                hintText: 'Keterangan (opsional)',
                counterText: '',
                isDense: true,
              ),
            ),
          ],
        ],
      ),
    );
  }

  static Color _warna(StatusKehadiranGuru status) {
    return switch (status) {
      StatusKehadiranGuru.hadir => AppColors.green,
      StatusKehadiranGuru.sakit => AppColors.amberDeep,
      StatusKehadiranGuru.izin => AppColors.blue,
      StatusKehadiranGuru.alpa => AppColors.red,
    };
  }
}
