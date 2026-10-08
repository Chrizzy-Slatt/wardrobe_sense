import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../design/tokens/app_colors.dart';
import '../../design/tokens/app_motion.dart';
import '../../design/tokens/app_typography.dart';

/// Wardrobe Sense — "Noir Atelier" theme.
///
/// Dark-first editorial theme. `light` is kept as an alias so existing wiring
/// keeps working; the product intentionally ships a single, immersive look.
abstract final class AppTheme {
  static ThemeData get dark {
    const colorScheme = ColorScheme.dark(
      primary: AppColors.bone,
      onPrimary: AppColors.voidBlack,
      secondary: AppColors.acid,
      onSecondary: AppColors.voidBlack,
      tertiary: AppColors.champagne,
      onTertiary: AppColors.voidBlack,
      surface: AppColors.voidBlack,
      onSurface: AppColors.bone,
      onSurfaceVariant: AppColors.muted,
      surfaceContainerLowest: AppColors.voidBlack,
      surfaceContainerLow: AppColors.surface,
      surfaceContainer: AppColors.surface,
      surfaceContainerHigh: AppColors.raised,
      surfaceContainerHighest: AppColors.raised,
      outline: AppColors.hairlineStrong,
      outlineVariant: AppColors.hairline,
      error: AppColors.danger,
      onError: AppColors.voidBlack,
    );

    final textTheme = AppType.textTheme;

    OutlineInputBorder border(Color color, [double width = 1]) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.voidBlack,
      canvasColor: AppColors.voidBlack,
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
        foregroundColor: AppColors.bone,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: AppType.label(color: AppColors.bone, size: 11),
        systemOverlayStyle: SystemUiOverlayStyle.light,
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: AppColors.hairline),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: AppColors.surface,
        showDragHandle: false,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.raised,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: const BorderSide(color: AppColors.hairline),
        ),
        titleTextStyle: AppType.display(30),
        contentTextStyle: AppType.body(14, color: AppColors.boneDim),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.bone,
        contentTextStyle: AppType.body(
          13,
          weight: FontWeight.w500,
          color: AppColors.voidBlack,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        insetPadding: const EdgeInsets.fromLTRB(20, 0, 20, 110),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        hintStyle: AppType.body(15, color: AppColors.faint),
        labelStyle: AppType.label(),
        floatingLabelStyle: AppType.label(color: AppColors.acid),
        border: border(AppColors.hairline),
        enabledBorder: border(AppColors.hairline),
        focusedBorder: border(AppColors.bone, 1.2),
        errorBorder: border(AppColors.danger),
        focusedErrorBorder: border(AppColors.danger, 1.2),
        errorStyle: AppType.body(12, color: AppColors.danger),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.bone,
          foregroundColor: AppColors.voidBlack,
          elevation: 0,
          minimumSize: const Size.fromHeight(56),
          shape: const StadiumBorder(),
          textStyle: AppType.body(15, weight: FontWeight.w600, height: 1.2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.bone,
          foregroundColor: AppColors.voidBlack,
          minimumSize: const Size(0, 52),
          shape: const StadiumBorder(),
          textStyle: AppType.body(14, weight: FontWeight.w600, height: 1.2),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.bone,
          side: const BorderSide(color: AppColors.hairlineStrong),
          minimumSize: const Size(0, 52),
          shape: const StadiumBorder(),
          textStyle: AppType.body(14, weight: FontWeight.w600, height: 1.2),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.bone,
          shape: const StadiumBorder(),
          textStyle: AppType.body(14, weight: FontWeight.w500, height: 1.2),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: AppColors.bone),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.transparent,
        selectedColor: AppColors.bone,
        disabledColor: AppColors.surface,
        side: const BorderSide(color: AppColors.hairlineStrong),
        shape: const StadiumBorder(),
        labelStyle: AppType.label(color: AppColors.boneDim, size: 11),
        secondaryLabelStyle: AppType.label(color: AppColors.voidBlack, size: 11),
        showCheckmark: false,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.acid,
        linearTrackColor: AppColors.hairline,
        circularTrackColor: AppColors.hairline,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? AppColors.voidBlack
              : AppColors.muted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? AppColors.acid
              : AppColors.raised,
        ),
        trackOutlineColor: WidgetStateProperty.all(AppColors.hairlineStrong),
      ),
      sliderTheme: const SliderThemeData(
        activeTrackColor: AppColors.acid,
        inactiveTrackColor: AppColors.hairline,
        thumbColor: AppColors.bone,
        trackHeight: 2,
      ),
      listTileTheme: const ListTileThemeData(
        iconColor: AppColors.boneDim,
        textColor: AppColors.bone,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: AppColors.bone,
          borderRadius: BorderRadius.circular(999),
        ),
        textStyle: AppType.label(color: AppColors.voidBlack, size: 10),
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: AppColors.acid,
        selectionColor: Color(0x55D2FF4D),
        selectionHandleColor: AppColors.acid,
      ),
    );
  }

  /// Back-compat alias.
  static ThemeData get light => dark;
}

/// Soft shared-axis page transition: incoming page rises 3% with a fade, the
/// outgoing page recedes. Uses the app's expo easing.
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
          begin: const Offset(0, 0.04),
          end: Offset.zero,
        ).animate(curved),
        child: ScaleTransition(
          scale: Tween<double>(begin: 1, end: 0.96).animate(recede),
          child: child,
        ),
      ),
    );
  }
}
