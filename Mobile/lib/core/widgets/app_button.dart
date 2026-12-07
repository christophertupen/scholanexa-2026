import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

enum AppButtonVariant { primary, secondary, ghost, danger }

enum AppButtonSize { medium, large }

/// Tombol standar ScholaNexa dengan status loading.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.size = AppButtonSize.large,
    this.icon,
    this.trailingIcon,
    this.loading = false,
    this.expanded = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final AppButtonSize size;
  final IconData? icon;
  final IconData? trailingIcon;
  final bool loading;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final height = size == AppButtonSize.large ? 52.0 : 44.0;
    final effectiveOnPressed = loading ? null : onPressed;

    final child = loading
        ? Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                height: 18,
                width: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    switch (variant) {
                      AppButtonVariant.primary => AppColors.white,
                      AppButtonVariant.danger => AppColors.red,
                      _ => AppColors.coral,
                    },
                  ),
                ),
              ),
              if (label.isNotEmpty) ...[
                const SizedBox(width: 10),
                Text(label),
              ],
            ],
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18),
                const SizedBox(width: 8),
              ],
              Text(label),
              if (trailingIcon != null) ...[
                const SizedBox(width: 8),
                Icon(trailingIcon, size: 18),
              ],
            ],
          );

    final button = switch (variant) {
      AppButtonVariant.primary => FilledButton(
          onPressed: effectiveOnPressed,
          style: FilledButton.styleFrom(minimumSize: Size(0, height)),
          child: child,
        ),
      AppButtonVariant.secondary => OutlinedButton(
          onPressed: effectiveOnPressed,
          style: OutlinedButton.styleFrom(minimumSize: Size(0, height)),
          child: child,
        ),
      AppButtonVariant.danger => OutlinedButton(
          onPressed: effectiveOnPressed,
          style: OutlinedButton.styleFrom(
            minimumSize: Size(0, height),
            backgroundColor: AppColors.redSoft,
            foregroundColor: AppColors.red,
            side: BorderSide(color: AppColors.red.withOpacity(0.22)),
          ),
          child: child,
        ),
      AppButtonVariant.ghost => TextButton(
          onPressed: effectiveOnPressed,
          child: child,
        ),
    };

    if (!expanded) {
      return button;
    }

    return SizedBox(
      width: double.infinity,
      height: height,
      child: button,
    );
  }
}
