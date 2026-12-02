import 'package:flutter/material.dart';

/// Application color palette following Minimal Modern Healthcare Design.
class AppColors {
  AppColors._();

  // Light Mode
  static const Color primaryLight = Color(0xFF3478F6);
  static const Color backgroundLight = Color(0xFFF6F8FC);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color textLight = Color(0xFF202A3A);
  static const Color secondaryLight = Color(0xFF8290A5);
  static const Color borderLight = Color(0xFFE5EAF2);

  // Dark Mode
  static const Color primaryDark = Color(0xFF6D9EFF);
  static const Color backgroundDark = Color(0xFF111827);
  static const Color surfaceDark = Color(0xFF1F2937);
  static const Color textDark = Color(0xFFF4F6FA);
  static const Color secondaryDark = Color(0xFFA5B0C0);
  static const Color borderDark = Color(0xFF374151);

  // Semantic Status Colors
  static const Color success = Color(0xFF20B486);
  static const Color warning = Color(0xFFF3A63B);
  static const Color danger = Color(0xFFE45B65);
  static const Color info = Color(0xFF3478F6);

  // Soft tinted backgrounds for badges and cards
  static Color successSoft(bool isDark) =>
      success.withValues(alpha: isDark ? 0.18 : 0.12);
  static Color warningSoft(bool isDark) =>
      warning.withValues(alpha: isDark ? 0.18 : 0.12);
  static Color dangerSoft(bool isDark) =>
      danger.withValues(alpha: isDark ? 0.18 : 0.12);
  static Color primarySoft(bool isDark) =>
      (isDark ? primaryDark : primaryLight).withValues(alpha: isDark ? 0.18 : 0.10);
}
