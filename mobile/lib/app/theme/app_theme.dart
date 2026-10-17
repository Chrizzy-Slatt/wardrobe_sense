import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../design/tokens/app_colors.dart';
import '../../design/tokens/app_motion.dart';
import '../../design/tokens/app_typography.dart';

/// Wardrobe Sense — "ANTIGRAVITY" Design System Theme.
///
/// Editorial, Spatial, Weightless High-Fashion visual specification:
/// - Light Canvas: #F7F6F2 (Warm Alabaster)
/// - Dark Canvas: #0A0A0C (Obsidian Void)
/// - Primary Ink: #111111 (Light) / #F4F4F6 (Dark)
/// - Secondary Muted: #71717A
/// - Subtle Hairline Border: #E4E4E0
/// - AI Accents: #1E293B (Slate) & #D4FF00 (Acid Volt)
/// - Tri-Typography: Syne (Display), Plus Jakarta Sans (Body), JetBrains Mono (Technical/Data)
abstract final class AppTheme {
  static ThemeData get light {
    const colorScheme = ColorScheme.light(
      primary: AppColors.primaryInkLight,
      onPrimary: AppColors.lightCanvas,
      secondary: AppColors.slate,
      onSecondary: AppColors.pureWhite,
      tertiary: AppColors.acidVolt,
      onTertiary: AppColors.primaryInkLight,
      surface: AppColors.lightCanvas,
      onSurface: AppColors.primaryInkLight,
      onSurfaceVariant: AppColors.secondaryMutedText,
      surfaceContainerLowest: AppColors.pureWhite,
      surfaceContainerLow: AppColors.paperSurface,
      surfaceContainer: AppColors.lightCanvas,
      surfaceContainerHigh: AppColors.paperRaised,
      surfaceContainerHighest: AppColors.paperOverlay,
      outline: AppColors.subtleBorder,
      outlineVariant: AppColors.hairline,
      error: AppColors.danger,
      onError: AppColors.pureWhite,
    );

    final textTheme = AppType.textTheme;

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.lightCanvas,
      canvasColor: AppColors.lightCanvas,
      fontFamily: AppType.sans,
      textTheme: textTheme,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      dividerColor: AppColors.hairline,
      dividerTheme: const DividerThemeData(
        color: AppColors.hairline,
        thickness: 1,
        space: 1,
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: _AppPageTransitionsBuilder(),
          TargetPlatform.iOS: _AppPageTransitionsBuilder(),
          TargetPlatform.windows: _AppPageTransitionsBuilder(),
          TargetPlatform.macOS: _AppPageTransitionsBuilder(),
          TargetPlatform.linux: _AppPageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        foregroundColor: AppColors.charcoal,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.syne(
          color: AppColors.charcoal,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
        ),
        systemOverlayStyle: SystemUiOverlayStyle.dark,
      ),
      cardTheme: const CardThemeData(
        color: AppColors.pureWhite,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(4)),
          side: BorderSide(color: AppColors.hairline, width: 1),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.lightCanvas,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: AppColors.lightCanvas,
        showDragHandle: true,
        dragHandleColor: AppColors.hairlineStrong,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.lightCanvas,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(4),
          side: const BorderSide(color: AppColors.hairline),
        ),
        titleTextStyle: GoogleFonts.syne(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: AppColors.charcoal,
          letterSpacing: -1.0,
        ),
        contentTextStyle: GoogleFonts.plusJakartaSans(
          fontSize: 14,
          color: AppColors.secondaryMutedText,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.charcoal,
        contentTextStyle: GoogleFonts.plusJakartaSans(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: AppColors.lightCanvas,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        insetPadding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: false,
        contentPadding: const EdgeInsets.symmetric(horizontal: 0, vertical: 12),
        hintStyle: GoogleFonts.plusJakartaSans(
          fontSize: 14,
          color: AppColors.inkFaint,
        ),
        labelStyle: GoogleFonts.jetBrainsMono(
          fontSize: 12,
          letterSpacing: 0.5,
          color: AppColors.secondaryMutedText,
          fontWeight: FontWeight.w500,
        ),
        floatingLabelStyle: GoogleFonts.jetBrainsMono(
          fontSize: 12,
          letterSpacing: 0.5,
          color: AppColors.charcoal,
          fontWeight: FontWeight.w600,
        ),
        border: const UnderlineInputBorder(
          borderSide: BorderSide(color: AppColors.hairline, width: 1),
        ),
        enabledBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: AppColors.hairline, width: 1),
        ),
        focusedBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: AppColors.charcoal, width: 1),
        ),
        errorBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: AppColors.danger, width: 1),
        ),
        focusedErrorBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: AppColors.danger, width: 1),
        ),
        errorStyle: GoogleFonts.plusJakartaSans(
          fontSize: 12,
          color: AppColors.danger,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryInkLight,
          foregroundColor: AppColors.lightCanvas,
          elevation: 0,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            height: 1.2,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primaryInkLight,
          foregroundColor: AppColors.lightCanvas,
          elevation: 0,
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            height: 1.2,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.charcoal,
          side: const BorderSide(color: AppColors.hairline),
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            height: 1.2,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.charcoal,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            height: 1.2,
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: AppColors.charcoal),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.pureWhite,
        selectedColor: AppColors.charcoal,
        disabledColor: AppColors.paperSurface,
        side: const BorderSide(color: AppColors.hairline),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        labelStyle: GoogleFonts.jetBrainsMono(
          color: AppColors.charcoal,
          fontSize: 11,
          letterSpacing: 0.5,
        ),
        secondaryLabelStyle: GoogleFonts.jetBrainsMono(
          color: AppColors.lightCanvas,
          fontSize: 11,
          letterSpacing: 0.5,
        ),
        showCheckmark: false,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.slate,
        linearTrackColor: AppColors.hairline,
        circularTrackColor: AppColors.hairline,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? AppColors.pureWhite
              : AppColors.secondaryMutedText,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? AppColors.slate
              : AppColors.paperRaised,
        ),
        trackOutlineColor: WidgetStateProperty.all(AppColors.hairline),
      ),
      sliderTheme: const SliderThemeData(
        activeTrackColor: AppColors.slate,
        inactiveTrackColor: AppColors.hairline,
        thumbColor: AppColors.charcoal,
        trackHeight: 2,
      ),
      listTileTheme: const ListTileThemeData(
        iconColor: AppColors.charcoal,
        textColor: AppColors.charcoal,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: AppColors.charcoal,
          borderRadius: BorderRadius.circular(4),
        ),
        textStyle: GoogleFonts.jetBrainsMono(
          color: AppColors.lightCanvas,
          fontSize: 10,
          letterSpacing: 0.5,
        ),
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: AppColors.charcoal,
        selectionColor: Color(0x331E293B),
        selectionHandleColor: AppColors.charcoal,
      ),
    );
  }

  static ThemeData get dark {
    const colorScheme = ColorScheme.dark(
      primary: AppColors.primaryInkDark,
      onPrimary: AppColors.darkCanvas,
      secondary: AppColors.acidVolt,
      onSecondary: AppColors.darkCanvas,
      tertiary: AppColors.slate,
      onTertiary: AppColors.primaryInkDark,
      surface: AppColors.darkCanvas,
      onSurface: AppColors.primaryInkDark,
      onSurfaceVariant: AppColors.secondaryMutedText,
      surfaceContainerLowest: Color(0xFF0F0F12),
      surfaceContainerLow: Color(0xFF141418),
      surfaceContainer: AppColors.darkCanvas,
      surfaceContainerHigh: Color(0xFF1A1A20),
      surfaceContainerHighest: Color(0xFF22222A),
      outline: Color(0xFF26262B),
      outlineVariant: Color(0xFF1E1E24),
      error: Color(0xFFE05243),
      onError: AppColors.pureWhite,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.darkCanvas,
      canvasColor: AppColors.darkCanvas,
      fontFamily: AppType.sans,
      textTheme: AppType.textTheme,
      dividerColor: const Color(0xFF26262B),
      cardTheme: const CardThemeData(
        color: Color(0xFF141418),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(4)),
          side: BorderSide(color: Color(0xFF26262B), width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: false,
        contentPadding: const EdgeInsets.symmetric(horizontal: 0, vertical: 12),
        hintStyle: GoogleFonts.plusJakartaSans(
          fontSize: 14,
          color: AppColors.secondaryMutedText,
        ),
        labelStyle: GoogleFonts.jetBrainsMono(
          fontSize: 12,
          letterSpacing: 0.5,
          color: AppColors.secondaryMutedText,
          fontWeight: FontWeight.w500,
        ),
        floatingLabelStyle: GoogleFonts.jetBrainsMono(
          fontSize: 12,
          letterSpacing: 0.5,
          color: AppColors.primaryInkDark,
          fontWeight: FontWeight.w600,
        ),
        border: const UnderlineInputBorder(
          borderSide: BorderSide(color: Color(0xFF26262B), width: 1),
        ),
        enabledBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: Color(0xFF26262B), width: 1),
        ),
        focusedBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: AppColors.primaryInkDark, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryInkDark,
          foregroundColor: AppColors.darkCanvas,
          elevation: 0,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            height: 1.2,
          ),
        ),
      ),
    );
  }
}

class _AppPageTransitionsBuilder extends PageTransitionsBuilder {
  const _AppPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: AppMotion.expoOut,
      reverseCurve: Curves.easeInCubic,
    );
    final recede = CurvedAnimation(
      parent: secondaryAnimation,
      curve: AppMotion.expoOut,
    );

    return FadeTransition(
      opacity: Tween<double>(begin: 0, end: 1).animate(curved),
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.03),
          end: Offset.zero,
        ).animate(curved),
        child: ScaleTransition(
          scale: Tween<double>(begin: 1, end: 0.98).animate(recede),
          child: child,
        ),
      ),
    );
  }
}
