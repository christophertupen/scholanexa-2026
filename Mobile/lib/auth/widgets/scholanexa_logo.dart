import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Logo ScholaNexa digambar langsung dengan widget.
///
/// Dibuat dari komponen vektor agar tidak bergantung pada berkas gambar
/// sekaligus tetap tajam di semua ukuran layar.
class ScholaNexaLogo extends StatelessWidget {
  const ScholaNexaLogo({super.key, this.size = 88});

  final double size;

  @override
  Widget build(BuildContext context) {
    final padding = size * 0.19;
    final gap = size * 0.055;
    final tile = (size - padding * 2 - gap) / 2;
    final badge = size * 0.30;
    final radius = size * 0.075;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              color: AppColors.cream,
              borderRadius: BorderRadius.circular(size * 0.23),
              border: Border.all(color: AppColors.creamBorder),
              boxShadow: [
                BoxShadow(
                  color: AppColors.ink.withOpacity(0.06),
                  blurRadius: size * 0.18,
                  offset: Offset(0, size * 0.05),
                ),
              ],
            ),
          ),
          Positioned(
            left: padding,
            top: padding,
            width: tile,
            height: tile,
            child: _Tile(color: AppColors.authCoral, radius: radius),
          ),
          Positioned(
            left: padding + tile + gap,
            top: padding,
            width: tile,
            height: tile,
            child: _Tile(color: AppColors.amberTile, radius: radius),
          ),
          Positioned(
            left: padding,
            top: padding + tile + gap,
            width: tile,
            height: tile,
            child: _Tile(color: AppColors.mint, radius: radius),
          ),
          Positioned(
            left: padding + tile + gap,
            top: padding + tile + gap,
            width: tile,
            height: tile,
            child: _Tile(color: AppColors.mint, radius: radius),
          ),
          Positioned(
            right: size * 0.11,
            bottom: size * 0.11,
            width: badge,
            height: badge,
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.navy,
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.cream,
                  width: size * 0.018,
                ),
              ),
              child: Icon(
                Icons.check_rounded,
                color: AppColors.white,
                size: badge * 0.62,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}
