import 'package:flutter/material.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/section_header.dart';

/// Pusat bantuan siswa: pertanyaan umum dan kanal bantuan sekolah.
class BantuanSiswaPage extends StatelessWidget {
  const BantuanSiswaPage({super.key});

  static const List<(String, String)> _faq = [
    (
      'Bagaimana cara mengumpulkan tugas?',
      'Buka tab Belajar, pilih tugas, lalu unggah jawaban sebelum tenggat. '
          'Status pengumpulan tampil pada kartu tugas.',
    ),
    (
      'Mengapa nilai saya belum muncul?',
      'Nilai tampil setelah guru menilai tugas atau ujian. Gunakan tombol '
          'muat ulang pada tab Nilai bila nilai baru saja dibagikan.',
    ),
    (
      'Bagaimana cara mengganti email?',
      'Buka tab Akun lalu pilih Ganti Email. Kode verifikasi empat digit '
          'dikirim ke alamat email baru.',
    ),
    (
      'Mengapa saya tidak bisa membuka Bank Soal?',
      'Bank Soal SNBT hanya tersedia untuk siswa kelas 12. Siswa kelas 10 '
          'dan 11 akan melihat pesan khusus.',
    ),
    (
      'Tagihan SPP belum terbayar, apa yang harus dilakukan?',
      'Pembayaran dilakukan oleh orang tua melalui aplikasi. Mintalah orang '
          'tua membuka tab Tagihan untuk menyelesaikan pembayaran.',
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
          key: const Key('bantuan-siswa-scroll'),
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
                      color: AppColors.coralSoft,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: const Icon(
                      Icons.support_agent_rounded,
                      color: AppColors.coral,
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
                          'Hubungi wali kelas atau bagian administrasi '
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
      iconColor: AppColors.coral,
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
