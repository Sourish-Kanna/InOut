import 'package:flutter_test/flutter_test.dart';
import 'package:in_out/data/app_database.dart';
import 'package:in_out/utils/time_utils.dart';

void main() {
  group('sessionDuration', () {
    final now = DateTime(2026, 12, 4, 15, 30);

    test('uses clock-out minus clock-in for completed sessions', () {
      final session = Session(
        id: 1,
        clockIn: DateTime(2026, 12, 4, 9),
        clockOut: DateTime(2026, 12, 4, 12, 30),
      );

      expect(
        sessionDuration(session, now),
        const Duration(hours: 3, minutes: 30),
      );
    });

    test('counts an open session only from its current-day clock-in', () {
      final today = Session(id: 1, clockIn: DateTime(2026, 12, 4, 14));
      final stale = Session(id: 2, clockIn: DateTime(2026, 12, 3, 14));

      expect(
        sessionDuration(today, now),
        const Duration(hours: 1, minutes: 30),
      );
      expect(sessionDuration(stale, now), Duration.zero);
    });

    test('never returns a negative duration', () {
      final session = Session(
        id: 1,
        clockIn: DateTime(2026, 12, 4, 12),
        clockOut: DateTime(2026, 12, 4, 11),
      );

      expect(sessionDuration(session, now), Duration.zero);
    });
  });

  group('dayStatus', () {
    final now = DateTime(2026, 12, 4, 15);
    final friday = DateTime(2026, 12, 4);

    test('reports in-progress only for an open session on the day', () {
      expect(
        dayStatus(
          day: friday,
          total: Duration.zero,
          now: now,
          inProgress: true,
        ),
        DayStatus.inProgress,
      );
    });

    test('uses the 8-hour, 5-hour, and zero thresholds', () {
      expect(
        dayStatus(
          day: friday,
          total: const Duration(hours: 8),
          now: now,
          inProgress: false,
        ),
        DayStatus.met,
      );
      expect(
        dayStatus(
          day: friday,
          total: const Duration(hours: 6),
          now: now,
          inProgress: false,
        ),
        DayStatus.partial,
      );
      expect(
        dayStatus(
          day: friday,
          total: const Duration(hours: 2),
          now: now,
          inProgress: false,
        ),
        DayStatus.short,
      );
    });

    test('does not mark weekends, future days, or today with no work', () {
      expect(
        dayStatus(
          day: DateTime(2026, 12, 5),
          total: Duration.zero,
          now: now,
          inProgress: false,
        ),
        DayStatus.none,
      );
      expect(
        dayStatus(
          day: DateTime(2026, 12, 7),
          total: Duration.zero,
          now: now,
          inProgress: false,
        ),
        DayStatus.none,
      );
      expect(
        dayStatus(
          day: friday,
          total: Duration.zero,
          now: now,
          inProgress: false,
        ),
        DayStatus.none,
      );
    });

    test('tracks status for logged weekend hours', () {
      final saturday = DateTime(2026, 12, 5);
      final satNow = DateTime(2026, 12, 5, 18);
      expect(
        dayStatus(
          day: saturday,
          total: const Duration(hours: 8),
          now: satNow,
          inProgress: false,
        ),
        DayStatus.met,
      );
      expect(
        dayStatus(
          day: saturday,
          total: const Duration(hours: 6),
          now: satNow,
          inProgress: false,
        ),
        DayStatus.partial,
      );
      expect(
        dayStatus(
          day: saturday,
          total: const Duration(hours: 2),
          now: satNow,
          inProgress: false,
        ),
        DayStatus.short,
      );
      expect(
        dayStatus(
          day: saturday,
          total: Duration.zero,
          now: satNow,
          inProgress: true,
        ),
        DayStatus.inProgress,
      );
    });

    test('marks a past weekday with no work missed', () {
      expect(
        dayStatus(
          day: DateTime(2026, 12, 3),
          total: Duration.zero,
          now: now,
          inProgress: false,
        ),
        DayStatus.missed,
      );
    });
  });

  group('daySummary and weeklyAverage', () {
    test('weekStartOf returns Monday for every day of the week', () {
      for (
        var weekday = DateTime.monday;
        weekday <= DateTime.sunday;
        weekday++
      ) {
        expect(
          weekStartOf(DateTime(2026, 12, 7 + weekday - 1, 15)),
          DateTime(2026, 12, 7),
        );
      }
    });

    test('excludeTodayStats removes only sessions clocked in today', () {
      final now = DateTime(2026, 12, 7, 15);
      final sessions = [
        Session(
          id: 1,
          clockIn: DateTime(2026, 12, 6, 9),
          clockOut: DateTime(2026, 12, 6, 17),
        ),
        Session(id: 2, clockIn: DateTime(2026, 12, 7, 9), clockOut: null),
      ];

      final filtered = excludeTodayStats(sessions, now);

      expect(filtered, hasLength(1));
      expect(filtered.single.id, 1);
    });

    test('completedTotal excludes today and agrees with periodStats', () {
      final now = DateTime(2026, 12, 7, 15);
      final sessions = [
        Session(
          id: 1,
          clockIn: DateTime(2026, 12, 6, 9),
          clockOut: DateTime(2026, 12, 6, 13),
        ),
        Session(
          id: 2,
          clockIn: DateTime(2026, 12, 7, 9),
          clockOut: DateTime(2026, 12, 7, 17),
        ),
      ];
      final completedSessions = excludeTodayStats(sessions, now);

      expect(completedTotal(sessions, now), const Duration(hours: 4));
      expect(
        completedTotal(sessions, now),
        periodStats(completedSessions, now).worked,
      );
    });

    test('calculates the first-in, last-out, span, and break time', () {
      final now = DateTime(2026, 12, 4, 15);
      final sessions = [
        Session(
          id: 1,
          clockIn: DateTime(2026, 12, 4, 9),
          clockOut: DateTime(2026, 12, 4, 11),
        ),
        Session(
          id: 2,
          clockIn: DateTime(2026, 12, 4, 12),
          clockOut: DateTime(2026, 12, 4, 15),
        ),
      ];

      final summary = daySummary(sessions, now)!;
      expect(summary.firstIn, DateTime(2026, 12, 4, 9));
      expect(summary.lastOut, DateTime(2026, 12, 4, 15));
      expect(summary.span, const Duration(hours: 6));
      expect(summary.outTime, const Duration(hours: 1));
    });

    test('averages only weeks that contain worked time', () {
      final now = DateTime(2026, 12, 4, 15);
      final sessions = [
        Session(
          id: 1,
          clockIn: DateTime(2026, 11, 30, 9),
          clockOut: DateTime(2026, 11, 30, 17),
        ),
        Session(
          id: 2,
          clockIn: DateTime(2026, 12, 7, 9),
          clockOut: DateTime(2026, 12, 7, 12),
        ),
      ];

      final result = weeklyAverage(sessions, now);
      expect(result.weeks, 2);
      expect(result.average, const Duration(hours: 5, minutes: 30));
    });
  });
}
