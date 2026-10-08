import 'package:flutter/material.dart';

/// Wardrobe Sense "Noir Atelier" palette.
///
/// A near-black canvas, bone-white ink and a single acid accent. Surfaces are
/// separated by hairlines and tonal steps, never by drop shadows.
abstract final class AppColors {
  // Canvas
  static const Color voidBlack = Color(0xFF0A0A0B);
  static const Color surface = Color(0xFF111112);
  static const Color raised = Color(0xFF181819);
  static const Color overlay = Color(0xFF202022);
  static const Color hairline = Color(0xFF2A2A2C);
  static const Color hairlineStrong = Color(0xFF3A3A3D);

  // Ink
  static const Color bone = Color(0xFFEDE9E0);
  static const Color boneDim = Color(0xFFB9B5AB);
  static const Color muted = Color(0xFF8C887E);
  static const Color faint = Color(0xFF55534D);

  // Accents
  static const Color acid = Color(0xFFD2FF4D);
  static const Color champagne = Color(0xFFC9B38F);
  static const Color danger = Color(0xFFFF5A4F);

  /// Soft white used for glass surfaces.
  static const Color glass = Color(0x0FFFFFFF);

  // Convenience aliases for editorial elements
  static const Color pureWhite = Color(0xFFFFFFFF);
  static const Color surfaceBlack = surface;
}

