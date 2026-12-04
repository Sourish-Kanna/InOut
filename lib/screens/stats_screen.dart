import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../data/app_database.dart';
import '../providers/providers.dart';
import '../utils/time_utils.dart';

class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  static String _hm(Duration? d) => d == null ? '-' : formatHm(d);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(tickerProvider); // keeps an open session's hours live
    final now = DateTime.now();
    final today = ref.watch(todayProvider);

    final week = ref.watch(weekSessionsProvider).value ?? const <Session>[];
    final previous =
        ref.watch(previousWeeksSessionsProvider).value ?? const <Session>[];
    final month =
        ref
            .watch(monthSessionsProvider(DateTime(today.year, today.month)))
            .value ??
        const <Session>[];

    final weekStats = periodStats(week, now);
    final monthStats = periodStats(month, now);
    final avg = weeklyAverage(previous, now);

    final weekStart = weekStartOf(today);
    final weekEnd = DateTime(
      weekStart.year,
      weekStart.month,
      weekStart.day + 6,
    );
    final rangeFmt = DateFormat('d MMM');
    final dayFmt = DateFormat('EEE d');
    final byDay = groupByDay(week);

    final dayRows = <(String, String)>[];
    for (var i = 0; i < 7; i++) {
      final day = DateTime(weekStart.year, weekStart.month, weekStart.day + i);
      final list = byDay[day];
      if (list == null) {
        dayRows.add((dayFmt.format(day), '-'));
        continue;
      }
      final worked = totalFor(list, now);
      final out = daySummary(list, now)?.outTime;
      dayRows.add((
        dayFmt.format(day),
        '${formatHm(worked)}  ·  out ${_hm(out)}',
      ));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Stats')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 16),
        children: [
          _StatCard(
            title: 'This week',
            subtitle:
                '${rangeFmt.format(weekStart)} - ${rangeFmt.format(weekEnd)}',
            rows: [
              ('Total', formatHm(weekStats.worked)),
              ('Days worked', '${weekStats.workedDays}'),
              ('Out time', formatHm(weekStats.outTime)),
            ],
          ),
          _StatCard(title: 'This week by day', rows: dayRows),
          _StatCard(
            title: 'This month',
            subtitle: DateFormat('MMMM yyyy').format(today),
            rows: [
              ('Total', formatHm(monthStats.worked)),
              ('Days worked', '${monthStats.workedDays}'),
              ('Avg / worked day', _hm(monthStats.avgPerWorkedDay)),
              ('Out time', formatHm(monthStats.outTime)),
              ('Avg out / worked day', _hm(monthStats.avgOutPerWorkedDay)),
            ],
          ),
          _StatCard(
            title: 'Weekly average',
            subtitle: avg.weeks == 0
                ? 'No completed weeks yet'
                : 'Last ${avg.weeks} completed week${avg.weeks == 1 ? '' : 's'} with hours',
            rows: [('Avg / week', _hm(avg.average))],
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.title, this.subtitle, required this.rows});

  final String title;
  final String? subtitle;
  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: t.titleMedium),
            if (subtitle != null) Text(subtitle!, style: t.bodySmall),
            const SizedBox(height: 8),
            for (final r in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(r.$1),
                    Text(r.$2, style: t.titleSmall),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
