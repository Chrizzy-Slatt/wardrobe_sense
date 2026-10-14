import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../motion/motion_widgets.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_motion.dart';
import '../tokens/app_typography.dart';

/// Frosted-glass surface: blurred backdrop, faint white veil, hairline edge.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    required this.child,
    super.key,
    this.radius = 28,
    this.blur = 24,
    this.padding,
    this.tint = const Color(0x99111112),
    this.borderColor = AppColors.hairlineStrong,
  });

  final Widget child;
  final double radius;
  final double blur;
  final EdgeInsetsGeometry? padding;
  final Color tint;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius);
    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: tint,
            borderRadius: borderRadius,
            border: Border.all(color: borderColor.withValues(alpha: 0.6)),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: padding == null
                ? child
                : Padding(padding: padding!, child: child),
          ),
        ),
      ),
    );
  }
}

enum AppButtonVariant { filled, accent, outline, ghost }

/// Pill button with a trailing arrow badge. The one button used across the app.
class AppButton extends StatelessWidget {
  const AppButton({
    required this.label,
    super.key,
    this.onPressed,
    this.variant = AppButtonVariant.filled,
    this.icon,
    this.showArrow = true,
    this.isLoading = false,
    this.expand = true,
    this.height = 56,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;

  /// Optional leading icon.
  final IconData? icon;
  final bool showArrow;
  final bool isLoading;
  final bool expand;
  final double height;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !isLoading;

    final (Color bg, Color fg, Color border, Color badge) = switch (variant) {
      AppButtonVariant.filled => (
        AppColors.bone,
        AppColors.voidBlack,
        AppColors.bone,
        AppColors.voidBlack,
      ),
      AppButtonVariant.accent => (
        AppColors.acid,
        AppColors.voidBlack,
        AppColors.acid,
        AppColors.voidBlack,
      ),
      AppButtonVariant.outline => (
        Colors.transparent,
        AppColors.bone,
        AppColors.hairlineStrong,
        AppColors.bone,
      ),
      AppButtonVariant.ghost => (
        Colors.transparent,
        AppColors.bone,
        Colors.transparent,
        AppColors.bone,
      ),
    };

    final badgeFg = variant == AppButtonVariant.outline ||
            variant == AppButtonVariant.ghost
        ? AppColors.voidBlack
        : (variant == AppButtonVariant.accent
              ? AppColors.acid
              : AppColors.bone);

    final content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: showArrow
          ? MainAxisAlignment.spaceBetween
          : MainAxisAlignment.center,
      children: [
        Flexible(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: fg),
                const SizedBox(width: 10),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.body(
                    15,
                    weight: FontWeight.w600,
                    color: fg,
                    height: 1.2,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (showArrow || isLoading) ...[
          const SizedBox(width: 14),
          AnimatedContainer(
            duration: AppMotion.base,
            curve: AppMotion.expoOut,
            width: 36,
            height: 36,
            decoration: BoxDecoration(shape: BoxShape.circle, color: badge),
            child: Center(
              child: isLoading
                  ? SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: badgeFg,
                      ),
                    )
                  : Icon(Icons.arrow_outward_rounded, size: 18, color: badgeFg),
            ),
          ),
        ],
      ],
    );

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      onTap: enabled ? onPressed : null,
      child: Pressable(
        onTap: enabled ? onPressed : null,
        child: AnimatedOpacity(
          duration: AppMotion.fast,
          opacity: onPressed == null && !isLoading ? 0.38 : 1,
          child: Container(
            height: height,
            width: expand ? double.infinity : null,
            padding: EdgeInsets.fromLTRB(
              24,
              0,
              showArrow || isLoading ? 10 : 24,
              0,
            ),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(height),
              border: Border.all(color: border),
            ),
            child: content,
          ),
        ),
      ),
    );
  }
}

/// Tiny uppercase mono caption.
class MonoLabel extends StatelessWidget {
  const MonoLabel(
    this.text, {
    super.key,
    this.color,
    this.size = 10.5,
    this.maxLines = 1,
    this.textAlign,
  });

  final String text;
  final Color? color;
  final double size;
  final int maxLines;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      textAlign: textAlign,
      style: AppType.label(size: size, color: color),
    );
  }
}

/// "02 — CURATED FOR YOU ─────────  SEE ALL" section divider.
class SectionLabel extends StatelessWidget {
  const SectionLabel({
    required this.title,
    super.key,
    this.index,
    this.trailing,
    this.onTrailingTap,
    this.trailingLabel,
  });

  final String title;
  final String? index;
  final Widget? trailing;
  final String? trailingLabel;
  final VoidCallback? onTrailingTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (index != null) ...[
          Text(
            index!,
            style: AppType.label(color: AppColors.acid, size: 10.5),
          ),
          const SizedBox(width: 10),
        ],
        Flexible(child: MonoLabel(title, color: AppColors.bone)),
        const SizedBox(width: 14),
        const Expanded(child: Divider()),
        if (trailing != null) ...[const SizedBox(width: 14), trailing!],
        if (trailing == null && trailingLabel != null) ...[
          const SizedBox(width: 14),
          Pressable(
            onTap: onTrailingTap,
            semanticLabel: trailingLabel,
            child: MonoLabel(trailingLabel!, color: AppColors.boneDim),
          ),
        ],
      ],
    );
  }
}

/// Filter / category pill.
class AppChip extends StatelessWidget {
  const AppChip({
    required this.label,
    required this.selected,
    super.key,
    this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      onTap: onTap,
      child: Pressable(
        onTap: onTap,
        scale: 0.94,
        child: AnimatedContainer(
          duration: AppMotion.base,
          curve: AppMotion.expoOut,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          decoration: BoxDecoration(
            color: selected ? AppColors.bone : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? AppColors.bone : AppColors.hairlineStrong,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 14,
                  color: selected ? AppColors.voidBlack : AppColors.boneDim,
                ),
                const SizedBox(width: 8),
              ],
              Text(
                label,
                style: AppType.label(
                  size: 10.5,
                  color: selected ? AppColors.voidBlack : AppColors.boneDim,
                  weight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Animated arc gauge for match scores.
class ScoreRing extends StatelessWidget {
  const ScoreRing({
    required this.score,
    super.key,
    this.size = 88,
    this.strokeWidth = 3,
    this.child,
    this.color = AppColors.acid,
  });

  /// 0..100
  final int score;
  final double size;
  final double strokeWidth;
  final Widget? child;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: (score / 100).clamp(0.0, 1.0)),
        duration: AppMotion.hero,
        curve: AppMotion.expoOut,
        builder: (context, v, _) => CustomPaint(
          painter: _RingPainter(v, strokeWidth, color),
          child: Center(child: child),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.value, this.stroke, this.color);

  final double value;
  final double stroke;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final inset = rect.deflate(stroke / 2);
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = AppColors.hairlineStrong;
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas.drawArc(inset, 0, 6.2831853, false, track);
    canvas.drawArc(inset, -1.5707963, 6.2831853 * value, false, arc);
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.value != value || old.color != color || old.stroke != stroke;
}

/// Thin horizontal progress bar with animated fill.
class MeterBar extends StatelessWidget {
  const MeterBar({
    required this.value,
    super.key,
    this.color = AppColors.bone,
    this.height = 2,
  });

  final double value;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: Stack(
        children: [
          Container(height: height, color: AppColors.hairlineStrong),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: value.clamp(0.0, 1.0)),
            duration: AppMotion.hero,
            curve: AppMotion.expoOut,
            builder: (context, v, _) => FractionallySizedBox(
              widthFactor: v,
              child: Container(height: height, color: color),
            ),
          ),
        ],
      ),
    );
  }
}

