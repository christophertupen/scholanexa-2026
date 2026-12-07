import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/widgets/role_home_placeholder.dart';

class OrangTuaHomePage extends StatelessWidget {
  const OrangTuaHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return const RoleHomePlaceholder(
      roleLabel: 'Orang Tua',
      title: 'Beranda Orang Tua',
      subtitle: 'Pantau perkembangan anak dan tagihan sekolah.',
      icon: Icons.family_restroom_rounded,
      accent: AppColors.purple,
      accentSoft: AppColors.purpleSoft,
      tabs: [
        (Icons.home_rounded, 'Beranda'),
        (Icons.child_care_rounded, 'Anak'),
        (Icons.receipt_long_rounded, 'Tagihan'),
        (Icons.person_rounded, 'Akun'),
      ],
    );
  }
}
