import 'package:flutter/material.dart';

/// Tokens de design. Espelham apps/site/css/tokens.css — altere os dois juntos.
abstract final class AppColors {
  static const terracotta600 = Color(0xFFA64B33);
  static const terracotta700 = Color(0xFF8A3D28);
  static const terracotta100 = Color(0xFFF3DCD3);
  static const mustard500 = Color(0xFFD9A32B);
  static const mustard100 = Color(0xFFF8EBC6);
  static const teal600 = Color(0xFF1F6F6B);
  static const teal100 = Color(0xFFD3E8E6);
  static const navy600 = Color(0xFF2F5F8F);
  static const navy100 = Color(0xFFD8E4F0);
  static const olive600 = Color(0xFF6B8A4E);
  static const linen50 = Color(0xFFFBF8F2);
  static const linen100 = Color(0xFFF4EEE2);
  static const linen200 = Color(0xFFE8DFCD);
  static const linen300 = Color(0xFFCDCCC7);
  static const ink900 = Color(0xFF2B2118);
  static const ink700 = Color(0xFF52443A);
  static const danger = Color(0xFFB3261E);
}

abstract final class AppSpacing {
  static const s1 = 4.0, s2 = 8.0, s3 = 12.0, s4 = 16.0, s5 = 24.0, s6 = 32.0, s7 = 48.0, s8 = 72.0;
}

abstract final class AppRadius {
  static const sm = 8.0, md = 14.0, lg = 24.0, pill = 999.0;
}

abstract final class AppFonts {
  static const display = 'Fraunces';
  static const body = 'NunitoSans';
}
