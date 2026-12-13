import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/absensi/rekap_kehadiran_view.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/empty_state.dart';
import '../state/absensi_providers.dart';

/// Rekap kehadiran milik siswa: ringkasan status, filter bulan, rincian per
/// mata pelajaran, dan riwayat catatan.
class AbsensiSiswaPage extends ConsumerWidget {
  const AbsensiSiswaPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final absensi = ref.watch(absensiSiswaProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Rekap Absensi'),
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        actions: [
          IconButton(
            key: const Key('absensi-siswa-muat-ulang'),
            tooltip: 'Muat ulang',
            onPressed: () => ref.invalidate(absensiSiswaProvider),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.coral,
        onRefresh: () async {
          ref.invalidate(absensiSiswaProvider);

          try {
            await ref.read(absensiSiswaProvider.future);
          } catch (_) {
            // Pesan kegagalan sudah ditampilkan oleh keadaan galat.
          }
        },
        child: absensi.when(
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
                title: 'Absensi belum dapat dimuat',
                description: 'Periksa koneksi lalu coba lagi.',
                action: OutlinedButton.icon(
                  onPressed: () => ref.invalidate(absensiSiswaProvider),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Coba lagi'),
                ),
              ),
            ],
          ),
          data: (rows) => RekapKehadiranView(
            rows: rows,
            keyPrefix: 'siswa',
            accent: AppColors.coral,
          ),
        ),
      ),
    );
  }
}
