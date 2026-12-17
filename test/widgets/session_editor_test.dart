import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_out/data/app_database.dart';
import 'package:in_out/providers/providers.dart';
import 'package:in_out/widgets/session_editor.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() => db.close());

  testWidgets(
    'stale prefill is capped within the day and prefilled correctly',
    (tester) async {
      final pastDay = DateTime(2026, 11, 10);
      // Clock-in late at 20:00. Daily target is 8 hours -> 04:00 next day if not capped.
      // Capped to 23:59 of the clock-in day.
      final staleSession = Session(
        id: 1,
        clockIn: DateTime(2026, 11, 10, 20),
        clockOut: null,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => Consumer(
                  builder: (context, ref, _) => ElevatedButton(
                    onPressed: () => showSessionEditor(
                      context,
                      ref,
                      day: pastDay,
                      session: staleSession,
                    ),
                    child: const Text('Open Editor'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Editor'));
      await tester.pumpAndSettle();

      expect(find.text('Edit session'), findsOneWidget);
      // Should show prefilled Out time formatted as 11:59 PM (capped to 23:59)
      expect(find.textContaining('11:59'), findsOneWidget);
    },
  );
}
