import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/files/berkas_picker.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_card.dart';
import '../models/guru_models.dart';
import '../state/guru_providers.dart';

/// Form pembuatan/ubah tugas dengan tenggat dan lampiran opsional.
class BuatTugasPage extends ConsumerStatefulWidget {
  const BuatTugasPage({super.key, this.tugas});

  /// Bila diisi, form berjalan dalam mode ubah.
  final TugasGuru? tugas;

  @override
  ConsumerState<BuatTugasPage> createState() => _BuatTugasPageState();
}

class _BuatTugasPageState extends ConsumerState<BuatTugasPage> {
  final _formKey = GlobalKey<FormState>();
  final _judul = TextEditingController();
  final _deskripsi = TextEditingController();

  KelasDiampuGuru? _kelas;
  MataPelajaranGuru? _mapel;
  DateTime? _deadline;
  BerkasTerpilih? _berkas;
  bool _mengirim = false;
  bool _sudahSiap = false;

  bool get _mengubah => widget.tugas != null;

  @override
  void initState() {
    super.initState();

    final tugas = widget.tugas;

    if (tugas != null) {
      _judul.text = tugas.judul;
      _deskripsi.text = tugas.deskripsi ?? '';
      _deadline = tugas.deadline?.toLocal();
    }
  }

  @override
  void dispose() {
    _judul.dispose();
    _deskripsi.dispose();
    super.dispose();
  }

  /// Menyelaraskan pilihan kelas/mapel dengan data tugas yang diubah.
  void _siapkanPilihan(List<KelasDiampuGuru> daftar) {
    if (_sudahSiap) {
      return;
    }

    _sudahSiap = true;

    final tugas = widget.tugas;

    if (tugas == null) {
      return;
    }

    for (final item in daftar) {
      if (item.kelas.id != tugas.kelasId) {
        continue;
      }

      MataPelajaranGuru? mapel;

      for (final kandidat in item.mataPelajaran) {
        if (kandidat.id == tugas.mataPelajaranId) {
          mapel = kandidat;
          break;
        }
      }

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }

        setState(() {
          _kelas = item;
          _mapel = mapel;
        });
      });

      return;
    }
  }

  Future<void> _pilihBerkas() async {
    try {
      final berkas = await ref.read(guruPemilihBerkasProvider).pilih();

      if (berkas == null || !mounted) {
        return;
      }

      final masalah = periksaBerkas(berkas);

      if (masalah != null) {
        _pesan(masalah);
        return;
      }

      setState(() => _berkas = berkas);
    } catch (_) {
      if (mounted) {
        _pesan('Berkas tidak dapat dibuka. Coba pilih berkas lain.');
      }
    }
  }

  Future<void> _pilihDeadline() async {
    final sekarang = DateTime.now();
    final awal = _deadline ?? sekarang.add(const Duration(days: 7));
    final batasAwal = _deadline != null && _deadline!.isBefore(sekarang)
        ? _deadline!
        : sekarang;

    final tanggal = await showDatePicker(
      context: context,
      initialDate: awal,
      firstDate: batasAwal,
      lastDate: sekarang.add(const Duration(days: 365)),
    );

    if (tanggal == null || !mounted) {
      return;
    }

    final jam = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(
        _deadline ?? sekarang.add(const Duration(days: 7)),
      ),
    );

    if (jam == null) {
      return;
    }

    setState(() {
      _deadline = DateTime(
        tanggal.year,
        tanggal.month,
        tanggal.day,
        jam.hour,
        jam.minute,
      );
    });
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final kelas = _kelas;
    final mapel = _mapel;
    final deadline = _deadline;
    final profil = ref.read(guruProfilProvider).valueOrNull;

    if (kelas == null || mapel == null || deadline == null || profil == null) {
      _pesan('Lengkapi kelas, mata pelajaran, dan tenggat terlebih dahulu.');
      return;
    }

    setState(() => _mengirim = true);

    try {
      final repository = ref.read(guruRepositoryProvider);

      if (_mengubah) {
        await repository.ubahTugas(
          tugasId: widget.tugas!.id,
          guruId: profil.guruId,
          mataPelajaranId: mapel.id,
          kelasId: kelas.kelas.id,
          judul: _judul.text.trim(),
          deskripsi: _deskripsi.text,
          deadline: deadline,
          berkas: _berkas,
        );
      } else {
        await repository.buatTugas(
          guruId: profil.guruId,
          mataPelajaranId: mapel.id,
          kelasId: kelas.kelas.id,
          judul: _judul.text.trim(),
          deskripsi: _deskripsi.text,
          deadline: deadline,
          berkas: _berkas,
        );
      }

      if (!mounted) {
        return;
      }

      Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (mounted) {
        setState(() => _mengirim = false);
        _pesan(error.message);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _mengirim = false);
        _pesan(_mengubah
            ? 'Perubahan tugas belum berhasil disimpan. Coba lagi.'
            : 'Tugas belum berhasil disimpan. Coba lagi.');
      }
    }
  }

  void _pesan(String teks) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(teks)));
  }

  @override
  Widget build(BuildContext context) {
    final kelasAsync = ref.watch(kelasDiampuProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(_mengubah ? 'Ubah Tugas' : 'Buat Tugas'),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.ink,
      ),
      body: SafeArea(
        child: kelasAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.blue),
          ),
          error: (error, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.page),
              child: Text('Kelas belum dapat dimuat: $error'),
            ),
          ),
          data: (kelas) {
            _siapkanPilihan(kelas);

            final mapelTersedia = _kelas?.mataPelajaran ?? const [];

            return Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.page),
                children: [
                  const _Label('Judul tugas'),
                  TextFormField(
                    controller: _judul,
                    decoration: const InputDecoration(
                      hintText: 'Contoh: Latihan Soal Bab 3',
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Judul tugas wajib diisi.';
                      }

                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const _Label('Kelas'),
                  DropdownButtonFormField<KelasDiampuGuru>(
                    value: _kelas,
                    decoration: const InputDecoration(hintText: 'Pilih kelas'),
                    items: [
                      for (final item in kelas)
                        DropdownMenuItem(
                          value: item,
                          child: Text(item.kelas.namaKelas),
                        ),
                    ],
                    onChanged: (value) {
                      setState(() {
                        _kelas = value;
                        _mapel = null;
                      });
                    },
                    validator: (value) =>
                        value == null ? 'Kelas wajib dipilih.' : null,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const _Label('Mata pelajaran'),
                  DropdownButtonFormField<MataPelajaranGuru>(
                    value: _mapel,
                    decoration: const InputDecoration(
                      hintText: 'Pilih mata pelajaran',
                    ),
                    items: [
                      for (final item in mapelTersedia)
                        DropdownMenuItem(
                          value: item,
                          child: Text(item.nama),
                        ),
                    ],
                    onChanged: (value) => setState(() => _mapel = value),
                    validator: (value) =>
                        value == null ? 'Mata pelajaran wajib dipilih.' : null,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const _Label('Tenggat'),
                  AppCard(
                    onTap: _pilihDeadline,
                    child: Row(
                      children: [
                        const Icon(
                          Icons.event_outlined,
                          color: AppColors.blue,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Text(
                            _deadline == null
                                ? 'Pilih tanggal dan jam tenggat'
                                : '${AppFormatters.tanggalPendek(_deadline!)} • '
                                    '${AppFormatters.jamTitik(_deadline!)}',
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                  color: _deadline == null
                                      ? AppColors.textTertiary
                                      : AppColors.ink,
                                ),
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.textTertiary,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const _Label('Instruksi (opsional)'),
                  TextFormField(
                    controller: _deskripsi,
                    minLines: 3,
                    maxLines: 5,
                    decoration: const InputDecoration(
                      hintText: 'Tuliskan instruksi pengerjaan tugas.',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const _Label('Lampiran (opsional)'),
                  _KartuBerkas(
                    berkas: _berkas,
                    namaLama: _mengubah && widget.tugas!.punyaLampiran
                        ? widget.tugas!.fileName ?? 'Lampiran tugas'
                        : null,
                    onPilih: _pilihBerkas,
                    onHapus: () => setState(() => _berkas = null),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  AppButton(
                    label: _mengubah ? 'Simpan Perubahan' : 'Simpan Tugas',
                    icon: Icons.save_outlined,
                    loading: _mengirim,
                    onPressed: _simpan,
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
      ),
    );
  }
}

class _KartuBerkas extends StatelessWidget {
  const _KartuBerkas({
    required this.berkas,
    required this.onPilih,
    required this.onHapus,
    this.namaLama,
  });

  final BerkasTerpilih? berkas;
  final VoidCallback onPilih;
  final VoidCallback onHapus;
  final String? namaLama;

  @override
  Widget build(BuildContext context) {
    if (berkas == null && namaLama != null) {
      return AppCard(
        onTap: onPilih,
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.blueSoft,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: const Icon(
                Icons.insert_drive_file_outlined,
                color: AppColors.blue,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    namaLama!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  Text(
                    'Lampiran saat ini • Ketuk untuk mengganti',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 11.5,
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
      );
    }

    if (berkas == null) {
      return AppCard(
        onTap: onPilih,
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: const Icon(
                Icons.upload_file_outlined,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pilih berkas lampiran',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  Text(
                    'PDF, dokumen, gambar, atau arsip. Maks. 20 MB.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 11.5,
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
      );
    }

    return AppCard(
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.blueSoft,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: const Icon(
              Icons.insert_drive_file_outlined,
              color: AppColors.blue,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  berkas!.nama,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                Text(
                  AppFormatters.ukuranBerkas(berkas!.ukuran),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 11.5,
                      ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onHapus,
            icon: const Icon(Icons.close_rounded),
            tooltip: 'Hapus berkas',
          ),
        ],
      ),
    );
  }
}
