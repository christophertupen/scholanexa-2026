import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_error_dialog.dart';
import '../../core/widgets/status_badge.dart';
import '../models/guru_models.dart';
import '../state/guru_providers.dart';
import '../widgets/guru_header.dart';

/// Tab Nilai Guru: pilih kelas/mapel/semester lalu input nilai siswa.
class NilaiGuruPage extends ConsumerStatefulWidget {
  const NilaiGuruPage({super.key});

  @override
  ConsumerState<NilaiGuruPage> createState() => _NilaiGuruPageState();
}

class _NilaiGuruPageState extends ConsumerState<NilaiGuruPage> {
  static const List<String> _semester = ['ganjil', 'genap'];

  KelasDiampuGuru? _kelas;
  MataPelajaranGuru? _mapel;
  TahunAjaranGuru? _tahun;
  String _semesterTerpilih = 'ganjil';

  Future<void> _muatUlang() async {
    ref.invalidate(nilaiGuruProvider);
    ref.invalidate(kelasDiampuProvider);
    ref.invalidate(tahunAjaranGuruProvider);
    await Future.wait([
      _abaikanGagal(ref.read(nilaiGuruProvider.future)),
      _abaikanGagal(ref.read(kelasDiampuProvider.future)),
      _abaikanGagal(ref.read(tahunAjaranGuruProvider.future)),
    ]);
  }

  Future<void> _abaikanGagal(Future<Object?> future) async {
    try {
      await future;
    } catch (_) {}
  }

  Future<void> _inputNilai({
    required SiswaRingkasGuru siswa,
    required int kelasId,
    required int mapelId,
    required NilaiGuru? nilaiLama,
  }) async {
    final tahun = _tahun;
    GuruProfil? profil;

    try {
      profil = await ref.read(guruProfilProvider.future);
    } catch (_) {
      profil = null;
    }

    if (!mounted) {
      return;
    }

    if (tahun == null || profil == null) {
      _pesan('Data tahun ajaran atau profil guru belum siap.');
      return;
    }

    final hasil = await showDialog<_HasilNilai>(
      context: context,
      builder: (context) => _DialogNilaiSemester(
        namaSiswa: siswa.nama,
        nilaiAwal: nilaiLama,
      ),
    );

    if (hasil == null) {
      return;
    }

    try {
      final repo = ref.read(guruRepositoryProvider);

      if (nilaiLama == null) {
        await repo.simpanNilai(
          siswaId: siswa.id,
          mataPelajaranId: mapelId,
          guruId: profil.guruId,
          kelasId: kelasId,
          tahunAjaranId: tahun.id,
          semester: _semesterTerpilih,
          nilai: hasil.nilai,
          catatan: hasil.catatan,
          statusLulus: hasil.status.apiValue,
        );
      } else {
        await repo.ubahNilai(
          nilaiId: nilaiLama.id,
          siswaId: siswa.id,
          mataPelajaranId: mapelId,
          guruId: profil.guruId,
          kelasId: kelasId,
          tahunAjaranId: tahun.id,
          semester: _semesterTerpilih,
          nilai: hasil.nilai,
          catatan: hasil.catatan,
          statusLulus: hasil.status.apiValue,
        );
      }

      ref.invalidate(nilaiGuruProvider);

      if (mounted) {
        _pesan('Nilai ${siswa.nama} berhasil disimpan.', sukses: true);
      }
    } on ApiException catch (error) {
      if (mounted) {
        _pesan(error.message);
      }
    } catch (_) {
      if (mounted) {
        _pesan('Nilai belum berhasil disimpan. Coba lagi.');
      }
    }
  }

  void _pesan(String teks, {bool sukses = false}) {
    if (!sukses) {
      showAppErrorDialog(context, title: 'Nilai Gagal Disimpan', message: teks);
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(teks),
          backgroundColor: AppColors.green,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final kelasAsync = ref.watch(kelasDiampuProvider);
    final tahunAsync = ref.watch(tahunAjaranGuruProvider);
    final nilaiAsync = ref.watch(nilaiGuruProvider);
    // Muat profil sejak awal agar form nilai punya `guruId` saat dibuka.
    ref.watch(guruProfilProvider);

    // Pilih default setelah data tersedia tanpa memanggil setState saat build.
    final kelasRows = kelasAsync.valueOrNull ?? const <KelasDiampuGuru>[];
    final tahunRows = tahunAsync.valueOrNull ?? const <TahunAjaranGuru>[];

    KelasDiampuGuru? kelasTerpilih;

    for (final item in kelasRows) {
      if (item.kelas.id == _kelas?.kelas.id) {
        kelasTerpilih = item;
        break;
      }
    }

    _kelas = kelasTerpilih ?? (kelasRows.isEmpty ? null : kelasRows.first);

    TahunAjaranGuru? tahunTerpilih;

    for (final item in tahunRows) {
      if (item.id == _tahun?.id) {
        tahunTerpilih = item;
        break;
      }
    }

    _tahun = tahunTerpilih ??
        (tahunRows.isEmpty
            ? null
            : tahunRows.firstWhere(
                (row) => row.isActive,
                orElse: () => tahunRows.first,
              ));

    final mapelTersedia = _kelas?.mataPelajaran ?? const <MataPelajaranGuru>[];
    MataPelajaranGuru? mapelTerpilih;

    for (final item in mapelTersedia) {
      if (item.id == _mapel?.id) {
        mapelTerpilih = item;
        break;
      }
    }

    _mapel =
        mapelTerpilih ?? (mapelTersedia.isEmpty ? null : mapelTersedia.first);

    return SafeArea(
      child: RefreshIndicator(
        color: AppColors.blue,
        onRefresh: _muatUlang,
        child: ListView(
          padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
          children: [
            const GuruHeader(
              title: 'Nilai',
              subtitle: 'Input dan perbarui nilai semester siswa.',
            ),
            if (kelasAsync.isLoading || tahunAsync.isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: AppSpacing.page),
                child: LinearProgressIndicator(minHeight: 2),
              ),
            if (kelasAsync.hasError || tahunAsync.hasError)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: GuruErrorState(
                  message: 'Data kelas atau tahun ajaran belum dapat dimuat.',
                  onRetry: _muatUlang,
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
              child: AppCard(
                child: Column(
                  children: [
                    _DropdownField<KelasDiampuGuru>(
                      label: 'Kelas',
                      value: _kelas,
                      items: [
                        for (final item in kelasRows)
                          DropdownMenuItem(
                            value: item,
                            child: Text(item.kelas.namaKelas),
                          ),
                      ],
                      onChanged: (value) => setState(() {
                        _kelas = value;
                        _mapel = null;
                      }),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _DropdownField<MataPelajaranGuru>(
                      label: 'Mata pelajaran',
                      value: _mapel,
                      items: [
                        for (final item in mapelTersedia)
                          DropdownMenuItem(
                            value: item,
                            child: Text(item.nama),
                          ),
                      ],
                      onChanged: (value) => setState(() => _mapel = value),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _DropdownField<TahunAjaranGuru>(
                      label: 'Tahun ajaran',
                      value: _tahun,
                      items: [
                        for (final item in tahunRows)
                          DropdownMenuItem(
                            value: item,
                            child: Text(
                              '${item.tahunAjaran}'
                              '${item.isActive ? ' (aktif)' : ''}',
                            ),
                          ),
                      ],
                      onChanged: (value) => setState(() => _tahun = value),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _DropdownField<String>(
                      label: 'Semester',
                      value: _semesterTerpilih,
                      items: [
                        for (final item in _semester)
                          DropdownMenuItem(
                            value: item,
                            child: Text(
                              item[0].toUpperCase() + item.substring(1),
                            ),
                          ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _semesterTerpilih = value);
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (_kelas == null || _mapel == null || _tahun == null)
              const GuruEmptyState(
                icon: Icons.tune_rounded,
                title: 'Pilih kelas dan mapel',
                message:
                    'Lengkapi filter di atas untuk menampilkan daftar siswa.',
              )
            else
              _DaftarSiswaNilai(
                kelasId: _kelas!.kelas.id,
                mapelId: _mapel!.id,
                semester: _semesterTerpilih,
                tahunAjaranId: _tahun!.id,
                nilaiAsync: nilaiAsync,
                onPilih: _inputNilai,
                onRetry: () => ref.invalidate(nilaiGuruProvider),
              ),
          ],
        ),
      ),
    );
  }
}

class _DaftarSiswaNilai extends ConsumerWidget {
  const _DaftarSiswaNilai({
    required this.kelasId,
    required this.mapelId,
    required this.semester,
    required this.tahunAjaranId,
    required this.nilaiAsync,
    required this.onPilih,
    required this.onRetry,
  });

  final int kelasId;
  final int mapelId;
  final String semester;
  final int tahunAjaranId;
  final AsyncValue<List<NilaiGuru>> nilaiAsync;
  final Future<void> Function({
    required SiswaRingkasGuru siswa,
    required int kelasId,
    required int mapelId,
    required NilaiGuru? nilaiLama,
  }) onPilih;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final siswaAsync = ref.watch(siswaPerKelasProvider(kelasId));

    return siswaAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.xxl),
        child: Center(
          child: CircularProgressIndicator(color: AppColors.blue),
        ),
      ),
      error: (error, _) => GuruErrorState(
        message: 'Daftar siswa belum dapat dimuat.',
        onRetry: () => ref.invalidate(siswaPerKelasProvider(kelasId)),
      ),
      data: (siswa) {
        if (siswa.isEmpty) {
          return const GuruEmptyState(
            icon: Icons.groups_2_outlined,
            title: 'Belum ada siswa',
            message: 'Kelas ini belum memiliki siswa.',
          );
        }

        final nilaiRows = nilaiAsync.valueOrNull ?? const <NilaiGuru>[];

        return Column(
          children: [
            for (final item in siswa)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  0,
                  AppSpacing.page,
                  AppSpacing.sm,
                ),
                child: _KartuNilaiSiswa(
                  siswa: item,
                  nilai: _cariNilai(nilaiRows, item.id),
                  onTap: (nilaiLama) => onPilih(
                    siswa: item,
                    kelasId: kelasId,
                    mapelId: mapelId,
                    nilaiLama: nilaiLama,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  NilaiGuru? _cariNilai(List<NilaiGuru> rows, int siswaId) {
    for (final row in rows) {
      if (row.siswaId == siswaId &&
          row.mataPelajaranId == mapelId &&
          row.tahunAjaranId == tahunAjaranId &&
          row.semester == semester) {
        return row;
      }
    }

    return null;
  }
}

class _KartuNilaiSiswa extends StatelessWidget {
  const _KartuNilaiSiswa({
    required this.siswa,
    required this.nilai,
    required this.onTap,
  });

  final SiswaRingkasGuru siswa;
  final NilaiGuru? nilai;
  final ValueChanged<NilaiGuru?> onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: () => onTap(nilai),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.blueSoft,
            child: Text(
              AppFormatters.inisial(siswa.nama),
              style: const TextStyle(
                color: AppColors.blue,
                fontWeight: FontWeight.w700,
                fontSize: 12,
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
                const SizedBox(height: 2),
                Text(
                  'NIS ${siswa.nis}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 11.5,
                      ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (nilai?.nilai != null)
                StatusBadge(
                  label: AppFormatters.angka(nilai!.nilai!),
                  tone: (nilai!.nilai ?? 0) >= 75
                      ? StatusTone.success
                      : StatusTone.warning,
                )
              else
                const StatusBadge(
                  label: 'Belum ada',
                  tone: StatusTone.neutral,
                ),
              if (nilai != null &&
                  nilai!.statusKelulusan != StatusKelulusanGuru.belum) ...[
                const SizedBox(height: 4),
                StatusBadge(
                  label: nilai!.statusKelulusan.label,
                  tone: nilai!.statusKelulusan == StatusKelulusanGuru.lulus
                      ? StatusTone.success
                      : StatusTone.danger,
                ),
              ],
            ],
          ),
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

class _DialogNilaiSemester extends StatefulWidget {
  const _DialogNilaiSemester({
    required this.namaSiswa,
    required this.nilaiAwal,
  });

  final String namaSiswa;
  final NilaiGuru? nilaiAwal;

  @override
  State<_DialogNilaiSemester> createState() => _DialogNilaiSemesterState();
}

class _DialogNilaiSemesterState extends State<_DialogNilaiSemester> {
  late final TextEditingController _nilai = TextEditingController(
    text: widget.nilaiAwal?.nilai == null
        ? ''
        : AppFormatters.angka(widget.nilaiAwal!.nilai!),
  );
  late final TextEditingController _catatan = TextEditingController(
    text: widget.nilaiAwal?.catatanGuru ?? '',
  );
  late StatusKelulusanGuru _status =
      widget.nilaiAwal?.statusKelulusan ?? StatusKelulusanGuru.belum;
  String? _error;

  @override
  void dispose() {
    _nilai.dispose();
    _catatan.dispose();
    super.dispose();
  }

  void _simpan() {
    final nilai = double.tryParse(_nilai.text.trim().replaceAll(',', '.'));

    if (nilai == null || nilai < 0 || nilai > 100) {
      setState(() => _error = 'Nilai harus berupa angka 0–100.');
      return;
    }

    Navigator.of(context).pop(
      _HasilNilai(
        nilai: nilai,
        catatan: _catatan.text.trim(),
        status: _status,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Nilai ${widget.namaSiswa}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _nilai,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Nilai (0–100)',
              errorText: _error,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _catatan,
            minLines: 2,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Catatan guru (opsional)',
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          DropdownButtonFormField<StatusKelulusanGuru>(
            key: const Key('nilai-status-kelulusan'),
            value: _status,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Status kelulusan',
            ),
            items: [
              for (final status in StatusKelulusanGuru.values)
                DropdownMenuItem(
                  value: status,
                  child: Text(status.label),
                ),
            ],
            onChanged: (value) {
              if (value != null) {
                setState(() => _status = value);
              }
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _simpan,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}

class _HasilNilai {
  const _HasilNilai({
    required this.nilai,
    required this.catatan,
    required this.status,
  });

  final double nilai;
  final String? catatan;
  final StatusKelulusanGuru status;
}

class _DropdownField<T> extends StatelessWidget {
  const _DropdownField({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<T>(
      value: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: items,
      onChanged: items.isEmpty ? null : onChanged,
    );
  }
}
