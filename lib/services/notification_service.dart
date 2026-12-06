import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

/// Schedules and cancels the daily expense-logging reminder notification.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  static const int _dailyReminderId = 1001;
  static const int _testNotificationId = 1002;
  static const String _channelId = 'register_daily_reminder';
  static const String _channelName = 'Daily Expense Reminder';

  Future<void> init() async {
    if (_initialized) return;
    tz.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      // Fall back to default if timezone lookup fails.
    }

    try {
      const androidInit = AndroidInitializationSettings('ic_stat_register');
      const initSettings = InitializationSettings(android: androidInit);
      await _plugin.initialize(settings: initSettings);
    } catch (_) {
      const fallbackInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const initSettings = InitializationSettings(android: fallbackInit);
      await _plugin.initialize(settings: initSettings);
    }
    _initialized = true;
  }

  Future<bool> requestPermissions() async {
    await init();
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin == null) return true;
    final notifGranted = await androidPlugin.requestNotificationsPermission();
    try {
      await androidPlugin.requestExactAlarmsPermission();
    } catch (_) {
      // Exact alarm prompt may not be needed on older Android versions.
    }
    return notifGranted ?? true;
  }

  Future<void> scheduleDailyReminder(TimeOfDay time) async {
    await init();
    await _plugin.cancel(id: _dailyReminderId);

    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: 'Reminds you to log your daily expenses in Register.',
      icon: 'ic_stat_register',
      importance: Importance.high,
      priority: Priority.high,
    );

    try {
      await _plugin.zonedSchedule(
        id: _dailyReminderId,
        title: 'Register · Daily Check-in',
        body: 'Take a moment to record today\'s spending.',
        scheduledDate: scheduled,
        notificationDetails:
            const NotificationDetails(android: androidDetails),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (_) {
      await _plugin.zonedSchedule(
        id: _dailyReminderId,
        title: 'Register · Daily Check-in',
        body: 'Take a moment to record today\'s spending.',
        scheduledDate: scheduled,
        notificationDetails:
            const NotificationDetails(android: androidDetails),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    }
  }

  Future<void> sendTestNotification() async {
    await requestPermissions();
    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: 'Reminds you to log your daily expenses in Register.',
      icon: 'ic_stat_register',
      importance: Importance.high,
      priority: Priority.high,
    );
    await _plugin.show(
      id: _testNotificationId,
      title: 'Register · Reminder Ready',
      body: 'Daily expense notifications are working on your device.',
      notificationDetails: const NotificationDetails(android: androidDetails),
    );
  }

  Future<void> cancelDailyReminder() async {
    await init();
    await _plugin.cancel(id: _dailyReminderId);
  }
}
