import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Editorial type system.
///
/// * Display: Instrument Serif (tight, large, italic for emphasis)
/// * Body: Inter
/// * Micro labels: JetBrains Mono, uppercase, tracked out
abstract final class AppType {
  static const String serif = 'InstrumentSerif';
  static const String sans = 'Inter';
  static const String mono = 'JetBrainsMono';

  static TextStyle display(double size, {Color? color, bool italic = false}) {
    return TextStyle(
      fontFamily: serif,
      fontSize: size,
      height: 0.98,
      letterSpacing: -size * 0.018,
      fontStyle: italic ? FontStyle.italic : FontStyle.normal,
      color: color ?? AppColors.bone,
    );
  }

  static TextStyle body(
    double size, {
    FontWeight weight = FontWeight.w400,
    Color? color,
    double height = 1.5,
  }) {
    return TextStyle(
      fontFamily: sans,
      fontSize: size,
      fontWeight: weight,
      height: height,
      letterSpacing: -0.1,
      color: color ?? AppColors.bone,
    );
  }

  static TextStyle label({
    double size = 10.5,
    Color? color,
    FontWeight weight = FontWeight.w500,
    double tracking = 1.3,
  }) {
    return TextStyle(
      fontFamily: mono,
      fontSize: size,
      fontWeight: weight,
      height: 1.2,
      letterSpacing: tracking,
      color: color ?? AppColors.muted,
    );
  }

  static TextStyle heading(
    double size, {
    Color? color,
    FontWeight weight = FontWeight.w600,
  }) {
    return TextStyle(
      fontFamily: sans,
      fontSize: size,
      fontWeight: weight,
      height: 1.2,
      letterSpacing: -0.2,
      color: color ?? AppColors.bone,
    );
  }

  static TextTheme get textTheme {
    return TextTheme(
      displayLarge: display(72),
      displayMedium: display(56),
      displaySmall: display(44),
      headlineLarge: display(36),
      headlineMedium: display(30),
      headlineSmall: display(26),
      titleLarge: body(21, weight: FontWeight.w500, height: 1.2),
      titleMedium: body(16, weight: FontWeight.w500, height: 1.3),
      titleSmall: body(14, weight: FontWeight.w500, height: 1.3),
      bodyLarge: body(16),
      bodyMedium: body(14, color: AppColors.boneDim),
      bodySmall: body(12, color: AppColors.muted),
      labelLarge: body(14, weight: FontWeight.w600, height: 1.2),
      labelMedium: label(size: 11),
      labelSmall: label(size: 10),
    );
  }
}

