import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/auth_controller.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../overview/overview.dart';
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
                final today = berlinToday();
                final open = pendingTasks(value, progress, today);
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
                      for (final (heading, urgencies) in [
                        (l10n.overviewKindOverdue, {TaskUrgency.overdue}),
                        (l10n.tasksSoon, {TaskUrgency.today, TaskUrgency.thisWeek}),
                        (l10n.tasksLater, {TaskUrgency.later}),
                        (l10n.tasksNoDate, {TaskUrgency.noDate}),
                      ])
                        if ([
                              for (final t in open)
                                if (urgencies.contains(taskUrgency(t, today))) t,
                            ]
                            case final group when group.isNotEmpty)
                          InsetGroup(
                            header: heading,
                            children: [for (final t in group) _TaskTile(task: t)],
                          ),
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

/// Plots named in a row; the others as "+3 more".
const _plotsShown = 2;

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
    final overdue =
        status != TaskStatus.done &&
        status != TaskStatus.cancelled &&
        taskUrgency(task, berlinToday()) == TaskUrgency.overdue;
    final when = taskWhenText(l10n, task, p, locale);
    final plotNames = [for (final id in task.plotIds) plots[id]?.name ?? l10n.sprayUnknown];

    return ListTile(
      minTileHeight: 64,
      leading: Icon(
        taskStatusIcon(status),
        color: status == TaskStatus.done ? theme.colorScheme.primary : null,
      ),
      title: Text(taskTitle(task, types, language, l10n)),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (when != null || task.priority == TaskPriority.high || (showMissing && noRecord))
            Text(
              [
                ?when,
                if (task.priority == TaskPriority.high && status != TaskStatus.done)
                  l10n.taskStateUrgent,
                if (showMissing && noRecord) l10n.recordMissing,
              ].join(' · '),
              style: overdue || noRecord
                  ? TextStyle(color: theme.colorScheme.error, fontWeight: FontWeight.w600)
                  : const TextStyle(fontWeight: FontWeight.w600),
            ),
          // Only the first plots; all of them are in the task itself.
          Text(
            [
              ...plotNames.take(_plotsShown),
              if (plotNames.length > _plotsShown)
                l10n.workPlotsMore(plotNames.length - _plotsShown),
            ].join(', '),
          ),
          Text(taskStateText(l10n, p, locale)),
          if (status == TaskStatus.inProgress) TaskProgressBar(p),
          if (task.assignedUserIds.isNotEmpty)
            Text(
              [for (final id in task.assignedUserIds) names[id] ?? l10n.sprayUnknown].join(', '),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
        ],
      ),
      onTap: () => context.push('/tasks/${task.id}'),
    );
  }
}
