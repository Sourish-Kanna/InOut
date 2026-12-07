import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../data/app_database.dart';
import '../providers/providers.dart';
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
  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    ref.watch(tickerProvider); // keeps open session hours live
    final now = DateTime.now();
    final currentMonthKey = DateTime(now.year, now.month);
    final currentWeekKey = weekStartOf(now);
    final isCurrentMonth =
        _selectedMonth.year == now.year && _selectedMonth.month == now.month;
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

    final week =
        ref.watch(selectedWeekSessionsProvider(_selectedWeek)).value ??
        const <Session>[];
    final weekWithoutToday = excludeTodayStats(week, now);
    final selectedMonthSessions =
        ref.watch(monthSessionsProvider(_selectedMonth)).value ??
        const <Session>[];
    final monthWithoutToday = excludeTodayStats(selectedMonthSessions, now);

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

    return Scaffold(
      appBar: AppBar(title: const Text('Stats'), centerTitle: false),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              // Month Selector Header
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
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: scheme.outlineVariant.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        IconButton(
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
                              const SizedBox(height: 2),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: isCurrentMonth
                                      ? scheme.primaryContainer
                                      : scheme.secondaryContainer,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  isCurrentMonth
                                      ? 'Current Month'
                                      : 'Selected Month',
                                  style: Theme.of(context).textTheme.labelSmall
                                      ?.copyWith(
                                        color: isCurrentMonth
                                            ? scheme.onPrimaryContainer
                                            : scheme.onSecondaryContainer,
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!isCurrentMonth)
                          IconButton(
                            icon: const Icon(Icons.today),
                            tooltip: 'Current month',
                            onPressed: () {
                              setState(() {
                                _selectedMonth = currentMonthKey;
                              });
                            },
                          ),
                        IconButton(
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
              const SizedBox(height: 16),

              // KPI Grid Overview for Selected Month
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
                            icon: Icons.access_time_filled,
                            iconColor: scheme.primary,
                            label: 'Total Worked',
                            value: formatHm(monthStats.worked),
                            subtitle: '${monthStats.workedDays} days worked',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _KpiCard(
                            icon: Icons.speed,
                            iconColor: scheme.secondary,
                            label: 'Daily Average',
                            value: _hm(monthStats.avgPerWorkedDay),
                            subtitle: 'per worked day',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _KpiCard(
                            icon: Icons.free_breakfast,
                            iconColor: scheme.tertiary,
                            label: 'Out / Break Time',
                            value: formatHm(monthStats.outTime),
                            subtitle:
                                '${_hm(monthStats.avgOutPerWorkedDay)} avg / day',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _KpiCard(
                            icon: Icons.calendar_view_week,
                            iconColor: Colors.blue.shade600,
                            label: 'Weekly Avg',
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
              const SizedBox(height: 20),

              // This Week Section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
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
                        Text(
                          '${rangeFmt.format(weekStart)} - ${rangeFmt.format(weekEnd)}',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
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

              // Week Summary Cards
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
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: scheme.outlineVariant.withValues(alpha: 0.5),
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
                            if (_sameDay(day, now)) {
                              return const SizedBox.shrink();
                            }
                            final isWeekend = day.weekday >= DateTime.saturday;
                            final list = byDay[day] ?? const <Session>[];
                            final worked = totalFor(list, now);
                            final out = daySummary(list, now)?.outTime;
                            final progress =
                                (worked.inMinutes / dailyTarget.inMinutes)
                                    .clamp(0.0, 1.0);

                            Color barColor;
                            if (worked >= dailyTarget) {
                              barColor = Colors.green.shade600;
                            } else if (worked >= partialThreshold) {
                              barColor = Colors.amber.shade700;
                            } else if (worked > Duration.zero) {
                              barColor = scheme.primary;
                            } else {
                              barColor = scheme.outlineVariant;
                            }

                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 85,
                                    child: Row(
                                      children: [
                                        Text(
                                          dayFmt.format(day),
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(
                                                fontWeight: isWeekend
                                                    ? FontWeight.bold
                                                    : FontWeight.normal,
                                                color: isWeekend
                                                    ? (dark
                                                          ? scheme
                                                                .onTertiaryContainer
                                                          : scheme.tertiary)
                                                    : scheme.onSurface,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(4),
                                      child: LinearProgressIndicator(
                                        value: progress,
                                        minHeight: 8,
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
                                    child: Text(
                                      worked > Duration.zero
                                          ? '${formatHm(worked)}${out != null && out > Duration.zero ? ' (out ${_hm(out)})' : ''}'
                                          : (isWeekend ? 'Rest' : '-'),
                                      textAlign: TextAlign.end,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            fontWeight: worked > Duration.zero
                                                ? FontWeight.w600
                                                : FontWeight.normal,
                                            color: worked > Duration.zero
                                                ? scheme.onSurface
                                                : scheme.onSurfaceVariant,
                                          ),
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
    required this.label,
    required this.value,
    this.subtitle,
  });

  final IconData icon;
  final Color iconColor;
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
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 16, color: iconColor),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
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
