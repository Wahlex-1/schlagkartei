import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/app_services.dart';
import '../../auth/auth_controller.dart';
import '../../auth/session.dart';
import '../../farm/modules.dart';
import '../../fertilising/fertilising.dart' show seasonOf;
import '../../l10n/gen/app_localizations.dart';
import '../../sync/server_features.dart';
import '../../tasks/task.dart';
import '../../tasks/task_record.dart';
import '../../work/work_master.dart';
import '../../work/work_session.dart';
import '../fertilising/fert_texts.dart';
import '../plots/plots_screen.dart';
import '../products/product_texts.dart';
import '../spray/application_texts.dart';
import '../widgets/sheet.dart';
import '../work/work_session_texts.dart';
import 'finish_task.dart';
import 'material_task.dart';
import 'task_texts.dart';

/// From finishing a task to its record, where one belongs to it (ADR-114, ADR-125).

/// Who may make a record and whose device holds the others: `admin`, and staff in
/// the app. The browser gives the records to `admin` only, seasonal workers never
/// get them.
bool mayRecord(AppServices? services) =>
    services != null &&
    (services.session.isAdmin || (services.db != null && services.session.user.role == Role.staff));

/// Whether work of [type] needs a mandatory record that only a task asks for, so
/// that work without one needs a hint (ADR-126).
bool recordNeedsTask(WidgetRef ref, WorkTypeInfo? type) {
  final modules = ref.watch(farmModulesProvider).value ?? FarmModules.defaults;
  final mayCreate = ref.watch(mayCreateTasksProvider);
  final features = ref.watch(serverFeaturesProvider).value;
  return type != null &&
      (type.plantProtection && modules.spray || type.fertilising && modules.fertilising) &&
      mayCreate &&
      (features?.contains(ServerFeature.doneTasks) ?? false);
}

/// The records of every plant protection and fertilising task; tasks where this
/// person cannot make or see them are missing here.
final taskRecordsProvider = Provider<Map<String, TaskRecords>>((ref) {
  if (!mayRecord(ref.watch(servicesProvider))) return const {};
  final modules = ref.watch(farmModulesProvider).value;
  final features = ref.watch(serverFeaturesProvider).value;
  if (modules == null || features == null) return const {};
  final types = ref.watch(workTypesProvider).value ?? const <WorkTypeInfo>[];
  final progress = ref.watch(taskProgressProvider);
  final kinds = {
    for (final t in ref.watch(tasksProvider).value ?? const <TaskInfo>[])
      t: ?recordKindOf(t, types, modules),
  };

  // The browser reads fertiliser records by harvest year: those around today and
  // around the finished tasks that may show a notice. A record may be booked to
  // the year before or after its day.
  final years = <int>{};
  if (kinds.values.contains(RecordKind.fertiliser)) {
    for (final day in [
      berlinToday(),
      for (final MapEntry(key: t, value: kind) in kinds.entries)
        if (kind == RecordKind.fertiliser)
          if (progress[t.id]?.doneOn case final day? when !day.isBefore(recordNoticeFrom)) day,
    ]) {
      final year = seasonOf(day);
      years.addAll([year - 1, year, year + 1]);
    }
  }
  final byYear = [for (final y in years) ref.watch(fertRecordsProvider(y))];
  final fertRecords = [for (final r in byYear) ...?r.value];
  // Kept loaded for the short confirmation.
  if (years.isNotEmpty) ref.watch(planMaterialsProvider);
  final byPlan = years.isEmpty ? null : ref.watch(fertRecordedPlotsProvider);
  final fertKnown = byYear.every((r) => r.hasValue) && (byPlan?.hasValue ?? true);
  final applications = kinds.values.contains(RecordKind.spray)
      ? ref.watch(sprayApplicationsProvider)
      : null;

  return {
    for (final MapEntry(key: t, value: kind) in kinds.entries)
      if (kind == RecordKind.fertiliser)
        t.id: TaskRecords.fertiliser(
          t,
          fertRecords,
          planRecorded: byPlan?.value?[t.fertiliserPlanId] ?? const {},
          known: fertKnown,
        )
      // An older server cannot link an application to a task made by hand.
      else if (t.sprayPlanId != null || features.contains(ServerFeature.doneTasks))
        t.id: applications?.value == null
            ? const TaskRecords(kind: RecordKind.spray, known: false)
            : TaskRecords.spray(t, applications!.value!),
  };
});

/// Plots without a record per finished task, only where one is missing.
final missingRecordsProvider = Provider<Map<String, List<String>>>((ref) {
  final progress = ref.watch(taskProgressProvider);
  final records = ref.watch(taskRecordsProvider);
  return {
    for (final t in ref.watch(tasksProvider).value ?? const <TaskInfo>[])
      if (progress[t.id] case final p?)
        if (missingRecordPlots(t, p, records[t.id]) case final missing when missing.isNotEmpty)
          t.id: missing,
  };
});

/// Finishes [plotIds] of [task] in the one sheet for all tasks and goes on to the
/// record where one belongs to it (ADR-125). [more] are further open plots.
Future<void> finishTask(
  BuildContext context,
  WidgetRef ref,
  TaskInfo task,
  List<String> plotIds, {
  RecordKind? kind,
  List<String> more = const [],
}) async {
  final router = GoRouter.of(context);
  final answer = await showFinishTask(
    context,
    task: ref.read(materialTaskProvider(task.id)) ?? task,
    plotIds: plotIds,
    more: more,
    kind: kind,
  );
  if (answer == null) return;
  if (answer.times) {
    await router.push<Object?>('/work/new?task=${task.id}');
  } else if (kind != null && answer.recordFor.isNotEmpty) {
    await router.push<Object?>(_formUri(task, kind, answer.recordFor), extra: answer.work);
  }
}

/// After work was stored for a task: asks for the record of the plots it finished.
/// Returns what opens the form, to be called once the screen has moved on.
Future<VoidCallback?> recordAfterWork(
  BuildContext context,
  WidgetRef ref,
  List<WorkSessionInfo> stored,
) async {
  final taskId = stored.map((s) => s.taskId).nonNulls.firstOrNull;
  if (taskId == null) return null;
  final task = ref.read(tasksProvider).value?.where((t) => t.id == taskId).firstOrNull;
  final records = ref.read(taskRecordsProvider)[taskId];
  if (task == null || records == null) return null;
  final events = ref.read(taskEventsProvider).value ?? const <TaskEventInfo>[];
  final plots = ref.read(knownPlotsProvider).values;
  final progress = taskProgress(
    // Without `needsRecord`: work alone does not finish such a task, but it is the
    // moment to ask for the record.
    TaskInfo(
      id: task.id,
      workTypeId: task.workTypeId,
      plotIds: task.plotIds,
      active: task.active,
      version: task.version,
    ),
    events: events,
    sessions: {
      for (final s in ref.read(workSessionsProvider).value ?? const <WorkSessionInfo>[]) s.id: s,
      for (final s in stored) s.id: s,
    }.values,
    rowCounts: {for (final p in plots) p.id: p.rowCount},
  );
  if (progress.status == TaskStatus.cancelled) return null;
  final worked = {
    for (final s in stored)
      if (!s.isReversal)
        for (final r in s.records) ?r.plotId,
  };
  final due = [
    for (final id in task.plotIds)
      if (worked.contains(id) &&
          progress.plots[id] == PlotProgress.done &&
          !records.recorded.contains(id))
        id,
  ];
  if (due.isEmpty) return null;
  return _ask(context, ref, task, records, due);
}

/// Opens the record for [plotIds], as short as what is known allows.
Future<void> openRecord(
  BuildContext context,
  WidgetRef ref,
  TaskInfo task,
  RecordKind kind,
  List<String> plotIds,
) async {
  final router = GoRouter.of(context);
  if (_spread(ref, task, kind) case final known?) {
    final answer = await showFinishTask(
      context,
      task: known,
      plotIds: plotIds,
      kind: kind,
      worked: true,
    );
    if (answer != null && answer.recordFor.isNotEmpty) {
      await router.push<Object?>(_formUri(task, kind, answer.recordFor));
    }
    return;
  }
  await router.push<Object?>(_formUri(task, kind, plotIds));
}

/// [task] when its fertilisers and amounts are known and a confirmation is enough.
TaskInfo? _spread(WidgetRef ref, TaskInfo task, RecordKind kind) {
  if (kind != RecordKind.fertiliser) return null;
  final known = ref.read(materialTaskProvider(task.id)) ?? task;
  return known.materials.isEmpty ? null : known;
}

String _formUri(TaskInfo task, RecordKind kind, List<String> plotIds) => Uri(
  path: switch (kind) {
    RecordKind.spray => '/spray-applications/new',
    RecordKind.fertiliser => '/fertilising/records/new',
  },
  queryParameters: {'task': task.id, 'plots': plotIds.join(',')},
).toString();

/// Asks for the record of [due], whose work is stored. Returns what opens the form.
Future<VoidCallback?> _ask(
  BuildContext context,
  WidgetRef ref,
  TaskInfo task,
  TaskRecords records,
  List<String> due,
) async {
  final router = GoRouter.of(context);
  VoidCallback form(List<String> plots) =>
      () => router.push<Object?>(_formUri(task, records.kind, plots));
  if (_spread(ref, task, records.kind) case final known?) {
    // Everything is planned: a confirmation is enough.
    final answer = await showFinishTask(
      context,
      task: known,
      plotIds: due,
      kind: records.kind,
      worked: true,
      later: true,
    );
    return answer == null || answer.recordFor.isEmpty ? null : form(answer.recordFor);
  }

  final l10n = AppLocalizations.of(context);
  final locale = Localizations.localeOf(context).toLanguageTag();
  final names = {for (final p in ref.read(knownPlotsProvider).values) p.id: p.name};
  String list(List<String> ids) =>
      [for (final id in ids) names[id] ?? l10n.sprayUnknown].join(', ');
  final sessions = ref.read(workSessionsProvider).value ?? const <WorkSessionInfo>[];
  final day = taskWork(task.id, sessions, due)?.day ?? berlinToday();
  final maybe = records.maybeRecorded(due, day);
  final chosen = await showAppSheet<bool>(
    context,
    builder: (context) {
      final theme = Theme.of(context);
      Widget note(String text, {Color? color}) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Text(text, style: theme.textTheme.bodyMedium?.copyWith(color: color)),
      );
      return SheetList(
        title: Text(l10n.recordDueTitle),
        children: [
          note(records.kind == RecordKind.spray ? l10n.recordDueSpray : l10n.recordDueFert),
          if (maybe.isNotEmpty)
            note(
              l10n.recordMaybeThere(formatDate(day, locale), list(maybe)),
              color: theme.colorScheme.error,
            ),
          ListTile(
            leading: const Icon(Icons.assignment_outlined),
            title: Text(
              l10n.recordForPlots(list(due)),
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
            ),
            onTap: () => Navigator.pop(context, true),
          ),
          ListTile(
            leading: const Icon(Icons.schedule),
            title: Text(l10n.recordLater),
            onTap: () => Navigator.pop(context, false),
          ),
        ],
      );
    },
  );
  return chosen ?? false ? form(due) : null;
}
