import 'package:flutter_calendar_carousel/flutter_calendar_carousel.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_out/data/app_database.dart';
import 'package:in_out/providers/providers.dart';
import 'package:in_out/screens/calendar_screen.dart';
import 'package:in_out/theme/status_colors.dart';
import 'package:in_out/utils/time_utils.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('calendar cells fit and remain colored when swiping months', (
    tester,
  ) async {
    final now = DateTime.now();
    final pastDate = DateTime(now.year, now.month - 1, 10);
    final pastSession = Session(
      id: 1,
      clockIn: DateTime(pastDate.year, pastDate.month, pastDate.day, 9),
      clockOut: DateTime(pastDate.year, pastDate.month, pastDate.day, 17),
    );
    final sessions = [pastSession];
    final scheme = ColorScheme.fromSeed(seedColor: Colors.deepPurple);
    final theme = ThemeData(
      colorScheme: scheme,
      extensions: [StatusColors.fromScheme(scheme)],
    );

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final width in [360.0, 600.0]) {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            allSessionsProvider.overrideWith((ref) => Stream.value(sessions)),
            firstSessionDateProvider.overrideWith(
              (ref) => Stream<DateTime?>.value(pastDate),
            ),
            dayMarksProvider.overrideWith((ref) => Stream.value(const [])),
            monthWorkingDaysProvider.overrideWith((ref, month) => 22),
            targetSettingsProvider.overrideWith(
              (ref) => Stream.value(defaultTargetSettings),
            ),
            tickerProvider.overrideWith((ref) => Stream.value(now)),
          ],
          child: MaterialApp(
            theme: theme,
            home: Builder(
              builder: (context) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: const TextScaler.linear(1.3)),
                child: const CalendarScreen(),
              ),
            ),
          ),
        ),
      );
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }

      expect(tester.takeException(), isNull);
      final calendar = find.byType(CalendarCarousel<Duration>);
      expect(calendar, findsOneWidget);
      await tester.tap(
        find.descendant(
          of: calendar,
          matching: find.textContaining('${now.year}'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsNothing);
      final calendarRect = tester.getRect(calendar);
      final grid = find.byType(GridView);
      expect(grid, findsOneWidget);
      final gridRect = tester.getRect(grid);
      expect(gridRect.top, greaterThanOrEqualTo(calendarRect.top));
      expect(gridRect.bottom, lessThanOrEqualTo(calendarRect.bottom));

      if (width == 360) {
        await tester.drag(find.byType(PageView), const Offset(500, 0));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump();

        final pastCell = find.byKey(ValueKey<DateTime>(pastDate));
        expect(pastCell, findsOneWidget);
        final ink = tester.widget<Ink>(
          find.descendant(of: pastCell, matching: find.byType(Ink)),
        );
        expect(
          (ink.decoration! as ShapeDecoration).color,
          StatusColors.fromScheme(scheme).met,
        );
        expect(find.text('8h 0m'), findsWidgets);
        expect(tester.takeException(), isNull);
      }
    }

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
