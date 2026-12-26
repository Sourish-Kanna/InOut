import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../data/app_database.dart';
import 'app_logger.dart';

// ---- Edit these to change the reminders (24-hour clock) ----
const _morning = (hour: 11, minute: 00);
const _evening = (hour: 20, minute: 5);
const _timeZone = 'Asia/Kolkata'; // IST, no daylight saving
// -------------------------------------------------------------

const _channelId = 'reminders';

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

    await updateReminders();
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

/// Updates/reschedules reminders for the next 30 days, skipping any days marked as Leave or Holiday.
Future<void> updateReminders([AppDatabase? database]) async {
  try {
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation(_timeZone));

    final db = database ?? AppDatabase();
    final shouldClose = database == null;

    try {
      // Cancel all existing pending notifications
      await _plugin.cancelAll();

      final dayMarks = await db.getAllDayMarks();
      final markedDates = <String>{};
      for (final dm in dayMarks) {
        if (dm.type == DayMarkType.leave || dm.type == DayMarkType.holiday) {
          markedDates.add(_dateKeyStr(dm.date));
        }
      }

      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          'Clock in/out reminders',
          channelDescription:
              'Morning and evening reminders to clock in and out',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
      );

      final now = tz.TZDateTime.now(tz.local);
      // Schedule for the next 30 days
      for (int i = 0; i < 30; i++) {
        final date = now.add(Duration(days: i));
        // Check if weekday is Mon-Fri
        if (date.weekday >= DateTime.monday &&
            date.weekday <= DateTime.friday) {
          final keyStr = _dateKeyStr(date);
          if (markedDates.contains(keyStr)) {
            // Marked as leave or holiday -> skip notification
            continue;
          }

          // Morning reminder
          final morningDt = tz.TZDateTime(
            tz.local,
            date.year,
            date.month,
            date.day,
            _morning.hour,
            _morning.minute,
          );
          if (morningDt.isAfter(now)) {
            final morningId =
                (date.year * 10000 + date.month * 100 + date.day) * 2;
            await _plugin.zonedSchedule(
              id: morningId,
              title: 'InOut',
              body: 'Time to clock in?',
              scheduledDate: morningDt,
              notificationDetails: details,
              androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            );
          }

          // Evening reminder
          final eveningDt = tz.TZDateTime(
            tz.local,
            date.year,
            date.month,
            date.day,
            _evening.hour,
            _evening.minute,
          );
          if (eveningDt.isAfter(now)) {
            final eveningId =
                (date.year * 10000 + date.month * 100 + date.day) * 2 + 1;
            await _plugin.zonedSchedule(
              id: eveningId,
              title: 'InOut',
              body: 'Time to clock out?',
              scheduledDate: eveningDt,
              notificationDetails: details,
              androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            );
          }
        }
      }
    } finally {
      if (shouldClose) {
        await db.close();
      }
    }
  } catch (e, st) {
    AppLogger.error('Reminder setup/update failed', error: e, stackTrace: st);
  }
}

String _dateKeyStr(DateTime d) {
  return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
