import 'package:flutter_calendar_carousel/flutter_calendar_carousel.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../data/app_database.dart';
import '../providers/providers.dart';
import '../theme/status_colors.dart';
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
  // Tracks the visible month for the summaries below the calendar.
  DateTime _focused = DateTime.now();
  DateTime _selected = DateTime.now();

  // Only change this when the app explicitly requests navigation. Updating
  // focusedDate for every swipe can make the calendar replace its PageController
  // while that same page view is still scrolling.
  DateTime _calendarFocusRequest = DateTime.now();
  int _calendarNavigationRevision = 0;

  static DateTime _key(DateTime d) => DateTime(d.year, d.month, d.day);
  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  Future<void> _editTargets(BuildContext context, WidgetRef ref) async {
    final settings = await ref.read(databaseProvider).getAppSettings();
    final target = settings == null
        ? dailyTarget
        : Duration(minutes: settings.dailyTargetMinutes);
    final threshold = settings == null
        ? partialThreshold
        : Duration(minutes: settings.partialThresholdMinutes);
    final targetHours = TextEditingController(text: target.inHours.toString());
    final targetMinutes = TextEditingController(
      text: target.inMinutes.remainder(60).toString(),
    );
    final thresholdHours = TextEditingController(
      text: threshold.inHours.toString(),
    );
    final thresholdMinutes = TextEditingController(
      text: threshold.inMinutes.remainder(60).toString(),
    );

    if (!context.mounted) return;
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit targets'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Daily target'),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: targetHours,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Hours'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: targetMinutes,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Minutes'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text('Partial threshold'),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: thresholdHours,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Hours'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: thresholdMinutes,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Minutes'),
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result != true) return;

    final targetH = int.tryParse(targetHours.text) ?? -1;
    final targetM = int.tryParse(targetMinutes.text) ?? -1;
    final thresholdH = int.tryParse(thresholdHours.text) ?? -1;
    final thresholdM = int.tryParse(thresholdMinutes.text) ?? -1;
    final nextTarget = Duration(hours: targetH, minutes: targetM);
    final nextThreshold = Duration(hours: thresholdH, minutes: thresholdM);
    if (targetH < 0 ||
        targetM < 0 ||
        targetM > 59 ||
        thresholdH < 0 ||
        thresholdM < 0 ||
        thresholdM > 59 ||
        nextTarget <= Duration.zero ||
        nextThreshold <= Duration.zero ||
        nextThreshold >= nextTarget) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Enter positive times and keep partial below the daily target.',
          ),
        ),
      );
      return;
    }
    try {
      await ref
          .read(databaseProvider)
          .setAppSettings(
            dailyTarget: nextTarget,
            partialThreshold: nextThreshold,
          );
    } on SessionException catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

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

  (Color, Color)? _palette(DayStatus s, StatusColors status) => switch (s) {
    DayStatus.met => (status.met, status.metText),
    DayStatus.partial => (status.partial, status.partialText),
    DayStatus.short => (status.short, status.shortText),
    DayStatus.missed => (status.missed, status.missedText),
    DayStatus.inProgress => (status.inProgress, status.inProgressText),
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

  Widget _legend(
    bool dark,
    ColorScheme scheme,
    StatusColors status,
    Duration target,
    Duration threshold,
  ) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    child: Wrap(
      spacing: 12,
      runSpacing: 6,
      children: [
        _legendChip(
          _palette(DayStatus.met, status)!.$1,
          '${formatHm(target)}+',
        ),
        _legendChip(
          _palette(DayStatus.partial, status)!.$1,
          '${formatHm(threshold)}-${formatHm(target)}',
        ),
        _legendChip(
          _palette(DayStatus.short, status)!.$1,
          'under ${formatHm(threshold)}',
        ),
        _legendChip(_palette(DayStatus.missed, status)!.$1, 'missed'),
        _legendChip(_palette(DayStatus.inProgress, status)!.$1, 'in progress'),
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

    final visibleMonth = clampDate(_focused);
    final calendarFocus = clampDate(_calendarFocusRequest);
    final selected = clampDate(_selected);
    final monthKey = DateTime(visibleMonth.year, visibleMonth.month);
    final sessions =
        ref.watch(monthSessionsProvider(monthKey)).value ?? const <Session>[];

    final workingDays =
        ref.watch(monthWorkingDaysProvider(monthKey)).value ?? 22;
    final targetSettings =
        ref.watch(targetSettingsProvider).value ??
        (dailyTarget, partialThreshold);
    final effectiveTarget = targetSettings.$1;
    final effectiveThreshold = targetSettings.$2;
    final requiredMonthHours = effectiveTarget * workingDays;

    final totals = dailyTotals(sessions, now);
    final openDays = {
      for (final s in sessions)
        if (s.clockOut == null) _key(s.clockIn),
    };
    final monthTotal = totalFor(excludeTodayStats(sessions, now), now);
    final monthLeft = requiredMonthHours > monthTotal
        ? requiredMonthHours - monthTotal
        : Duration.zero;

    final daySessions = sessions
        .where((s) => _sameDay(s.clockIn, selected))
        .toList();

    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final status = Theme.of(context).extension<StatusColors>()!;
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
        target: effectiveTarget,
        threshold: effectiveThreshold,
      );
    }

    Color fillFor(DateTime d) {
      final statusColor = _palette(statusOf(d), status)?.$1;
      if (statusColor != null) return statusColor;
      if (d.weekday >= DateTime.saturday) {
        return dark
            ? scheme.tertiaryContainer.withValues(alpha: 0.25)
            : scheme.tertiaryContainer.withValues(alpha: 0.35);
      }
      return Colors.transparent;
    }

    Color textFor(DateTime d) {
      final statusTextColor = _palette(statusOf(d), status)?.$2;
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
          PopupMenuButton<String>(
            tooltip: 'Calendar options',
            icon: const Icon(Icons.more_vert),
            onSelected: (value) async {
              switch (value) {
                case 'today':
                  setState(() {
                    final today = clampDate(DateTime.now());
                    _focused = today;
                    _selected = today;
                    _calendarFocusRequest = today;
                    // Recreate the pager for an explicit Today request, even
                    // when today's date equals the original focus request.
                    _calendarNavigationRevision++;
                  });
                case 'export':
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
                case 'targets':
                  await _editTargets(context, ref);
                case 'working':
                  await _editWorkingDays(context, ref, monthKey, workingDays);
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'today',
                child: ListTile(
                  leading: Icon(Icons.today),
                  title: Text('Today'),
                ),
              ),
              PopupMenuItem(
                value: 'export',
                child: ListTile(
                  leading: Icon(Icons.download),
                  title: Text('Export CSV'),
                ),
              ),
              PopupMenuItem(
                value: 'targets',
                child: ListTile(
                  leading: Icon(Icons.tune),
                  title: Text('Edit Targets'),
                ),
              ),
              PopupMenuItem(
                value: 'working',
                child: ListTile(
                  leading: Icon(Icons.edit_calendar),
                  title: Text('Edit Working Days'),
                ),
              ),
            ],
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
                      key: ValueKey(_calendarNavigationRevision),
                      selectedDate: selected,
                      focusedDate: calendarFocus,
                      paging: const CalendarPagingConfig(
                        axis: Axis.horizontal,
                      ),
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
                        final dayStatusValue = statusOf(day.date);
                        final c = _palette(dayStatusValue, status);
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
                      onDateSelected: (date, _) {
                        final selectedDate = clampDate(date);
                        setState(() {
                          _selected = selectedDate;
                          _focused = DateTime(
                            selectedDate.year,
                            selectedDate.month,
                          );
                        });
                      },
                      onPageChanged: (anchor) {
                        // Keep the visible-month state separate from the
                        // controlled focus request passed to the pager.
                        final monthAnchor = DateTime(anchor.year, anchor.month);
                        if (_focused.year == monthAnchor.year &&
                            _focused.month == monthAnchor.month) {
                          return;
                        }
                        setState(() => _focused = monthAnchor);
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              _legend(
                dark,
                scheme,
                status,
                effectiveTarget,
                effectiveThreshold,
              ),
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
                                size: 14,
                                color: scheme.onPrimaryContainer.withValues(
                                  alpha: 0.7,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Month',
                                style: Theme.of(context).textTheme.labelSmall
                                    ?.copyWith(
                                      color: scheme.onPrimaryContainer
                                          .withValues(alpha: 0.75),
                                    ),
                              ),
                            ],
                          ),
                          Text(
                            '${formatHm(monthTotal)} / ${formatHm(requiredMonthHours)}',
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: scheme.primary,
                                  height: 1.1,
                                ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.event_available,
                                size: 14,
                                color: scheme.primary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '$workingDays working days',
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: scheme.primary,
                                      fontWeight: FontWeight.bold,
                                    ),
                              ),
                            ],
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (monthLeft == Duration.zero)
                                Padding(
                                  padding: const EdgeInsets.only(right: 4),
                                  child: Icon(
                                    Icons.check_circle,
                                    size: 16,
                                    color: status.met,
                                  ),
                                ),
                              Text(
                                monthLeft > Duration.zero
                                    ? '${formatHm(monthLeft)} left'
                                    : 'Target met',
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: monthLeft > Duration.zero
                                          ? scheme.secondary
                                          : status.metText,
                                    ),
                              ),
                            ],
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
                        title: Row(
                          children: [
                            Text(
                              formatTime(s.clockIn),
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
                              child: Icon(
                                Icons.arrow_right_alt,
                                size: 18,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                out,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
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
