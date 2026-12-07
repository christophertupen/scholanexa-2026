import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/status_badge.dart';

/// Penanda tab yang fiturnya baru akan diisi pada tahap berikutnya.
class SiswaTabPlaceholder extends StatelessWidget {
  const SiswaTabPlaceholder({
    super.key,
    required this.title,
    required this.description,
    required this.icon,
    this.accent = AppColors.coral,
    this.accentSoft = AppColors.coralSoft,
  });

  final String title;
  final String description;
  final IconData icon;
  final Color accent;
  final Color accentSoft;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.page),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: accentSoft,
                    borderRadius: BorderRadius.circular(AppRadius.xl),
                  ),
                  child: Icon(icon, size: 34, color: accent),
                ),
                const SizedBox(height: AppSpacing.xl),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  description,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        height: 1.5,
                      ),
                ),
                const SizedBox(height: AppSpacing.lg),
                const StatusBadge(label: 'Segera hadir'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
