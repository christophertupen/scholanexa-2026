import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Navigasi bawah lima tab siswa sesuai mockup.
class SiswaBottomNav extends StatelessWidget {
  const SiswaBottomNav({
    super.key,
    required this.currentIndex,
    required this.onSelected,
  });

  final int currentIndex;
  final ValueChanged<int> onSelected;

  static const List<(IconData, IconData, String)> _items = [
    (Icons.home_outlined, Icons.home_rounded, 'Beranda'),
    (Icons.calendar_today_outlined, Icons.calendar_month_rounded, 'Jadwal'),
    (Icons.menu_book_outlined, Icons.menu_book_rounded, 'Belajar'),
    (Icons.bar_chart_outlined, Icons.bar_chart_rounded, 'Nilai'),
    (Icons.person_outline_rounded, Icons.person_rounded, 'Akun'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              for (var index = 0; index < _items.length; index++)
                Expanded(
                  child: _NavItem(
                    key: Key('siswa-tab-${_items[index].$3.toLowerCase()}'),
                    icon: _items[index].$1,
                    activeIcon: _items[index].$2,
                    label: _items[index].$3,
                    active: index == currentIndex,
                    onTap: () => onSelected(index),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    super.key,
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.coral : AppColors.textTertiary;

    return InkResponse(
      onTap: onTap,
      radius: 34,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(active ? activeIcon : icon, size: 23, color: color),
          const SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              height: 1.2,
              leadingDistribution: TextLeadingDistribution.even,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              color: color,
            ),
          ),
          const SizedBox(height: 3),
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: active ? 14 : 0,
            height: 3,
            decoration: BoxDecoration(
              color: AppColors.coral,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }
}
