import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../auth/auth_controller.dart';
import '../../core/units.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../overview/overview.dart';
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
                final drafts = draftTasks(value, progress);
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
                    if (open.isEmpty && drafts.isEmpty)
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
                    if (drafts.isNotEmpty)
                      InsetGroup(
                        header: l10n.taskDrafts,
                        children: [for (final t in drafts) _TaskTile(task: t)],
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

/// Plots named in a row; the others as "+3".
const _namesShown = 2;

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
    final plots = ref.watch(knownPlotsProvider);
    final names = ref.watch(personNamesProvider).value ?? const <String, String>{};
    final p = ref.watch(taskProgressProvider)[task.id];
    final status = p?.status ?? TaskStatus.open;
    final noRecord = ref.watch(missingRecordsProvider).containsKey(task.id);
    final overdue =
        task.released &&
        status != TaskStatus.done &&
        status != TaskStatus.cancelled &&
        taskUrgency(task, berlinToday()) == TaskUrgency.overdue;
    final when = taskWhenText(l10n, task, p, locale);
    final isAdmin = ref.watch(servicesProvider)?.session.isAdmin ?? false;
    final state = [
      ?when,
      if (status == TaskStatus.inProgress || status == TaskStatus.cancelled)
        taskStatusText(l10n, status),
      if (task.priority == TaskPriority.high && status != TaskStatus.done) l10n.taskStateUrgent,
      if (showMissing && noRecord) l10n.recordMissing,
    ];
    final area = status == TaskStatus.inProgress
        ? taskAreaText(l10n, p, locale)
        : Units.area(p?.totalAreaM2 ?? 0, locale);
    final people = [for (final id in task.assignedUserIds) names[id] ?? l10n.sprayUnknown];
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
          if (state.isNotEmpty)
            Text(
              toBeginningOfSentenceCase(state.join(' · '), locale),
              style: overdue || noRecord
                  ? TextStyle(color: theme.colorScheme.error, fontWeight: FontWeight.w600)
                  : const TextStyle(fontWeight: FontWeight.w600),
            ),
          // Long names are cut, how many more and the area stay readable.
          _OneLine(
            text: plotNames.take(_namesShown).join(', '),
            end: '${_more(plotNames.length)} · $area',
          ),
          if (status == TaskStatus.inProgress) TaskProgressBar(p),
          // Everyone else only sees what is theirs or open to all.
          if (isAdmin && people.isNotEmpty)
            _OneLine(text: people.take(_namesShown).join(', '), end: _more(people.length)),
        ],
      ),
      trailing: task.released ? null : const DraftBadge(),
      onTap: () => context.push('/tasks/${task.id}'),
    );
  }
}

String _more(int count) => count > _namesShown ? ' +${count - _namesShown}' : '';

/// One line whose [text] is cut where it does not fit; [end] is always shown.
class _OneLine extends StatelessWidget {
  const _OneLine({required this.text, required this.end});

  final String text;
  final String end;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Flexible(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis)),
      Text(end),
    ],
  );
}
