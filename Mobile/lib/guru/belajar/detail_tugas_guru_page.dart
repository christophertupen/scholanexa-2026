import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_error_dialog.dart';
import '../../core/widgets/status_badge.dart';
import '../../shared/widgets/unduh_lampiran_button.dart';
import '../models/guru_models.dart';
import '../state/guru_providers.dart';
import '../widgets/guru_header.dart';
import 'buat_tugas_page.dart';

/// Detail tugas guru: daftar pengumpulan dan form penilaian.
class DetailTugasGuruPage extends ConsumerStatefulWidget {
  const DetailTugasGuruPage({super.key, required this.tugas});

  final TugasGuru tugas;

  @override
  ConsumerState<DetailTugasGuruPage> createState() =>
      _DetailTugasGuruPageState();
}

class _DetailTugasGuruPageState extends ConsumerState<DetailTugasGuruPage> {
  late TugasGuru _tugas = widget.tugas;

  Future<void> _nilai(PengumpulanGuru pengumpulan) async {
    final hasil = await showDialog<(double, String?)>(
      context: context,
      builder: (context) => _DialogNilai(pengumpulan: pengumpulan),
    );

    if (hasil == null) {
      return;
    }

    try {
      await ref.read(guruRepositoryProvider).nilaiTugas(
            pengumpulanId: pengumpulan.id,
            nilai: hasil.$1,
            catatan: hasil.$2,
          );
      ref.invalidate(pengumpulanTugasProvider(_tugas.id));
      ref.invalidate(pengumpulanTugasProvider(null));

      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('Nilai berhasil disimpan.'),
              backgroundColor: AppColors.green,
            ),
          );
      }
    } on ApiException catch (error) {
      if (mounted) {
        showAppErrorDialog(
          context,
          title: 'Nilai Gagal Disimpan',
          message: error.message,
        );
      }
    } catch (_) {
      if (mounted) {
        showAppErrorDialog(
          context,
          title: 'Nilai Gagal Disimpan',
          message: 'Nilai belum berhasil disimpan.',
        );
      }
    }
  }

  Future<void> _ubah() async {
    final diubah = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => BuatTugasPage(tugas: _tugas)),
    );

    if (diubah != true) {
      return;
    }

    ref.invalidate(tugasGuruProvider);
    ref.invalidate(pengumpulanTugasProvider(null));

    try {
      final terbaru =
          await ref.read(guruRepositoryProvider).detailTugas(_tugas.id);

      if (mounted) {
        setState(() => _tugas = terbaru);
        _pesan('Tugas diperbarui.', sukses: true);
      }
    } catch (_) {
      if (mounted) {
        _pesan('Tugas diperbarui, tetapi detail terbaru belum dapat dimuat.');
      }
    }
  }

  Future<void> _hapus() async {
    final setuju = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus tugas?'),
        content: Text('Tugas "${_tugas.judul}" akan dihapus permanen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (setuju != true) {
      return;
    }

    try {
      await ref.read(guruRepositoryProvider).hapusTugas(_tugas.id);
      ref.invalidate(tugasGuruProvider);
      ref.invalidate(pengumpulanTugasProvider(null));
      ref.invalidate(pengumpulanTugasProvider(_tugas.id));

      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } on ApiException catch (error) {
      if (mounted) {
        _pesan(error.message);
      }
    } catch (_) {
      if (mounted) {
        _pesan('Tugas belum berhasil dihapus.');
      }
    }
  }

  void _pesan(String teks, {bool sukses = false}) {
    if (!sukses) {
      showAppErrorDialog(
        context,
        title: 'Operasi Gagal',
        message: teks,
      );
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
    final pengumpulan = ref.watch(pengumpulanTugasProvider(_tugas.id));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Detail Tugas'),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.ink,
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'ubah') {
                _ubah();
              } else if (value == 'hapus') {
                _hapus();
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'ubah',
                child: Text('Ubah tugas'),
              ),
              PopupMenuItem(
                value: 'hapus',
                child: Text('Hapus tugas'),
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.blue,
          onRefresh: () async {
            ref.invalidate(pengumpulanTugasProvider(_tugas.id));
            await ref.read(pengumpulanTugasProvider(_tugas.id).future);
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _tugas.judul,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_tugas.kelas} • ${_tugas.mataPelajaran}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        const Icon(
                          Icons.event_outlined,
                          size: 14,
                          color: AppColors.textTertiary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _tugas.deadline == null
                              ? 'Tanpa tenggat'
                              : 'Tenggat '
                                  '${AppFormatters.tanggalPendek(_tugas.deadline!.toLocal())} • '
                                  '${AppFormatters.jamTitik(_tugas.deadline!.toLocal())}',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(fontSize: 11.5),
                        ),
                      ],
                    ),
                    if (_tugas.deskripsi?.trim().isNotEmpty == true) ...[
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        _tugas.deskripsi!,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              height: 1.5,
                            ),
                      ),
                    ],
                    if (_tugas.punyaLampiran) ...[
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          const Icon(
                            Icons.attach_file_rounded,
                            size: 16,
                            color: AppColors.blue,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              _tugas.fileName ?? 'Lampiran tugas',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(fontSize: 11.5),
                            ),
                          ),
                          UnduhLampiranButton(path: _tugas.filePath!),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Pengumpulan Siswa',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: AppSpacing.sm),
              pengumpulan.when(
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.blue),
                  ),
                ),
                error: (error, _) => GuruErrorState(
                  message: 'Pengumpulan belum dapat dimuat.',
                  onRetry: () =>
                      ref.invalidate(pengumpulanTugasProvider(_tugas.id)),
                ),
                data: (rows) {
                  if (rows.isEmpty) {
                    return const GuruEmptyState(
                      icon: Icons.inbox_outlined,
                      title: 'Belum ada pengumpulan',
                      message:
                          'Siswa belum mengumpulkan jawaban untuk tugas ini.',
                    );
                  }

                  return Column(
                    children: [
                      for (final row in rows)
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: AppCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 18,
                                      backgroundColor: AppColors.blueSoft,
                                      child: Text(
                                        _inisial(row.siswa),
                                        style: const TextStyle(
                                          color: AppColors.blue,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            row.siswa,
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleSmall
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w700,
                                                ),
                                          ),
                                          Text(
                                            row.waktuKumpul == null
                                                ? 'Waktu tidak tercatat'
                                                : 'Dikumpulkan '
                                                    '${AppFormatters.tanggalPendek(row.waktuKumpul!.toLocal())}',
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.copyWith(fontSize: 11),
                                          ),
                                        ],
                                      ),
                                    ),
                                    StatusBadge(
                                      label: row.dinilai
                                          ? 'Nilai ${AppFormatters.angka(row.nilai ?? 0)}'
                                          : 'Belum dinilai',
                                      tone: row.dinilai
                                          ? StatusTone.success
                                          : StatusTone.warning,
                                    ),
                                  ],
                                ),
                                if (row.punyaBerkas) ...[
                                  const SizedBox(height: AppSpacing.sm),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.description_outlined,
                                        size: 16,
                                        color: AppColors.textSecondary,
                                      ),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          row.fileName ?? 'Berkas jawaban',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(fontSize: 11.5),
                                        ),
                                      ),
                                      UnduhLampiranButton(
                                        path: row.fileJawaban!,
                                        iconOnly: true,
                                      ),
                                    ],
                                  ),
                                ],
                                if (row.catatanGuru?.trim().isNotEmpty ==
                                    true) ...[
                                  const SizedBox(height: AppSpacing.sm),
                                  Container(
                                    width: double.infinity,
                                    padding:
                                        const EdgeInsets.all(AppSpacing.sm),
                                    decoration: BoxDecoration(
                                      color: AppColors.surfaceMuted,
                                      borderRadius: BorderRadius.circular(
                                        AppRadius.md,
                                      ),
                                    ),
                                    child: Text(
                                      row.catatanGuru!,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(fontSize: 11.5),
                                    ),
                                  ),
                                ],
                                const SizedBox(height: AppSpacing.sm),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: OutlinedButton.icon(
                                    onPressed: () => _nilai(row),
                                    icon: const Icon(
                                      Icons.edit_note_rounded,
                                      size: 18,
                                    ),
                                    label: Text(
                                      row.dinilai ? 'Ubah Nilai' : 'Beri Nilai',
                                    ),
                                  ),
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
      ),
    );
  }

  static String _inisial(String nama) {
    final parts = nama.trim().split(RegExp(r'\s+'));
    final huruf = parts
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();

    return huruf.isEmpty ? '?' : huruf;
  }
}

class _DialogNilai extends StatefulWidget {
  const _DialogNilai({required this.pengumpulan});

  final PengumpulanGuru pengumpulan;

  @override
  State<_DialogNilai> createState() => _DialogNilaiState();
}

class _DialogNilaiState extends State<_DialogNilai> {
  late final TextEditingController _nilai = TextEditingController(
    text: widget.pengumpulan.nilai == null
        ? ''
        : AppFormatters.angka(widget.pengumpulan.nilai!),
  );
  late final TextEditingController _catatan = TextEditingController(
    text: widget.pengumpulan.catatanGuru ?? '',
  );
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

    Navigator.of(context).pop((nilai, _catatan.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Nilai untuk ${widget.pengumpulan.siswa}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _nilai,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
            ),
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
