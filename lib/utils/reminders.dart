import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'app_logger.dart';

// ---- Edit these to change the reminders (24-hour clock) ----
const _morning = (hour: 10, minute: 45);
const _evening = (hour: 20, minute: 0);
const _days = [
  DateTime.monday,
  DateTime.tuesday,
  DateTime.wednesday,
  DateTime.thursday,
  DateTime.friday,
];
const _timeZone = 'Asia/Kolkata'; // IST, no daylight saving
// -------------------------------------------------------------

const _channelId = 'reminders';
const _morningBase = 100; // ids 101-105
const _eveningBase = 200; // ids 201-205

final _plugin = FlutterLocalNotificationsPlugin();

/// Never throws: a notification problem must not stop the app from starting.
Future<void> setUpReminders() async {
  try {
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation(_timeZone));

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
      ),
    );

    // Android 13+ shows a permission prompt, older versions return immediately
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();

    await _schedule();
  } catch (e, st) {
    AppLogger.error('Reminder setup failed', error: e, stackTrace: st);
  }
}

/// Triggers an immediate test notification using the same channel as scheduled reminders.
Future<void> showTestNotification() async {
  try {
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        'Clock in/out reminders',
        channelDescription: 'Morning and evening reminders to clock in and out',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
    );

    await _plugin.show(
      id: 999,
      title: 'InOut',
      body: 'Time to clock in/out! (Test notification)',
      notificationDetails: details,
    );
  } catch (e, st) {
    AppLogger.error('Test notification failed', error: e, stackTrace: st);
  }
}

Future<void> _schedule() async {
  const details = NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      'Clock in/out reminders',
      channelDescription: 'Morning and evening reminders to clock in and out',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    ),
  );

  // Same ids every launch, so each call replaces the previous schedule.
  for (final day in _days) {
    await _weekly(
      _morningBase + day,
      day,
      _morning,
      'Time to clock in?',
      details,
    );
    await _weekly(
      _eveningBase + day,
      day,
      _evening,
      'Time to clock out?',
      details,
    );
  }
}

Future<void> _weekly(
  int id,
  int weekday,
  ({int hour, int minute}) time,
  String body,
  NotificationDetails details,
) {
  return _plugin.zonedSchedule(
    id: id,
    title: 'InOut',
    body: body,
    scheduledDate: _nextOccurrence(weekday, time),
    notificationDetails: details,
    androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    matchDateTimeComponents:
        DateTimeComponents.dayOfWeekAndTime, // repeats weekly
  );
}

tz.TZDateTime _nextOccurrence(int weekday, ({int hour, int minute}) t) {
  final now = tz.TZDateTime.now(tz.local);
  var d = tz.TZDateTime(
    tz.local,
    now.year,
    now.month,
    now.day,
    t.hour,
    t.minute,
  );
  while (d.weekday != weekday || !d.isAfter(now)) {
    d = d.add(const Duration(days: 1));
  }
  return d;
}
