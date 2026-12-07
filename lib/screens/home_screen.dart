import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_out/utils/reminders.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:percent_indicator/percent_indicator.dart';

import '../data/app_database.dart';
import '../providers/providers.dart';
import '../utils/time_utils.dart';
import '../widgets/day_summary.dart';
import '../widgets/session_editor.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(tickerProvider); // rebuilds every 30s so live hours update
    final now = DateTime.now();
    final db = ref.read(databaseProvider);
    final open = ref.watch(openSessionProvider).value;
    final sessions =
        ref.watch(todaySessionsProvider).value ?? const <Session>[];

    final isIn = open != null;
    final total = totalFor(sessions, now);
    final todayStart = DateTime(now.year, now.month, now.day);
    final staleOpen = open != null && open.clockIn.isBefore(todayStart);
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;

    final progress = (total.inMinutes / dailyTarget.inMinutes)
        .clamp(0.0, 1.0)
        .toDouble();
    final remaining = dailyTarget - total;

    return Scaffold(
      appBar: AppBar(
        title: const Text('InOut Tracker'),
        centerTitle: false,
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Chip(
              avatar: Icon(
                isIn ? Icons.fiber_manual_record : Icons.radio_button_unchecked,
                size: 14,
                color: isIn ? Colors.green : scheme.outline,
              ),
              label: Text(
                isIn ? 'Clocked In' : 'Clocked Out',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: isIn ? Colors.green.shade700 : scheme.onSurfaceVariant,
                ),
              ),
              backgroundColor: isIn
                  ? Colors.green.withValues(alpha: 0.15)
                  : scheme.surfaceContainerHighest,
              side: BorderSide.none,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (staleOpen)
                    Card(
                      color: scheme.errorContainer,
                      child: ListTile(
                        leading: const Icon(Icons.warning_amber),
                        title: const Text(
                          'Still clocked in from an earlier day',
                        ),
                        subtitle: Text(
                          'Since ${formatTime(open.clockIn)} on '
                          '${open.clockIn.day}/${open.clockIn.month}',
                        ),
                      ),
                    ),
                  if (progress >= 1.0)
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.green.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.green.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Text('🎉', style: TextStyle(fontSize: 20)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Daily target of 9h successfully reached!',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: dark
                                    ? Colors.green.shade200
                                    : Colors.green.shade800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  Card(
                    color: scheme.surfaceContainerLow,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(
                        color: scheme.outlineVariant.withValues(alpha: 0.6),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: Column(
                        children: [
                          Text(
                            DateFormat('EEEE, d MMM').format(now),
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 16),
                          CircularPercentIndicator(
                            radius: 85, // 170 px wide
                            lineWidth: 12,
                            percent: progress, // 0.0 to 1.0, already clamped
                            animation: true,
                            animateFromLastPercent: true,
                            animationDuration: 600,
                            circularStrokeCap: CircularStrokeCap.round,
                            backgroundColor: scheme.surfaceContainerHighest,
                            progressColor: progress >= 1
                                ? Colors.green
                                : scheme.secondary,
                            center: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  formatHm(total),
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineMedium
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  remaining > Duration.zero
                                      ? '${formatHm(remaining)} left'
                                      : 'Target met 🌟',
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: progress >= 1
                                            ? Colors.green.shade700
                                            : scheme.onSurfaceVariant,
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: DaySummaryRow(
                              summary: daySummary(sessions, now),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () async {
                      try {
                        isIn ? await db.punchOut() : await db.punchIn();
                      } on StaleSessionException catch (e) {
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context)
                            .showSnackBar(SnackBar(content: Text(e.message)));
                        showSessionEditor(
                          context,
                          ref,
                          day: open!.clockIn,
                          session: open,
                        );
                      } on SessionException catch (e) {
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context)
                            .showSnackBar(SnackBar(content: Text(e.message)));
                      }
                    },
                    icon: Icon(isIn ? Icons.logout : Icons.login),
                    label: Text(isIn ? 'Clock Out' : 'Clock In'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(60),
                      textStyle: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      backgroundColor: isIn ? scheme.secondary : scheme.primary,
                      foregroundColor: isIn
                          ? scheme.onSecondary
                          : scheme.onPrimary,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Today\'s Sessions',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: sessions.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.timer_off_outlined,
                                  size: 40,
                                  color: scheme.outline,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'No sessions recorded today',
                                  style: TextStyle(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : Card(
                            elevation: 0,
                            color: scheme.surfaceContainerLow,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                              side: BorderSide(
                                color: scheme.outlineVariant.withValues(
                                  alpha: 0.6,
                                ),
                              ),
                            ),
                            child: ListView.separated(
                              shrinkWrap: true,
                              physics: const AlwaysScrollableScrollPhysics(),
                              itemCount: sessions.length,
                              separatorBuilder: (_, _) =>
                                  const Divider(height: 1),
                              itemBuilder: (_, i) {
                                final s = sessions[i];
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
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  trailing: Text(
                                    formatHm(sessionDuration(s, now)),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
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
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      floatingActionButton: kDebugMode
          ? FloatingActionButton(
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                await showTestNotification();
                messenger.showSnackBar(
                  const SnackBar(
                    content: Text('Test notification triggered'),
                    duration: Duration(seconds: 2),
                  ),
                );
              },
              tooltip: 'Test Notification',
              child: const Icon(Icons.notifications_active),
            )
          : null,
    );
  }
}
