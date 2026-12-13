import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_card.dart';
import '../../shared/widgets/unduh_lampiran_button.dart';
import '../models/materi_item.dart';
import '../widgets/mapel_visual.dart';
import 'detail_header.dart';

/// Halaman detail satu materi kelas (deskripsi dan lampiran).
class MateriDetailPage extends StatelessWidget {
  const MateriDetailPage({super.key, required this.materi});

  final MateriItem materi;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final visual = mapelVisual(materi.mataPelajaran);
    final keterangan = materi.guru.isEmpty
        ? materi.mataPelajaran
        : '${materi.mataPelajaran} • ${materi.guru}';
    final deskripsi = materi.deskripsi;
    final fileName = materi.fileName;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          key: const Key('materi-detail-scroll'),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.lg,
            AppSpacing.page,
            AppSpacing.xxl,
          ),
          children: [
            DetailHeader(
              backKey: const Key('materi-detail-back'),
              onBack: () => Navigator.of(context).pop(),
            ),
            const SizedBox(height: AppSpacing.xl),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: visual.$3,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Icon(visual.$1, size: 24, color: visual.$2),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    materi.judul,
                    style: textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      height: 1.25,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(keterangan, style: textTheme.bodyMedium),
            if (materi.createdAt != null) ...[
              const SizedBox(height: AppSpacing.md),
              Align(
                alignment: Alignment.centerLeft,
                child: DetailBadgeInfo(
                  text: 'Diunggah '
                      '${AppFormatters.tanggalPendek(materi.createdAt!.toLocal())}',
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            const Divider(color: AppColors.border),
            const SizedBox(height: AppSpacing.xl),
            Text(
              'Deskripsi Materi',
              style: textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              deskripsi?.trim().isNotEmpty == true
                  ? deskripsi!
                  : 'Guru belum menambahkan deskripsi untuk materi ini.',
              style: textTheme.bodyMedium?.copyWith(
                height: 1.6,
                color: AppColors.textSecondary,
              ),
            ),
            if (fileName != null && fileName.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xl),
              AppCard(
                padding: const EdgeInsets.all(AppSpacing.md + 2),
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: AppColors.blueSoft,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      child: const Icon(
                        Icons.insert_drive_file_outlined,
                        size: 22,
                        color: AppColors.blue,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            fileName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Lampiran materi dari guru',
                            style: textTheme.bodySmall?.copyWith(
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (materi.filePath?.isNotEmpty == true)
                      UnduhLampiranButton(path: materi.filePath!),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
