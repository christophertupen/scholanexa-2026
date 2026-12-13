import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import 'akun/akun_page.dart';
import 'anak/anak_page.dart';
import 'beranda/beranda_page.dart';
import 'tagihan/tagihan_page.dart';
import 'widgets/ortu_bottom_nav.dart';

/// Shell utama Orang Tua dengan empat tab.
class OrangTuaHomePage extends StatefulWidget {
  const OrangTuaHomePage({super.key});

  @override
  State<OrangTuaHomePage> createState() => _OrangTuaHomePageState();
}

class _OrangTuaHomePageState extends State<OrangTuaHomePage> {
  int _currentIndex = 0;
  final Set<int> _tabTerbangun = {0};

  late final List<Widget> _pages = [
    BerandaOrtuPage(onOpenTab: _pilihTab),
    const AnakOrtuPage(),
    const TagihanOrtuPage(),
    const AkunOrtuPage(),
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
      bottomNavigationBar: OrtuBottomNav(
        currentIndex: _currentIndex,
        onSelected: _pilihTab,
      ),
    );
  }
}
