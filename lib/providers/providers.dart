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

/// Ticks every 30s so "live" hours refresh. Used on Home only.
final tickerProvider = StreamProvider<DateTime>((ref) {
  return Stream.periodic(const Duration(seconds: 30), (_) => DateTime.now());
});

/// Sessions in the current Sunday-Saturday week.
final weekSessionsProvider = StreamProvider<List<Session>>((ref) {
  final start = weekStartOf(ref.watch(todayProvider));
  final end = DateTime(start.year, start.month, start.day + 7);
  return ref.watch(databaseProvider).watchSessionsBetween(start, end);
});

/// The 4 completed weeks before this one (for the weekly average).
final previousWeeksSessionsProvider = StreamProvider<List<Session>>((ref) {
  final thisWeek = weekStartOf(ref.watch(todayProvider));
  final start = DateTime(thisWeek.year, thisWeek.month, thisWeek.day - 28);
  return ref.watch(databaseProvider).watchSessionsBetween(start, thisWeek);
});
