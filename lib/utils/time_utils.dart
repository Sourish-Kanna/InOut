import 'package:intl/intl.dart';

import '../data/app_database.dart';

const dailyTarget = Duration(hours: 8);
const partialThreshold = Duration(hours: 5); // amber starts here
typedef TargetSettings = (Duration, Duration);
const TargetSettings defaultTargetSettings = (dailyTarget, partialThreshold);

TargetSettings targetSettingsFor(AppSetting? setting) => setting == null
    ? defaultTargetSettings
    : (
        Duration(minutes: setting.dailyTargetMinutes),
        Duration(minutes: setting.partialThresholdMinutes),
      );

TargetSettings targetSettingsOrDefault(TargetSettings? settings) =>
    settings ?? defaultTargetSettings;

enum DayStatus { none, met, partial, short, missed, inProgress, off }

final _timeFmt = DateFormat('h:mm a');

/// Duration of one session. Open session counts up to [now].
Duration sessionDuration(Session s, DateTime now) {
  if (s.clockOut == null) {
    final sameDay =
        s.clockIn.year == now.year &&
        s.clockIn.month == now.month &&
        s.clockIn.day == now.day;
    if (!sameDay) {
      return Duration.zero;
    } // stale open session, real length unknown
    return now.difference(s.clockIn).isNegative
        ? Duration.zero
        : now.difference(s.clockIn);
  }
  final d = s.clockOut!.difference(s.clockIn);
  return d.isNegative ? Duration.zero : d;
}

/// Sum exact durations first, floor to minutes only when displaying.
Duration totalFor(Iterable<Session> sessions, DateTime now) =>
    sessions.fold(Duration.zero, (sum, s) => sum + sessionDuration(s, now));

String formatHm(Duration d) => '${d.inHours}h ${d.inMinutes.remainder(60)}m';
String formatTime(DateTime t) => _timeFmt.format(t);

/// Total per day, keyed by LOCAL midnight of the clock_in date.
Map<DateTime, Duration> dailyTotals(Iterable<Session> sessions, DateTime now) {
  final map = <DateTime, Duration>{};
  for (final s in sessions) {
    final k = DateTime(s.clockIn.year, s.clockIn.month, s.clockIn.day);
    map[k] = (map[k] ?? Duration.zero) + sessionDuration(s, now);
  }
  return map;
}

DayStatus dayStatus({
  required DateTime day,
  required Duration total,
  required DateTime now,
  required bool inProgress, // open session started on this day
  Duration target = dailyTarget,
  Duration threshold = partialThreshold,
  bool isMarked = false,
}) {
  final d = DateTime(day.year, day.month, day.day);
  final today = DateTime(now.year, now.month, now.day);

  if (d.isAfter(today)) {
    return isMarked && total == Duration.zero ? DayStatus.off : DayStatus.none;
  }

  if (inProgress) return DayStatus.inProgress; // blue while session running
  if (total >= target) return DayStatus.met;
  if (total >= threshold) return DayStatus.partial;
  if (total > Duration.zero) return DayStatus.short;

  if (isMarked) return DayStatus.off;

  if (d.weekday >= DateTime.saturday) {
    return DayStatus.none; // unworked weekends are not "missed"
  }
  if (d == today) return DayStatus.none; // today, nothing logged yet
  return DayStatus.missed;
}

/// Required working days for a month.
/// Manual override if one exists, otherwise (Mon-Fri days in the month minus marked weekdays).
/// Marks on weekends don't reduce anything.
int computeWorkingDays({
  required int year,
  required int month,
  int? override,
  Iterable<DateTime>? markedDates,
}) {
  if (override != null) return override;

  final totalDaysInMonth = DateTime(year, month + 1, 0).day;
  var weekdays = 0;
  final markedSet =
      markedDates?.map((d) => DateTime(d.year, d.month, d.day)).toSet() ??
      <DateTime>{};

  for (var day = 1; day <= totalDaysInMonth; day++) {
    final d = DateTime(year, month, day);
    if (d.weekday <= DateTime.friday) {
      if (!markedSet.contains(d)) {
        weekdays++;
      }
    }
  }
  return weekdays;
}

/// Computes remaining working days in current month starting from [now] (inclusive).
/// Count unmarked weekdays from [now] (inclusive) to end of month.
/// If [override] is set, cap at min(override, unmarkedWeekdays).
int remainingWorkingDays({
  required DateTime now,
  int? override,
  Iterable<DateTime>? markedDates,
}) {
  final today = DateTime(now.year, now.month, now.day);
  final endOfMonth = DateTime(now.year, now.month + 1, 0);
  final markedSet =
      markedDates?.map((d) => DateTime(d.year, d.month, d.day)).toSet() ??
      <DateTime>{};

  var count = 0;
  for (
    var d = today;
    !d.isAfter(endOfMonth);
    d = DateTime(d.year, d.month, d.day + 1)
  ) {
    if (d.weekday <= DateTime.friday && !markedSet.contains(d)) {
      count++;
    }
  }

  if (override != null) {
    // If an override is set, remaining working days cannot exceed the override limit,
    // so cap remaining working days at min(override, count).
    return override < count ? override : count;
  }
  return count;
}

sealed class PaceResult {
  const PaceResult();
}

class PaceTargetMet extends PaceResult {
  const PaceTargetMet();
}

class PaceShortNoDaysLeft extends PaceResult {
  const PaceShortNoDaysLeft(this.shortage);
  final Duration shortage;
}

class PaceNeededPerDay extends PaceResult {
  const PaceNeededPerDay({
    required this.neededPerDay,
    required this.remainingDays,
  });
  final Duration neededPerDay;
  final int remainingDays;
}

PaceResult calculatePace({
  required Duration requiredHours,
  required Duration workedHours,
  required int remainingDays,
}) {
  if (workedHours >= requiredHours) {
    return const PaceTargetMet();
  }
  final shortage = requiredHours - workedHours;
  if (remainingDays <= 0) {
    return PaceShortNoDaysLeft(shortage);
  }
  final needed = Duration(
    microseconds: shortage.inMicroseconds ~/ remainingDays,
  );
  return PaceNeededPerDay(neededPerDay: needed, remainingDays: remainingDays);
}

bool _isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Excludes sessions recorded today from Stats calculations.
List<Session> excludeTodayStats(List<Session> sessions, DateTime now) {
  return sessions
      .where((session) => !_isSameDay(session.clockIn, now))
      .toList(growable: false);
}

Duration completedTotal(List<Session> sessions, DateTime now) =>
    totalFor(excludeTodayStats(sessions, now), now);

class DaySummary {
  const DaySummary({
    required this.firstIn,
    required this.lastOut,
    required this.span,
    required this.outTime,
  });

  final DateTime firstIn;
  final DateTime? lastOut; // null while still clocked in
  final Duration? span; // null for a stale open session (real length unknown)
  final Duration? outTime; // time between sessions: span minus worked
}

/// Pass the sessions of ONE day.
DaySummary? daySummary(List<Session> sessions, DateTime now) {
  if (sessions.isEmpty) return null;

  final first = sessions
      .map((s) => s.clockIn)
      .reduce((a, b) => a.isBefore(b) ? a : b);
  final hasOpen = sessions.any((s) => s.clockOut == null);

  DateTime? last;
  Duration? span;

  if (hasOpen) {
    // an open session from an earlier day would inflate the span, so skip it
    if (_isSameDay(first, now)) {
      final d = now.difference(first);
      span = d.isNegative ? Duration.zero : d;
    }
  } else {
    last = sessions
        .map((s) => s.clockOut!)
        .reduce((a, b) => a.isAfter(b) ? a : b);
    span = last.difference(first);
  }

  Duration? outTime;
  if (span != null) {
    final gap = span - totalFor(sessions, now);
    outTime = gap.isNegative ? Duration.zero : gap;
  }

  return DaySummary(
    firstIn: first,
    lastOut: last,
    span: span,
    outTime: outTime,
  );
}

/// Monday 00:00 of the week containing [d].
DateTime weekStartOf(DateTime d) =>
    DateTime(d.year, d.month, d.day - (d.weekday - DateTime.monday));

/// Sessions grouped by the local date of their clock-in.
Map<DateTime, List<Session>> groupByDay(Iterable<Session> sessions) {
  final map = <DateTime, List<Session>>{};
  for (final s in sessions) {
    final k = DateTime(s.clockIn.year, s.clockIn.month, s.clockIn.day);
    map.putIfAbsent(k, () => []).add(s);
  }
  return map;
}

class PeriodStats {
  const PeriodStats({
    required this.worked,
    required this.outTime,
    required this.workedDays,
  });

  final Duration worked;
  final Duration outTime;
  final int workedDays;

  Duration get span => worked + outTime;

  Duration? get avgPerWorkedDay => workedDays == 0
      ? null
      : Duration(microseconds: worked.inMicroseconds ~/ workedDays);

  Duration? get avgOutPerWorkedDay => workedDays == 0
      ? null
      : Duration(microseconds: outTime.inMicroseconds ~/ workedDays);
}

PeriodStats periodStats(List<Session> sessions, DateTime now) {
  var worked = Duration.zero;
  var out = Duration.zero;
  var days = 0;
  for (final list in groupByDay(sessions).values) {
    final w = totalFor(list, now);
    worked += w;
    if (w > Duration.zero) days++;
    out += daySummary(list, now)?.outTime ?? Duration.zero;
  }
  return PeriodStats(worked: worked, outTime: out, workedDays: days);
}

class WeeklyAverage {
  const WeeklyAverage(this.average, this.weeks);
  final Duration? average;
  final int weeks; // weeks that actually had hours
}

/// Pass sessions from the last 4 COMPLETED weeks.
/// Weeks with no hours (leave, holiday) are excluded from the average.
WeeklyAverage weeklyAverage(List<Session> sessions, DateTime now) {
  final perWeek = <DateTime, Duration>{};
  for (final s in sessions) {
    final k = weekStartOf(s.clockIn);
    perWeek[k] = (perWeek[k] ?? Duration.zero) + sessionDuration(s, now);
  }
  final active = perWeek.values.where((d) => d > Duration.zero).toList();
  if (active.isEmpty) return const WeeklyAverage(null, 0);
  final total = active.fold(Duration.zero, (a, b) => a + b);
  return WeeklyAverage(
    Duration(microseconds: total.inMicroseconds ~/ active.length),
    active.length,
  );
}
