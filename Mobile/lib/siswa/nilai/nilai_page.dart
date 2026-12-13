import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/loading_view.dart';
import '../../core/widgets/status_badge.dart';
import '../belajar/tugas_detail_page.dart';
import '../../shared/models/nilai_semester_item.dart';
import '../models/tugas_item.dart';
import '../state/belajar_providers.dart';
import '../state/ringkasan_providers.dart';
import '../widgets/mapel_visual.dart';

enum _BagianNilai { semester, tugas, riwayat }

/// Tab Nilai siswa: nilai semester, nilai tugas, dan riwayat perkembangan.
class NilaiSiswaPage extends ConsumerStatefulWidget {
  const NilaiSiswaPage({super.key});

  @override
  ConsumerState<NilaiSiswaPage> createState() => _NilaiSiswaPageState();
}

class _NilaiSiswaPageState extends ConsumerState<NilaiSiswaPage> {
  _BagianNilai _bagian = _BagianNilai.semester;
  String? _semesterTerpilih;

  Future<void> _muatUlang() async {
    ref.invalidate(nilaiSemesterProvider);
    ref.invalidate(tugasListProvider);
    await Future.wait([
      _abaikanGagal(ref.read(nilaiSemesterProvider.future)),
      _abaikanGagal(ref.read(tugasListProvider.future)),
    ]);
  }

  Future<void> _abaikanGagal(Future<Object?> future) async {
    try {
      await future;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final nilaiAsync = ref.watch(nilaiSemesterProvider);
    final tugasAsync = ref.watch(tugasListProvider);

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.lg,
              AppSpacing.page,
              AppSpacing.sm,
            ),
            child: Text('Nilai',
                style: Theme.of(context).textTheme.headlineMedium),
          ),
          _SubTabBar(
            bagian: _bagian,
            onSelected: (v) => setState(() => _bagian = v),
          ),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.coral,
              onRefresh: _muatUlang,
              child: switch (_bagian) {
                _BagianNilai.semester => _AsyncNilaiList<NilaiSemesterItem>(
                    scrollKey: const Key('nilai-semester-scroll'),
                    asyncValue: nilaiAsync,
                    loadingText: 'Memuat nilai semester...',
                    errorFallback: 'Nilai semester gagal dimuat.',
                    emptyIcon: Icons.bar_chart_rounded,
                    emptyTitle: 'Belum ada nilai semester',
                    emptyDescription:
                        'Nilai semester dan catatan guru akan muncul setelah diinput.',
                    onRetry: () => ref.invalidate(nilaiSemesterProvider),
                    builder: (items) => _buildSemesterBody(context, items),
                  ),
                _BagianNilai.tugas => _AsyncNilaiList<TugasItem>(
                    scrollKey: const Key('nilai-tugas-scroll'),
                    asyncValue: tugasAsync,
                    loadingText: 'Memuat nilai tugas...',
                    errorFallback: 'Nilai tugas gagal dimuat.',
                    emptyIcon: Icons.assignment_turned_in_outlined,
                    emptyTitle: 'Belum ada nilai tugas',
                    emptyDescription:
                        'Nilai dari tugas yang sudah dinilai guru akan tampil di sini.',
                    filter: (items) => items
                        .where((i) =>
                            i.pengumpulan?.dinilai == true ||
                            i.pengumpulan?.nilai != null)
                        .toList(growable: false),
                    onRetry: () => ref.invalidate(tugasListProvider),
                    builder: (items) => [
                      for (var i = 0; i < items.length; i++) ...[
                        _TugasNilaiCard(tugas: items[i]),
                        if (i < items.length - 1)
                          const SizedBox(height: AppSpacing.md),
                      ],
                    ],
                  ),
                _BagianNilai.riwayat => _AsyncNilaiList<NilaiSemesterItem>(
                    scrollKey: const Key('nilai-riwayat-scroll'),
                    asyncValue: nilaiAsync,
                    loadingText: 'Memuat riwayat nilai...',
                    errorFallback: 'Riwayat nilai gagal dimuat.',
                    emptyIcon: Icons.show_chart_rounded,
                    emptyTitle: 'Belum ada riwayat nilai',
                    emptyDescription:
                        'Grafik dan rekap rata-rata tiap semester akan muncul di sini.',
                    onRetry: () => ref.invalidate(nilaiSemesterProvider),
                    builder: (items) => _buildRiwayatBody(context, items),
                  ),
              },
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildSemesterBody(
    BuildContext context,
    List<NilaiSemesterItem> items,
  ) {
    final semesters = <String>[];
    for (final item in items) {
      if (!semesters.contains(item.labelSemester)) {
        semesters.add(item.labelSemester);
      }
    }
    final aktif =
        (_semesterTerpilih != null && semesters.contains(_semesterTerpilih))
            ? _semesterTerpilih!
            : semesters.first;
    final tampil =
        items.where((i) => i.labelSemester == aktif).toList(growable: false);

    return [
      AppCard(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.xs,
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            key: const Key('nilai-semester-dropdown'),
            value: aktif,
            isExpanded: true,
            icon: const Icon(Icons.keyboard_arrow_down_rounded,
                color: AppColors.textSecondary),
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
            items: [
              for (final s in semesters)
                DropdownMenuItem(value: s, child: Text('Semester $s')),
            ],
            onChanged: semesters.length > 1
                ? (v) => setState(() => _semesterTerpilih = v)
                : null,
          ),
        ),
      ),
      const SizedBox(height: AppSpacing.lg),
      for (var i = 0; i < tampil.length; i++) ...[
        _NilaiSemesterCard(item: tampil[i]),
        if (i < tampil.length - 1) const SizedBox(height: AppSpacing.md),
      ],
    ];
  }

  List<Widget> _buildRiwayatBody(
    BuildContext context,
    List<NilaiSemesterItem> items,
  ) {
    final grouped = <String, List<NilaiSemesterItem>>{};
    for (final item in items) {
      grouped.putIfAbsent(item.labelSemester, () => []).add(item);
    }
    final rekap = grouped.entries.map((e) {
      return _SemesterRekap(
        label: e.key,
        rataRata: RingkasanNilai.dari(e.value).rataRata,
        semuaLulus: e.value.every((i) => !i.isTidakLulus),
      );
    }).toList(growable: false);

    return [
      AppCard(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Perkembangan Rata-rata Nilai',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
            ),
            const SizedBox(height: AppSpacing.lg),
            SizedBox(
              height: 170,
              width: double.infinity,
              child: CustomPaint(
                painter: _TrendChartPainter(
                  points: rekap
                      .where((r) => r.rataRata != null)
                      .toList(growable: false),
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.xl),
      Text(
        'REKAP TIAP SEMESTER',
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              letterSpacing: 0.8,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
            ),
      ),
      const SizedBox(height: AppSpacing.md),
      for (var i = rekap.length - 1; i >= 0; i--) ...[
        _RekapSemesterCard(rekap: rekap[i]),
        if (i > 0) const SizedBox(height: AppSpacing.md),
      ],
    ];
  }
}

class _SubTabBar extends StatelessWidget {
  const _SubTabBar({required this.bagian, required this.onSelected});

  final _BagianNilai bagian;
  final ValueChanged<_BagianNilai> onSelected;

  @override
  Widget build(BuildContext context) {
    const tabs = [
      (_BagianNilai.semester, 'Semester', Key('nilai-tab-semester')),
      (_BagianNilai.tugas, 'Tugas', Key('nilai-tab-tugas')),
      (_BagianNilai.riwayat, 'Riwayat', Key('nilai-tab-riwayat')),
    ];

    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      child: Row(
        children: [
          for (final (value, label, key) in tabs) ...[
            InkWell(
              key: key,
              onTap: () => onSelected(value),
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  vertical: AppSpacing.md,
                  horizontal: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color:
                          bagian == value ? AppColors.ink : Colors.transparent,
                      width: 2.5,
                    ),
                  ),
                ),
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight:
                            bagian == value ? FontWeight.w700 : FontWeight.w600,
                        color: bagian == value
                            ? AppColors.ink
                            : AppColors.textTertiary,
                      ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xl),
          ],
        ],
      ),
    );
  }
}

class _AsyncNilaiList<T> extends StatelessWidget {
  const _AsyncNilaiList({
    required this.scrollKey,
    required this.asyncValue,
    required this.loadingText,
    required this.errorFallback,
    required this.emptyIcon,
    required this.emptyTitle,
    required this.emptyDescription,
    required this.onRetry,
    required this.builder,
    this.filter,
  });

  final Key scrollKey;
  final AsyncValue<List<T>> asyncValue;
  final String loadingText;
  final String errorFallback;
  final IconData emptyIcon;
  final String emptyTitle;
  final String emptyDescription;
  final VoidCallback onRetry;
  final List<T> Function(List<T>)? filter;
  final List<Widget> Function(List<T>) builder;

  @override
  Widget build(BuildContext context) {
    return asyncValue.when(
      loading: () => LoadingView(message: loadingText),
      error: (error, _) => ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.page),
        children: [
          const SizedBox(height: AppSpacing.xxxl),
          EmptyState(
            icon: Icons.cloud_off_rounded,
            title: 'Gagal memuat data',
            description: error is ApiException ? error.message : errorFallback,
            action: AppButton(
              label: 'Coba lagi',
              expanded: false,
              onPressed: onRetry,
            ),
          ),
        ],
      ),
      data: (raw) {
        final items = filter != null ? filter!(raw) : raw;
        if (items.isEmpty) {
          return ListView(
            key: scrollKey,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.page),
            children: [
              const SizedBox(height: AppSpacing.xxxl),
              EmptyState(
                  icon: emptyIcon,
                  title: emptyTitle,
                  description: emptyDescription),
            ],
          );
        }
        return ListView(
          key: scrollKey,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.lg,
            AppSpacing.page,
            AppSpacing.xxl,
          ),
          children: builder(items),
        );
      },
    );
  }
}

class _NilaiSemesterCard extends StatelessWidget {
  const _NilaiSemesterCard({required this.item});

  final NilaiSemesterItem item;

  @override
  Widget build(BuildContext context) {
    final catatan = item.catatanGuru?.trim();
    final badge = item.isLulus
        ? const StatusBadge(
            label: 'Lulus', tone: StatusTone.success, icon: Icons.check_rounded)
        : item.isTidakLulus
            ? const StatusBadge(
                label: 'Belum Lulus',
                tone: StatusTone.danger,
                icon: Icons.close_rounded)
            : const StatusBadge(label: 'Menunggu');

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.mataPelajaran,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                    ),
                    if (item.guru != null && item.guru!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text('Guru: ${item.guru}',
                          style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Text(
                AppFormatters.nilai(item.nilai),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
              ),
              const SizedBox(width: AppSpacing.sm + 2),
              badge,
            ],
          ),
          if (catatan != null && catatan.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.chat_bubble_outline_rounded,
                          size: 14, color: AppColors.textSecondary),
                      const SizedBox(width: AppSpacing.xs + 2),
                      Text(
                        'Catatan Guru',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                            ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs + 2),
                  Text(
                    catatan,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          height: 1.5,
                          color: AppColors.textSecondary,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TugasNilaiCard extends StatelessWidget {
  const _TugasNilaiCard({required this.tugas});

  final TugasItem tugas;

  @override
  Widget build(BuildContext context) {
    final pengumpulan = tugas.pengumpulan!;
    final (_, mapelColor, _) = mapelVisual(tugas.mataPelajaran);
    final tanggal = pengumpulan.dinilaiAt ?? pengumpulan.waktuKumpul;

    return AppCard(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => TugasDetailPage(tugas: tugas)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tugas.judul,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  children: [
                    Text(
                      tugas.mataPelajaran,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: mapelColor,
                          ),
                    ),
                    if (tanggal != null) ...[
                      Text('•', style: Theme.of(context).textTheme.bodySmall),
                      Text(
                        'Dinilai ${AppFormatters.tanggalPendek(tanggal)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Text(
            AppFormatters.nilai(pengumpulan.nilai),
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
          ),
        ],
      ),
    );
  }
}

class _RekapSemesterCard extends StatelessWidget {
  const _RekapSemesterCard({required this.rekap});

  final _SemesterRekap rekap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  rekap.label,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                ),
                const SizedBox(height: 6),
                RichText(
                  text: TextSpan(
                    style: Theme.of(context).textTheme.bodySmall,
                    children: [
                      const TextSpan(text: 'Rata-rata:  '),
                      TextSpan(
                        text: rekap.rataRata == null
                            ? '—'
                            : AppFormatters.angka(
                                double.parse(
                                    rekap.rataRata!.toStringAsFixed(1)),
                              ),
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink,
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          StatusBadge(
            label: rekap.semuaLulus ? 'Lulus' : 'Belum Lulus',
            tone: rekap.semuaLulus ? StatusTone.success : StatusTone.danger,
            icon: rekap.semuaLulus ? Icons.check_rounded : Icons.close_rounded,
          ),
        ],
      ),
    );
  }
}

class _TrendChartPainter extends CustomPainter {
  _TrendChartPainter({required this.points});

  final List<_SemesterRekap> points;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    const padX = 24.0;
    const topPad = 34.0;
    const bottomPad = 28.0;
    final w = math.max(1.0, size.width - padX * 2);
    final h = math.max(1.0, size.height - topPad - bottomPad);

    final gridPaint = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1;
    for (var i = 0; i < 3; i++) {
      final y = topPad + (h / 2) * i;
      canvas.drawLine(Offset(padX, y), Offset(size.width - padX, y), gridPaint);
    }

    final values = points.map((p) => p.rataRata!).toList(growable: false);
    final minVal = math.max(0.0, values.reduce(math.min) - 5);
    final maxVal = math.min(100.0, values.reduce(math.max) + 5);
    final range = math.max(10.0, maxVal - minVal);

    final offsets = <Offset>[
      for (var i = 0; i < points.length; i++)
        Offset(
          points.length == 1
              ? padX + w / 2
              : padX + (w * i / (points.length - 1)),
          topPad + h * (1 - (points[i].rataRata! - minVal) / range),
        ),
    ];

    if (offsets.length > 1) {
      final area = Path()..moveTo(offsets.first.dx, topPad + h);
      final line = Path()..moveTo(offsets.first.dx, offsets.first.dy);
      for (final p in offsets) {
        area.lineTo(p.dx, p.dy);
        line.lineTo(p.dx, p.dy);
      }
      area
        ..lineTo(offsets.last.dx, topPad + h)
        ..close();

      canvas.drawPath(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.blue.withOpacity(0.18),
              AppColors.blue.withOpacity(0.0)
            ],
          ).createShader(Rect.fromLTWH(padX, topPad, w, h)),
      );
      canvas.drawPath(
        line,
        Paint()
          ..color = AppColors.blue
          ..strokeWidth = 2.6
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round,
      );
    }

    for (var i = 0; i < offsets.length; i++) {
      final c = offsets[i];
      final isLast = i == offsets.length - 1;
      canvas.drawCircle(c, 5.5, Paint()..color = AppColors.white);
      canvas.drawCircle(
        c,
        4.2,
        Paint()
          ..color = AppColors.blue
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );

      final pillText = TextPainter(
        text: TextSpan(
          text: points[i].rataRata!.toStringAsFixed(0),
          style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: AppColors.white),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset(c.dx, c.dy - 18),
              width: pillText.width + 14,
              height: 20),
          const Radius.circular(6),
        ),
        Paint()..color = isLast ? AppColors.coral : AppColors.ink,
      );
      pillText.paint(canvas,
          Offset(c.dx - pillText.width / 2, c.dy - 18 - pillText.height / 2));

      final label = TextPainter(
        text: TextSpan(
          text: _singkatSemester(points[i].label),
          style: TextStyle(
            fontSize: 10,
            fontWeight: isLast ? FontWeight.w700 : FontWeight.w500,
            color: isLast ? AppColors.ink : AppColors.textTertiary,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(canvas, Offset(c.dx - label.width / 2, topPad + h + 8));
    }
  }

  @override
  bool shouldRepaint(covariant _TrendChartPainter oldDelegate) =>
      oldDelegate.points != points;
}

class _SemesterRekap {
  const _SemesterRekap({
    required this.label,
    required this.rataRata,
    required this.semuaLulus,
  });

  final String label;
  final double? rataRata;
  final bool semuaLulus;
}

String _singkatSemester(String label) {
  final lower = label.toLowerCase();
  final prefix = lower.contains('ganjil')
      ? 'Gj'
      : lower.contains('genap')
          ? 'Gn'
          : '';
  final match = RegExp(r'(\d{2,4})/(\d{2,4})').firstMatch(label);
  if (prefix.isNotEmpty && match != null) {
    final s = match.group(1)!;
    final e = match.group(2)!;
    return '$prefix ${s.length >= 2 ? s.substring(s.length - 2) : s}/${e.length >= 2 ? e.substring(e.length - 2) : e}';
  }
  return label.length > 10 ? '${label.substring(0, 9)}…' : label;
}
