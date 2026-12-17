import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/app_database.dart';
import '../utils/time_utils.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final openSessionProvider = StreamProvider<Session?>((ref) {
  return ref.watch(databaseProvider).watchOpenSession();
});

final allSessionsProvider = StreamProvider<List<Session>>((ref) {
  return ref.watch(databaseProvider).watchAllSessions();
});

/// Today's date at local midnight. Re-evaluates on every ticker tick,
/// but only notifies dependents when the date actually changes.
final todayProvider = Provider<DateTime>((ref) {
  final now = ref.watch(tickerProvider).value ?? DateTime.now();
  return DateTime(now.year, now.month, now.day);
});

final todaySessionsProvider = StreamProvider<List<Session>>((ref) {
  final start = ref.watch(todayProvider);
  final end = DateTime(start.year, start.month, start.day + 1);
  return ref.watch(databaseProvider).watchSessionsBetween(start, end);
});

/// Pass the FIRST day of the month: DateTime(year, month).
final monthSessionsProvider = StreamProvider.family<List<Session>, DateTime>((
  ref,
  month,
) {
  final start = DateTime(month.year, month.month);
  final end = DateTime(month.year, month.month + 1);
  return ref.watch(databaseProvider).watchSessionsBetween(start, end);
});

final dayMarksProvider = StreamProvider<List<DayMark>>((ref) {
  return ref.watch(databaseProvider).watchDayMarks();
});

final monthWorkingDaysOverrideProvider = StreamProvider.family<int?, DateTime>((
  ref,
  month,
) {
  return ref.watch(databaseProvider).watchWorkingDays(month.year, month.month);
});

/// Working days for a given month (manual override or computed weekdays minus marks).
final monthWorkingDaysProvider = Provider.family<int, DateTime>((ref, month) {
  final override = ref.watch(monthWorkingDaysOverrideProvider(month)).value;
  final dayMarks = ref.watch(dayMarksProvider).value ?? const <DayMark>[];
  return computeWorkingDays(
    year: month.year,
    month: month.month,
    override: override,
    markedDates: dayMarks.map((m) => m.date),
  );
});

final targetSettingsProvider = StreamProvider<(Duration, Duration)>((ref) {
  return ref.watch(databaseProvider).watchAppSettings().map(targetSettingsFor);
});

/// Ticks every 30s so "live" hours refresh. Used on Home only.
final tickerProvider = StreamProvider<DateTime>((ref) {
  return Stream.periodic(const Duration(seconds: 30), (_) => DateTime.now());
});

/// Sessions in the current Monday-Sunday week.
final weekSessionsProvider = StreamProvider<List<Session>>((ref) {
  final start = weekStartOf(ref.watch(todayProvider));
  final end = DateTime(start.year, start.month, start.day + 7);
  return ref.watch(databaseProvider).watchSessionsBetween(start, end);
});

/// Sessions in the Monday-Sunday week starting at [weekStart].
final selectedWeekSessionsProvider =
    StreamProvider.family<List<Session>, DateTime>((ref, weekStart) {
      final end = DateTime(weekStart.year, weekStart.month, weekStart.day + 7);
      return ref.watch(databaseProvider).watchSessionsBetween(weekStart, end);
    });

/// Date of the first recorded clock-in, or null when there are no sessions.
final firstSessionDateProvider = StreamProvider<DateTime?>((ref) {
  return ref.watch(databaseProvider).watchFirstClockIn();
});

/// The 4 completed weeks before this one (for the weekly average).
final previousWeeksSessionsProvider = StreamProvider<List<Session>>((ref) {
  final thisWeek = weekStartOf(ref.watch(todayProvider));
  final start = DateTime(thisWeek.year, thisWeek.month, thisWeek.day - 28);
  return ref.watch(databaseProvider).watchSessionsBetween(start, thisWeek);
});
