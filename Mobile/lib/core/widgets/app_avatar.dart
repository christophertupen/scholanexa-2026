import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../utils/formatters.dart';

/// Avatar inisial dengan gradasi warna yang ditentukan dari nama.
class AppAvatar extends StatelessWidget {
  const AppAvatar({
    super.key,
    required this.name,
    this.size = 40,
    this.showOnlineDot = false,
  });

  final String name;
  final double size;
  final bool showOnlineDot;

  static const List<List<Color>> _gradients = [
    [Color(0xFFFF8A6B), AppColors.coral],
    [Color(0xFF4C6FFF), Color(0xFF2E90FA)],
    [Color(0xFF16B364), Color(0xFF0E9F6E)],
    [Color(0xFF9B8AFB), Color(0xFF7A5AF8)],
    [Color(0xFFFDB022), Color(0xFFF79009)],
  ];

  @override
  Widget build(BuildContext context) {
    final hash = name.codeUnits.fold<int>(0, (sum, code) => sum + code);
    final gradient = _gradients[hash % _gradients.length];

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: gradient,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
            ),
            child: Text(
              AppFormatters.inisial(name),
              style: TextStyle(
                fontSize: size * 0.34,
                fontWeight: FontWeight.w700,
                color: AppColors.white,
                letterSpacing: 0.2,
              ),
            ),
          ),
          if (showOnlineDot)
            Positioned(
              right: -1,
              bottom: -1,
              child: Container(
                width: size * 0.28,
                height: size * 0.28,
                decoration: BoxDecoration(
                  color: AppColors.green,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.white,
                    width: size * 0.055,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
