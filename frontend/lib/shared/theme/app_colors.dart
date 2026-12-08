import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const Color _defaultAccent = Color(0xFFF16B4F);
  static Color _accent = _defaultAccent;
  static bool _darkMode = false;

  /// Updated by AppThemeController whenever the user changes appearance.
  static void setAccent(Color color) => _accent = color;
  static void setDarkMode(bool value) => _darkMode = value;

  // Main brand palette. Accent-derived values remain dynamic across screens.
  static Color get coral => _accent;
  static Color get coralDark => Color.lerp(_accent, Colors.black, 0.16)!;
  static Color get paleCoral => _accent.withValues(alpha: 0.13);
  static Color get coralBorder => _accent.withValues(alpha: 0.42);

  // Backgrounds and surfaces.
  static Color get cream =>
      _darkMode ? const Color(0xFF000000) : const Color(0xFFF7FAF9);
  static Color get white => _darkMode ? const Color(0xFF0A0A0A) : Colors.white;
  static Color get surface =>
      _darkMode ? const Color(0xFF0A0A0A) : const Color(0xFFFDFEFE);
  static Color get surfaceAlt =>
      _darkMode ? const Color(0xFF141414) : const Color(0xFFEAF6F3);

  // Text.
  static Color get ink =>
      _darkMode ? const Color(0xFFFFFFFF) : const Color(0xFF173B3B);
  static Color get secondary =>
      _darkMode ? const Color(0xFFB3B3B3) : const Color(0xFF42666A);
  static Color get muted =>
      _darkMode ? const Color(0xFF888888) : const Color(0xFF789294);

  // Borders and states.
  static Color get border =>
      _darkMode ? const Color(0xFF292929) : const Color(0xFFD8E9E5);
  static const Color danger = Color(0xFFD94B43);
  static const Color success = Color(0xFF29965B);
  static const Color warning = Color(0xFFE5A12B);
  static const Color info = Color(0xFF5BC0BE);

  // Explorer map palette.
  static const Color explorerSky = Color(0xFF000000);
  static const Color explorerSkyLight = Color(0xFF000000);
  static const Color explorerIslandTop = Color(0xE6102025);
  static const Color explorerIslandBottom = Color(0xF2081115);
  static const Color explorerPath = Color(0xFFFFC65C);
  static const Color explorerCastle = Color(0xFF28B7A8);
  static const Color explorerText = Color(0xFF28B7A8);
  static const Color explorerAccent = Color(0xFF28B7A8);
  static const Color explorerCoral = Color(0xFFF16B4F);
  static const Color explorerPurple = Color(0xFF8B5CF6);
  static const Color explorerCyan = Color(0xFF22D3EE);
  static const Color explorerGreen = Color(0xFF22C55E);
  static const Color explorerBlue = Color(0xFF3B82F6);
  static const Color explorerOrange = Color(0xFFF97316);
  static const Color explorerPurpleLight = Color(0xFFC084FC);

  static const List<Color> brandGradient = [
    Color(0xFF173B3B),
    Color(0xFF35B5A5),
  ];

  static const List<Color> creamGradient = [
    Color(0xFFFBFCFF),
    Color(0xFFF0F2F9),
  ];

  static const List<Color> islandGradient = [
    explorerIslandTop,
    explorerIslandBottom,
  ];
}
