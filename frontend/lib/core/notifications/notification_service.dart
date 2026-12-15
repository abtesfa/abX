import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const String _channelId = 'abx_task_reminders';
  static const String _channelName = 'abX task reminders';
  static const String _channelDescription =
      'Notifications for scheduled abX tasks';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  Future<void>? _initializing;

  Future<void> initialize() async {
    if (!Platform.isAndroid) return;
    if (_initialized) return;

    // Avoid duplicate initialization if multiple screens request it together.
    _initializing ??= _initializeAndroid();
    try {
      await _initializing;
      _initialized = true;
    } finally {
      _initializing = null;
    }
  }

  Future<void> _initializeAndroid() async {
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Africa/Addis_Ababa'));

    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );

    await _plugin.initialize(settings);

    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    // Android 13+ requires runtime notification permission.
    await android?.requestNotificationsPermission();

    // Create the channel explicitly so Android uses the same channel
    // for every task reminder.
    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        _channelId,
        _channelName,
        description: _channelDescription,
        importance: Importance.max,
      ),
    );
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

    if (!when.isAfter(DateTime.now())) {
      throw ArgumentError('Reminder time must be in the future.');
    }

    await initialize();

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.max,
        priority: Priority.high,
        category: AndroidNotificationCategory.reminder,
      ),
    );

    await _plugin.zonedSchedule(
      id,
      title,
      body,
      tz.TZDateTime.from(when, tz.local),
      details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      payload: 'abx_task_reminder',
    );
  }

  Future<void> cancel(int id) async {
    if (!Platform.isAndroid) return;
    await initialize();
    await _plugin.cancel(id);
  }

  Future<void> cancelAll() async {
    if (!Platform.isAndroid) return;
    await initialize();
    await _plugin.cancelAll();
  }
}
