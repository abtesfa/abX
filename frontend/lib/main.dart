import 'dart:io';
import 'package:flutter/material.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:media_kit/media_kit.dart';
import 'app.dart';
import 'core/database/local_database.dart';
import 'core/notifications/notification_service.dart';
import 'shared/theme/app_theme_controller.dart';
import 'core/security/app_lock_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
  await AppThemeController.instance.load();
  await AppLockService.instance.load();
  await LocalDatabase.instance.database;
  await NotificationService.instance.initialize();
  runApp(const AbxApp());
}
