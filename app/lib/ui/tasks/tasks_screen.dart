import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/auth_controller.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../overview/overview.dart';
import '../../tasks/task_record.dart';
import '../home_screen.dart';
import '../messages.dart';
import '../products/product_texts.dart';
import '../widgets/app_page.dart';
import '../widgets/inset_group.dart';
import '../work/add_work.dart';
import '../work/live_work_banner.dart';
import 'record_flow.dart';
import 'task_texts.dart';
import 'task_tile.dart';

/// What is still to do (docs/SPEC.md §4, ADR-125); what was done stands in the other
/// half of the list, `WorkSessionsScreen`.
class TasksScreen extends ConsumerWidget {
  const TasksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final services = ref.watch(servicesProvider);
    final mayCreate = ref.watch(mayCreateTasksProvider);
    final tasks = ref.watch(tasksProvider);
    final progress = ref.watch(taskProgressProvider);
    final missing = ref.watch(missingRecordsProvider);
    final since = berlinToday().subtract(recordNoticeOnTop);

    return AppPage(
      title: l10n.navWork,
      bottom: const WorkAreaSwitch(open: true),
      actions: [
        if (services?.scheduler != null)
          IconButton(
            tooltip: l10n.syncNow,
            icon: const Icon(Icons.sync),
            onPressed: () => unawaited(services!.scheduler!.runNow()),
          ),
        const AddWorkAction(),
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
                if (value.isEmpty) {
                  return EmptyState(
                    icon: Icons.task_alt,
                    text: mayCreate ? l10n.tasksIntro : l10n.tasksIntroOthers,
                    actionLabel: mayCreate ? l10n.taskAdd : null,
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
                            children: [for (final t in group) TaskTile(task: t)],
                          ),
                    if (drafts.isNotEmpty)
                      InsetGroup(
                        header: l10n.taskDrafts,
                        children: [for (final t in drafts) TaskTile(task: t)],
                      ),
                    if (noRecord.isNotEmpty)
                      InsetGroup(
                        header: l10n.recordMissing,
                        children: [for (final t in noRecord) TaskTile(task: t, showMissing: false)],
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
