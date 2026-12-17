import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

// dart run build_runner build

class Sessions extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get clockIn => dateTime()();
  DateTimeColumn get clockOut =>
      dateTime().nullable()(); // null = still clocked in
}

class MonthSettings extends Table {
  IntColumn get year => integer()();
  IntColumn get month => integer()();
  IntColumn get workingDays => integer()();

  @override
  Set<Column> get primaryKey => {year, month};
}

class AppSettings extends Table {
  IntColumn get id => integer()();
  IntColumn get dailyTargetMinutes => integer()();
  IntColumn get partialThresholdMinutes => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

enum DayMarkType { leave, holiday }

class DayMarks extends Table {
  DateTimeColumn get date => dateTime()();
  IntColumn get type => intEnum<DayMarkType>()();

  @override
  Set<Column> get primaryKey => {date};
}

class SessionException implements Exception {
  SessionException(this.message);
  final String message;
}

/// Open session from an earlier day: user must set the real clock-out.
class StaleSessionException extends SessionException {
  StaleSessionException()
    : super('Session started on an earlier day. Set the real clock-out time.');
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

@DriftDatabase(tables: [Sessions, MonthSettings, AppSettings, DayMarks])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'punch_clock'));

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.createTable(monthSettings);
      }
      if (from < 3) {
        await m.createTable(appSettings);
      }
      if (from < 4) {
        await m.createTable(dayMarks);
      }
    },
  );

  /// The session with no clock_out, or null.
  Stream<Session?> watchOpenSession() {
    return (select(sessions)
          ..where((s) => s.clockOut.isNull())
          ..limit(1))
        .watchSingleOrNull();
  }

  /// Sessions whose clock_in falls in [start, end).
  Stream<List<Session>> watchSessionsBetween(DateTime start, DateTime end) {
    return (select(sessions)
          ..where(
            (s) =>
                s.clockIn.isBiggerOrEqualValue(start) &
                s.clockIn.isSmallerThanValue(end),
          )
          ..orderBy([(s) => OrderingTerm.asc(s.clockIn)]))
        .watch();
  }

  /// All sessions, ordered by clock-in.
  Stream<List<Session>> watchAllSessions() =>
      (select(sessions)..orderBy([(s) => OrderingTerm.asc(s.clockIn)])).watch();

  /// Earliest clock-in, or null when there are no sessions.
  Stream<DateTime?> watchFirstClockIn() {
    return (select(sessions)
          ..orderBy([(s) => OrderingTerm.asc(s.clockIn)])
          ..limit(1))
        .watchSingleOrNull()
        .map((s) => s?.clockIn);
  }

  /// Working days override for [year, month], defaulting to 22.
  Stream<int?> watchWorkingDays(int year, int month) {
    return (select(monthSettings)
          ..where((s) => s.year.equals(year) & s.month.equals(month)))
        .watchSingleOrNull()
        .map((row) => row?.workingDays);
  }

  Future<int?> getWorkingDays(int year, int month) async {
    final row =
        await (select(monthSettings)
              ..where((s) => s.year.equals(year) & s.month.equals(month)))
            .getSingleOrNull();
    return row?.workingDays;
  }

  Stream<List<DayMark>> watchDayMarks() {
    return (select(
      dayMarks,
    )..orderBy([(d) => OrderingTerm.asc(d.date)])).watch();
  }

  Future<List<DayMark>> getAllDayMarks() {
    return (select(dayMarks)..orderBy([(d) => OrderingTerm.asc(d.date)])).get();
  }

  Future<void> setDayMark(DateTime date, DayMarkType type) async {
    final normalized = DateTime(date.year, date.month, date.day);
    await into(dayMarks).insertOnConflictUpdate(
      DayMarksCompanion(date: Value(normalized), type: Value(type)),
    );
  }

  Future<void> clearDayMark(DateTime date) async {
    final normalized = DateTime(date.year, date.month, date.day);
    await (delete(dayMarks)..where((d) => d.date.equals(normalized))).go();
  }

  Future<void> setWorkingDays(int year, int month, int days) async {
    await into(monthSettings).insertOnConflictUpdate(
      MonthSettingsCompanion(
        year: Value(year),
        month: Value(month),
        workingDays: Value(days),
      ),
    );
  }

  Future<void> deleteWorkingDays(int year, int month) async {
    await (delete(
      monthSettings,
    )..where((s) => s.year.equals(year) & s.month.equals(month))).go();
  }

  Future<List<MonthSetting>> getAllMonthSettings() =>
      select(monthSettings).get();

  Stream<AppSetting?> watchAppSettings() =>
      (select(appSettings)..where((s) => s.id.equals(1))).watchSingleOrNull();

  Future<AppSetting?> getAppSettings() =>
      (select(appSettings)..where((s) => s.id.equals(1))).getSingleOrNull();

  Future<void> setAppSettings({
    required Duration dailyTarget,
    required Duration partialThreshold,
  }) async {
    if (dailyTarget <= Duration.zero) {
      throw SessionException('Daily target must be greater than zero');
    }
    if (partialThreshold <= Duration.zero) {
      throw SessionException('Partial threshold must be greater than zero');
    }
    if (partialThreshold >= dailyTarget) {
      throw SessionException(
        'Partial threshold must be less than the daily target',
      );
    }
    await into(appSettings).insertOnConflictUpdate(
      AppSettingsCompanion(
        id: const Value(1),
        dailyTargetMinutes: Value(dailyTarget.inMinutes),
        partialThresholdMinutes: Value(partialThreshold.inMinutes),
      ),
    );
  }

  Future<void> punchIn() => transaction(() async {
    final open = await (select(
      sessions,
    )..where((s) => s.clockOut.isNull())).get();
    if (open.isNotEmpty) return; // already clocked in
    final now = DateTime.now();
    await _validate(now, null); // catches device clock set back
    await into(sessions).insert(SessionsCompanion.insert(clockIn: now));
  });

  Future<void> punchOut() => transaction(() async {
    final open =
        await (select(sessions)
              ..where((s) => s.clockOut.isNull())
              ..limit(1))
            .getSingleOrNull();
    if (open == null) return;
    final now = DateTime.now();
    if (!_sameDay(open.clockIn, now)) throw StaleSessionException();
    if (!now.isAfter(open.clockIn)) {
      throw SessionException('Device time is before the clock-in time');
    }
    await (update(sessions)..where((s) => s.id.equals(open.id))).write(
      SessionsCompanion(clockOut: Value(now)),
    );
  });

  Future<void> addSession(DateTime start, DateTime end) =>
      transaction(() async {
        await _validate(start, end);
        await into(sessions).insert(
          SessionsCompanion.insert(clockIn: start, clockOut: Value(end)),
        );
      });

  /// [end] null is allowed only while no other session is open.
  Future<void> updateSession(int id, DateTime start, DateTime? end) =>
      transaction(() async {
        await _validate(start, end, excludeId: id);
        await (update(sessions)..where((s) => s.id.equals(id))).write(
          SessionsCompanion(clockIn: Value(start), clockOut: Value(end)),
        );
      });

  Future<void> deleteSession(int id) =>
      (delete(sessions)..where((s) => s.id.equals(id))).go();

  Future<void> _validate(
    DateTime start,
    DateTime? end, {
    int? excludeId,
  }) async {
    final now = DateTime.now();
    if (start.isAfter(now)) throw SessionException('Clock-in is in the future');
    if (end != null) {
      if (!end.isAfter(start)) {
        throw SessionException('Clock-out must be after clock-in');
      }
      if (end.isAfter(now)) {
        throw SessionException('Clock-out is in the future');
      }
      if (!_sameDay(start, end)) {
        throw SessionException('Session must end on the same day');
      }
    } else {
      // open session: make sure no OTHER session is already open
      final others =
          await (select(sessions)
                ..where((s) => s.clockOut.isNull())
                ..where(
                  (s) => excludeId == null
                      ? const Constant(true)
                      : s.id.equals(excludeId).not(),
                ))
              .get();
      if (others.isNotEmpty) throw SessionException('Already clocked in');
    }

    // overlap: other.in < newEnd AND (other.out IS NULL OR other.out > newStart)
    final endBound = end ?? DateTime(9999);
    final overlapping =
        await (select(sessions)
              ..where(
                (s) =>
                    s.clockIn.isSmallerThanValue(endBound) &
                    (s.clockOut.isNull() | s.clockOut.isBiggerThanValue(start)),
              )
              ..where(
                (s) => excludeId == null
                    ? const Constant(true)
                    : s.id.equals(excludeId).not(),
              ))
            .get();
    if (overlapping.isNotEmpty) {
      throw SessionException('Overlaps another session');
    }
  }

  Future<List<Session>> getAllSessions() =>
      (select(sessions)..orderBy([(s) => OrderingTerm.asc(s.clockIn)])).get();
}
