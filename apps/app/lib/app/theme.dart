import 'package:flutter/material.dart';

import 'design/tokens.dart';

abstract final class AppTheme {
  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.terracotta600,
      brightness: Brightness.light,
    ).copyWith(
      primary: AppColors.terracotta600,
      onPrimary: Colors.white,
      primaryContainer: AppColors.terracotta100,
      onPrimaryContainer: AppColors.ink900,
      secondary: AppColors.teal600,
      secondaryContainer: AppColors.teal100,
      tertiary: AppColors.mustard500,
      onTertiary: AppColors.ink900,
      tertiaryContainer: AppColors.mustard100,
      surface: AppColors.linen50,
      onSurface: AppColors.ink900,
      surfaceContainerHighest: AppColors.linen100,
      outline: AppColors.linen300,
      outlineVariant: AppColors.linen200,
      error: AppColors.danger,
    );

    const radius = BorderRadius.all(Radius.circular(AppRadius.sm));
    final base = ThemeData(useMaterial3: true, colorScheme: scheme, fontFamily: AppFonts.body);

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.linen50,
      visualDensity: VisualDensity.standard,
      textTheme: base.textTheme.copyWith(
        displayLarge: base.textTheme.displayLarge?.copyWith(fontFamily: AppFonts.display, fontWeight: FontWeight.w600),
        displayMedium: base.textTheme.displayMedium?.copyWith(fontFamily: AppFonts.display, fontWeight: FontWeight.w600),
        headlineLarge: base.textTheme.headlineLarge?.copyWith(fontFamily: AppFonts.display, fontWeight: FontWeight.w600),
        headlineMedium: base.textTheme.headlineMedium?.copyWith(fontFamily: AppFonts.display, fontWeight: FontWeight.w600),
        headlineSmall: base.textTheme.headlineSmall?.copyWith(fontFamily: AppFonts.display, fontWeight: FontWeight.w600),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.linen50,
        foregroundColor: AppColors.ink900,
        elevation: 0,
        scrolledUnderElevation: 1,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: const BorderSide(color: AppColors.linen200),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 48),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 48),
          shape: const StadiumBorder(),
          side: const BorderSide(color: AppColors.terracotta600, width: 2),
          foregroundColor: AppColors.terracotta600,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: const OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: AppColors.linen300, width: 2)),
        enabledBorder: const OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: AppColors.linen300, width: 2)),
        focusedBorder: const OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: AppColors.navy600, width: 2)),
        errorBorder: const OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: AppColors.danger, width: 2)),
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: const StadiumBorder(),
        selectedColor: AppColors.terracotta100,
        side: const BorderSide(color: AppColors.linen300, width: 2),
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: AppColors.terracotta100,
      ),
    );
  }
}
