import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state.dart';
import '../models/materi_item.dart';
import '../models/tugas_item.dart';
import '../state/belajar_providers.dart';
import '../state/ringkasan_providers.dart';
import '../widgets/mapel_visual.dart';
import 'materi_detail_page.dart';
import 'tugas_detail_page.dart';
import 'tugas_tampilan.dart';

enum _BagianBelajar { materi, tugas }

/// Tab Belajar siswa: materi dan tugas kelas dengan penyaring mata pelajaran.
class BelajarSiswaPage extends ConsumerStatefulWidget {
  const BelajarSiswaPage({super.key});

  @override
  ConsumerState<BelajarSiswaPage> createState() => _BelajarSiswaPageState();
}

class _BelajarSiswaPageState extends ConsumerState<BelajarSiswaPage> {
  _BagianBelajar _bagian = _BagianBelajar.materi;
  String? _mapelTerpilih;

  Future<void> _muatUlang() async {
    ref.invalidate(materiProvider);
    ref.invalidate(tugasListProvider);
    ref.invalidate(ringkasanTugasProvider);

    await Future.wait([
      _abaikanGagal(ref.read(materiProvider.future)),
      _abaikanGagal(ref.read(tugasListProvider.future)),
    ]);
  }

  Future<void> _abaikanGagal(Future<Object?> future) async {
    try {
      await future;
    } catch (_) {
      // Kegagalan ditampilkan oleh masing-masing daftar.
    }
  }

  void _pilihBagian(_BagianBelajar bagian) {
    if (bagian == _bagian) {
      return;
    }

    setState(() => _bagian = bagian);
  }

  void _pilihMapel(String? mapel) {
    setState(() => _mapelTerpilih = mapel);
  }

  Future<void> _bukaFilter(List<String> mapel) async {
    final dipilih = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.xl),
        ),
      ),
      builder: (context) {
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
                  'Filter Mata Pelajaran',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                ),
                const SizedBox(height: AppSpacing.sm),
                _OpsiFilter(
                  label: 'Semua Mata Pelajaran',
                  terpilih: _mapelTerpilih == null,
                  onTap: () => Navigator.of(context).pop(''),
                ),
                for (final nama in mapel)
                  _OpsiFilter(
                    label: nama,
                    terpilih: _mapelTerpilih == nama,
                    onTap: () => Navigator.of(context).pop(nama),
                  ),
              ],
            ),
          ),
        );
      },
    );

    if (dipilih == null) {
      return;
    }

    _pilihMapel(dipilih.isEmpty ? null : dipilih);
  }

  List<String> _daftarMapel(
    List<MateriItem> materi,
    List<TugasItem> tugas,
  ) {
    final nama = <String>{
      for (final item in materi)
        if (item.mataPelajaran.isNotEmpty) item.mataPelajaran,
      for (final item in tugas)
        if (item.mataPelajaran.isNotEmpty) item.mataPelajaran,
    }.toList()
      ..sort();

    return nama;
  }

  @override
  Widget build(BuildContext context) {
    final materi = ref.watch(materiProvider);
    final tugas = ref.watch(tugasListProvider);
    final mapel = _daftarMapel(
      materi.valueOrNull ?? const [],
      tugas.valueOrNull ?? const [],
    );
    final sekarang = DateTime.now();

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: AppColors.coral,
        onRefresh: _muatUlang,
        child: ListView(
          key: const Key('siswa-belajar-scroll'),
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.lg,
            AppSpacing.page,
            AppSpacing.xxl,
          ),
          children: [
            _Header(
              tanggal: sekarang,
              onFilter: () => _bukaFilter(mapel),
            ),
            const SizedBox(height: AppSpacing.lg),
            _TabBagian(
              bagian: _bagian,
              onPilih: _pilihBagian,
            ),
            const SizedBox(height: AppSpacing.lg),
            _FilterMapel(
              mapel: mapel,
              terpilih: _mapelTerpilih,
              onPilih: _pilihMapel,
            ),
            const SizedBox(height: AppSpacing.lg),
            if (_bagian == _BagianBelajar.materi)
              _DaftarMateri(
                materi: materi,
                mapelTerpilih: _mapelTerpilih,
                onBuka: _bukaMateri,
                onRetry: () => ref.invalidate(materiProvider),
              )
            else
              _DaftarTugas(
                tugas: tugas,
                mapelTerpilih: _mapelTerpilih,
                onBuka: _bukaTugas,
                onRetry: () => ref.invalidate(tugasListProvider),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _bukaMateri(MateriItem item) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => MateriDetailPage(materi: item)),
    );
  }

  Future<void> _bukaTugas(TugasItem item) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => TugasDetailPage(tugas: item)),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.tanggal, required this.onFilter});

  final DateTime tanggal;
  final VoidCallback onFilter;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Belajar',
                key: const Key('belajar-title'),
                style: textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: AppSpacing.xs + 2),
              Text(
                'Semester ${AppFormatters.semesterAkademik(tanggal)} '
                '${AppFormatters.tahunAjaran(tanggal)}',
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
            key: const Key('belajar-filter-button'),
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

class _TabBagian extends StatelessWidget {
  const _TabBagian({required this.bagian, required this.onPilih});

  final _BagianBelajar bagian;
  final ValueChanged<_BagianBelajar> onPilih;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          _TabItem(
            key: const Key('belajar-tab-materi'),
            label: 'Materi',
            aktif: bagian == _BagianBelajar.materi,
            onTap: () => onPilih(_BagianBelajar.materi),
          ),
          _TabItem(
            key: const Key('belajar-tab-tugas'),
            label: 'Tugas',
            aktif: bagian == _BagianBelajar.tugas,
            onTap: () => onPilih(_BagianBelajar.tugas),
          ),
        ],
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({
    super.key,
    required this.label,
    required this.aktif,
    required this.onTap,
  });

  final String label;
  final bool aktif;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.only(top: AppSpacing.sm + 2),
          child: Column(
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: aktif ? FontWeight.w800 : FontWeight.w600,
                      color: aktif ? AppColors.ink : AppColors.textTertiary,
                    ),
              ),
              const SizedBox(height: AppSpacing.sm),
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                height: 3,
                width: aktif ? 28 : 0,
                decoration: BoxDecoration(
                  color: AppColors.navy,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterMapel extends StatelessWidget {
  const _FilterMapel({
    required this.mapel,
    required this.terpilih,
    required this.onPilih,
  });

  final List<String> mapel;
  final String? terpilih;
  final ValueChanged<String?> onPilih;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _ChipMapel(
            key: const Key('belajar-filter-semua'),
            label: 'Semua',
            terpilih: terpilih == null,
            onTap: () => onPilih(null),
          ),
          for (final nama in mapel) ...[
            const SizedBox(width: AppSpacing.sm),
            _ChipMapel(
              key: Key('belajar-filter-$nama'),
              label: nama,
              terpilih: terpilih == nama,
              onTap: () => onPilih(nama),
            ),
          ],
        ],
      ),
    );
  }
}

class _ChipMapel extends StatelessWidget {
  const _ChipMapel({
    super.key,
    required this.label,
    required this.terpilih,
    required this.onTap,
  });

  final String label;
  final bool terpilih;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: terpilih ? AppColors.navy : AppColors.surface,
      shape: StadiumBorder(
        side: BorderSide(
          color: terpilih ? AppColors.navy : AppColors.border,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg - 2,
            vertical: AppSpacing.sm,
          ),
          child: Center(
            child: Text(
              label,
              maxLines: 1,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: terpilih ? AppColors.white : AppColors.inkSoft,
                  ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OpsiFilter extends StatelessWidget {
  const _OpsiFilter({
    required this.label,
    required this.terpilih,
    required this.onTap,
  });

  final String label;
  final bool terpilih;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      trailing: terpilih
          ? const Icon(Icons.check_circle_rounded, color: AppColors.coral)
          : null,
      onTap: onTap,
    );
  }
}

class _DaftarMateri extends StatelessWidget {
  const _DaftarMateri({
    required this.materi,
    required this.mapelTerpilih,
    required this.onBuka,
    required this.onRetry,
  });

  final AsyncValue<List<MateriItem>> materi;
  final String? mapelTerpilih;
  final ValueChanged<MateriItem> onBuka;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return materi.when(
      loading: () => const _Memuat(label: 'Memuat materi...'),
      error: (_, __) => _Gagal(
        pesan: 'Materi belum bisa dimuat.',
        onRetry: onRetry,
      ),
      data: (items) {
        final tampil = mapelTerpilih == null
            ? items
            : items
                .where((item) => item.mataPelajaran == mapelTerpilih)
                .toList(growable: false);

        if (tampil.isEmpty) {
          return const _Kosong(
            title: 'Belum ada materi.',
            description: 'Materi dari guru akan tampil di sini.',
            icon: Icons.menu_book_outlined,
          );
        }

        return Column(
          key: const Key('belajar-materi-list'),
          children: [
            for (var index = 0; index < tampil.length; index++) ...[
              if (index > 0) const SizedBox(height: AppSpacing.sm + 2),
              _KartuMateri(
                item: tampil[index],
                onTap: () => onBuka(tampil[index]),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _DaftarTugas extends StatelessWidget {
  const _DaftarTugas({
    required this.tugas,
    required this.mapelTerpilih,
    required this.onBuka,
    required this.onRetry,
  });

  final AsyncValue<List<TugasItem>> tugas;
  final String? mapelTerpilih;
  final ValueChanged<TugasItem> onBuka;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return tugas.when(
      loading: () => const _Memuat(label: 'Memuat tugas...'),
      error: (_, __) => _Gagal(
        pesan: 'Tugas belum bisa dimuat.',
        onRetry: onRetry,
      ),
      data: (items) {
        final tampil = mapelTerpilih == null
            ? items
            : items
                .where((item) => item.mataPelajaran == mapelTerpilih)
                .toList(growable: false);

        if (tampil.isEmpty) {
          return const _Kosong(
            title: 'Belum ada tugas.',
            description: 'Tugas dari guru akan tampil di sini.',
            icon: Icons.assignment_outlined,
          );
        }

        return Column(
          key: const Key('belajar-tugas-list'),
          children: [
            for (var index = 0; index < tampil.length; index++) ...[
              if (index > 0) const SizedBox(height: AppSpacing.sm + 2),
              _KartuTugas(
                item: tampil[index],
                onTap: () => onBuka(tampil[index]),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _KartuMateri extends StatelessWidget {
  const _KartuMateri({required this.item, required this.onTap});

  final MateriItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final visual = mapelVisual(item.mataPelajaran);
    final keterangan = item.guru.isEmpty
        ? item.mataPelajaran
        : '${item.mataPelajaran} • ${item.guru}';

    return AppCard(
      key: Key('materi-${item.id}'),
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md + 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _IkonMapel(
            icon: visual.$1,
            foreground: visual.$2,
            background: visual.$3,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.judul,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  keterangan,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall,
                ),
                if (item.createdAt != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      const Icon(
                        Icons.calendar_today_rounded,
                        size: 13,
                        color: AppColors.textTertiary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        AppFormatters.tanggalPendek(item.createdAt!.toLocal()),
                        style: textTheme.bodySmall?.copyWith(
                          fontSize: 11.5,
                          color: AppColors.textTertiary,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: AppColors.textTertiary,
            ),
          ),
        ],
      ),
    );
  }
}

class _KartuTugas extends StatelessWidget {
  const _KartuTugas({required this.item, required this.onTap});

  final TugasItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final visual = mapelVisual(item.mataPelajaran);
    final keterangan = item.guru.isEmpty
        ? item.mataPelajaran
        : '${item.mataPelajaran} • ${item.guru}';
    final status = item.status();
    final deadline = item.deadline?.toLocal();

    return AppCard(
      key: Key('tugas-${item.id}'),
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md + 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _IkonMapel(
            icon: visual.$1,
            foreground: visual.$2,
            background: visual.$3,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.judul,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  keterangan,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: deadline == null
                          ? Text(
                              'Tanpa tenggat',
                              style: textTheme.bodySmall?.copyWith(
                                fontSize: 11.5,
                                color: AppColors.textTertiary,
                              ),
                            )
                          : TenggatInfo(
                              deadline: deadline,
                              status: status,
                            ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    badgeStatusTugas(status),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: AppColors.textTertiary,
            ),
          ),
        ],
      ),
    );
  }
}

class _IkonMapel extends StatelessWidget {
  const _IkonMapel({
    required this.icon,
    required this.foreground,
    required this.background,
  });

  final IconData icon;
  final Color foreground;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Icon(icon, size: 24, color: foreground),
    );
  }
}

class _Memuat extends StatelessWidget {
  const _Memuat({required this.label});

  final String label;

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
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _Gagal extends StatelessWidget {
  const _Gagal({required this.pesan, required this.onRetry});

  final String pesan;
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
                  pesan,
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
                  key: const Key('belajar-coba-lagi'),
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

class _Kosong extends StatelessWidget {
  const _Kosong({
    required this.title,
    required this.description,
    required this.icon,
  });

  final String title;
  final String description;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: EmptyState(
        title: title,
        description: description,
        icon: icon,
      ),
    );
  }
}
