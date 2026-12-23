import 'package:flutter/material.dart';

/// Color tokens shared by light and dark themes.
abstract final class AppColors {
  static const primary = Color(0xFF4FD1C5);
  static const primaryDark = Color(0xFF38B2AC);
  static const secondary = Color(0xFF63B3ED);

  static const success = Color(0xFF48BB78);
  static const warning = Color(0xFFED8936);
  static const error = Color(0xFFFC8181);

  static const darkBackground = Color(0xFF0F1419);
  static const darkSurface = Color(0xFF1A202C);
  static const darkSurfaceVariant = Color(0xFF2D3748);
  static const darkOnBackground = Color(0xFFF7FAFC);
  static const darkOnSurface = Color(0xFFE2E8F0);
  static const darkOnSurfaceVariant = Color(0xFFA0AEC0);
  static const darkOutline = Color(0xFF4A5568);

  static const lightBackground = Color(0xFFF7FAFC);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightSurfaceVariant = Color(0xFFEDF2F7);
  static const lightOnBackground = Color(0xFF1A202C);
  static const lightOnSurface = Color(0xFF2D3748);
  static const lightOnSurfaceVariant = Color(0xFF718096);
  static const lightOutline = Color(0xFFCBD5E0);
}
