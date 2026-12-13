import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/status_badge.dart';
import '../absensi/absensi_page.dart';
import '../absensi/rekap_absensi_page.dart';
import '../models/guru_models.dart';
import '../siswa/daftar_siswa_page.dart';
import '../state/guru_providers.dart';
import '../widgets/guru_header.dart';

/// Jadwal mengajar guru dengan filter hari.
class JadwalGuruPage extends ConsumerStatefulWidget {
  const JadwalGuruPage({super.key});

  @override
  ConsumerState<JadwalGuruPage> createState() => _JadwalGuruPageState();
}

class _JadwalGuruPageState extends ConsumerState<JadwalGuruPage> {
  static const List<String> _hari = [
    'senin',
    'selasa',
    'rabu',
    'kamis',
    'jumat',
    'sabtu',
    'minggu',
  ];

  late String _terpilih = _hari[DateTime.now().weekday - 1];

  @override
  Widget build(BuildContext context) {
    final jadwal = ref.watch(jadwalGuruProvider);

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const GuruHeader(
            title: 'Jadwal Mengajar',
            subtitle: 'Lihat jadwal per hari dan kelas yang Anda ampu.',
          ),
          SizedBox(
            height: 40,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
              scrollDirection: Axis.horizontal,
              itemCount: _hari.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final hari = _hari[index];
                final aktif = hari == _terpilih;

                return ChoiceChip(
                  label: Text(_labelHari(hari)),
                  selected: aktif,
                  onSelected: (_) => setState(() => _terpilih = hari),
                  selectedColor: AppColors.blueSoft,
                  labelStyle: TextStyle(
                    color: aktif ? AppColors.blue : AppColors.textSecondary,
                    fontWeight: aktif ? FontWeight.w700 : FontWeight.w500,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(
            child: jadwal.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.blue),
              ),
              error: (error, _) => GuruErrorState(
                message: 'Jadwal belum dapat dimuat.',
                onRetry: () => ref.invalidate(jadwalGuruProvider),
              ),
              data: (rows) {
                final hariIni = rows
                    .where((row) => row.hari.toLowerCase() == _terpilih)
                    .toList(growable: false)
                  ..sort((a, b) => a.jamMulai.compareTo(b.jamMulai));

                if (hariIni.isEmpty) {
                  return GuruEmptyState(
                    icon: Icons.event_busy_outlined,
                    title: 'Tidak ada jadwal',
                    message:
                        'Belum ada jadwal mengajar pada ${_labelHari(_terpilih)}.',
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    0,
                    AppSpacing.page,
                    AppSpacing.xxl,
                  ),
                  itemCount: hariIni.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final row = hariIni[index];

                    return _KartuJadwal(
                      row: row,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => AbsensiGuruPage(jadwal: row),
                        ),
                      ),
                      onDaftarSiswa: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => DaftarSiswaPage(
                            kelas: row.kelas,
                            mataPelajaran: row.mataPelajaran,
                          ),
                        ),
                      ),
                      onRekap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => RekapAbsensiGuruPage(jadwal: row),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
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
  const _KartuJadwal({
    required this.row,
    required this.onTap,
    required this.onDaftarSiswa,
    required this.onRekap,
  });

  final JadwalGuru row;
  final VoidCallback onTap;
  final VoidCallback onDaftarSiswa;
  final VoidCallback onRekap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    row.jamMulai,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                  ),
                  Text(
                    row.jamSelesai,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 11.5,
                        ),
                  ),
                ],
              ),
              const SizedBox(width: AppSpacing.md),
              Container(
                width: 2,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.blue.withOpacity(0.35),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      row.mataPelajaran.nama,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${row.kelas.namaKelas}${row.ruang == null ? '' : ' • ${row.ruang}'}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontSize: 11.5,
                          ),
                    ),
                  ],
                ),
              ),
              const StatusBadge(
                label: 'Mengajar',
                tone: StatusTone.info,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              const Icon(
                Icons.fact_check_outlined,
                size: 16,
                color: AppColors.blue,
              ),
              const SizedBox(width: 6),
              Text(
                'Isi absensi',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.blue,
                    ),
              ),
              const Spacer(),
              TextButton.icon(
                key: ValueKey('jadwal-rekap-${row.id}'),
                onPressed: onRekap,
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  foregroundColor: AppColors.blue,
                ),
                icon: const Icon(Icons.insights_outlined, size: 16),
                label: const Text(
                  'Rekap',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              TextButton.icon(
                key: ValueKey('jadwal-daftar-siswa-${row.id}'),
                onPressed: onDaftarSiswa,
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  foregroundColor: AppColors.coralDark,
                ),
                icon: const Icon(Icons.groups_2_outlined, size: 16),
                label: const Text(
                  'Daftar siswa',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
