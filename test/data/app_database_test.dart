import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_out/data/app_database.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() => db.close());

  test('adds a valid same-day completed session', () async {
    final now = DateTime.now();
    final day = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(const Duration(days: 1));
    final start = DateTime(day.year, day.month, day.day, 9);
    final end = DateTime(day.year, day.month, day.day, 17);

    await db.addSession(start, end);

    final sessions = await db.getAllSessions();
    expect(sessions, hasLength(1));
    expect(sessions.single.clockIn, start);
    expect(sessions.single.clockOut, end);
  });

  test('rejects overlapping sessions', () async {
    final now = DateTime.now();
    final day = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(const Duration(days: 1));
    final firstStart = DateTime(day.year, day.month, day.day, 9);
    final firstEnd = DateTime(day.year, day.month, day.day, 12);
    await db.addSession(firstStart, firstEnd);

    expect(
      db.addSession(
        DateTime(day.year, day.month, day.day, 11),
        DateTime(day.year, day.month, day.day, 14),
      ),
      throwsA(
        isA<SessionException>().having(
          (e) => e.message,
          'message',
          'Overlaps another session',
        ),
      ),
    );
  });

  test('rejects clock-out outside the clock-in day', () async {
    final start = DateTime.now().subtract(const Duration(days: 2));
    final startAtEvening = DateTime(start.year, start.month, start.day, 23);
    final end = startAtEvening.add(const Duration(hours: 2));

    expect(
      db.addSession(startAtEvening, end),
      throwsA(
        isA<SessionException>().having(
          (e) => e.message,
          'message',
          'Session must end on the same day',
        ),
      ),
    );
  });

  test('allows only one open session', () async {
    final now = DateTime.now();
    final day = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(const Duration(days: 1));
    await db
        .into(db.sessions)
        .insert(
          SessionsCompanion.insert(
            clockIn: DateTime(day.year, day.month, day.day, 9),
            clockOut: const Value.absent(),
          ),
        );

    expect(
      db.updateSession(-1, DateTime(day.year, day.month, day.day, 10), null),
      throwsA(
        isA<SessionException>().having(
          (e) => e.message,
          'message',
          'Already clocked in',
        ),
      ),
    );
  });

  test('persists and validates target settings', () async {
    await db.setAppSettings(
      dailyTarget: const Duration(hours: 7, minutes: 30),
      partialThreshold: const Duration(hours: 4, minutes: 30),
    );

    final setting = await db.getAppSettings();
    expect(setting?.dailyTargetMinutes, 450);
    expect(setting?.partialThresholdMinutes, 270);

    expect(
      db.setAppSettings(
        dailyTarget: const Duration(hours: 5),
        partialThreshold: const Duration(hours: 5),
      ),
      throwsA(isA<SessionException>()),
    );
  });

  test('supports day marks CRUD operations', () async {
    final leaveDay = DateTime(2026, 11, 10);
    final holidayDay = DateTime(2026, 11, 11);

    await db.setDayMark(leaveDay, DayMarkType.leave);
    await db.setDayMark(holidayDay, DayMarkType.holiday);

    var marks = await db.getAllDayMarks();
    expect(marks, hasLength(2));
    expect(marks[0].date, leaveDay);
    expect(marks[0].type, DayMarkType.leave);
    expect(marks[1].date, holidayDay);
    expect(marks[1].type, DayMarkType.holiday);

    // Update mark type via setDayMark on conflict
    await db.setDayMark(leaveDay, DayMarkType.holiday);
    marks = await db.getAllDayMarks();
    expect(marks.first.type, DayMarkType.holiday);

    // Clear day mark
    await db.clearDayMark(leaveDay);
    marks = await db.getAllDayMarks();
    expect(marks, hasLength(1));
    expect(marks.single.date, holidayDay);
  });
}
