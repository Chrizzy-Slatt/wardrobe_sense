import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// ANTIGRAVITY Tri-Typography System:
///
/// 1. Display / Editorial Headings: [GoogleFonts.syne] (Bold/SemiBold, tight letterSpacing: -1.0)
/// 2. Body / UI Controls: [GoogleFonts.plusJakartaSans] (Regular/Medium, clean legibility)
/// 3. Technical Data / Prices / AI Scores / Badges: [GoogleFonts.jetBrainsMono] (Uppercase, letterSpacing: 0.5, fontSize: 11-13)
abstract final class AppType {
  static const String serif = 'Syne';
  static const String sans = 'PlusJakartaSans';
  static const String mono = 'JetBrainsMono';

  /// Display / Editorial Headings: Syne (Bold/SemiBold, tight letterSpacing: -1.0)
  static TextStyle display(
    double size, {
    Color? color,
    FontWeight weight = FontWeight.w700,
    bool italic = false,
    double? height,
    double letterSpacing = -1.0,
  }) {
    return GoogleFonts.syne(
      fontSize: size,
      fontWeight: weight,
      height: height ?? 1.02,
      letterSpacing: letterSpacing,
      fontStyle: italic ? FontStyle.italic : FontStyle.normal,
      color: color ?? AppColors.charcoal,
    );
  }

  /// Headings / Section titles: Syne (SemiBold)
  static TextStyle heading(
    double size, {
    Color? color,
    FontWeight weight = FontWeight.w600,
    double letterSpacing = -0.5,
    double height = 1.15,
  }) {
    return GoogleFonts.syne(
      fontSize: size,
      fontWeight: weight,
      height: height,
      letterSpacing: letterSpacing,
      color: color ?? AppColors.charcoal,
    );
  }

  /// Body / UI Controls: Plus Jakarta Sans (Regular/Medium, clean legibility)
  static TextStyle body(
    double size, {
    FontWeight weight = FontWeight.w400,
    Color? color,
    double height = 1.5,
    double? letterSpacing,
  }) {
    return GoogleFonts.plusJakartaSans(
      fontSize: size,
      fontWeight: weight,
      height: height,
      letterSpacing: letterSpacing ?? -0.1,
      color: color ?? AppColors.charcoal,
    );
  }

  /// Technical Data / Prices / AI Scores / Badges / Micro Labels: JetBrains Mono (Uppercase, letterSpacing: 0.5, fontSize: 11-13)
  static TextStyle label({
    double size = 11.0,
    Color? color,
    FontWeight weight = FontWeight.w500,
    double tracking = 0.5,
  }) {
    return GoogleFonts.jetBrainsMono(
      fontSize: size,
      fontWeight: weight,
      height: 1.2,
      letterSpacing: tracking,
      color: color ?? AppColors.mutedText,
    );
  }

  /// Explicit Monospace Technical Data helper
  static TextStyle monoStyle({
    double size = 12.0,
    Color? color,
    FontWeight weight = FontWeight.w500,
    double letterSpacing = 0.5,
  }) {
    return GoogleFonts.jetBrainsMono(
      fontSize: size,
      fontWeight: weight,
      height: 1.2,
      letterSpacing: letterSpacing,
      color: color ?? AppColors.charcoal,
    );
  }

  /// Complete ANTIGRAVITY TextTheme integration
  static TextTheme get textTheme {
    return TextTheme(
      displayLarge: display(72),
      displayMedium: display(56),
      displaySmall: display(44),
      headlineLarge: display(36),
      headlineMedium: display(30),
      headlineSmall: display(26),
      titleLarge: heading(22, weight: FontWeight.w700),
      titleMedium: heading(18, weight: FontWeight.w600),
      titleSmall: heading(15, weight: FontWeight.w600),
      bodyLarge: body(16),
      bodyMedium: body(14, color: AppColors.mutedText),
      bodySmall: body(12, color: AppColors.mutedText),
      labelLarge: body(14, weight: FontWeight.w600, height: 1.2),
      labelMedium: label(size: 12),
      labelSmall: label(size: 11),
    );
  }
}


