import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_out/data/app_database.dart';

void main() {
  test(
    'migrates version 2 sessions and creates working app settings',
    () async {
      final start = DateTime(2026, 11, 3, 9);
      final end = DateTime(2026, 11, 3, 17);
      final openStart = DateTime(2026, 11, 4, 9);
      final executor = NativeDatabase.memory(
        setup: (database) {
          database.execute(
            'CREATE TABLE sessions ('
            'id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, '
            'clock_in INTEGER NOT NULL, '
            'clock_out INTEGER NULL)',
          );
          database.execute(
            'CREATE TABLE month_settings ('
            'year INTEGER NOT NULL, '
            'month INTEGER NOT NULL, '
            'working_days INTEGER NOT NULL, '
            'PRIMARY KEY (year, month))',
          );
          database.execute(
            'INSERT INTO sessions (id, clock_in, clock_out) '
            'VALUES (?, ?, ?), (?, ?, ?)',
            [
              1,
              start.millisecondsSinceEpoch ~/ 1000,
              end.millisecondsSinceEpoch ~/ 1000,
              2,
              openStart.millisecondsSinceEpoch ~/ 1000,
              null,
            ],
          );
          database.execute('PRAGMA user_version = 2');
        },
      );
      final db = AppDatabase(executor);

      try {
        final sessions = await db.getAllSessions();
        expect(sessions, hasLength(2));
        expect(sessions.first.clockIn, start);
        expect(sessions.first.clockOut, end);
        expect(sessions.last.clockIn, openStart);
        expect(sessions.last.clockOut, isNull);
        expect(await db.getAppSettings(), isNull);

        await db.setAppSettings(
          dailyTarget: const Duration(hours: 7),
          partialThreshold: const Duration(hours: 4),
        );
        final setting = await db.getAppSettings();
        expect(setting?.dailyTargetMinutes, 420);
        expect(setting?.partialThresholdMinutes, 240);
      } finally {
        await db.close();
      }
    },
  );
}
