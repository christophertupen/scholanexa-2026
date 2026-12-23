import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/status_badge.dart';
import '../../shared/models/tagihan_item.dart';
import '../state/tagihan_providers.dart';

/// Status tagihan sekolah milik siswa. Hanya untuk dilihat; pembayaran tetap
/// dilakukan orang tua melalui tab Tagihan.
class TagihanSiswaPage extends ConsumerWidget {
  const TagihanSiswaPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tagihan = ref.watch(tagihanSiswaProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Tagihan Sekolah'),
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        actions: [
          IconButton(
            key: const Key('tagihan-siswa-muat-ulang'),
            tooltip: 'Muat ulang',
            onPressed: () => ref.invalidate(tagihanSiswaProvider),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.coral,
        onRefresh: () async {
          ref.invalidate(tagihanSiswaProvider);

          try {
            await ref.read(tagihanSiswaProvider.future);
          } catch (_) {
            // Pesan kegagalan sudah ditampilkan oleh keadaan galat.
          }
        },
        child: tagihan.when(
          loading: () => ListView(
            children: const [
              SizedBox(height: 120),
              Center(
                child: CircularProgressIndicator(color: AppColors.coral),
              ),
            ],
          ),
          error: (_, __) => ListView(
            children: [
              const SizedBox(height: AppSpacing.xl),
              EmptyState(
                icon: Icons.cloud_off_rounded,
                title: 'Tagihan belum dapat dimuat',
                description: 'Periksa koneksi lalu coba lagi.',
                action: OutlinedButton.icon(
                  onPressed: () => ref.invalidate(tagihanSiswaProvider),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Coba lagi'),
                ),
              ),
            ],
          ),
          data: (rows) => _DaftarTagihan(rows: rows),
        ),
      ),
    );
  }
}

class _DaftarTagihan extends StatelessWidget {
  const _DaftarTagihan({required this.rows});

  final List<TagihanItem> rows;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) {
      return ListView(
        children: [
          SizedBox(height: MediaQuery.sizeOf(context).height * 0.12),
          const EmptyState(
            icon: Icons.receipt_long_outlined,
            title: 'Belum ada tagihan',
            description:
                'Tagihan SPP dan biaya sekolah lainnya akan muncul di sini.',
          ),
        ],
      );
    }

    final belumLunas = rows.where((item) => !item.lunas).toList()
      ..sort((a, b) {
        final kiri = a.jatuhTempo ?? DateTime(2100);
        final kanan = b.jatuhTempo ?? DateTime(2100);

        return kiri.compareTo(kanan);
      });
    final total = belumLunas.fold<int>(0, (jumlah, item) => jumlah + item.nominal);
    final urut = [...belumLunas, ...rows.where((item) => item.lunas)];

    return ListView(
      key: const Key('tagihan-siswa-scroll'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.lg,
        AppSpacing.page,
        AppSpacing.xxl,
      ),
      children: [
        _RingkasanTagihan(total: total, jumlah: belumLunas.length),
        const SizedBox(height: AppSpacing.xl),
        SectionHeader(
          title: 'Daftar Tagihan',
          subtitle: '${rows.length} tagihan tercatat',
        ),
        const SizedBox(height: AppSpacing.md),
        for (final item in urut) ...[
          _KartuTagihan(item: item),
          const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }
}

class _RingkasanTagihan extends StatelessWidget {
  const _RingkasanTagihan({required this.total, required this.jumlah});

  final int total;
  final int jumlah;

  @override
  Widget build(BuildContext context) {
    final lunas = jumlah == 0;

    return AppCard(
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: lunas ? AppColors.greenSoft : AppColors.amberSoft,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Icon(
              lunas
                  ? Icons.check_circle_outline_rounded
                  : Icons.account_balance_wallet_outlined,
              color: lunas ? AppColors.green : AppColors.amber,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  lunas ? 'Semua tagihan lunas' : 'Total belum dibayar',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 2),
                Text(
                  lunas ? 'Terima kasih' : AppFormatters.rupiah(total),
                  key: const Key('tagihan-siswa-total'),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  lunas
                      ? 'Tidak ada tagihan yang menunggu pembayaran.'
                      : '$jumlah tagihan menunggu pembayaran.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textTertiary,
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

class _KartuTagihan extends StatelessWidget {
  const _KartuTagihan({required this.item});

  final TagihanItem item;

  @override
  Widget build(BuildContext context) {
    final (tone, label) = _status(item);

    return AppCard(
      key: ValueKey('tagihan-siswa-${item.id}'),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.blueSoft,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: const Icon(
              Icons.receipt_long_outlined,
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
                  item.judul,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  _keterangan(item),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  AppFormatters.rupiah(item.nominal),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          StatusBadge(label: label, tone: tone),
        ],
      ),
    );
  }

  static (StatusTone, String) _status(TagihanItem item) {
    if (item.lunas) {
      return (StatusTone.success, 'Lunas');
    }

    if (item.terlambat) {
      return (StatusTone.danger, 'Terlambat');
    }

    return (StatusTone.warning, 'Belum Dibayar');
  }

  static String _keterangan(TagihanItem item) {
    final bagian = <String>[
      if (item.periodeLabel != null) item.periodeLabel!,
      if (item.lunas && item.paidAt != null)
        'Dibayar ${AppFormatters.tanggalPendek(item.paidAt!)}'
      else if (!item.lunas && item.jatuhTempo != null)
        'Jatuh tempo ${AppFormatters.tanggalPendek(item.jatuhTempo!)}',
    ];

    return bagian.isEmpty ? 'Tagihan sekolah' : bagian.join(' • ');
  }
}
