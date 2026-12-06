import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Main brand palette
  static const coral = Color(0xFFF16B4F);
  static const coralDark = Color(0xFFDB563D);
  static const paleCoral = Color(0xFFE4F4F1);
  static const coralBorder = Color(0xFF35B5A5);

  // Backgrounds and surfaces
  static const cream = Color(0xFFF7FAF9);
  static const white = Colors.white;
  static const surface = Color(0xFFFDFEFE);
  static const surfaceAlt = Color(0xFFEAF6F3);

  // Text
  static const ink = Color(0xFF173B3B);
  static const secondary = Color(0xFF42666A);
  static const muted = Color(0xFF789294);

  // Borders and states
  static const border = Color(0xFFD8E9E5);
  static const danger = Color(0xFFD94B43);
  static const success = Color(0xFF29965B);
  static const warning = Color(0xFFE5A12B);
  static const info = Color(0xFF5BC0BE);

  // Explorer world
  static const explorerSky = Color(0xFFCFEDF2);
  static const explorerSkyLight = Color(0xFFE5F7F7);
  static const explorerIslandTop = Color(0xFFFFF7E7);
  static const explorerIslandBottom = Color(0xFFFFE2B8);
  static const explorerPath = Color(0xFFFFC65C);
  static const explorerCastle = Color(0xFF173B3B);
  static const explorerText = Color(0xFF173B3B);

  // Gradients
  static const List<Color> brandGradient = [
    Color(0xFF173B3B),
    Color(0xFF35B5A5),
  ];

  static const List<Color> creamGradient = [
    Color(0xFFFBFCFF),
    Color(0xFFF0F2F9),
  ];

  static const List<Color> islandGradient = [
    Color(0xFFFFF7E7),
    Color(0xFFFFE2B8),
  ];
}
