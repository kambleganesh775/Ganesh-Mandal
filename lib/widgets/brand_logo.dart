import 'package:flutter/material.dart';

import '../core/config/app_constants.dart';

/// Displays the official circular Mandal logo extracted from the reference design.
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.size = 44});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withValues(alpha: 0.65), width: 1.5),
      ),
      child: ClipOval(
        child: Image.asset(
          AppConstants.logoAssetPath,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(
            color: const Color(0xFFFFF0E0),
            alignment: Alignment.center,
            child: Icon(Icons.temple_hindu_rounded, size: size * 0.55, color: const Color(0xFFB7460B)),
          ),
        ),
      ),
    );
  }
}
