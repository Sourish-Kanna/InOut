import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../data/app_database.dart';
import '../providers/providers.dart';
import '../theme/status_colors.dart';
import '../utils/time_utils.dart';

class StatsScreen extends ConsumerStatefulWidget {
  const StatsScreen({super.key});

  @override
  ConsumerState<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends ConsumerState<StatsScreen> {
  late DateTime _selectedMonth;
  late DateTime _selectedWeek;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedMonth = DateTime(now.year, now.month);
    _selectedWeek = weekStartOf(now);
  }

  static String _hm(Duration? d) => d == null ? '-' : formatHm(d);

  @override
  Widget build(BuildContext context) {
    ref.watch(tickerProvider); // keeps open session hours live
    final now = DateTime.now();
    final currentMonthKey = DateTime(now.year, now.month);
    final isCurrentMonth =
        _selectedMonth.year == now.year && _selectedMonth.month == now.month;
    final currentWeekKey = weekStartOf(now);
    final isCurrentWeek =
        _selectedWeek.year == currentWeekKey.year &&
        _selectedWeek.month == currentWeekKey.month &&
        _selectedWeek.day == currentWeekKey.day;

    final firstSession = ref.watch(firstSessionDateProvider).value;
    final sixMonthLimit = DateTime(now.year, now.month - 5);
    final earliestMonth = firstSession == null
        ? sixMonthLimit
        : DateTime(firstSession.year, firstSession.month);
    final monthLowerLimit = earliestMonth.isAfter(sixMonthLimit)
        ? earliestMonth
        : sixMonthLimit;
    final canMonthBack = _selectedMonth.isAfter(monthLowerLimit);
    final canMonthForward = _selectedMonth.isBefore(currentMonthKey);

    final sixWeekLimit = DateTime(
      currentWeekKey.year,
      currentWeekKey.month,
      currentWeekKey.day - 35,
    );
    final earliestWeek = firstSession == null
        ? sixWeekLimit
        : weekStartOf(firstSession);
    final weekLowerLimit = earliestWeek.isAfter(sixWeekLimit)
        ? earliestWeek
        : sixWeekLimit;
    final canWeekBack = _selectedWeek.isAfter(weekLowerLimit);
    final canWeekForward = _selectedWeek.isBefore(currentWeekKey);

    final dayMarks = ref.watch(dayMarksProvider).value ?? const <DayMark>[];
    final marksMap = {
      for (final m in dayMarks)
        DateTime(m.date.year, m.date.month, m.date.day): m.type,
    };

    final week =
        ref.watch(selectedWeekSessionsProvider(_selectedWeek)).value ??
        const <Session>[];
    final weekWithoutToday = excludeTodayStats(week, now);
    final selectedMonthSessions =
        ref.watch(monthSessionsProvider(_selectedMonth)).value ??
        const <Session>[];
    final monthWithoutToday = excludeTodayStats(selectedMonthSessions, now);
    final monthWorkedTotal = completedTotal(selectedMonthSessions, now);

    final monthOverride = ref
        .watch(monthWorkingDaysOverrideProvider(_selectedMonth))
        .value;
    final workingDays = ref.watch(monthWorkingDaysProvider(_selectedMonth));

    final weekStats = periodStats(weekWithoutToday, now);
    final monthStats = periodStats(monthWithoutToday, now);
    final monthWeeklyAvg = weeklyAverage(monthWithoutToday, now);

    final weekStart = _selectedWeek;
    final weekEnd = DateTime(
      weekStart.year,
      weekStart.month,
      weekStart.day + 6,
    );
    final rangeFmt = DateFormat('d MMM');
    final dayFmt = DateFormat('EEE, d MMM');
    final monthFmt = DateFormat('MMMM yyyy');
    final byDay = groupByDay(weekWithoutToday);

    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final status = Theme.of(context).extension<StatusColors>()!;
    final targetSettings = targetSettingsOrDefault(
      ref.watch(targetSettingsProvider).value,
    );
    final effectiveTarget = targetSettings.$1;
    final effectiveThreshold = targetSettings.$2;

    final requiredMonthHours = effectiveTarget * workingDays;
    final monthHoursLeft = requiredMonthHours > monthWorkedTotal
        ? requiredMonthHours - monthWorkedTotal
        : Duration.zero;

    final spanDiffStr = switch (monthStats.span.compareTo(requiredMonthHours)) {
      < 0 => '${formatHm(requiredMonthHours - monthStats.span)} left',
      > 0 => '+${formatHm(monthStats.span - requiredMonthHours)}',
      _ => 'Target met',
    };

    final remDays = remainingWorkingDays(
      now: now,
      override: monthOverride,
      markedDates: dayMarks.map((m) => m.date),
    );
    final paceResult = calculatePace(
      requiredHours: requiredMonthHours,
      workedHours: monthWorkedTotal,
      remainingDays: remDays,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics & Stats'),
        centerTitle: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: 'Stats Info',
            onPressed: () {
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Stats Guide'),
                  content: const Text(
                    'Swipe left/right on cards or use arrows to navigate past months and weeks. Stats automatically exclude today for complete historic accuracy. Working days are read-only here and can be changed from Calendar.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Got it'),
                    ),
                  ],
                ),
              );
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
              // Month Selector Header Card with Gesture Swipe
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragEnd: (details) {
                  final velocity = details.primaryVelocity ?? 0;
                  if (velocity > 250 && canMonthBack) {
                    setState(() {
                      _selectedMonth = DateTime(
                        _selectedMonth.year,
                        _selectedMonth.month - 1,
                      );
                    });
                  } else if (velocity < -250 && canMonthForward) {
                    setState(() {
                      _selectedMonth = DateTime(
                        _selectedMonth.year,
                        _selectedMonth.month + 1,
                      );
                    });
                  }
                },
                child: Card(
                  elevation: 0,
                  color: scheme.surfaceContainerHigh,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(
                      color: scheme.outlineVariant.withValues(alpha: 0.6),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        IconButton.filledTonal(
                          icon: const Icon(Icons.chevron_left),
                          tooltip: 'Previous month',
                          onPressed: canMonthBack
                              ? () {
                                  setState(() {
                                    _selectedMonth = DateTime(
                                      _selectedMonth.year,
                                      _selectedMonth.month - 1,
                                    );
                                  });
                                }
                              : null,
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              Text(
                                monthFmt.format(_selectedMonth),
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: scheme.tertiaryContainer,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.event_available,
                                          size: 12,
                                          color: scheme.onTertiaryContainer,
                                        ),
                                        const SizedBox(width: 3),
                                        Text(
                                          '$workingDays days',
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelSmall
                                              ?.copyWith(
                                                color:
                                                    scheme.onTertiaryContainer,
                                                fontWeight: FontWeight.bold,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        IconButton.filledTonal(
                          icon: const Icon(Icons.chevron_right),
                          tooltip: 'Next month',
                          onPressed: canMonthForward
                              ? () {
                                  setState(() {
                                    _selectedMonth = DateTime(
                                      _selectedMonth.year,
                                      _selectedMonth.month + 1,
                                    );
                                  });
                                }
                              : null,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Required vs Worked and Pace Card for Selected Month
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
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Monthly Target',
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: scheme.onSurfaceVariant,
                                ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: scheme.tertiaryContainer,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '$workingDays working days',
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    color: scheme.onTertiaryContainer,
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _StatMetricTile(
                            label: 'Required',
                            value: formatHm(requiredMonthHours),
                            icon: Icons.flag_outlined,
                          ),
                          Container(
                            height: 32,
                            width: 1,
                            color: scheme.outlineVariant,
                          ),
                          _StatMetricTile(
                            label: 'Worked',
                            value: formatHm(monthWorkedTotal),
                            icon: Icons.timer_outlined,
                          ),
                          Container(
                            height: 32,
                            width: 1,
                            color: scheme.outlineVariant,
                          ),
                          _StatMetricTile(
                            label: 'Left',
                            value: monthHoursLeft > Duration.zero
                                ? formatHm(monthHoursLeft)
                                : '0h 0m',
                            icon: Icons.hourglass_empty_outlined,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Divider(height: 1),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.timelapse_outlined,
                                size: 16,
                                color: scheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Span total',
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(color: scheme.onSurfaceVariant),
                              ),
                            ],
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              '${formatHm(monthStats.span)} ($spanDiffStr)',
                              textAlign: TextAlign.end,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: scheme.onSurface,
                                  ),
                            ),
                          ),
                        ],
                      ),
                      if (isCurrentMonth) ...[
                        const SizedBox(height: 12),
                        const Divider(height: 1),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Icon(
                              paceResult is PaceTargetMet
                                  ? Icons.check_circle
                                  : Icons.speed,
                              size: 16,
                              color: paceResult is PaceTargetMet
                                  ? status.met
                                  : scheme.primary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                switch (paceResult) {
                                  PaceTargetMet() => 'Target met',
                                  PaceShortNoDaysLeft(:final shortage) =>
                                    'Short by ${formatHm(shortage)}',
                                  PaceNeededPerDay(
                                    :final neededPerDay,
                                    :final remainingDays,
                                  ) =>
                                    'Needed per remaining working day: ${formatHm(neededPerDay)} ($remainingDays ${remainingDays == 1 ? 'day' : 'days'} left)',
                                },
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: paceResult is PaceTargetMet
                                          ? status.metText
                                          : scheme.onSurface,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // KPI Grid Overview for Selected Month with Swipe
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragEnd: (details) {
                  final velocity = details.primaryVelocity ?? 0;
                  if (velocity > 250 && canMonthBack) {
                    setState(() {
                      _selectedMonth = DateTime(
                        _selectedMonth.year,
                        _selectedMonth.month - 1,
                      );
                    });
                  } else if (velocity < -250 && canMonthForward) {
                    setState(() {
                      _selectedMonth = DateTime(
                        _selectedMonth.year,
                        _selectedMonth.month + 1,
                      );
                    });
                  }
                },
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _KpiCard(
                            icon: Icons.timer_rounded,
                            iconColor: scheme.primary,
                            badgeColor: scheme.primaryContainer,
                            label: 'Total Worked',
                            value: formatHm(monthWorkedTotal),
                            subtitle: '${monthStats.workedDays} active days',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _KpiCard(
                            icon: Icons.bolt_rounded,
                            iconColor: scheme.secondary,
                            badgeColor: scheme.secondaryContainer,
                            label: 'Monthly Average',
                            value: _hm(monthStats.avgPerWorkedDay),
                            subtitle: 'per active day',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _KpiCard(
                            icon: Icons.coffee_rounded,
                            iconColor: scheme.tertiary,
                            badgeColor: scheme.tertiaryContainer,
                            label: 'Out / Break Time',
                            value: formatHm(monthStats.outTime),
                            subtitle:
                                '${_hm(monthStats.avgOutPerWorkedDay)} avg / day',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _KpiCard(
                            icon: Icons.trending_up_rounded,
                            iconColor: scheme.primary,
                            badgeColor: scheme.primaryContainer,
                            label: 'Weekly Average',
                            value: _hm(monthWeeklyAvg.average),
                            subtitle: monthWeeklyAvg.weeks == 0
                                ? 'No data'
                                : 'Over ${monthWeeklyAvg.weeks} active wk${monthWeeklyAvg.weeks == 1 ? '' : 's'}',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Week Selector Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton.filledTonal(
                    icon: const Icon(Icons.chevron_left),
                    tooltip: 'Previous week',
                    onPressed: canWeekBack
                        ? () {
                            setState(() {
                              _selectedWeek = DateTime(
                                _selectedWeek.year,
                                _selectedWeek.month,
                                _selectedWeek.day - 7,
                              );
                            });
                          }
                        : null,
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          isCurrentWeek ? 'This Week' : 'Selected Week',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${rangeFmt.format(weekStart)} - ${rangeFmt.format(weekEnd)}',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  IconButton.filledTonal(
                    icon: const Icon(Icons.chevron_right),
                    tooltip: 'Next week',
                    onPressed: canWeekForward
                        ? () {
                            setState(() {
                              _selectedWeek = DateTime(
                                _selectedWeek.year,
                                _selectedWeek.month,
                                _selectedWeek.day + 7,
                              );
                            });
                          }
                        : null,
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Week Summary Cards with Swipe
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragEnd: (details) {
                  final velocity = details.primaryVelocity ?? 0;
                  if (velocity > 250 && canWeekBack) {
                    setState(() {
                      _selectedWeek = DateTime(
                        _selectedWeek.year,
                        _selectedWeek.month,
                        _selectedWeek.day - 7,
                      );
                    });
                  } else if (velocity < -250 && canWeekForward) {
                    setState(() {
                      _selectedWeek = DateTime(
                        _selectedWeek.year,
                        _selectedWeek.month,
                        _selectedWeek.day + 7,
                      );
                    });
                  }
                },
                child: Card(
                  elevation: 0,
                  color: scheme.surfaceContainerLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(
                      color: scheme.outlineVariant.withValues(alpha: 0.6),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _StatMetricTile(
                              label: 'Worked',
                              value: formatHm(weekStats.worked),
                              icon: Icons.timer_outlined,
                            ),
                            Container(
                              height: 32,
                              width: 1,
                              color: scheme.outlineVariant,
                            ),
                            _StatMetricTile(
                              label: 'Days Worked',
                              value: '${weekStats.workedDays}',
                              icon: Icons.event_available,
                            ),
                            Container(
                              height: 32,
                              width: 1,
                              color: scheme.outlineVariant,
                            ),
                            _StatMetricTile(
                              label: 'Out Time',
                              value: formatHm(weekStats.outTime),
                              icon: Icons.coffee_outlined,
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        const Divider(height: 1),
                        const SizedBox(height: 12),

                        // Day by day breakdown for this week
                        for (var i = 0; i < 7; i++) ...[
                          () {
                            final day = DateTime(
                              weekStart.year,
                              weekStart.month,
                              weekStart.day + i,
                            );
                            final dayKey = DateTime(
                              day.year,
                              day.month,
                              day.day,
                            );
                            final isWeekend = day.weekday >= DateTime.saturday;
                            final mark = marksMap[dayKey];
                            final list = byDay[dayKey] ?? const <Session>[];
                            final worked = totalFor(list, now);
                            final out = daySummary(list, now)?.outTime;
                            final progress =
                                (worked.inMinutes / effectiveTarget.inMinutes)
                                    .clamp(0.0, 1.0);

                            String workedText;
                            if (worked > Duration.zero) {
                              workedText = formatHm(worked);
                            } else if (mark != null) {
                              workedText = mark == DayMarkType.leave
                                  ? 'Leave'
                                  : 'Holiday';
                            } else if (isWeekend) {
                              workedText = 'Rest';
                            } else {
                              workedText = '-';
                            }

                            Color barColor;
                            Widget? targetIcon;
                            if (worked >= effectiveTarget) {
                              barColor = status.met;
                              targetIcon = Icon(
                                Icons.check_circle,
                                size: 14,
                                color: status.metText,
                              );
                            } else if (worked >= effectiveThreshold) {
                              barColor = status.partial;
                            } else if (worked > Duration.zero) {
                              barColor = status.short;
                            } else if (mark != null) {
                              barColor = status.off;
                            } else {
                              barColor = scheme.outlineVariant;
                            }

                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 105,
                                    child: Row(
                                      children: [
                                        if (targetIcon != null) ...[
                                          targetIcon,
                                          const SizedBox(width: 4),
                                        ],
                                        Expanded(
                                          child: Text(
                                            dayFmt.format(day),
                                            overflow: TextOverflow.ellipsis,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.copyWith(
                                                  fontWeight: isWeekend
                                                      ? FontWeight.bold
                                                      : FontWeight.w500,
                                                  color: isWeekend
                                                      ? (dark
                                                            ? scheme
                                                                  .onTertiaryContainer
                                                            : scheme.tertiary)
                                                      : scheme.onSurface,
                                                ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(6),
                                      child: LinearProgressIndicator(
                                        value: progress,
                                        minHeight: 10,
                                        backgroundColor: isWeekend
                                            ? (dark
                                                  ? scheme.tertiaryContainer
                                                        .withValues(alpha: 0.25)
                                                  : scheme.tertiaryContainer
                                                        .withValues(
                                                          alpha: 0.35,
                                                        ))
                                            : scheme.surfaceContainerHighest,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                              barColor,
                                            ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  SizedBox(
                                    width: 120,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          workedText,
                                          textAlign: TextAlign.end,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(
                                                fontWeight:
                                                    worked > Duration.zero
                                                    ? FontWeight.bold
                                                    : FontWeight.normal,
                                                color: worked > Duration.zero
                                                    ? scheme.onSurface
                                                    : scheme.onSurfaceVariant,
                                              ),
                                        ),
                                        if (out != null &&
                                            out > Duration.zero) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            'Out ${_hm(out)}',
                                            textAlign: TextAlign.end,
                                            style: Theme.of(context)
                                                .textTheme
                                                .labelSmall
                                                ?.copyWith(
                                                  color:
                                                      scheme.onSurfaceVariant,
                                                ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }(),
                        ],
                      ],
                    ),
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

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.icon,
    required this.iconColor,
    required this.badgeColor,
    required this.label,
    required this.value,
    this.subtitle,
  });

  final IconData icon;
  final Color iconColor;
  final Color badgeColor;
  final String label;
  final String value;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      color: theme.colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, size: 18, color: iconColor),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 2),
              Text(
                subtitle!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontSize: 11,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatMetricTile extends StatelessWidget {
  const _StatMetricTile({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(width: 4),
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
