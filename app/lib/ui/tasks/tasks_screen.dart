import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/auth_controller.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../../tasks/task.dart';
import '../../work/work_master.dart';
import '../app_menu.dart';
import '../home_screen.dart';
import '../main_navigation.dart';
import '../messages.dart';
import '../plots/plots_screen.dart';
import '../products/product_texts.dart';
import '../work/live_work_banner.dart';
import '../work/work_session_texts.dart';
import 'task_texts.dart';

/// Tasks with their progress, open ones first (docs/SPEC.md §4, ADR-032).
class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({super.key});

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen> {
  var _showFinished = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final services = ref.watch(servicesProvider);
    final isAdmin = services?.session.isAdmin ?? false;
    final tasks = ref.watch(tasksProvider);
    final progress = ref.watch(taskProgressProvider);
    bool finished(TaskInfo t) => switch (progress[t.id]?.status) {
      TaskStatus.done || TaskStatus.cancelled => true,
      _ => false,
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navWork),
        bottom: const WorkAreaSwitch(tasks: true),
        actions: [
          if (services?.scheduler != null)
            IconButton(
              tooltip: l10n.syncNow,
              icon: const Icon(Icons.sync),
              onPressed: () => unawaited(services!.scheduler!.runNow()),
            ),
          const AppMenu(),
        ],
      ),
      body: Column(
        children: [
          if (services?.sync != null) const SyncStatusBar(),
          const LiveWorkBanner(),
          Expanded(
            child: switch (tasks) {
              AsyncError(:final error) => Center(child: Text(errorText(l10n, error))),
              AsyncData(:final value) => () {
                final open = [
                  for (final t in value)
                    if (!finished(t)) t,
                ];
                final done = [
                  for (final t in value)
                    if (finished(t)) t,
                ];
                if (value.isEmpty) return Center(child: Text(l10n.tasksEmpty));
                return ListView(
                  children: [
                    for (final t in open) _TaskTile(task: t),
                    if (open.isEmpty)
                      Padding(padding: const EdgeInsets.all(16), child: Text(l10n.tasksAllDone)),
                    if (done.isNotEmpty)
                      SwitchListTile(
                        value: _showFinished,
                        title: Text(l10n.tasksShowFinished(done.length)),
                        onChanged: (v) => setState(() => _showFinished = v),
                      ),
                    if (_showFinished)
                      for (final t in done) _TaskTile(task: t),
                    const SizedBox(height: 80),
                  ],
                );
              }(),
              _ => const Center(child: CircularProgressIndicator()),
            },
          ),
        ],
      ),
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/tasks/new'),
              icon: const Icon(Icons.add_task),
              label: Text(l10n.taskAdd),
            )
          : null,
      bottomNavigationBar: const MainNavigation(current: MainTab.work),
    );
  }
}

class _TaskTile extends ConsumerWidget {
  const _TaskTile({required this.task});

  final TaskInfo task;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final language = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final types = ref.watch(workTypesProvider).value ?? const <WorkTypeInfo>[];
    final plots = {for (final p in ref.watch(plotsProvider).value ?? const <PlotInfo>[]) p.id: p};
    final names = ref.watch(personNamesProvider).value ?? const <String, String>{};
    final p = ref.watch(taskProgressProvider)[task.id];
    final status = p?.status ?? TaskStatus.open;
    final due = task.dueDate;
    final overdue =
        due != null &&
        status != TaskStatus.done &&
        status != TaskStatus.cancelled &&
        due.isBefore(berlinToday());
    final plotNames = [for (final id in task.plotIds) plots[id]?.name ?? l10n.sprayUnknown];

    return ListTile(
      leading: Icon(
        taskStatusIcon(status),
        color: status == TaskStatus.done ? theme.colorScheme.primary : null,
      ),
      title: Text(
        [
          taskTitle(task, types, language, l10n),
          if (task.priority == TaskPriority.high) l10n.taskPriorityHigh,
        ].join(' · '),
      ),
      subtitle: Text(
        [
          [
            if (due != null) l10n.taskDue(formatDate(due, locale)),
            l10n.taskPlotsDone(p?.doneCount ?? 0, task.plotIds.length),
            taskStatusText(l10n, status),
          ].join(' · '),
          plotNames.join(', '),
          if (task.assignedUserIds.isNotEmpty)
            [for (final id in task.assignedUserIds) names[id] ?? l10n.sprayUnknown].join(', '),
        ].join('\n'),
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
        style: overdue ? TextStyle(color: theme.colorScheme.error) : null,
      ),
      isThreeLine: true,
      trailing: SizedBox(
        width: 40,
        child: CircularProgressIndicator(
          value: task.plotIds.isEmpty ? 0 : (p?.doneCount ?? 0) / task.plotIds.length,
          backgroundColor: theme.colorScheme.surfaceContainerHighest,
        ),
      ),
      onTap: () => context.push('/tasks/${task.id}'),
    );
  }
}
