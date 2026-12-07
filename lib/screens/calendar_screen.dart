import 'package:flutter_calendar_carousel/flutter_calendar_carousel.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../data/app_database.dart';
import '../providers/providers.dart';
import '../utils/csv_export.dart';
import '../utils/time_utils.dart';
import '../widgets/day_summary.dart';
import '../widgets/session_editor.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  DateTime _focused = DateTime.now();
  DateTime _selected = DateTime.now();

  static DateTime _key(DateTime d) => DateTime(d.year, d.month, d.day);
  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  Future<void> _editWorkingDays(
    BuildContext context,
    WidgetRef ref,
    DateTime month,
    int currentDays,
  ) async {
    final controller = TextEditingController(text: currentDays.toString());
    final db = ref.read(databaseProvider);
    final res = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Working Days for ${DateFormat('MMMM yyyy').format(month)}',
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Default is 22 working days per month. Adjust this if the month has holidays or custom workdays.',
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Working Days',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final val = int.tryParse(controller.text);
              if (val != null && val > 0 && val <= 31) {
                Navigator.pop(ctx, val);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (res != null) {
      await db.setWorkingDays(month.year, month.month, res);
    }
  }

  /// (background, text) per status, tuned for light and dark.
  (Color, Color)? _palette(DayStatus s, bool dark) => switch (s) {
    DayStatus.met =>
      dark
          ? (Colors.green.shade800, Colors.green.shade50)
          : (Colors.green.shade200, Colors.green.shade900),
    DayStatus.partial =>
      dark
          ? (Colors.amber.shade800, Colors.amber.shade50)
          : (Colors.amber.shade200, Colors.amber.shade900),
    DayStatus.short =>
      dark
          ? (Colors.red.shade800, Colors.red.shade50)
          : (Colors.red.shade200, Colors.red.shade900),
    DayStatus.missed =>
      dark
          ? (Colors.red.shade900.withValues(alpha: 0.35), Colors.red.shade200)
          : (Colors.red.shade50, Colors.red.shade400),
    DayStatus.inProgress =>
      dark
          ? (Colors.blue.shade800, Colors.blue.shade50)
          : (Colors.blue.shade200, Colors.blue.shade900),
    DayStatus.none => null,
  };

  Widget _legendChip(Color c, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 14,
        height: 14,
        decoration: BoxDecoration(
          color: c,
          borderRadius: BorderRadius.circular(4),
        ),
      ),
      const SizedBox(width: 4),
      Text(label, style: Theme.of(context).textTheme.labelSmall),
    ],
  );

  Widget _legend(bool dark, ColorScheme scheme) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    child: Wrap(
      spacing: 12,
      runSpacing: 6,
      children: [
        _legendChip(
          _palette(DayStatus.met, dark)!.$1,
          '${dailyTarget.inHours}h+',
        ),
        _legendChip(
          _palette(DayStatus.partial, dark)!.$1,
          '${partialThreshold.inHours}-${dailyTarget.inHours}h',
        ),
        _legendChip(
          _palette(DayStatus.short, dark)!.$1,
          'under ${partialThreshold.inHours}h',
        ),
        _legendChip(_palette(DayStatus.missed, dark)!.$1, 'missed'),
        _legendChip(_palette(DayStatus.inProgress, dark)!.$1, 'in progress'),
        _legendChip(
          dark
              ? scheme.tertiaryContainer.withValues(alpha: 0.25)
              : scheme.tertiaryContainer.withValues(alpha: 0.35),
          'weekend',
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    ref.watch(tickerProvider); // keeps open-session hours live
    final now = DateTime.now();
    final firstSession = ref.watch(firstSessionDateProvider).value;
    final firstDate = firstSession == null
        ? DateTime(now.year, now.month)
        : DateTime(firstSession.year, firstSession.month, firstSession.day);
    final lastDate = DateTime(now.year, now.month + 1, 0);
    DateTime clampDate(DateTime date) {
      if (date.isBefore(firstDate)) return firstDate;
      if (date.isAfter(lastDate)) return lastDate;
      return DateTime(date.year, date.month, date.day);
    }

    final focused = clampDate(_focused);
    final selected = clampDate(_selected);
    final monthKey = DateTime(focused.year, focused.month);
    final sessions =
        ref.watch(monthSessionsProvider(monthKey)).value ?? const <Session>[];

    final workingDays =
        ref.watch(monthWorkingDaysProvider(monthKey)).value ?? 22;
    final requiredMonthHours = dailyTarget * workingDays;

    final totals = dailyTotals(sessions, now);
    final openDays = {
      for (final s in sessions)
        if (s.clockOut == null) _key(s.clockIn),
    };
    final monthTotal = totalFor(sessions, now);
    final monthLeft = requiredMonthHours > monthTotal
        ? requiredMonthHours - monthTotal
        : Duration.zero;

    final daySessions = sessions
        .where((s) => _sameDay(s.clockIn, selected))
        .toList();

    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final cellShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );

    DayStatus statusOf(DateTime d) {
      final k = _key(d);
      return dayStatus(
        day: k,
        total: totals[k] ?? Duration.zero,
        now: now,
        inProgress: openDays.contains(k),
      );
    }

    Color fillFor(DateTime d) {
      final statusColor = _palette(statusOf(d), dark)?.$1;
      if (statusColor != null) return statusColor;
      if (d.weekday >= DateTime.saturday) {
        return dark
            ? scheme.tertiaryContainer.withValues(alpha: 0.25)
            : scheme.tertiaryContainer.withValues(alpha: 0.35);
      }
      return Colors.transparent;
    }

    Color textFor(DateTime d) {
      final statusTextColor = _palette(statusOf(d), dark)?.$2;
      if (statusTextColor != null) return statusTextColor;
      if (d.weekday >= DateTime.saturday) {
        return dark ? scheme.onTertiaryContainer : scheme.tertiary;
      }
      return scheme.onSurface;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Calendar View'),
        centerTitle: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.today),
            tooltip: 'Today',
            onPressed: () => setState(() {
              _focused = clampDate(DateTime.now());
              _selected = clampDate(DateTime.now());
            }),
          ),
          IconButton(
            icon: const Icon(Icons.download),
            tooltip: 'Export CSV',
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              try {
                final r = await exportCsv(ref.read(databaseProvider));
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      r == null
                          ? 'Nothing to export yet'
                          : 'Saved to ${r.displayPath}',
                    ),
                  ),
                );
              } catch (_) {
                messenger.showSnackBar(
                  const SnackBar(content: Text('Export failed')),
                );
              }
            },
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              Card(
                elevation: 0,
                color: scheme.surfaceContainerLow,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(
                    color: scheme.outlineVariant.withValues(alpha: 0.6),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: SizedBox(
                    height: 440,
                    child: CalendarCarousel<Duration>.month(
                      selectedDate: selected,
                      focusedDate: focused,
                      firstDayOfWeek: CalendarWeekday.monday,
                      header: const CalendarHeaderConfig(
                        enableDatePicker: true,
                      ),
                      layout: const CalendarLayoutConfig(
                        showOutsideDays: false,
                        dayAspectRatio: 0.8, // taller cells: number + hours
                        dayPadding: 2,
                      ),
                      theme: CalendarCarouselThemeData(
                        day: CalendarDayStyle(
                          shape: cellShape,
                          alignment: const Alignment(0, -0.35),
                        ),
                        weekend: CalendarDayStyle(
                          shape: cellShape,
                          alignment: const Alignment(0, -0.35),
                          backgroundColor: dark
                              ? scheme.tertiaryContainer.withValues(alpha: 0.25)
                              : scheme.tertiaryContainer.withValues(
                                  alpha: 0.35,
                                ),
                          textStyle: TextStyle(
                            color: dark
                                ? scheme.onTertiaryContainer
                                : scheme.tertiary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        today: CalendarDayStyle(
                          shape: cellShape,
                          backgroundColor: fillFor(now),
                          textStyle: TextStyle(
                            color: textFor(now),
                            fontWeight: FontWeight.w600,
                          ),
                          border: BorderSide(color: scheme.outline, width: 1.5),
                        ),
                        selected: CalendarDayStyle(
                          shape: cellShape,
                          backgroundColor: fillFor(selected),
                          textStyle: TextStyle(
                            color: textFor(selected),
                            fontWeight: FontWeight.w600,
                          ),
                          border: BorderSide(color: scheme.primary, width: 2.5),
                        ),
                      ),
                      // hours per day, passed to the calendar as the day's "event"
                      eventsForDate: (date) {
                        final t = totals[_key(date)];
                        return (t == null || t == Duration.zero)
                            ? const <Duration>[]
                            : <Duration>[t];
                      },
                      markerBuilder: (context, day) => Align(
                        alignment: Alignment.bottomCenter,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            formatHm(day.events.first),
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w600,
                              color: day.style.textStyle?.color,
                            ),
                          ),
                        ),
                      ),
                      // status color per day
                      dayStyleResolver: (context, day) {
                        if (day.date.isBefore(firstDate)) return null;
                        final status = statusOf(day.date);
                        final c = _palette(status, dark);
                        if (c == null) return null;
                        return CalendarDayStyle(
                          backgroundColor: c.$1,
                          textStyle: (day.style.textStyle ?? const TextStyle())
                              .copyWith(
                                color: c.$2,
                                fontWeight: FontWeight.w600,
                              ),
                        );
                      },
                      onDateSelected: (date, _) => setState(() {
                        _selected = clampDate(date);
                        _focused = clampDate(date);
                      }),
                      onPageChanged: (anchor) =>
                          setState(() => _focused = clampDate(anchor)),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              _legend(dark, scheme),
              const SizedBox(height: 12),
              Card(
                elevation: 0,
                color: scheme.primaryContainer.withValues(alpha: 0.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(
                    color: scheme.primary.withValues(alpha: 0.3),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.calendar_month_rounded,
                                color: scheme.primary,
                              ),
                              const SizedBox(width: 12),
                              Text(
                                'Month Progress',
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: scheme.onPrimaryContainer,
                                    ),
                              ),
                            ],
                          ),
                          Text(
                            '${formatHm(monthTotal)} / ${formatHm(requiredMonthHours)}',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: scheme.primary,
                                ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          InkWell(
                            onTap: () => _editWorkingDays(
                              context,
                              ref,
                              monthKey,
                              workingDays,
                            ),
                            borderRadius: BorderRadius.circular(10),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.edit_calendar,
                                    size: 14,
                                    color: scheme.primary,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '$workingDays working days target (Tap to edit)',
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(
                                          color: scheme.primary,
                                          fontWeight: FontWeight.bold,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Text(
                            monthLeft > Duration.zero
                                ? '${formatHm(monthLeft)} left'
                                : 'Target met! 🌟',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: monthLeft > Duration.zero
                                      ? scheme.secondary
                                      : Colors.green.shade700,
                                ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      DateFormat('EEEE, d MMM yyyy').format(selected),
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: DaySummaryRow(summary: daySummary(daySessions, now)),
              ),
              const SizedBox(height: 12),
              if (daySessions.isEmpty)
                Card(
                  elevation: 0,
                  color: scheme.surfaceContainerLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: scheme.outlineVariant.withValues(alpha: 0.6),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: Text(
                        'No sessions recorded for this day',
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                    ),
                  ),
                )
              else
                Card(
                  elevation: 0,
                  color: scheme.surfaceContainerLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(
                      color: scheme.outlineVariant.withValues(alpha: 0.6),
                    ),
                  ),
                  child: ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: daySessions.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final s = daySessions[i];
                      final out = s.clockOut == null
                          ? 'now'
                          : formatTime(s.clockOut!);
                      return ListTile(
                        leading: Icon(
                          s.clockOut == null
                              ? Icons.timelapse
                              : Icons.check_circle_outline,
                          color: s.clockOut == null
                              ? scheme.secondary
                              : scheme.primary,
                        ),
                        title: Text(
                          '${formatTime(s.clockIn)} → $out',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        trailing: Text(
                          formatHm(sessionDuration(s, now)),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        onTap: () => showSessionEditor(
                          context,
                          ref,
                          day: s.clockIn,
                          session: s,
                        ),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => showSessionEditor(context, ref, day: selected),
                icon: const Icon(Icons.add),
                label: const Text('Add session for this day'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
