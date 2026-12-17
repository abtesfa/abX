import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:media_kit/media_kit.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../config/remote_config_service.dart';
import '../database/local_database.dart';
import '../notifications/notification_service.dart';
import '../security/app_lock_service.dart';
import '../../shared/theme/app_theme_controller.dart';

/// Coordinates one-time application startup after the first Flutter frame.
///
/// The local database is required before the authenticated application opens.
/// MediaKit, theme preferences, app-lock preferences, notifications, and
/// Firebase Remote Config are initialized as optional services.
/// Their failures are logged without preventing the user from opening the app.
/// Database failure is surfaced to SplashScreen.
class AppBootstrap {
  AppBootstrap._();

  static Future<void>? _initialization;

  static Future<void> initialize() {
    return _initialization ??= _run();
  }

  /// Retries startup after a critical initialization failure.
  static Future<void> retry() {
    _initialization = null;
    return initialize();
  }

  static Future<void> _run() async {
    // Configure desktop SQLite before opening the first connection.
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    await Future.wait<void>([
      _runOptional('theme preferences', AppThemeController.instance.load),
      _runOptional('app-lock preferences', AppLockService.instance.load),
      _runOptional('MediaKit', () async {
        await Future<void>.sync(MediaKit.ensureInitialized);
      }),
      _runOptional(
        'local notifications',
        NotificationService.instance.initialize,
      ),
      _runOptional('Firebase Remote Config', RemoteConfigService.initialize),
      _initializeDatabase(),
    ]);
  }

  static Future<void> _initializeDatabase() async {
    try {
      await LocalDatabase.instance.database;
    } catch (error, stackTrace) {
      debugPrint('ABX startup: local database initialization failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  static Future<void> _runOptional(
    String serviceName,
    Future<void> Function() initialize,
  ) async {
    try {
      await initialize();
    } catch (error, stackTrace) {
      debugPrint('ABX startup: $serviceName initialization failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }
}
