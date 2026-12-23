import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_error_dialog.dart';
import '../../core/widgets/status_badge.dart';
import '../../shared/widgets/unduh_lampiran_button.dart';
import '../../core/files/pratinjau_pdf_page.dart';
import '../models/guru_models.dart';
import '../state/guru_providers.dart';
import '../widgets/guru_header.dart';
import 'buat_tugas_page.dart';
import 'detail_tugas_guru_page.dart';
import 'tambah_bank_soal_page.dart';
import 'tambah_materi_page.dart';

/// Tab Belajar Guru: kelola materi, tugas, dan bank soal.
class BelajarGuruPage extends ConsumerStatefulWidget {
  const BelajarGuruPage({super.key});

  @override
  ConsumerState<BelajarGuruPage> createState() => _BelajarGuruPageState();
}

class _BelajarGuruPageState extends ConsumerState<BelajarGuruPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tab = TabController(length: 3, vsync: this)
    ..addListener(_onTabChanged);

  void _onTabChanged() {
    if (!_tab.indexIsChanging) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _tab
      ..removeListener(_onTabChanged)
      ..dispose();
    super.dispose();
  }

  Future<void> _tambahMateri() async {
    final dibuat = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const TambahMateriPage()),
    );

    if (dibuat == true) {
      ref.invalidate(materiGuruProvider);
    }
  }

  Future<void> _buatTugas() async {
    final dibuat = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const BuatTugasPage()),
    );

    if (dibuat == true) {
      ref.invalidate(tugasGuruProvider);
    }
  }

  Future<void> _tambahBankSoal() async {
    final dibuat = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const TambahBankSoalPage()),
    );

    if (dibuat == true) {
      ref.invalidate(bankSoalGuruProvider);
    }
  }

  Future<void> _ubahMateri(MateriGuru materi) async {
    final diubah = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => TambahMateriPage(materi: materi)),
    );

    if (diubah == true) {
      ref.invalidate(materiGuruProvider);

      if (mounted) {
        _pesan('Materi diperbarui.', sukses: true);
      }
    }
  }

  Future<void> _ubahTugas(TugasGuru tugas) async {
    final diubah = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => BuatTugasPage(tugas: tugas)),
    );

    if (diubah == true) {
      ref.invalidate(tugasGuruProvider);
      ref.invalidate(pengumpulanTugasProvider(null));

      if (mounted) {
        _pesan('Tugas diperbarui.', sukses: true);
      }
    }
  }

  Future<void> _ubahBankSoal(BankSoalGuru bankSoal) async {
    final diubah = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => TambahBankSoalPage(bankSoal: bankSoal),
      ),
    );

    if (diubah == true) {
      ref.invalidate(bankSoalGuruProvider);

      if (mounted) {
        _pesan('Bank soal diperbarui.', sukses: true);
      }
    }
  }

  Future<void> _hapusTugas(TugasGuru tugas) async {
    final setuju = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus tugas?'),
        content: Text('Tugas "${tugas.judul}" akan dihapus permanen.'),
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
      await ref.read(guruRepositoryProvider).hapusTugas(tugas.id);
      ref.invalidate(tugasGuruProvider);
      ref.invalidate(pengumpulanTugasProvider(null));

      if (mounted) {
        _pesan('Tugas dihapus.', sukses: true);
      }
    } catch (_) {
      if (mounted) {
        _pesan('Tugas belum berhasil dihapus.');
      }
    }
  }

  VoidCallback get _aksiTab {
    switch (_tab.index) {
      case 0:
        return _tambahMateri;
      case 1:
        return _buatTugas;
      default:
        return _tambahBankSoal;
    }
  }

  String get _tooltipAksiTab {
    switch (_tab.index) {
      case 0:
        return 'Tambah materi';
      case 1:
        return 'Buat tugas';
      default:
        return 'Unggah bank soal';
    }
  }

  Future<void> _hapusMateri(MateriGuru materi) async {
    final setuju = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus materi?'),
        content: Text('Materi "${materi.judul}" akan dihapus permanen.'),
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
      await ref.read(guruRepositoryProvider).hapusMateri(materi.id);
      ref.invalidate(materiGuruProvider);

      if (mounted) {
        _pesan('Materi dihapus.', sukses: true);
      }
    } catch (_) {
      if (mounted) {
        _pesan('Materi belum berhasil dihapus.');
      }
    }
  }

  Future<void> _hapusBankSoal(BankSoalGuru bankSoal) async {
    final setuju = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus bank soal?'),
        content: Text(
          'Bank soal "${bankSoal.judul}" akan dihapus permanen.',
        ),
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
      await ref.read(guruRepositoryProvider).hapusBankSoal(bankSoal.id);
      ref.invalidate(bankSoalGuruProvider);

      if (mounted) {
        _pesan('Bank soal dihapus.', sukses: true);
      }
    } catch (_) {
      if (mounted) {
        _pesan('Bank soal belum berhasil dihapus.');
      }
    }
  }

  void _pesan(String teks, {bool sukses = false}) {
    if (!sukses) {
      showAppErrorDialog(context, title: 'Operasi Gagal', message: teks);
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(teks)));
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GuruHeader(
            title: 'Belajar',
            subtitle: 'Kelola materi, tugas, dan bank soal untuk kelas '
                'yang Anda ampu.',
            action: IconButton(
              onPressed: _aksiTab,
              tooltip: _tooltipAksiTab,
              icon: const Icon(Icons.add_circle_outline_rounded),
              color: AppColors.blue,
            ),
          ),
          TabBar(
            controller: _tab,
            labelColor: AppColors.blue,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.blue,
            tabs: const [
              Tab(text: 'Materi'),
              Tab(text: 'Tugas'),
              Tab(text: 'Bank Soal'),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tab,
              children: [
                _DaftarMateri(onUbah: _ubahMateri, onHapus: _hapusMateri),
                _DaftarTugas(
                  onBuat: _buatTugas,
                  onUbah: _ubahTugas,
                  onHapus: _hapusTugas,
                ),
                _DaftarBankSoal(
                  onUnggah: _tambahBankSoal,
                  onUbah: _ubahBankSoal,
                  onHapus: _hapusBankSoal,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DaftarMateri extends ConsumerWidget {
  const _DaftarMateri({required this.onUbah, required this.onHapus});

  final Future<void> Function(MateriGuru) onUbah;
  final Future<void> Function(MateriGuru) onHapus;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final materi = ref.watch(materiGuruProvider);
    final profil = ref.watch(guruProfilProvider).valueOrNull;

    return RefreshIndicator(
      color: AppColors.blue,
      onRefresh: () async {
        ref.invalidate(materiGuruProvider);
        await ref.read(materiGuruProvider.future);
      },
      child: materi.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.blue),
        ),
        error: (error, _) => GuruErrorState(
          message: 'Materi belum dapat dimuat.',
          onRetry: () => ref.invalidate(materiGuruProvider),
        ),
        data: (rows) {
          final milikSaya = rows
              .where((row) => profil == null || row.guruId == profil.guruId)
              .toList(growable: false);

          if (milikSaya.isEmpty) {
            return ListView(
              children: const [
                SizedBox(height: 80),
                GuruEmptyState(
                  icon: Icons.menu_book_outlined,
                  title: 'Belum ada materi',
                  message: 'Tambahkan materi pertama untuk kelas Anda.',
                ),
              ],
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.md,
              AppSpacing.page,
              AppSpacing.xxl,
            ),
            itemCount: milikSaya.length,
            separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
            itemBuilder: (context, index) {
              final row = milikSaya[index];

              return AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: AppColors.blueSoft,
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                          child: const Icon(
                            Icons.menu_book_outlined,
                            size: 20,
                            color: AppColors.blue,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                row.judul,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w700),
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
                        PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'ubah') {
                              onUbah(row);
                            } else if (value == 'hapus') {
                              onHapus(row);
                            }
                          },
                          itemBuilder: (context) => const [
                            PopupMenuItem(
                              value: 'ubah',
                              child: Text('Ubah materi'),
                            ),
                            PopupMenuItem(
                              value: 'hapus',
                              child: Text('Hapus materi'),
                            ),
                          ],
                        ),
                      ],
                    ),
                    if (row.deskripsi?.trim().isNotEmpty == true) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        row.deskripsi!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        if (row.createdAt != null)
                          Text(
                            AppFormatters.tanggalPendek(
                              row.createdAt!.toLocal(),
                            ),
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(fontSize: 11),
                          ),
                        const Spacer(),
                        if (row.punyaLampiran)
                          UnduhLampiranButton(path: row.filePath!),
                      ],
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _DaftarTugas extends ConsumerWidget {
  const _DaftarTugas({
    required this.onBuat,
    required this.onUbah,
    required this.onHapus,
  });

  final Future<void> Function() onBuat;
  final Future<void> Function(TugasGuru) onUbah;
  final Future<void> Function(TugasGuru) onHapus;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tugas = ref.watch(tugasGuruProvider);
    final pengumpulan = ref.watch(pengumpulanTugasProvider(null));
    final profil = ref.watch(guruProfilProvider).valueOrNull;

    return RefreshIndicator(
      color: AppColors.blue,
      onRefresh: () async {
        ref.invalidate(tugasGuruProvider);
        ref.invalidate(pengumpulanTugasProvider(null));
        await ref.read(tugasGuruProvider.future);
      },
      child: tugas.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.blue),
        ),
        error: (error, _) => GuruErrorState(
          message: 'Tugas belum dapat dimuat.',
          onRetry: () => ref.invalidate(tugasGuruProvider),
        ),
        data: (rows) {
          final milikSaya = rows
              .where((row) => profil == null || row.guruId == profil.guruId)
              .toList(growable: false);
          final semuaPengumpulan = pengumpulan.valueOrNull ?? const [];

          if (milikSaya.isEmpty) {
            return ListView(
              children: [
                const SizedBox(height: 80),
                GuruEmptyState(
                  icon: Icons.assignment_outlined,
                  title: 'Belum ada tugas',
                  message: 'Buat tugas pertama untuk kelas Anda.',
                  action: OutlinedButton.icon(
                    onPressed: onBuat,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Buat tugas'),
                  ),
                ),
              ],
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.md,
              AppSpacing.page,
              AppSpacing.xxl,
            ),
            itemCount: milikSaya.length,
            separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
            itemBuilder: (context, index) {
              final row = milikSaya[index];
              final terkumpul = semuaPengumpulan
                  .where((item) => item.tugasId == row.id)
                  .toList(growable: false);
              final belumDinilai =
                  terkumpul.where((item) => !item.dinilai).length;

              return AppCard(
                onTap: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => DetailTugasGuruPage(tugas: row),
                    ),
                  );

                  if (context.mounted) {
                    ref.invalidate(tugasGuruProvider);
                    ref.invalidate(pengumpulanTugasProvider(null));
                  }
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            row.judul,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        if (belumDinilai > 0)
                          StatusBadge(
                            label: '$belumDinilai belum dinilai',
                            tone: StatusTone.warning,
                          ),
                        PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'ubah') {
                              onUbah(row);
                            } else if (value == 'hapus') {
                              onHapus(row);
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
                    const SizedBox(height: 4),
                    Text(
                      '${row.kelas} • ${row.mataPelajaran}',
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(fontSize: 11.5),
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
                          row.deadline == null
                              ? 'Tanpa tenggat'
                              : 'Tenggat '
                                  '${AppFormatters.tanggalPendek(row.deadline!.toLocal())}',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(fontSize: 11),
                        ),
                        const Spacer(),
                        Text(
                          '${terkumpul.length} pengumpulan',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(fontSize: 11),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: AppColors.textTertiary,
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _DaftarBankSoal extends ConsumerWidget {
  const _DaftarBankSoal({
    required this.onUnggah,
    required this.onUbah,
    required this.onHapus,
  });

  final Future<void> Function() onUnggah;
  final Future<void> Function(BankSoalGuru) onUbah;
  final Future<void> Function(BankSoalGuru) onHapus;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bankSoal = ref.watch(bankSoalGuruProvider);
    final profil = ref.watch(guruProfilProvider).valueOrNull;

    return RefreshIndicator(
      color: AppColors.blue,
      onRefresh: () async {
        ref.invalidate(bankSoalGuruProvider);
        await ref.read(bankSoalGuruProvider.future);
      },
      child: bankSoal.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.blue),
        ),
        error: (error, _) => GuruErrorState(
          message: 'Bank soal belum dapat dimuat.',
          onRetry: () => ref.invalidate(bankSoalGuruProvider),
        ),
        data: (rows) {
          final milikSaya = rows
              .where((row) => profil == null || row.guruId == profil.guruId)
              .toList(growable: false);

          if (milikSaya.isEmpty) {
            return ListView(
              children: [
                const SizedBox(height: 80),
                GuruEmptyState(
                  icon: Icons.quiz_outlined,
                  title: 'Belum ada bank soal',
                  message: 'Unggah paket soal PDF untuk persiapan SNBT '
                      'siswa kelas 12.',
                  action: OutlinedButton.icon(
                    onPressed: onUnggah,
                    icon: const Icon(Icons.upload_file_outlined, size: 18),
                    label: const Text('Unggah bank soal'),
                  ),
                ),
              ],
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.md,
              AppSpacing.page,
              AppSpacing.xxl,
            ),
            itemCount: milikSaya.length,
            separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
            itemBuilder: (context, index) {
              final row = milikSaya[index];

              return AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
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
                            size: 20,
                            color: AppColors.blue,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                row.judul,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                row.mataPelajaran,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(fontSize: 11.5),
                              ),
                            ],
                          ),
                        ),
                        PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'ubah') {
                              onUbah(row);
                            } else if (value == 'hapus') {
                              onHapus(row);
                            }
                          },
                          itemBuilder: (context) => const [
                            PopupMenuItem(
                              value: 'ubah',
                              child: Text('Ubah bank soal'),
                            ),
                            PopupMenuItem(
                              value: 'hapus',
                              child: Text('Hapus bank soal'),
                            ),
                          ],
                        ),
                      ],
                    ),
                    if (row.deskripsi.trim().isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        row.deskripsi,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        StatusBadge(
                          label: row.punyaLampiran
                              ? 'PDF siap'
                              : 'Belum ada berkas',
                          tone: row.punyaLampiran
                              ? StatusTone.success
                              : StatusTone.warning,
                          showDot: true,
                        ),
                        const Spacer(),
                        if (row.punyaLampiran)
                          TextButton.icon(
                            key: Key('pratinjau-bank-soal-${row.id}'),
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => PratinjauPdfPage(
                                  path: row.filePath!,
                                  judul: row.judul,
                                  namaBerkas: row.fileName,
                                ),
                              ),
                            ),
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 6),
                              foregroundColor: AppColors.blue,
                            ),
                            icon: const Icon(
                              Icons.visibility_outlined,
                              size: 18,
                            ),
                            label: const Text(
                              'Pratinjau',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        if (row.punyaLampiran)
                          UnduhLampiranButton(
                            path: row.filePath!,
                            label: 'Unduh PDF',
                            iconOnly: true,
                          ),
                      ],
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
