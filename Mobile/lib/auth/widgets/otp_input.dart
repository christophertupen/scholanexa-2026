import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';

/// Empat kotak kode OTP sesuai wireframe.
class OtpInput extends StatelessWidget {
  const OtpInput({
    super.key,
    required this.code,
    this.hasError = false,
  });

  final String code;
  final bool hasError;

  static const int length = 4;

  @override
  Widget build(BuildContext context) {
    final activeIndex = code.length >= length ? -1 : code.length;

    return Row(
      children: [
        for (var index = 0; index < length; index++) ...[
          if (index > 0) const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _OtpBox(
              index: index,
              digit: index < code.length ? code[index] : null,
              isActive: index == activeIndex,
              hasError: hasError,
            ),
          ),
        ],
      ],
    );
  }
}

class _OtpBox extends StatelessWidget {
  const _OtpBox({
    required this.index,
    required this.digit,
    required this.isActive,
    required this.hasError,
  });

  final int index;
  final String? digit;
  final bool isActive;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final borderColor = hasError
        ? AppColors.red
        : isActive
            ? AppColors.authCoral
            : AppColors.border;

    return Semantics(
      label: 'Digit ${index + 1}',
      value: digit ?? 'kosong',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 56,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: borderColor,
            width: isActive || hasError ? 1.8 : 1,
          ),
          boxShadow: isActive
              ? [
                  BoxShadow(
                    color: AppColors.authCoral.withOpacity(0.18),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: digit == null
            ? Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: AppColors.textTertiary,
                  shape: BoxShape.circle,
                ),
              )
            : Text(
                digit!,
                style: const TextStyle(
                  fontSize: 22,
                  height: 1.0,
                  leadingDistribution: TextLeadingDistribution.even,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
      ),
    );
  }
}
