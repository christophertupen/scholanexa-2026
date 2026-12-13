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

/// Form unggah/ubah bank soal (PDF) untuk persiapan SNBT siswa kelas 12.
class TambahBankSoalPage extends ConsumerStatefulWidget {
  const TambahBankSoalPage({super.key, this.bankSoal});

  /// Bila diisi, form berjalan dalam mode ubah.
  final BankSoalGuru? bankSoal;

  @override
  ConsumerState<TambahBankSoalPage> createState() => _TambahBankSoalPageState();
}

class _TambahBankSoalPageState extends ConsumerState<TambahBankSoalPage> {
  final _formKey = GlobalKey<FormState>();
  final _judul = TextEditingController();
  final _deskripsi = TextEditingController();

  MataPelajaranGuru? _mapel;
  BerkasTerpilih? _berkas;
  bool _mengirim = false;
  bool _sudahSiap = false;

  bool get _mengubah => widget.bankSoal != null;

  @override
  void initState() {
    super.initState();

    final bankSoal = widget.bankSoal;

    if (bankSoal != null) {
      _judul.text = bankSoal.judul;
      _deskripsi.text = bankSoal.deskripsi;
    }
  }

  @override
  void dispose() {
    _judul.dispose();
    _deskripsi.dispose();
    super.dispose();
  }

  /// Menyelaraskan pilihan mata pelajaran dengan data bank soal yang diubah.
  void _siapkanPilihan(List<MataPelajaranGuru> daftar) {
    if (_sudahSiap) {
      return;
    }

    _sudahSiap = true;

    final bankSoal = widget.bankSoal;

    if (bankSoal == null) {
      return;
    }

    for (final mapel in daftar) {
      if (mapel.id != bankSoal.mataPelajaranId) {
        continue;
      }

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }

        setState(() => _mapel = mapel);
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

      if (berkas.ekstensi != 'pdf') {
        _pesan('Bank soal harus berupa berkas PDF.');
        return;
      }

      setState(() => _berkas = berkas);
    } catch (_) {
      if (mounted) {
        _pesan('Berkas tidak dapat dibuka. Coba pilih berkas lain.');
      }
    }
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final mapel = _mapel;
    final berkas = _berkas;
    final profil = ref.read(guruProfilProvider).valueOrNull;

    if (mapel == null || profil == null) {
      _pesan('Pilih mata pelajaran terlebih dahulu.');
      return;
    }

    final perluBerkas = !_mengubah || !widget.bankSoal!.punyaLampiran;

    if (perluBerkas && berkas == null) {
      _pesan('Pilih berkas PDF bank soal terlebih dahulu.');
      return;
    }

    setState(() => _mengirim = true);

    try {
      final repository = ref.read(guruRepositoryProvider);

      if (_mengubah) {
        await repository.ubahBankSoal(
          bankSoalId: widget.bankSoal!.id,
          guruId: profil.guruId,
          mataPelajaranId: mapel.id,
          judul: _judul.text.trim(),
          deskripsi: _deskripsi.text.trim(),
          berkas: berkas,
        );
      } else {
        await repository.buatBankSoal(
          guruId: profil.guruId,
          mataPelajaranId: mapel.id,
          judul: _judul.text.trim(),
          deskripsi: _deskripsi.text.trim(),
          berkas: berkas,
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
            ? 'Perubahan bank soal belum berhasil disimpan. Coba lagi.'
            : 'Bank soal belum berhasil diunggah. Coba lagi.');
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
        title: Text(_mengubah ? 'Ubah Bank Soal' : 'Unggah Bank Soal'),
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
              child: Text('Mata pelajaran belum dapat dimuat: $error'),
            ),
          ),
          data: (kelas) {
            final unik = <int, MataPelajaranGuru>{};

            for (final item in kelas) {
              for (final mapel in item.mataPelajaran) {
                unik[mapel.id] = mapel;
              }
            }

            final mapelTersedia = unik.values.toList(growable: false);

            _siapkanPilihan(mapelTersedia);

            return Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.page),
                children: [
                  const _Label('Judul bank soal'),
                  TextFormField(
                    controller: _judul,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      hintText: 'Contoh: Paket Soal SNBT Penalaran Umum 1',
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Judul bank soal wajib diisi.';
                      }

                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const _Label('Mata pelajaran'),
                  DropdownButtonFormField<MataPelajaranGuru>(
                    value: _mapel,
                    decoration: const InputDecoration(
                      hintText: 'Pilih mata pelajaran',
                    ),
                    items: [
                      for (final mapel in mapelTersedia)
                        DropdownMenuItem(
                          value: mapel,
                          child: Text(mapel.nama),
                        ),
                    ],
                    onChanged: (value) => setState(() => _mapel = value),
                    validator: (value) =>
                        value == null ? 'Mata pelajaran wajib dipilih.' : null,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const _Label('Deskripsi'),
                  TextFormField(
                    controller: _deskripsi,
                    minLines: 3,
                    maxLines: 5,
                    decoration: const InputDecoration(
                      hintText: 'Jelaskan cakupan soal, jumlah soal, atau '
                          'tingkat kesulitannya.',
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Deskripsi wajib diisi.';
                      }

                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const _Label('Berkas PDF'),
                  _KartuBerkas(
                    berkas: _berkas,
                    namaLama: _mengubah && widget.bankSoal!.punyaLampiran
                        ? widget.bankSoal!.fileName ?? 'Berkas PDF bank soal'
                        : null,
                    onPilih: _pilihBerkas,
                    onHapus: () => setState(() => _berkas = null),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  AppButton(
                    label: _mengubah ? 'Simpan Perubahan' : 'Unggah Bank Soal',
                    icon: _mengubah
                        ? Icons.save_outlined
                        : Icons.upload_file_outlined,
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
                Icons.picture_as_pdf_outlined,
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
                    'Berkas PDF saat ini • Ketuk untuk mengganti',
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
                Icons.picture_as_pdf_outlined,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pilih berkas PDF',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  Text(
                    'Hanya PDF. Maks. 20 MB.',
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
              Icons.picture_as_pdf_outlined,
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
