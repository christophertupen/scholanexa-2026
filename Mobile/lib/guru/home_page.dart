import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import 'akun/akun_page.dart';
import 'belajar/belajar_page.dart';
import 'beranda/beranda_page.dart';
import 'jadwal/jadwal_page.dart';
import 'nilai/nilai_page.dart';
import 'widgets/guru_bottom_nav.dart';

/// Shell utama Guru dengan lima tab.
class GuruHomePage extends StatefulWidget {
  const GuruHomePage({super.key});

  @override
  State<GuruHomePage> createState() => _GuruHomePageState();
}

class _GuruHomePageState extends State<GuruHomePage> {
  int _currentIndex = 0;
  final Set<int> _tabTerbangun = {0};

  late final List<Widget> _pages = [
    BerandaGuruPage(onOpenTab: _pilihTab),
    const JadwalGuruPage(),
    const BelajarGuruPage(),
    const NilaiGuruPage(),
    const AkunGuruPage(),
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
      bottomNavigationBar: GuruBottomNav(
        currentIndex: _currentIndex,
        onSelected: _pilihTab,
      ),
    );
  }
}
