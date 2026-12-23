import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_colors.dart';
import 'akun/akun_page.dart';
import 'belajar/belajar_page.dart';
import 'beranda/beranda_page.dart';
import 'jadwal/jadwal_page.dart';
import 'nilai/nilai_page.dart';
import 'state/tagihan_providers.dart';
import 'widgets/siswa_bottom_nav.dart';

/// Shell utama siswa dengan lima tab sesuai mockup.
class SiswaHomePage extends ConsumerStatefulWidget {
  const SiswaHomePage({super.key});

  @override
  ConsumerState<SiswaHomePage> createState() => _SiswaHomePageState();
}

class _SiswaHomePageState extends ConsumerState<SiswaHomePage>
    with WidgetsBindingObserver {
  int _currentIndex = 0;

  /// Tab dibangun saat pertama kali dibuka agar tab tersembunyi tidak memicu
  /// permintaan jaringan, tetapi state-nya tetap hidup setelah itu.
  final Set<int> _tabTerbangun = {0};

  late final List<Widget> _pages = [
    BerandaSiswaPage(onOpenJadwal: () => _pilihTab(1)),
    const JadwalSiswaPage(),
    const BelajarSiswaPage(),
    const NilaiSiswaPage(),
    const AkunSiswaPage(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(tagihanSiswaProvider);
    }
  }

  void _pilihTab(int index) {
    if (index == _currentIndex) {
      if (index == 0) {
        ref.invalidate(tagihanSiswaProvider);
      }

      return;
    }

    if (index == 0) {
      ref.invalidate(tagihanSiswaProvider);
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
