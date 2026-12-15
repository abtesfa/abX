
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_colors.dart';

enum AppFontSize {
  small,
  normal,
  large;

  double get scaleFactor => switch (this) {
        AppFontSize.small => 0.9,
        AppFontSize.normal => 1,
        AppFontSize.large => 1.1,
      };
}

class AppFontTextScaler extends TextScaler {
  const AppFontTextScaler({
    required this.systemScaler,
    required this.preferenceScale,
  });

  final TextScaler systemScaler;
  final double preferenceScale;

  @override
  double get textScaleFactor => scale(1);

  @override
  double scale(double fontSize) {
    final adjustedSize =
        fontSize < 20 ? fontSize * preferenceScale : fontSize;

    return systemScaler.scale(adjustedSize);
  }
}

class AppThemeController extends ChangeNotifier
    with WidgetsBindingObserver {
  AppThemeController._() {
    WidgetsBinding.instance.addObserver(this);
  }

  static final AppThemeController instance =
      AppThemeController._();

  static const _modeKey = 'abx_theme_mode';
  static const _accentKey = 'abx_accent_color';
  static const _fontSizeKey = 'abx_font_size';

  ThemeMode _mode = ThemeMode.system;
  Color _accentColor = AppColors.coral;
  AppFontSize _fontSize = AppFontSize.normal;

  ThemeMode get mode => _mode;
  Color get accentColor => _accentColor;
  AppFontSize get fontSize => _fontSize;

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
    final preferences =
        await SharedPreferences.getInstance();

    final savedMode = preferences.getString(_modeKey);

    _mode = switch (savedMode) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };

    final savedAccent =
        preferences.getInt(_accentKey);

    if (savedAccent != null) {
      _accentColor = Color(savedAccent);
    }

    _fontSize = switch (
      preferences.getString(_fontSizeKey)
    ) {
      'small' => AppFontSize.small,
      'large' => AppFontSize.large,
      _ => AppFontSize.normal,
    };

    _applyPalette();

    // Apply saved preferences after the first Flutter frame.
    notifyListeners();
  }

  Future<void> setMode(ThemeMode value) async {
    if (_mode == value) return;

    _mode = value;

    final preferences =
        await SharedPreferences.getInstance();

    await preferences.setString(
      _modeKey,
      switch (value) {
        ThemeMode.light => 'light',
        ThemeMode.dark => 'dark',
        ThemeMode.system => 'system',
      },
    );

    _applyPalette();
    notifyListeners();
  }

  Future<void> setAccentColor(Color value) async {
    if (_accentColor.toARGB32() == value.toARGB32()) {
      return;
    }

    _accentColor = value;

    final preferences =
        await SharedPreferences.getInstance();

    await preferences.setInt(
      _accentKey,
      value.toARGB32(),
    );

    _applyPalette();
    notifyListeners();
  }

  Future<void> setFontSize(AppFontSize value) async {
    if (_fontSize == value) return;

    _fontSize = value;

    final preferences =
        await SharedPreferences.getInstance();

    await preferences.setString(
      _fontSizeKey,
      value.name,
    );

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
        WidgetsBinding.instance.platformDispatcher
                .platformBrightness ==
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

    if (input.length == 6) {
      input = 'FF$input';
    }

    if (input.length != 8) return null;

    final parsed = int.tryParse(input, radix: 16);

    return parsed == null ? null : Color(parsed);
  }
}
