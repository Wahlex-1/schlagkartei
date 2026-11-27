import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/app_services.dart';
import '../../auth/auth_controller.dart';
import '../../auth/session.dart';
import '../../core/units.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../../spray/spray_application.dart';
import '../../tasks/task.dart';
import '../../tasks/task_repository.dart';
import '../../work/live_work.dart';
import '../../work/work_master.dart';
import '../../work/work_session.dart';
import '../plots/plots_screen.dart';
import '../spray/application_texts.dart';
import '../spray/spray_texts.dart';
import '../work/work_session_texts.dart';

/// Active tasks; seasonal workers only see those assigned to them (§2, ADR-032).
final tasksProvider = StreamProvider<List<TaskInfo>>((ref) {
  final services = ref.watch(servicesProvider);
  if (services == null) return Stream.value(const []);
  final me = services.session.user;
  final seasonal = me.role == Role.seasonal;
  return services.tasks.watchTasks().map(
    (tasks) => [
      for (final t in tasks)
        if (t.mayWorkOn(userId: me.id, seasonal: seasonal)) t,
    ],
  );
});

final taskEventsProvider = StreamProvider<List<TaskEventInfo>>((ref) {
  final tasks = ref.watch(servicesProvider)?.tasks;
  return tasks?.watchEvents() ?? Stream.value(const []);
});

/// Progress of every visible task, by task id.
final taskProgressProvider = Provider<Map<String, TaskProgressInfo>>((ref) {
  final tasks = ref.watch(tasksProvider).value ?? const <TaskInfo>[];
  final events = ref.watch(taskEventsProvider).value ?? const <TaskEventInfo>[];
  final sessions = ref.watch(workSessionsProvider).value ?? const <WorkSessionInfo>[];
  final applications = ref.watch(sprayApplicationsProvider).value ?? const <SprayApplicationInfo>[];
  final plots = ref.watch(plotsProvider).value ?? const <PlotInfo>[];
  final rowCounts = {for (final p in plots) p.id: p.rowCount};
  final areas = {for (final p in plots) p.id: plotAreaM2(p)};
  return {
    for (final t in tasks)
      t.id: taskProgress(
        t,
        events: events,
        sessions: sessions,
        applications: applications,
        rowCounts: rowCounts,
        areasM2: areas,
      ),
  };
});

final liveWorkProvider = StreamProvider<LiveWork?>((ref) {
  final store = ref.watch(servicesProvider)?.liveWork;
  return store?.watch() ?? Stream.value(null);
});

String taskTitle(TaskInfo t, List<WorkTypeInfo> types, String language, AppLocalizations l10n) =>
    t.title ?? workTypeName(types, t.workTypeId, language, l10n);

String taskStatusText(AppLocalizations l10n, TaskStatus s) => switch (s) {
  TaskStatus.open => l10n.taskStatusOpen,
  TaskStatus.inProgress => l10n.taskStatusInProgress,
  TaskStatus.done => l10n.taskStatusDone,
  TaskStatus.cancelled => l10n.taskStatusCancelled,
};

String taskPriorityText(AppLocalizations l10n, TaskPriority p) => switch (p) {
  TaskPriority.low => l10n.taskPriorityLow,
  TaskPriority.normal => l10n.taskPriorityNormal,
  TaskPriority.high => l10n.taskPriorityHigh,
};

IconData taskStatusIcon(TaskStatus s) => switch (s) {
  TaskStatus.open => Icons.radio_button_unchecked,
  TaskStatus.inProgress => Icons.timelapse,
  TaskStatus.done => Icons.check_circle,
  TaskStatus.cancelled => Icons.cancel_outlined,
};

String taskErrorText(AppLocalizations l10n, Object error) => switch (error) {
  TaskEventRejected(:final reason) => l10n.workRejected(reason),
  _ => workSessionErrorText(l10n, error),
};

/// Fetch tasks again after an admin edit: by sync on mobile, from the API on the web.
Future<void> refreshTasks(AppServices services) async {
  await services.tasks.refresh();
  await services.scheduler?.runNow();
}

/// Switches the work area between tasks and recorded work.
class WorkAreaSwitch extends StatelessWidget implements PreferredSizeWidget {
  const WorkAreaSwitch({required this.tasks, super.key});

  final bool tasks;

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: SizedBox(
        width: double.infinity,
        child: SegmentedButton<bool>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(
              value: true,
              label: Text(l10n.tasksTitle),
              icon: const Icon(Icons.task_alt),
            ),
            ButtonSegment(
              value: false,
              label: Text(l10n.workTitle),
              icon: const Icon(Icons.history),
            ),
          ],
          selected: {tasks},
          onSelectionChanged: (v) => context.go(v.single ? '/tasks' : '/work'),
        ),
      ),
    );
  }
}

/// "0,82 von 1,73 ha" for a task's progress by area.
String taskAreaText(AppLocalizations l10n, TaskProgressInfo? p, String locale) => l10n.taskAreaDone(
  Units.decimal((p?.doneAreaM2 ?? 0) / Units.m2PerHa, locale),
  Units.decimal((p?.totalAreaM2 ?? 0) / Units.m2PerHa, locale),
);
