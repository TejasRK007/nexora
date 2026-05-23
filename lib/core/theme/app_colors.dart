import 'package:flutter/material.dart';

/// Nexora Design System — Color Tokens
/// Light theme with deep royal blue accents
class AppColors {
  AppColors._();

  // ── Base ──
  static const Color background    = Color(0xFFFFFFFF);
  static const Color scaffold      = Color(0xFFF5F8FF);
  static const Color surface       = Color(0xFFEEF2FF);
  static const Color surfaceLight  = Color(0xFFE4EAFF);
  static const Color surfaceVariant = Color(0xFFD8E2FF);

  // ── Primary (Deep Royal Blue) ──
  static const Color primary       = Color(0xFF1538C2);
  static const Color primaryDim    = Color(0xFF0F2A9E);
  static const Color primaryMuted  = Color(0xFFE4EAFF);

  // ── On Colors ──
  static const Color onPrimary         = Color(0xFFFFFFFF);
  static const Color onSurface         = Color(0xFF0D1340);
  static const Color onSurfaceVariant  = Color(0xFF5B6899);
  static const Color onSurfaceDim      = Color(0xFF8A94BF);

  // ── Semantic ──
  static const Color error   = Color(0xFFD32F2F);
  static const Color warning = Color(0xFFF57C00);
  static const Color success = Color(0xFF2E7D32);
  static const Color info    = Color(0xFF1538C2);

  // ── Borders & Dividers ──
  static const Color border      = Color(0xFFC5CFEF);
  static const Color borderLight = Color(0xFFD8E2FF);
  static const Color divider     = Color(0xFFE8EDFF);

  // ── Gradients ──
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primary, primaryDim],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient surfaceGradient = LinearGradient(
    colors: [surface, Color(0xFFFFFFFF)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient cardGradient = LinearGradient(
    colors: [Color(0xFFF0F4FF), Color(0xFFFFFFFF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
