import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'app_button.dart';

/// Menampilkan popup notifikasi kesalahan dengan palet warna aplikasi.
///
/// Dipakai saat pengguna mengalami kegagalan aksi (login, unggah tugas,
/// pembayaran, dan sejenisnya). Teks [message] hanya ditampilkan di popup
/// ini agar tidak muncul ganda bersama banner/snackbar.
Future<void> showAppErrorDialog(
  BuildContext context, {
  required String message,
  String title = 'Terjadi Kesalahan',
  String dismissLabel = 'Mengerti',
  String? actionLabel,
  VoidCallback? onAction,
}) {
  return showDialog<void>(
    context: context,
    barrierColor: AppColors.navy.withOpacity(0.45),
    builder: (dialogContext) => AppErrorDialog(
      title: title,
      message: message,
      dismissLabel: dismissLabel,
      actionLabel: actionLabel,
      onAction: actionLabel != null && onAction != null
          ? () {
              Navigator.of(dialogContext).pop();
              onAction();
            }
          : null,
    ),
  );
}

/// Dialog kesalahan bergaya ScholaNexa: ikon merah lembut, judul tegas,
/// pesan di tengah, dan tombol aksi coral.
class AppErrorDialog extends StatelessWidget {
  const AppErrorDialog({
    super.key,
    required this.message,
    this.title = 'Terjadi Kesalahan',
    this.dismissLabel = 'Mengerti',
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String message;
  final String dismissLabel;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Dialog(
      backgroundColor: AppColors.surface,
      surfaceTintColor: AppColors.transparent,
      insetPadding: const EdgeInsets.all(AppSpacing.page),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.xxl,
          AppSpacing.xl,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: AppColors.redSoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.error_outline_rounded,
                size: 32,
                color: AppColors.red,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              title,
              textAlign: TextAlign.center,
              style: textTheme.titleMedium?.copyWith(
                fontSize: 18,
                height: 1.25,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              message,
              key: const Key('error-dialog-message'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'PlusJakartaSans',
                fontSize: 13.5,
                height: 1.45,
                leadingDistribution: TextLeadingDistribution.even,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            if (actionLabel != null && onAction != null) ...[
              AppButton(
                key: const Key('error-dialog-action'),
                label: actionLabel!,
                icon: Icons.mark_email_read_outlined,
                variant: AppButtonVariant.danger,
                onPressed: onAction,
              ),
              const SizedBox(height: AppSpacing.sm),
              TextButton(
                key: const Key('error-dialog-dismiss'),
                onPressed: () => Navigator.of(context).pop(),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.textSecondary,
                ),
                child: Text(dismissLabel),
              ),
            ] else
              AppButton(
                key: const Key('error-dialog-dismiss'),
                label: dismissLabel,
                onPressed: () => Navigator.of(context).pop(),
              ),
          ],
        ),
      ),
    );
  }
}
