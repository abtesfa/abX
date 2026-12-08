
import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  Future<void> initialize() async {
    // Currently, scheduled local notifications are configured for Android.
    if (!Platform.isAndroid) return;

    if (_initialized) return;

    // Initialize timezone database.
    tzdata.initializeTimeZones();

    // Set Ethiopia's timezone.
    tz.setLocalLocation(tz.getLocation('Africa/Addis_Ababa'));

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const initializationSettings = InitializationSettings(
      android: androidSettings,
    );

    await _plugin.initialize(initializationSettings);

    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    await androidPlugin?.requestNotificationsPermission();

    _initialized = true;
  }

  Future<void> schedule(
    int id,
    String title,
    String body,
    DateTime when,
  ) async {
    if (!Platform.isAndroid) {
      throw UnsupportedError(
        'Scheduled notifications are currently supported on Android only.',
      );
    }

    if (!_initialized) {
      await initialize();
    }

    if (!when.isAfter(DateTime.now())) {
      throw ArgumentError('Reminder time must be in the future.');
    }

    const notificationDetails = NotificationDetails(
      android: AndroidNotificationDetails(
        'my_vault_reminders',
        'abX reminders',
        channelDescription: 'Scheduled reminders for your vault tasks',
        importance: Importance.max,
        priority: Priority.high,
      ),
    );
 
 await _plugin.zonedSchedule(
  id,
  title,
  body,
  tz.TZDateTime.from(when, tz.local),
  notificationDetails,
  androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
  uiLocalNotificationDateInterpretation:
      UILocalNotificationDateInterpretation.absoluteTime,
);
  }

  Future<void> cancel(int id) async {
    if (!Platform.isAndroid) return;

    await _plugin.cancel(id);
  }
  Future<void> cancelAll() async {
    if (!Platform.isAndroid) return;
    await _plugin.cancelAll();
  }

}

