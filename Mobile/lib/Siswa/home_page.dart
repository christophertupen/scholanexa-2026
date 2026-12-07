import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import 'akun/akun_page.dart';
import 'belajar/belajar_page.dart';
import 'beranda/beranda_page.dart';
import 'jadwal/jadwal_page.dart';
import 'widgets/siswa_bottom_nav.dart';
import 'widgets/siswa_tab_placeholder.dart';

/// Shell utama siswa dengan lima tab sesuai mockup.
class SiswaHomePage extends StatefulWidget {
  const SiswaHomePage({super.key});

  @override
  State<SiswaHomePage> createState() => _SiswaHomePageState();
}

class _SiswaHomePageState extends State<SiswaHomePage> {
  int _currentIndex = 0;

  /// Tab dibangun saat pertama kali dibuka agar tab tersembunyi tidak memicu
  /// permintaan jaringan, tetapi state-nya tetap hidup setelah itu.
  final Set<int> _tabTerbangun = {0};

  late final List<Widget> _pages = [
    BerandaSiswaPage(onOpenJadwal: () => _pilihTab(1)),
    const JadwalSiswaPage(),
    const BelajarSiswaPage(),
    const SiswaTabPlaceholder(
      title: 'Nilai',
      description:
          'Nilai tugas, semester, dan riwayat belajar akan tampil di sini.',
      icon: Icons.bar_chart_rounded,
      accent: AppColors.purple,
      accentSoft: AppColors.purpleSoft,
    ),
    const AkunSiswaPage(),
  ];

  void _pilihTab(int index) {
    if (index == _currentIndex) {
      return;
    }

    setState(() {
      _tabTerbangun.add(index);
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(
        index: _currentIndex,
        children: [
          for (var index = 0; index < _pages.length; index++)
            if (_tabTerbangun.contains(index))
              _pages[index]
            else
              const SizedBox.shrink(),
        ],
      ),
      bottomNavigationBar: SiswaBottomNav(
        currentIndex: _currentIndex,
        onSelected: _pilihTab,
      ),
    );
  }
}
