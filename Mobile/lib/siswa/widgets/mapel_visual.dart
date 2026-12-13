import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Ikon dan warna dekoratif per mata pelajaran, mengikuti nuansa mockup.
(IconData, Color, Color) mapelVisual(String nama) {
  final lower = nama.toLowerCase();

  if (lower.contains('matematika')) {
    return (Icons.calculate_outlined, AppColors.coral, AppColors.coralSoft);
  }

  if (lower.contains('fisika')) {
    return (Icons.science_outlined, AppColors.blue, AppColors.blueSoft);
  }

  if (lower.contains('kimia')) {
    return (Icons.biotech_outlined, AppColors.purple, AppColors.purpleSoft);
  }

  if (lower.contains('biologi')) {
    return (Icons.eco_outlined, AppColors.green, AppColors.greenSoft);
  }

  if (lower.contains('inggris')) {
    return (Icons.translate_rounded, AppColors.blue, AppColors.blueSoft);
  }

  if (lower.contains('indonesia')) {
    return (Icons.menu_book_rounded, AppColors.green, AppColors.greenSoft);
  }

  if (lower.contains('sejarah')) {
    return (
      Icons.account_balance_outlined,
      AppColors.amber,
      AppColors.amberSoft,
    );
  }

  if (lower.contains('ekonomi')) {
    return (Icons.payments_outlined, AppColors.green, AppColors.greenSoft);
  }

  if (lower.contains('seni') || lower.contains('budaya')) {
    return (Icons.palette_outlined, AppColors.purple, AppColors.purpleSoft);
  }

  if (lower.contains('olahraga') || lower.contains('pjok')) {
    return (Icons.sports_soccer_rounded, AppColors.coral, AppColors.coralSoft);
  }

  return (Icons.book_outlined, AppColors.blue, AppColors.blueSoft);
}
