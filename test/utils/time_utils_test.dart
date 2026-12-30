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

    test('inProgress takes precedence over hours logged today', () {
      expect(
        dayStatus(
          day: friday,
          total: const Duration(hours: 3),
          now: now,
          inProgress: true,
        ),
        DayStatus.inProgress,
      );
      expect(
        dayStatus(
          day: friday,
          total: const Duration(hours: 8),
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

    test(
      'returns DayStatus.off for a marked empty day and does not report missed',
      () {
        final pastThursday = DateTime(2026, 12, 3);
        expect(
          dayStatus(
            day: pastThursday,
            total: Duration.zero,
            now: now,
            inProgress: false,
            isMarked: true,
          ),
          DayStatus.off,
        );
      },
    );

    test('marked day with hours keeps normal status', () {
      expect(
        dayStatus(
          day: friday,
          total: const Duration(hours: 8),
          now: now,
          inProgress: false,
          isMarked: true,
        ),
        DayStatus.met,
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

  group('computeWorkingDays', () {
    test('override wins over weekday computation', () {
      final days = computeWorkingDays(
        year: 2026,
        month: 11,
        override: 15,
        markedDates: [DateTime(2026, 11, 2)],
      );
      expect(days, 15);
    });

    test('marks reduce working days and weekend marks are ignored', () {
      // Nov 2026 has 21 weekdays (Mon-Fri).
      // Mark Nov 2 (Mon) and Nov 3 (Tue) as weekday marks, and Nov 7 (Sat) as weekend mark.
      final days = computeWorkingDays(
        year: 2026,
        month: 11,
        markedDates: [
          DateTime(2026, 11, 2),
          DateTime(2026, 11, 3),
          DateTime(2026, 11, 7), // Saturday
        ],
      );
      expect(days, 19);
    });

    test('handles month lengths correctly (Feb non-leap/leap, 30/31 days)', () {
      // Feb 2026 (non-leap, 28 days: Feb 1 is Sun, 20 weekdays)
      expect(computeWorkingDays(year: 2026, month: 2), 20);
      // Feb 2028 (leap year, 29 days: Feb 1 is Tue, 21 weekdays)
      expect(computeWorkingDays(year: 2028, month: 2), 21);
      // Nov 2026 (30 days, 21 weekdays)
      expect(computeWorkingDays(year: 2026, month: 11), 21);
      // Dec 2026 (31 days, 23 weekdays)
      expect(computeWorkingDays(year: 2026, month: 12), 23);
    });
  });

  group('remainingWorkingDays and calculatePace', () {
    test('remainingWorkingDays counts today (inclusive) to end of month', () {
      // Tuesday Nov 24, 2026. Remaining weekdays in Nov 2026: Nov 24, 25, 26, 27, 30 = 5 days.
      final now = DateTime(2026, 11, 24, 10);
      expect(remainingWorkingDays(now: now), 5);
    });

    test(
      'remainingWorkingDays excludes marked weekdays and respects override',
      () {
        final now = DateTime(2026, 11, 24, 10);
        final days = remainingWorkingDays(
          now: now,
          markedDates: [DateTime(2026, 11, 25)],
        );
        expect(days, 4);

        final daysWithOverride = remainingWorkingDays(now: now, override: 3);
        expect(daysWithOverride, 3);
      },
    );

    test(
      'calculatePace handles target met, no days left, and needed per day',
      () {
        final requiredHours = const Duration(hours: 160);

        // Target met
        final met = calculatePace(
          requiredHours: requiredHours,
          workedHours: const Duration(hours: 165),
          remainingDays: 5,
        );
        expect(met, isA<PaceTargetMet>());

        // Nothing remaining and short
        final shortNoDays = calculatePace(
          requiredHours: requiredHours,
          workedHours: const Duration(hours: 140),
          remainingDays: 0,
        );
        expect(shortNoDays, isA<PaceShortNoDaysLeft>());
        expect(
          (shortNoDays as PaceShortNoDaysLeft).shortage,
          const Duration(hours: 20),
        );

        // Needed per day
        final needed = calculatePace(
          requiredHours: requiredHours,
          workedHours: const Duration(hours: 120),
          remainingDays: 5,
        );
        expect(needed, isA<PaceNeededPerDay>());
        expect(
          (needed as PaceNeededPerDay).neededPerDay,
          const Duration(hours: 8),
        );
        expect(needed.remainingDays, 5);
      },
    );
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

    test('PeriodStats.span calculates total span for multi-session days across multiple days excluding stale open sessions', () {
      final now = DateTime(2026, 12, 4, 15);
      final sessions = [
        // Day 1: Multi-session day (09:00 - 12:00, 13:00 - 17:00). Worked = 7h, Out = 1h, Span = 8h.
        Session(
          id: 1,
          clockIn: DateTime(2026, 12, 1, 9),
          clockOut: DateTime(2026, 12, 1, 12),
        ),
        Session(
          id: 2,
          clockIn: DateTime(2026, 12, 1, 13),
          clockOut: DateTime(2026, 12, 1, 17),
        ),
        // Day 2: Single-session day (09:00 - 17:00). Worked = 8h, Out = 0h, Span = 8h.
        Session(
          id: 3,
          clockIn: DateTime(2026, 12, 2, 9),
          clockOut: DateTime(2026, 12, 2, 17),
        ),
        // Day 3: Stale open session (from past day, open). Only completed sessions count.
        Session(id: 4, clockIn: DateTime(2026, 12, 3, 9), clockOut: null),
      ];

      final stats = periodStats(sessions, now);
      expect(stats.worked, const Duration(hours: 15));
      expect(stats.outTime, const Duration(hours: 1));
      expect(stats.span, const Duration(hours: 16));
    });
  });
}
