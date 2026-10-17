import 'package:flutter/material.dart';

/// Wardrobe Sense — "ANTIGRAVITY" Design System Palette.
///
/// Editorial, Spatial, Weightless High-Fashion visual specification:
/// - Light Canvas Background: #F7F6F2 (Warm Alabaster)
/// - Dark Canvas Background: #0A0A0C (Obsidian Void)
/// - Primary Ink: #111111 (Light) / #F4F4F6 (Dark)
/// - Secondary Muted Text: #71717A
/// - Subtle Hairline Border: #E4E4E0
/// - AI Intelligence / High-Match Accent: #1E293B (Slate) & #D4FF00 (Acid Volt)
abstract final class AppColors {
  // ANTIGRAVITY Core Canvas
  static const Color lightCanvas = Color(0xFFF7F6F2); // Warm Alabaster
  static const Color darkCanvas = Color(0xFF0A0A0C); // Obsidian Void
  static const Color canvasLight = lightCanvas;
  static const Color canvasDark = darkCanvas;
  static const Color warmAlabaster = lightCanvas;
  static const Color obsidianVoid = darkCanvas;

  // Primary Canvas & Surface Aliases
  static const Color warmIvory = lightCanvas;
  static const Color pureWhite = Color(0xFFFFFFFF);
  static const Color subtleBorder = Color(0xFFE4E4E0); // Subtle Hairline Border
  static const Color hairline = subtleBorder;
  static const Color hairlineStrong = Color(0xFFD4D4D0);

  // Surface Elevations
  static const Color paperSurface = Color(0xFFEFECE5);
  static const Color paperRaised = Color(0xFFEAE7E0);
  static const Color paperOverlay = Color(0xFFE0DCD4);
  static const Color voidBlack = darkCanvas;
  static const Color surface = paperSurface;
  static const Color raised = paperRaised;
  static const Color overlay = paperOverlay;
  static const Color surfaceBlack = darkCanvas;

  // Typography Ink Hierarchy
  static const Color primaryInkLight = Color(0xFF111111);
  static const Color primaryInkDark = Color(0xFFF4F4F6);
  static const Color secondaryMutedText = Color(0xFF71717A);

  // Typography Aliases
  static const Color charcoal = primaryInkLight;
  static const Color softBlack = primaryInkLight;
  static const Color mutedText = secondaryMutedText;
  static const Color muted = secondaryMutedText;
  static const Color inkSecondary = Color(0xFF55524B);
  static const Color inkMuted = secondaryMutedText;
  static const Color inkFaint = Color(0xFFA1A1AA);
  static const Color bone = charcoal;
  static const Color boneDim = inkSecondary;
  static const Color faint = inkFaint;

  // AI Intelligence / Accents
  static const Color slate = Color(0xFF1E293B); // Slate AI Accent
  static const Color acidVolt = Color(0xFFD4FF00); // Acid Volt High-Match Accent
  static const Color aiSlate = slate;
  static const Color highMatchVolt = acidVolt;
  static const Color olive = slate;
  static const Color oliveGrey = slate;
  static const Color mutedOlive = slate;
  static const Color acid = acidVolt;
  static const Color terracotta = Color(0xFFB7A58A); // Warm Taupe
  static const Color mutedTaupe = Color(0xFFB7A58A);
  static const Color champagne = mutedTaupe;
  static const Color danger = Color(0xFFB84234);

  /// Translucent white for spatial glass containers
  static const Color glassWhite = Color(0xC7FFFFFF); // opacity 0.78
  static const Color glass = Color(0xC7FFFFFF);
}

