import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

class Reminder {
  const Reminder({
    required this.title,
    required this.body,
    required this.when,
  });

  final String title;
  final String body;

  /// Local date and time at which the notification should appear.
  final DateTime when;
}

/// Schedules local notifications. Web does not support local scheduling here.
class Reminders {
  Reminders._();

  static final Reminders instance = Reminders._();

  /// Keep below iOS's limit of 64 pending notifications.
  static const int _maxPending = 60;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _ready = false;
  Future<void> _queue = Future<void>.value();

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  Future<void> _init() async {
    if (_ready) return;

    tzdata.initializeTimeZones();

    final timezoneInfo = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(timezoneInfo.identifier));

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/doit_launcher'),
        iOS: DarwinInitializationSettings(),
        macOS: DarwinInitializationSettings(),
      ),
    );

    await _android?.requestNotificationsPermission();
    _ready = true;
  }

  /// Replaces all scheduled notifications with the latest reminder list.
  /// Queuing prevents overlapping updates; the latest call is applied last.
  Future<void> sync(List<Reminder> reminders) {
    if (kIsWeb) return Future<void>.value();

    _queue = _queue.then((_) => _apply(reminders));
    return _queue;
  }

  Future<void> _apply(List<Reminder> reminders) async {
    try {
      await _init();
      await _plugin.cancelAll();

      final now = DateTime.now();
      final pending = reminders.where((reminder) {
        return reminder.when.isAfter(now);
      }).toList()
        ..sort((a, b) => a.when.compareTo(b.when));

      final canScheduleExact =
          await _android?.canScheduleExactNotifications() ?? false;

      var notificationId = 0;
      for (final reminder in pending.take(_maxPending)) {
        await _plugin.zonedSchedule(
          id: notificationId++,
          title: reminder.title,
          body: reminder.body,
          scheduledDate: tz.TZDateTime.from(reminder.when, tz.local),
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              'doit_reminders',
              'DoIt reminders',
              channelDescription: 'Task reminders from DoIt.',
              importance: Importance.max,
              priority: Priority.high,
            ),
            iOS: DarwinNotificationDetails(),
            macOS: DarwinNotificationDetails(),
          ),
          androidScheduleMode: canScheduleExact
              ? AndroidScheduleMode.exactAllowWhileIdle
              : AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    } catch (error, stackTrace) {
      // Notification failures must not interrupt task management.
      debugPrint('DoIt reminders error: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }
}
