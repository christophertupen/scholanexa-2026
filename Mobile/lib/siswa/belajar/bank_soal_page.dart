import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../../core/files/pratinjau_pdf_page.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../shared/widgets/unduh_lampiran_button.dart';
import '../models/bank_soal_item.dart';
import '../state/belajar_providers.dart';

/// Daftar bank soal SNBT untuk siswa kelas 12.
class BankSoalSiswaPage extends ConsumerWidget {
  const BankSoalSiswaPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bankSoal = ref.watch(bankSoalSiswaProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Bank Soal'),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.ink,
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.coral,
          onRefresh: () async {
            ref.invalidate(bankSoalSiswaProvider);
            await ref.read(bankSoalSiswaProvider.future);
          },
          child: bankSoal.when(
            loading: () => const Center(
              child: CircularProgressIndicator(color: AppColors.coral),
            ),
            error: (error, _) => ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                SizedBox(height: MediaQuery.sizeOf(context).height * 0.12),
                if (error is ApiException && error.isForbidden)
                  const EmptyState(
                    icon: Icons.lock_outline_rounded,
                    title: 'Khusus siswa kelas 12',
                    description:
                        'Bank soal SNBT hanya dapat diakses oleh siswa kelas 12.',
                  )
                else
                  EmptyState(
                    icon: Icons.cloud_off_outlined,
                    title: 'Bank soal belum dapat dimuat',
                    description: 'Periksa koneksi Anda lalu coba lagi.',
                    action: OutlinedButton.icon(
                      onPressed: () => ref.invalidate(bankSoalSiswaProvider),
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text('Coba lagi'),
                    ),
                  ),
              ],
            ),
            data: (rows) {
              if (rows.isEmpty) {
                return ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    SizedBox(
                      height: MediaQuery.sizeOf(context).height * 0.12,
                    ),
                    const EmptyState(
                      icon: Icons.quiz_outlined,
                      title: 'Belum ada bank soal',
                      description:
                          'Paket soal persiapan SNBT akan muncul di sini.',
                    ),
                  ],
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.lg,
                  AppSpacing.page,
                  AppSpacing.xxl,
                ),
                itemCount: rows.length + 1,
                separatorBuilder: (_, index) => SizedBox(
                    height: index == 0 ? AppSpacing.md : AppSpacing.sm),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return const _Intro();
                  }

                  return _KartuBankSoal(item: rows[index - 1]);
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Intro extends StatelessWidget {
  const _Intro();

  @override
  Widget build(BuildContext context) {
    return Text(
      'Latihan soal SNBT untuk siswa kelas 12. Unduh paket PDF lalu kerjakan '
      'mandiri di rumah.',
      style: Theme.of(context).textTheme.bodySmall,
    );
  }
}

class _KartuBankSoal extends StatelessWidget {
  const _KartuBankSoal({required this.item});

  final BankSoalItem item;

  @override
  Widget build(BuildContext context) {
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
                      item.judul,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        item.mataPelajaran,
                        if (item.guru?.trim().isNotEmpty == true) item.guru!,
                      ].join(' • '),
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(fontSize: 11.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (item.deskripsi?.trim().isNotEmpty == true) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              item.deskripsi!,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              if (item.createdAt != null)
                Text(
                  AppFormatters.tanggalPendek(item.createdAt!.toLocal()),
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(fontSize: 11),
                ),
              const Spacer(),
              if (item.punyaLampiran) ...[
                TextButton.icon(
                  key: Key('pratinjau-bank-soal-${item.id}'),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => PratinjauPdfPage(
                        path: item.filePath!,
                        judul: item.judul,
                        namaBerkas: item.fileName,
                      ),
                    ),
                  ),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    foregroundColor: AppColors.blue,
                  ),
                  icon: const Icon(Icons.visibility_outlined, size: 18),
                  label: const Text(
                    'Pratinjau',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                UnduhLampiranButton(
                  path: item.filePath!,
                  label: 'Unduh PDF',
                ),
              ] else
                Text(
                  'Berkas belum tersedia',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 11,
                        color: AppColors.textTertiary,
                      ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
