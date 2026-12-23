import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Layar pengganti saat aplikasi dibuka di luar HP Android fisik.
class UnsupportedDevicePage extends StatelessWidget {
  const UnsupportedDevicePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.page),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: const BoxDecoration(
                    color: AppColors.coralSoft,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.phone_android_rounded,
                    size: 42,
                    color: AppColors.coral,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Perangkat Tidak Didukung',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                ),
                const SizedBox(height: AppSpacing.sm),
                const Text(
                  'Aplikasi ScholaNexa hanya dapat dijalankan pada '
                  'perangkat Android fisik (HP) dengan Android 13 (API 33) '
                  'atau lebih baru. Versi desktop, web, emulator, dan Android '
                  'di bawah 13 tidak didukung.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
