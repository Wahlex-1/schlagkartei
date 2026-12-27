import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/auth_controller.dart';
import '../../auth/session.dart';
import '../../core/time.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../overview/overview.dart';
import '../../spray/spray_application.dart';
import '../../sync/server_features.dart';
import '../../tasks/task.dart';
import '../../work/work_master.dart';
import '../assistant/assistant_chat.dart';
import '../day_text.dart';
import '../messages.dart';
import '../plots/plots_screen.dart';
import '../products/product_texts.dart';
import '../spray/application_texts.dart';
import '../stock/material_need_view.dart';
import '../text_input_dialog.dart';
import '../widgets/app_page.dart';
import '../widgets/inset_group.dart';
import '../widgets/not_found_view.dart';
import '../widgets/readable.dart';
import '../widgets/sheet.dart';
import '../work/work_session_texts.dart';
import 'record_flow.dart';
import 'task_materials_card.dart';
import 'task_texts.dart';
import 'task_track_map.dart';

/// One task with its progress per plot (docs/SPEC.md §4, ADR-032).
class TaskScreen extends ConsumerWidget {
  const TaskScreen({required this.taskId, super.key});

  final String taskId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final language = Localizations.localeOf(context).languageCode;
    final services = ref.watch(servicesProvider);
    final me = services?.session.user;
    final isAdmin = services?.session.isAdmin ?? false;
    final tasks = ref.watch(tasksProvider);
    final task = tasks.value?.where((t) => t.id == taskId).firstOrNull;
    final types = ref.watch(workTypesProvider).value ?? const <WorkTypeInfo>[];
    final plots = ref.watch(knownPlotsProvider);
    final names = ref.watch(personNamesProvider).value ?? const <String, String>{};
    final events = ref.watch(taskEventsProvider).value ?? const <TaskEventInfo>[];
    final live = ref.watch(liveWorkProvider).value;

    if (task == null || me == null) {
      return Scaffold(
        appBar: PageBar(title: Text(l10n.tasksTitle)),
        body: Center(
          child: switch (tasks) {
            AsyncError(:final error) => Text(errorText(l10n, error)),
            AsyncData() when task == null => const NotFoundView(fallback: '/tasks'),
            _ => const CircularProgressIndicator(),
          },
        ),
      );
    }

    final progress = ref.watch(taskProgressProvider)[task.id];
    final status = progress?.status ?? TaskStatus.open;
    final valid = validEvents(events, task.id);
    final closing = [
      for (final e in valid)
        if (e.kind == TaskEventKind.done || e.kind == TaskEventKind.cancelled) e,
    ];
    final comments = [
      for (final e in valid)
        if (e.kind == TaskEventKind.comment) e,
    ];
    final mayWork = task.mayWorkOn(userId: me.id, seasonal: me.role == Role.seasonal);
    final fertilising = types.any((t) => t.id == task.workTypeId && t.fertilising);
    final applications = [
      if (task.needsRecord)
        for (final a in visibleApplications(ref.watch(sprayApplicationsProvider).value ?? const []))
          if (a.taskId == task.id) a,
    ];
    final open = status != TaskStatus.done && status != TaskStatus.cancelled;
    final records = ref.watch(taskRecordsProvider)[task.id];
    final missing = ref.watch(missingRecordsProvider)[task.id] ?? const <String>[];
    final unrecorded = [
      for (final id in task.plotIds)
        if (progress?.plots[id] != PlotProgress.done && !(records?.recorded.contains(id) ?? false))
          id,
    ];
    String person(String id) => names[id] ?? l10n.sprayUnknown;

    final when = taskWhenText(l10n, task, progress, locale);
    final draft = !task.released;
    // A draft is planned first; work and records wait until it is released.
    final canWork = open && mayWork && !draft;
    final overdue = open && !draft && taskUrgency(task, berlinToday()) == TaskUrgency.overdue;
    final facts = <(String, String)>[
      if (task.title != null) (l10n.workType, workTypeName(types, task.workTypeId, language, l10n)),
      if (task.dueDate case final due?) (l10n.taskDueLabel, dayWords(l10n, due, locale)),
      (
        l10n.taskAssigned,
        task.assignedUserIds.isEmpty
            ? l10n.taskAssignedNobody
            : [for (final id in task.assignedUserIds) person(id)].join(', '),
      ),
      (l10n.taskPriority, taskPriorityText(l10n, task.priority)),
      if (progress != null && progress.workTime > Duration.zero)
        (l10n.workCrewTimeLabel, formatHours(progress.workTime)),
    ];

    // Done again only with its record (ADR-112).
    final hasRecord = task.needsRecord || (records != null && unrecorded.isNotEmpty);
    final record = switch (records) {
      _ when !hasRecord => null,
      _ when task.needsRecord =>
        me.role == Role.seasonal
            ? null
            : () => context.push(
                fertilising
                    ? '/fertilising/records/new?task=${task.id}'
                    : '/spray-applications/new?task=${task.id}',
              ),
      final r? => () => openRecord(context, ref, task, r.kind, unrecorded),
      null => null,
    };

    // An older server deletes the task of a plan with the plan only.
    final withMaterials =
        ref.watch(serverFeaturesProvider).value?.contains(ServerFeature.taskMaterials) ?? false;

    final actions = Builder(
      builder: (context) => Padding(
        padding: Readable.padding(context, const EdgeInsets.symmetric(horizontal: 16, vertical: 6)),
        child: Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [
            // One clear next step: the record where one belongs to the task
            // (ADR-114), else starting work, in the browser booking it.
            if (hasRecord)
              FilledButton.icon(
                icon: Icon(fertilising ? Icons.grass_outlined : Icons.water_drop_outlined),
                label: Text(fertilising ? l10n.fertRecordAdd : l10n.taskRecordApplication),
                onPressed: record,
              ),
            if (!kIsWeb)
              _button(
                primary: record == null,
                icon: Icons.play_arrow,
                label: live == null ? l10n.liveStartButton : l10n.liveOpen,
                onPressed: () =>
                    context.push(live == null ? '/live/start?task=${task.id}' : '/live'),
              ),
            _button(
              primary: kIsWeb && record == null,
              icon: Icons.edit_calendar,
              label: l10n.workAdd,
              onPressed: () => context.push('/work/new?task=${task.id}'),
            ),
            if (isAdmin && closing.isEmpty && !task.needsRecord)
              OutlinedButton.icon(
                icon: const Icon(Icons.task_alt),
                label: Text(l10n.taskMarkDone),
                onPressed: () => _finish(context, ref, task, progress),
              ),
          ],
        ),
      ),
    );

    return AppPage(
      title: taskTitle(task, types, language, l10n),
      large: false,
      actions: [
        AssistantButton(page: {'page': 'task', 'task_id': task.id}),
        if (mayWork)
          IconButton(
            tooltip: l10n.taskComment,
            icon: const Icon(Icons.add_comment_outlined),
            onPressed: () => _comment(context, ref, task),
          ),
        if (isAdmin)
          PageAction(
            label: l10n.taskEdit,
            shortLabel: l10n.landEdit,
            icon: Icons.edit_outlined,
            onPressed: () => context.push('/tasks/${task.id}/edit'),
          ),
        if (isAdmin)
          PopupMenuButton<String>(
            onSelected: (v) => switch (v) {
              'cancel' => _event(context, ref, task, TaskEventKind.cancelled),
              'reopen' => _reopen(context, ref, closing),
              'delete' => _delete(context, ref, task),
              _ => null,
            },
            itemBuilder: (_) => [
              if (closing.isEmpty)
                PopupMenuItem(value: 'cancel', child: Text(l10n.taskCancel))
              else
                PopupMenuItem(value: 'reopen', child: Text(l10n.taskReopen)),
              if (withMaterials || (task.sprayPlanId ?? task.fertiliserPlanId) == null)
                PopupMenuItem(value: 'delete', child: Text(l10n.taskDelete)),
            ],
          ),
      ],
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          // Finished without the record that belongs to it (ADR-114).
          if (missing.isNotEmpty && records != null)
            InsetGroup(
              children: [
                ListTile(
                  leading: Icon(Icons.warning_amber, color: Theme.of(context).colorScheme.error),
                  title: Text(l10n.recordMissing),
                  subtitle: Text(
                    l10n.recordMissingFor(
                      [for (final id in missing) plots[id]?.name ?? l10n.sprayUnknown].join(', '),
                    ),
                  ),
                ),
                InsetRow(
                  icon: Icons.assignment_outlined,
                  title: l10n.recordAddMissing,
                  onTap: () => openRecord(context, ref, task, records.kind, missing),
                ),
              ],
            ),
          // Where it stands, then what can be done next.
          InsetGroup(
            dividerIndent: 16,
            children: [
              ListTile(
                leading: Icon(
                  taskStatusIcon(status),
                  color: overdue ? Theme.of(context).colorScheme.error : null,
                ),
                title: Text(
                  [
                    ?when,
                    if (open && task.priority == TaskPriority.high) l10n.taskStateUrgent,
                    if (when == null && !(open && task.priority == TaskPriority.high))
                      open ? l10n.tasksNoDate : taskStateText(l10n, progress, locale),
                  ].join(' · '),
                  style: overdue ? TextStyle(color: Theme.of(context).colorScheme.error) : null,
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(taskStateText(l10n, progress, locale)),
                    if (draft) const Padding(padding: EdgeInsets.only(top: 4), child: DraftBadge()),
                    if (status == TaskStatus.inProgress) TaskProgressBar(progress),
                  ],
                ),
              ),
              if (task.notes case final notes?) FactRow(l10n.noteLabel, notes),
            ],
          ),
          if (draft && open && isAdmin)
            InsetGroup(
              footer: l10n.taskDraftHint,
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: FilledButton.icon(
                    icon: const Icon(Icons.send_outlined),
                    label: Text(l10n.sprayRelease),
                    onPressed: () => _release(context, ref, task),
                  ),
                ),
              ],
            ),
          if (canWork) actions,
          // What to spray or spread, per hectare and per plot (ADR-124).
          TaskMaterialsCard(taskId: task.id),
          if ((task.materials.isEmpty ? task.sprayPlanId ?? task.fertiliserPlanId : task.id)
              case final planId? when open)
            Padding(
              padding: Readable.padding(context, const EdgeInsets.symmetric(horizontal: 16)),
              child: SavedPlanNeedCard(planId: planId),
            ),
          InsetGroup(
            header: l10n.sprayPlots,
            dividerIndent: 16,
            footer: !canWork
                ? null
                : task.needsRecord
                ? l10n.taskNeedsRecordHint
                : records == null
                ? l10n.taskTickHint
                : '${l10n.taskTickHint} ${l10n.recordTickHint}',
            children: [
              for (final id in task.plotIds)
                () {
                  final state = progress?.plots[id] ?? PlotProgress.open;
                  final by = progress?.doneBy[id];
                  final tick = progress?.manualDone[id];
                  final canUntick =
                      tick != null && (isAdmin || tick.createdBy == me.id) && by == DoneBy.manual;
                  return CheckboxListTile(
                    value: state == PlotProgress.done,
                    tristate: false,
                    title: Text(plots[id]?.name ?? l10n.sprayUnknown),
                    subtitle: Text(switch ((state, by)) {
                      (PlotProgress.done, DoneBy.work) => l10n.taskPlotDoneByWork,
                      (PlotProgress.done, DoneBy.application) => l10n.taskPlotDoneByApplication,
                      (PlotProgress.done, DoneBy.record) => l10n.taskPlotDoneByRecord,
                      (PlotProgress.done, _) when records?.recorded.contains(id) ?? false =>
                        l10n.taskPlotDoneByRecord,
                      (PlotProgress.done, _) => l10n.taskPlotDoneByHand(
                        tick == null ? '' : person(tick.createdBy),
                      ),
                      (PlotProgress.started, _) => l10n.taskPlotStarted,
                      _ => l10n.taskPlotOpen,
                    }),
                    onChanged: !canWork || task.needsRecord
                        ? null
                        : state == PlotProgress.done
                        ? (canUntick ? (_) => _untick(context, ref, tick) : null)
                        : (_) => _tick(context, ref, task, id),
                  );
                }(),
            ],
          ),
          FactGroup(facts, header: l10n.taskDescription),
          if (applications.isNotEmpty)
            InsetGroup(
              header: l10n.applTitle,
              children: [
                for (final a in applications)
                  InsetRow(
                    icon: Icons.water_drop_outlined,
                    title: AppTime.formatDateTime(a.startedAt, locale),
                    onTap: () => context.push('/spray-applications/${a.id}'),
                  ),
              ],
            ),
          // Where was driven and who is working on it now (ADR-087).
          if (canWork)
            InsetGroup(
              header: l10n.taskTracks,
              children: [
                TaskTrackMap(
                  taskId: task.id,
                  plots: [
                    for (final p in plots.values)
                      if (p.validTo == null || task.plotIds.contains(p.id)) p,
                  ],
                  taskPlotIds: task.plotIds,
                ),
              ],
            ),
          if (comments.isNotEmpty)
            InsetGroup(
              header: l10n.taskComments,
              children: [
                for (final c in comments.reversed)
                  ListTile(
                    leading: const Icon(Icons.comment_outlined, size: 20),
                    title: Text(c.text ?? ''),
                    subtitle: Text(
                      '${person(c.createdBy)} · ${AppTime.formatDateTime(c.ts, locale)}',
                    ),
                  ),
              ],
            ),
          SizedBox(height: 16 + MediaQuery.paddingOf(context).bottom),
        ],
      ),
    );
  }

  Widget _button({
    required bool primary,
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) => primary
      ? FilledButton.icon(icon: Icon(icon), label: Text(label), onPressed: onPressed)
      : OutlinedButton.icon(icon: Icon(icon), label: Text(label), onPressed: onPressed);

  Future<void> _record(
    BuildContext context,
    WidgetRef ref,
    TaskEventInfo Function(TaskBookings b) build,
  ) async {
    final l10n = AppLocalizations.of(context);
    final services = ref.read(servicesProvider);
    if (services == null) return;
    try {
      await services.tasks.recordEvent(build(TaskBookings(userId: services.session.user.id)));
    } on Object catch (e) {
      if (context.mounted) showSnack(context, taskErrorText(l10n, e));
    }
  }

  Future<void> _event(
    BuildContext context,
    WidgetRef ref,
    TaskInfo task,
    TaskEventKind kind, {
    String? plotId,
  }) => _record(context, ref, (b) => b.event(task.id, kind, ts: AppTime.nowUtc(), plotId: plotId));

  /// Leads to the record first where one belongs to the task (ADR-114).
  Future<void> _tick(BuildContext context, WidgetRef ref, TaskInfo task, String plotId) async {
    if (!await recordBeforeTick(context, ref, task, [plotId]) || !context.mounted) return;
    await _event(context, ref, task, TaskEventKind.plotDone, plotId: plotId);
  }

  Future<void> _finish(
    BuildContext context,
    WidgetRef ref,
    TaskInfo task,
    TaskProgressInfo? progress,
  ) async {
    final open = [
      for (final id in task.plotIds)
        if (progress?.plots[id] != PlotProgress.done) id,
    ];
    if (!await recordBeforeTick(context, ref, task, open) || !context.mounted) return;
    await _event(context, ref, task, TaskEventKind.done);
  }

  Future<void> _untick(BuildContext context, WidgetRef ref, TaskEventInfo tick) =>
      _record(context, ref, (b) => b.reversal(tick, ts: AppTime.nowUtc()));

  Future<void> _reopen(BuildContext context, WidgetRef ref, List<TaskEventInfo> closing) async {
    for (final e in closing) {
      await _record(context, ref, (b) => b.reversal(e, ts: AppTime.nowUtc()));
    }
  }

  Future<void> _comment(BuildContext context, WidgetRef ref, TaskInfo task) async {
    final l10n = AppLocalizations.of(context);
    final text = await showTextInputDialog(
      context,
      title: l10n.taskComment,
      label: l10n.taskCommentLabel,
      confirmLabel: l10n.save,
      maxLength: 2000,
    );
    if (text == null || text.trim().isEmpty || !context.mounted) return;
    await _record(
      context,
      ref,
      (b) => b.event(task.id, TaskEventKind.comment, ts: AppTime.nowUtc(), text: text.trim()),
    );
  }

  Future<void> _release(BuildContext context, WidgetRef ref, TaskInfo task) async {
    final l10n = AppLocalizations.of(context);
    final services = ref.read(servicesProvider);
    if (services == null) return;
    try {
      await services.taskAdmin.update(
        task.id,
        task.version,
        task.copyWith(released: true).toJson(withMaterials: true),
      );
      await refreshTasks(services);
      if (context.mounted) showSnack(context, l10n.taskReleased);
    } on Object catch (e) {
      if (context.mounted) showSnack(context, taskSaveErrorText(l10n, e));
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, TaskInfo task) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AppAlert(
        destructive: true,
        content: Text(l10n.taskDeleteConfirm),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l10n.taskDelete)),
        ],
      ),
    );
    if (!(confirmed ?? false)) return;
    final services = ref.read(servicesProvider);
    if (services == null) return;
    try {
      await services.taskAdmin.setActive(task.id, task.version, active: false);
      await refreshTasks(services);
      if (context.mounted) context.go('/tasks');
    } on Object catch (e) {
      if (context.mounted) showSnack(context, errorText(l10n, e));
    }
  }
}
