import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Wardrobe Sense — ANTIGRAVITY Spatial Glass Widget.
///
/// Weightless frosted glass container implementing:
/// - [ClipRRect] with configurable border radius (defaults to 24)
/// - [BackdropFilter] with [ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16)]
/// - Translucent white background with opacity: 0.78
/// - 1px subtle white border with opacity: 0.4
/// - Ultra-soft shadow (blurRadius: 24, opacity: 0.04)
class FloatingGlassContainer extends StatelessWidget {
  const FloatingGlassContainer({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(24)),
    this.padding,
    this.margin,
    this.width,
    this.height,
    this.blur = 16.0,
    this.backgroundColor,
    this.borderColor,
    this.boxShadow,
  });

  final Widget child;
  final BorderRadiusGeometry borderRadius;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? width;
  final double? height;
  final double blur;
  final Color? backgroundColor;
  final Color? borderColor;
  final List<BoxShadow>? boxShadow;

  @override
  Widget build(BuildContext context) {
    final effectiveBorderRadius =
        borderRadius.resolve(Directionality.of(context));
    final defaultBg = Colors.white.withValues(alpha: 0.78);
    final defaultBorder = Colors.white.withValues(alpha: 0.40);
    final defaultShadow = [
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.04),
        blurRadius: 24,
        offset: const Offset(0, 8),
      ),
    ];

    Widget content = DecoratedBox(
      decoration: BoxDecoration(
        color: backgroundColor ?? defaultBg,
        borderRadius: effectiveBorderRadius,
        border: Border.all(
          color: borderColor ?? defaultBorder,
          width: 1.0,
        ),
        boxShadow: boxShadow ?? defaultShadow,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: padding == null
            ? child
            : Padding(padding: padding!, child: child),
      ),
    );

    Widget blurred = ClipRRect(
      borderRadius: effectiveBorderRadius,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: content,
      ),
    );

    if (width != null || height != null) {
      blurred = SizedBox(
        width: width,
        height: height,
        child: blurred,
      );
    }

    if (margin != null) {
      blurred = Padding(padding: margin!, child: blurred);
    }

    return blurred;
  }
}

