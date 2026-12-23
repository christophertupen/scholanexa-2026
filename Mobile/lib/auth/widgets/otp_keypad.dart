import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';

/// Keypad angka khusus OTP sesuai wireframe.
class OtpKeypad extends StatelessWidget {
  const OtpKeypad({
    super.key,
    required this.onDigit,
    required this.onBackspace,
    this.enabled = true,
  });

  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final bool enabled;

  static const List<List<String>> _rows = [
    ['1', '2', '3'],
    ['4', '5', '6'],
    ['7', '8', '9'],
    ['', '0', 'backspace'],
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var rowIndex = 0; rowIndex < _rows.length; rowIndex++) ...[
          if (rowIndex > 0) const SizedBox(height: AppSpacing.sm + 2),
          Row(
            children: [
              for (var columnIndex = 0;
                  columnIndex < _rows[rowIndex].length;
                  columnIndex++) ...[
                if (columnIndex > 0) const SizedBox(width: AppSpacing.sm + 2),
                Expanded(
                  child: _buildKey(_rows[rowIndex][columnIndex]),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildKey(String value) {
    if (value.isEmpty) {
      return const SizedBox(height: 54);
    }

    if (value == 'backspace') {
      return _KeypadKey(
        key: const Key('otp-key-backspace'),
        onTap: enabled ? onBackspace : null,
        child: const Icon(
          Icons.backspace_outlined,
          size: 21,
          color: AppColors.textSecondary,
        ),
      );
    }

    return _KeypadKey(
      key: Key('otp-key-$value'),
      onTap: enabled ? () => onDigit(value) : null,
      child: Text(
        value,
        style: const TextStyle(
          fontSize: 21,
          height: 1.0,
          leadingDistribution: TextLeadingDistribution.even,
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
        ),
      ),
    );
  }
}

class _KeypadKey extends StatelessWidget {
  const _KeypadKey({
    super.key,
    required this.child,
    required this.onTap,
  });

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Container(
          height: 54,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: AppColors.border),
          ),
          child: child,
        ),
      ),
    );
  }
}
