import 'package:flutter/foundation.dart' show ValueListenable, ValueNotifier;
import 'package:flutter_calendar_carousel/flutter_calendar_carousel.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../data/app_database.dart';
import '../providers/providers.dart';
import '../theme/status_colors.dart';
import '../utils/csv_export.dart';
import '../utils/reminders.dart';
import '../utils/time_utils.dart';
import '../widgets/day_summary.dart';
import '../widgets/session_editor.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  final ValueNotifier<DateTime> _visibleMonth = ValueNotifier(
    DateTime(DateTime.now().year, DateTime.now().month),
  );
  DateTime _selected = DateTime.now();

  // Only change this when the app explicitly requests navigation. Updating
  // focusedDate for every swipe can make the calendar replace its PageController
  // while that same page view is still scrolling.
  DateTime _calendarFocusRequest = DateTime.now();
  int _calendarNavigationRevision = 0;

  @override
  void dispose() {
    _visibleMonth.dispose();
    super.dispose();
  }

  static DateTime _key(DateTime d) => DateTime(d.year, d.month, d.day);
  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  Future<void> _editTargets(BuildContext context, WidgetRef ref) async {
    final settings = await ref.read(databaseProvider).getAppSettings();
    final (target, threshold) = targetSettingsFor(settings);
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

    try {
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
    } finally {
      targetHours.dispose();
      targetMinutes.dispose();
      thresholdHours.dispose();
      thresholdMinutes.dispose();
    }
  }

  Future<void> _editWorkingDays(
    BuildContext context,
    WidgetRef ref,
    DateTime month,
  ) async {
    final db = ref.read(databaseProvider);
    final override = await db.getWorkingDays(month.year, month.month);
    final dayMarks = await db.getAllDayMarks();
    final computedDefault = computeWorkingDays(
      year: month.year,
      month: month.month,
      markedDates: dayMarks.map((m) => m.date),
    );
    final initialValue = override ?? computedDefault;
    final controller = TextEditingController(text: initialValue.toString());
    try {
      if (!context.mounted) return;
      final res = await showDialog<int>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(
            'Working Days for ${DateFormat('MMMM yyyy').format(month)}',
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Computed default for ${DateFormat('MMMM yyyy').format(month)} is $computedDefault working days (Mon-Fri minus marked weekdays). Adjust this if you want a custom override.',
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
              onPressed: () => Navigator.pop(ctx, -1),
              child: const Text('Reset to Default'),
            ),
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
        if (res == -1) {
          await db.deleteWorkingDays(month.year, month.month);
        } else {
          await db.setWorkingDays(month.year, month.month, res);
        }
      }
    } finally {
      controller.dispose();
    }
  }

  (Color, Color)? _palette(DayStatus s, StatusColors status) => switch (s) {
    DayStatus.met => (status.met, status.metText),
    DayStatus.partial => (status.partial, status.partialText),
    DayStatus.short => (status.short, status.shortText),
    DayStatus.missed => (status.missed, status.missedText),
    DayStatus.inProgress => (status.inProgress, status.inProgressText),
    DayStatus.off => (status.off, status.offText),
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
        _legendChip(_palette(DayStatus.off, status)!.$1, 'off'),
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
    final firstSessionState = ref.watch(firstSessionDateProvider);
    final allSessionsState = ref.watch(allSessionsProvider);
    final dayMarksState = ref.watch(dayMarksProvider);
    final dayMarks = dayMarksState.value ?? const <DayMark>[];
    final marksMap = {for (final m in dayMarks) _key(m.date): m.type};

    final hasCalendarData =
        firstSessionState.hasValue && allSessionsState.hasValue;
    final firstSession = firstSessionState.hasValue
        ? firstSessionState.value
        : null;
    final firstDate = firstSessionState.hasValue
        ? firstSession == null
              ? DateTime(now.year, now.month)
              : DateTime(
                  firstSession.year,
                  firstSession.month,
                  firstSession.day,
                )
        : null;
    final lastDate = firstSessionState.hasValue
        ? DateTime(now.year, now.month + 1, 0)
        : null;
    DateTime clampDate(DateTime date) {
      final normalized = DateTime(date.year, date.month, date.day);
      final minimumDate = firstDate;
      final maximumDate = lastDate;
      if (minimumDate == null || maximumDate == null) return normalized;
      if (normalized.isBefore(minimumDate)) return minimumDate;
      if (normalized.isAfter(maximumDate)) return maximumDate;
      return normalized;
    }

    final calendarFocus = clampDate(_calendarFocusRequest);
    final selected = clampDate(_selected);
    final sessions = allSessionsState.value ?? const <Session>[];
    final targetSettings = targetSettingsOrDefault(
      ref.watch(targetSettingsProvider).value,
    );
    final effectiveTarget = targetSettings.$1;
    final effectiveThreshold = targetSettings.$2;

    final totals = dailyTotals(sessions, now);
    final openDays = {
      for (final s in sessions)
        if (s.clockOut == null) _key(s.clockIn),
    };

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
        inProgress: openDays.contains(k) && _sameDay(k, now),
        target: effectiveTarget,
        threshold: effectiveThreshold,
        isMarked: marksMap.containsKey(k),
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
                    _visibleMonth.value = DateTime(today.year, today.month);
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
                  final month = _visibleMonth.value;
                  await _editWorkingDays(
                    context,
                    ref,
                    DateTime(month.year, month.month),
                  );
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
                    child: hasCalendarData
                        ? CalendarCarousel<Duration>.month(
                            key: ValueKey(_calendarNavigationRevision),
                            selectedDate: selected,
                            focusedDate: calendarFocus,
                            firstDate: firstDate!,
                            lastDate: lastDate!,
                            paging: const CalendarPagingConfig(
                              axis: Axis.horizontal,
                            ),
                            firstDayOfWeek: CalendarWeekday.monday,
                            header: const CalendarHeaderConfig(
                              enableDatePicker: false,
                            ),
                            layout: const CalendarLayoutConfig(
                              fixedSixWeeks: true,
                              showOutsideDays: false,
                              dayAspectRatio: 0.8,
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
                                    ? scheme.tertiaryContainer.withValues(
                                        alpha: 0.25,
                                      )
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
                                border: BorderSide(
                                  color: scheme.outline,
                                  width: 1.5,
                                ),
                              ),
                              selected: CalendarDayStyle(
                                shape: cellShape,
                                backgroundColor: fillFor(selected),
                                textStyle: TextStyle(
                                  color: textFor(selected),
                                  fontWeight: FontWeight.w600,
                                ),
                                border: BorderSide(
                                  color: scheme.primary,
                                  width: 2.5,
                                ),
                              ),
                            ),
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
                            dayStyleResolver: (context, day) {
                              if (day.date.isBefore(firstDate)) return null;
                              final dayStatusValue = statusOf(day.date);
                              final c = _palette(dayStatusValue, status);
                              if (c == null) return null;
                              return CalendarDayStyle(
                                backgroundColor: c.$1,
                                textStyle:
                                    (day.style.textStyle ?? const TextStyle())
                                        .copyWith(
                                          color: c.$2,
                                          fontWeight: FontWeight.w600,
                                        ),
                              );
                            },
                            onDateSelected: (date, _) {
                              final selectedDate = clampDate(date);
                              final month = DateTime(
                                selectedDate.year,
                                selectedDate.month,
                              );
                              if (_visibleMonth.value.year != month.year ||
                                  _visibleMonth.value.month != month.month) {
                                _visibleMonth.value = month;
                              }
                              setState(() => _selected = selectedDate);
                            },
                            onPageChanged: (anchor) {
                              final monthAnchor = DateTime(
                                anchor.year,
                                anchor.month,
                              );
                              if (_visibleMonth.value.year !=
                                      monthAnchor.year ||
                                  _visibleMonth.value.month !=
                                      monthAnchor.month) {
                                _visibleMonth.value = monthAnchor;
                              }
                            },
                          )
                        : const Center(child: CircularProgressIndicator()),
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
              _MonthProgress(
                visibleMonth: _visibleMonth,
                sessions: sessions,
                now: now,
                dailyTarget: effectiveTarget,
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              DateFormat('EEEE, d MMM yyyy').format(selected),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ),
                          if (marksMap.containsKey(_key(selected))) ...[
                            const SizedBox(width: 8),
                            Chip(
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              labelStyle: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(fontWeight: FontWeight.bold),
                              label: Text(
                                marksMap[_key(selected)] == DayMarkType.leave
                                    ? 'Leave'
                                    : 'Holiday',
                              ),
                              avatar: Icon(
                                marksMap[_key(selected)] == DayMarkType.leave
                                    ? Icons.beach_access
                                    : Icons.event,
                                size: 14,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    PopupMenuButton<String>(
                      tooltip: 'Mark day',
                      icon: const Icon(Icons.bookmark_add_outlined),
                      onSelected: (action) async {
                        final db = ref.read(databaseProvider);
                        if (action == 'leave') {
                          await db.setDayMark(selected, DayMarkType.leave);
                        } else if (action == 'holiday') {
                          await db.setDayMark(selected, DayMarkType.holiday);
                        } else if (action == 'clear') {
                          await db.clearDayMark(selected);
                        }
                        await updateReminders(db);
                      },
                      itemBuilder: (context) => [
                        PopupMenuItem(
                          value: 'leave',
                          child: ListTile(
                            leading: const Icon(Icons.beach_access),
                            title: Text(
                              marksMap[_key(selected)] == DayMarkType.leave
                                  ? 'Leave (Active)'
                                  : 'Mark as Leave',
                            ),
                          ),
                        ),
                        PopupMenuItem(
                          value: 'holiday',
                          child: ListTile(
                            leading: const Icon(Icons.event),
                            title: Text(
                              marksMap[_key(selected)] == DayMarkType.holiday
                                  ? 'Holiday (Active)'
                                  : 'Mark as Holiday',
                            ),
                          ),
                        ),
                        if (marksMap.containsKey(_key(selected)))
                          const PopupMenuItem(
                            value: 'clear',
                            child: ListTile(
                              leading: Icon(Icons.clear),
                              title: Text('Clear mark'),
                            ),
                          ),
                      ],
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

class _MonthProgress extends StatelessWidget {
  const _MonthProgress({
    required this.visibleMonth,
    required this.sessions,
    required this.now,
    required this.dailyTarget,
  });

  final ValueListenable<DateTime> visibleMonth;
  final List<Session> sessions;
  final DateTime now;
  final Duration dailyTarget;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<DateTime>(
      valueListenable: visibleMonth,
      builder: (context, month, _) => Consumer(
        builder: (context, ref, _) {
          final monthKey = DateTime(month.year, month.month);
          final monthSessions = sessions
              .where(
                (session) =>
                    session.clockIn.year == month.year &&
                    session.clockIn.month == month.month,
              )
              .toList(growable: false);
          final workingDays = ref.watch(monthWorkingDaysProvider(monthKey));
          final monthTotal = completedTotal(monthSessions, now);
          final requiredMonthHours = dailyTarget * workingDays;
          final monthLeft = requiredMonthHours > monthTotal
              ? requiredMonthHours - monthTotal
              : Duration.zero;
          final scheme = Theme.of(context).colorScheme;
          final status = Theme.of(context).extension<StatusColors>()!;

          return Card(
            elevation: 0,
            color: scheme.primaryContainer.withValues(alpha: 0.5),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: scheme.primary.withValues(alpha: 0.3)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(
                    '${formatHm(monthTotal)} / ${formatHm(requiredMonthHours)}',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: scheme.primary,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 8,
                    runSpacing: 4,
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
          );
        },
      ),
    );
  }
}
