import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';

/// Header halaman detail: tombol kembali dan bantuan opsional.
class DetailHeader extends StatelessWidget {
  const DetailHeader({
    super.key,
    required this.onBack,
    this.onHelp,
    this.backKey,
    this.helpKey,
  });

  final VoidCallback onBack;
  final VoidCallback? onHelp;
  final Key? backKey;
  final Key? helpKey;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _TombolBulat(
          key: backKey,
          icon: Icons.arrow_back_ios_new_rounded,
          onTap: onBack,
        ),
        const Spacer(),
        if (onHelp != null)
          _TombolBulat(
            key: helpKey,
            icon: Icons.question_mark_rounded,
            onTap: onHelp!,
          ),
      ],
    );
  }
}

class _TombolBulat extends StatelessWidget {
  const _TombolBulat({
    super.key,
    required this.icon,
    required this.onTap,
  });

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: const CircleBorder(
        side: BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Icon(icon, size: 18, color: AppColors.ink),
        ),
      ),
    );
  }
}

/// Kotak ikon + teks yang dipakai halaman detail.
class DetailBadgeInfo extends StatelessWidget {
  const DetailBadgeInfo({
    super.key,
    required this.text,
    this.icon = Icons.schedule_rounded,
  });

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm - 1,
      ),
      decoration: BoxDecoration(
        color: AppColors.blueSoft,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppColors.blue),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.blue,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
