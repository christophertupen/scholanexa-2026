import 'package:flutter/material.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/section_header.dart';

/// Pusat bantuan orang tua: pertanyaan umum dan kanal bantuan sekolah.
class BantuanOrtuPage extends StatelessWidget {
  const BantuanOrtuPage({super.key});

  static const List<(String, String)> _faq = [
    (
      'Bagaimana cara membayar tagihan anak?',
      'Buka tab Pembayaran, pilih satu atau beberapa tagihan, lalu tekan '
          '"Bayar Tagihan Sekarang". Halaman pembayaran Midtrans akan terbuka '
          'di dalam aplikasi.',
    ),
    (
      'Metode pembayaran apa saja yang tersedia?',
      'Metode mengikuti Midtrans, antara lain Virtual Account bank, QRIS, '
          'kartu kredit/debit, dan e-wallet seperti GoPay atau ShopeePay.',
    ),
    (
      'Pembayaran sudah dilakukan tetapi status belum berubah?',
      'Status diperbarui otomatis setelah notifikasi Midtrans diterima '
          'sekolah. Muat ulang tab Pembayaran beberapa saat lagi. Bila masih '
          'belum berubah, hubungi admin sekolah dengan menyertakan kode pesanan.',
    ),
    (
      'Bagaimana melihat nilai dan absensi anak?',
      'Buka tab Anak, pilih anak yang ingin dilihat, lalu gunakan tab Jadwal, '
          'Nilai, atau Absensi.',
    ),
    (
      'Mengapa anak saya tidak muncul?',
      'Akun anak harus ditautkan oleh admin sekolah. Hubungi admin dengan '
          'menyertakan nama dan NIS anak.',
    ),
    (
      'Bagaimana mengganti email akun?',
      'Buka tab Akun → Ganti Email. Kode OTP akan dikirim ke email baru '
          'sebelum perubahan disimpan.',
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
          key: const Key('bantuan-ortu-scroll'),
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
                          'Hubungi admin ${AppConfig.schoolName} melalui '
                          'nomor WhatsApp sekolah.',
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
