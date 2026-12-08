import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_colors.dart';

class AppThemeController extends ChangeNotifier with WidgetsBindingObserver {
  AppThemeController._() {
    WidgetsBinding.instance.addObserver(this);
  }

  static final AppThemeController instance = AppThemeController._();

  static const _modeKey = 'abx_theme_mode';
  static const _accentKey = 'abx_accent_color';

  ThemeMode _mode = ThemeMode.system;
  Color _accentColor = AppColors.coral;

  ThemeMode get mode => _mode;
  Color get accentColor => _accentColor;

  static const Map<String, Color> presets = {
    'Coral': Color(0xFFF16B4F),
    'Blue': Color(0xFF2563EB),
    'Purple': Color(0xFF7C3AED),
    'Green': Color(0xFF16A34A),
    'Orange': Color(0xFFC2541F),
    'Teal': Color(0xFF0D9488),
    'Pink': Color(0xFFDB2777),
    'Indigo': Color(0xFF4F46E5),
    'Red': Color(0xFFDC2626),
    'Gold': Color(0xFFCA8A04),
  };

  Future<void> load() async {
    final preferences = await SharedPreferences.getInstance();
    final savedMode = preferences.getString(_modeKey);
    _mode = switch (savedMode) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    final savedAccent = preferences.getInt(_accentKey);
    if (savedAccent != null) _accentColor = Color(savedAccent);
    _applyPalette();
  }

  Future<void> setMode(ThemeMode value) async {
    if (_mode == value) return;
    _mode = value;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_modeKey, switch (value) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    });
    _applyPalette();
    notifyListeners();
  }

  Future<void> setAccentColor(Color value) async {
    if (_accentColor.toARGB32() == value.toARGB32()) return;
    _accentColor = value;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setInt(_accentKey, value.toARGB32());
    _applyPalette();
    notifyListeners();
  }

  @override
  void didChangePlatformBrightness() {
    if (_mode == ThemeMode.system) {
      _applyPalette();
      notifyListeners();
    }
  }

  void _applyPalette() {
    AppColors.setAccent(_accentColor);
    final isDark = switch (_mode) {
      ThemeMode.dark => true,
      ThemeMode.light => false,
      ThemeMode.system =>
        WidgetsBinding.instance.platformDispatcher.platformBrightness ==
            Brightness.dark,
    };
    AppColors.setDarkMode(isDark);
  }

  static Color? parseColor(String value) {
    var input = value.trim().toUpperCase();
    if (input.startsWith('0X')) {
      input = input.substring(2);
    } else if (input.startsWith('#')) {
      input = input.substring(1);
    }

    if (input.length == 6) input = 'FF$input';
    if (input.length != 8) return null;

    final parsed = int.tryParse(input, radix: 16);
    return parsed == null ? null : Color(parsed);
  }
}
