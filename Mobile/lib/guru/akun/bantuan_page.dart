import 'package:flutter/material.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/section_header.dart';

/// Pusat bantuan guru: pertanyaan umum dan kanal bantuan sekolah.
class BantuanGuruPage extends StatelessWidget {
  const BantuanGuruPage({super.key});

  static const List<(String, String)> _faq = [
    (
      'Bagaimana cara mengisi absensi kelas?',
      'Buka tab Absensi, pilih jadwal yang sedang berlangsung, ubah status '
          'setiap siswa, lalu simpan. Rekap per bulan tersedia dari halaman '
          'yang sama.',
    ),
    (
      'Bagaimana cara membuat tugas?',
      'Buka tab Belajar → Tugas lalu tekan tombol buat tugas. Pilih kelas, '
          'mata pelajaran, dan tenggat; lampiran berkas bersifat opsional.',
    ),
    (
      'Bagaimana cara menilai tugas siswa?',
      'Buka detail tugas lalu pilih pengumpulan siswa. Isi nilai dan catatan, '
          'kemudian simpan. Status pengumpulan dan nilai langsung diperbarui.',
    ),
    (
      'Bagaimana cara mengubah materi atau bank soal?',
      'Gunakan menu pada kartu materi/bank soal untuk mengubah metadata atau '
          'mengganti berkas. Pratinjau PDF tersedia sebelum menyimpan.',
    ),
    (
      'Mengapa kelas tidak muncul saat membuat tugas?',
      'Pastikan kelas dan mata pelajaran tersebut ada pada jadwal mengajar '
          'Anda. Hubungi admin bila jadwal belum diperbarui.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Bantuan'),
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        child: ListView(
          key: const Key('bantuan-guru-scroll'),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.lg,
            AppSpacing.page,
            AppSpacing.xxl,
          ),
          children: [
            AppCard(
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.blueSoft,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: const Icon(
                      Icons.support_agent_rounded,
                      color: AppColors.blue,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Butuh bantuan lain?',
                          style:
                              Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.ink,
                                  ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Hubungi waka kurikulum atau admin '
                          '${AppConfig.schoolName}.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            const SectionHeader(title: 'Pertanyaan Umum'),
            const SizedBox(height: AppSpacing.sm),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < _faq.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    _FaqTile(pertanyaan: _faq[i].$1, jawaban: _faq[i].$2),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FaqTile extends StatelessWidget {
  const _FaqTile({required this.pertanyaan, required this.jawaban});

  final String pertanyaan;
  final String jawaban;

  @override
  Widget build(BuildContext context) {
    return ExpansionTile(
      shape: const Border(),
      collapsedShape: const Border(),
      tilePadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      childrenPadding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      iconColor: AppColors.blue,
      collapsedIconColor: AppColors.textTertiary,
      title: Text(
        pertanyaan,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
      ),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            jawaban,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.5),
          ),
        ),
      ],
    );
  }
}
