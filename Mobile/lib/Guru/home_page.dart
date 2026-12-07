import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/widgets/role_home_placeholder.dart';

class GuruHomePage extends StatelessWidget {
  const GuruHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return const RoleHomePlaceholder(
      roleLabel: 'Guru',
      title: 'Beranda Guru',
      subtitle: 'Kelola kelas, materi, tugas, dan penilaian.',
      icon: Icons.co_present_rounded,
      accent: AppColors.blue,
      accentSoft: AppColors.blueSoft,
      tabs: [
        (Icons.home_rounded, 'Beranda'),
        (Icons.calendar_month_rounded, 'Jadwal'),
        (Icons.menu_book_rounded, 'Belajar'),
        (Icons.insights_rounded, 'Nilai'),
        (Icons.person_rounded, 'Akun'),
      ],
    );
  }
}
