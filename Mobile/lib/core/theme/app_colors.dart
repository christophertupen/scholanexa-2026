import 'package:flutter/material.dart';

/// Palet warna yang diturunkan dari mockup high-fidelity ScholaNexa
/// (tema coral pastel).
abstract final class AppColors {
  static const Color background = Color(0xFFF4F7FB);
  static const Color authBackground = Color(0xFFF8F9FB);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFEEF3F9);
  static const Color border = Color(0xFFE4EAF2);

  static const Color cream = Color(0xFFFFF4E7);
  static const Color creamBorder = Color(0xFFF5E7D2);
  static const Color mint = Color(0xFFB4E4D6);
  static const Color amberTile = Color(0xFFFFCA88);

  /// Aksen khusus halaman autentikasi, diambil dari mockup high-fidelity.
  static const Color authCoral = Color(0xFFDE7272);
  static const Color authCoralDark = Color(0xFFC65F5F);
  static const Color authCoralSoft = Color(0xFFFBE8E8);

  static const Color ink = Color(0xFF0F1B2D);
  static const Color inkSoft = Color(0xFF1C2A3A);
  static const Color textSecondary = Color(0xFF667085);
  static const Color textTertiary = Color(0xFF98A2B3);

  static const Color coral = Color(0xFFFF6B4A);
  static const Color coralDark = Color(0xFFF05535);
  static const Color coralSoft = Color(0xFFFFE8E1);

  static const Color navy = Color(0xFF111C2E);
  static const Color navySoft = Color(0xFFE9EEF5);

  static const Color green = Color(0xFF12B76A);
  static const Color greenSoft = Color(0xFFE7F8F0);

  static const Color amber = Color(0xFFF79009);
  static const Color amberDeep = Color(0xFFB54708);
  static const Color amberSoft = Color(0xFFFEF4E6);

  static const Color blue = Color(0xFF2E90FA);
  static const Color blueSoft = Color(0xFFEAF3FF);

  static const Color purple = Color(0xFF7A5AF8);
  static const Color purpleSoft = Color(0xFFF0EBFF);

  static const Color red = Color(0xFFF04438);
  static const Color redSoft = Color(0xFFFEECEB);

  static const Color white = Color(0xFFFFFFFF);
  static const Color transparent = Colors.transparent;

  static const LinearGradient coralGradient = LinearGradient(
    colors: [Color(0xFFFF8A6B), coral],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient navyGradient = LinearGradient(
    colors: [Color(0xFF1D2C40), navy],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
