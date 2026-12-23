import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_colors.dart';
import 'akun/akun_page.dart';
import 'anak/anak_page.dart';
import 'beranda/beranda_page.dart';
import 'state/orangtua_providers.dart';
import 'tagihan/tagihan_page.dart';
import 'widgets/ortu_bottom_nav.dart';

/// Shell utama Orang Tua dengan empat tab.
class OrangTuaHomePage extends ConsumerStatefulWidget {
  const OrangTuaHomePage({super.key});

  @override
  ConsumerState<OrangTuaHomePage> createState() => _OrangTuaHomePageState();
}

class _OrangTuaHomePageState extends ConsumerState<OrangTuaHomePage>
    with WidgetsBindingObserver {
  int _currentIndex = 0;
  final Set<int> _tabTerbangun = {0};

  late final List<Widget> _pages = [
    BerandaOrtuPage(onOpenTab: _pilihTab),
    const AnakOrtuPage(),
    const TagihanOrtuPage(),
    const AkunOrtuPage(),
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
      ref.invalidate(tagihanOrtuProvider);
    }
  }

  void _pilihTab(int index) {
    if (index == _currentIndex) {
      if (index == 0 || index == 2) {
        ref.invalidate(tagihanOrtuProvider);
      }

      return;
    }

    if (index == 0 || index == 2) {
      ref.invalidate(tagihanOrtuProvider);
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
