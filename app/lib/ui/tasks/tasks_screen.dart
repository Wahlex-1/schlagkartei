import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/auth_controller.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../../tasks/task.dart';
import '../../tasks/task_record.dart';
import '../../work/work_master.dart';
import '../home_screen.dart';
import '../messages.dart';
import '../plots/plots_screen.dart';
import '../products/product_texts.dart';
import '../widgets/app_page.dart';
import '../widgets/inset_group.dart';
import '../work/live_work_banner.dart';
import '../work/work_session_texts.dart';
import 'record_flow.dart';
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
    final missing = ref.watch(missingRecordsProvider);
    final since = berlinToday().subtract(recordNoticeOnTop);
    bool finished(TaskInfo t) => switch (progress[t.id]?.status) {
      TaskStatus.done || TaskStatus.cancelled => true,
      _ => false,
    };

    return AppPage(
      title: l10n.navWork,
      bottom: const WorkAreaSwitch(tasks: true),
      actions: [
        if (services?.scheduler != null)
          IconButton(
            tooltip: l10n.syncNow,
            icon: const Icon(Icons.sync),
            onPressed: () => unawaited(services!.scheduler!.runNow()),
          ),
        if (isAdmin) AddAction(tooltip: l10n.taskAdd, onPressed: () => context.push('/tasks/new')),
      ],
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
                // On top for a while, so that nobody has to look for them (ADR-114).
                final noRecord = [
                  for (final t in value)
                    if (missing.containsKey(t.id) && !progress[t.id]!.doneOn!.isBefore(since)) t,
                ];
                final done = [
                  for (final t in value)
                    if (finished(t) && !noRecord.contains(t)) t,
                ];
                if (value.isEmpty) {
                  return EmptyState(
                    icon: Icons.task_alt,
                    text: isAdmin ? l10n.tasksIntro : l10n.tasksIntroOthers,
                    actionLabel: isAdmin ? l10n.taskAdd : null,
                    onAction: () => context.push('/tasks/new'),
                  );
                }
                return ListView(
                  padding: EdgeInsets.only(bottom: 24 + MediaQuery.paddingOf(context).bottom),
                  children: [
                    if (open.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(32),
                        child: Text(l10n.tasksAllDone, textAlign: TextAlign.center),
                      )
                    else
                      InsetGroup(children: [for (final t in open) _TaskTile(task: t)]),
                    if (noRecord.isNotEmpty)
                      InsetGroup(
                        header: l10n.recordMissing,
                        children: [
                          for (final t in noRecord) _TaskTile(task: t, showMissing: false),
                        ],
                      ),
                    if (done.isNotEmpty)
                      InsetGroup(
                        children: [
                          SwitchListTile.adaptive(
                            value: _showFinished,
                            title: Text(l10n.tasksShowFinished(done.length)),
                            onChanged: (v) => setState(() => _showFinished = v),
                          ),
                          if (_showFinished)
                            for (final t in done) _TaskTile(task: t),
                        ],
                      ),
                  ],
                );
              }(),
              _ => const Center(child: CircularProgressIndicator()),
            },
          ),
        ],
      ),
    );
  }
}

class _TaskTile extends ConsumerWidget {
  const _TaskTile({required this.task, this.showMissing = true});

  final TaskInfo task;

  /// False below a heading that says so already.
  final bool showMissing;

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
    final noRecord = ref.watch(missingRecordsProvider).containsKey(task.id);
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
            if (p?.doneOn case final day?)
              l10n.taskDoneOn(formatDate(day, locale))
            else if (due != null)
              l10n.taskDue(formatDate(due, locale)),
            taskAreaText(l10n, p, locale),
            taskStatusText(l10n, status),
            if (showMissing && noRecord) l10n.recordMissing,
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
          value: p?.areaFraction ?? 0,
          backgroundColor: theme.colorScheme.surfaceContainerHighest,
        ),
      ),
      onTap: () => context.push('/tasks/${task.id}'),
    );
  }
}
