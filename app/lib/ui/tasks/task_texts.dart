import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../api/api_exception.dart';
import '../../auth/app_services.dart';
import '../../auth/auth_controller.dart';
import '../../auth/session.dart';
import '../../core/units.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../spray/spray_application.dart';
import '../../sync/server_features.dart';
import '../../tasks/task.dart';
import '../../tasks/task_repository.dart';
import '../../work/live_work.dart';
import '../../work/work_master.dart';
import '../../work/work_session.dart';
import '../day_text.dart';
import '../messages.dart';
import '../plots/plots_screen.dart';
import '../products/product_texts.dart';
import '../spray/application_texts.dart';
import '../spray/spray_texts.dart';
import '../widgets/app_page.dart';
import '../work/work_session_texts.dart';

/// Active tasks this person sees: drafts only `admin` (ADR-124), seasonal workers only
/// those assigned to them (§2, ADR-032). Every reader of tasks goes through here.
final tasksProvider = StreamProvider<List<TaskInfo>>((ref) {
  final services = ref.watch(servicesProvider);
  if (services == null) return Stream.value(const []);
  final me = services.session.user;
  final seasonal = me.role == Role.seasonal;
  return services.tasks.watchTasks().map(
    (tasks) => [
      for (final t in tasks)
        if (t.visibleTo(userId: me.id, admin: me.role == Role.admin, seasonal: seasonal)) t,
    ],
  );
});

/// `admin`, and staff in the app; the browser gives staff no plots (ADR-126).
final mayCreateTasksProvider = Provider<bool>((ref) {
  final services = ref.watch(servicesProvider);
  return switch (services?.session.user.role) {
    Role.admin => true,
    Role.staff when services!.db != null =>
      ref.watch(serverFeaturesProvider).value?.contains(ServerFeature.staffTasks) ?? false,
    _ => false,
  };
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
  final plots = ref.watch(knownPlotsProvider).values;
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

/// Why the server did not take a task.
String taskSaveErrorText(AppLocalizations l10n, Object error) => switch (error) {
  ApiException(code: 'version_conflict') => l10n.taskVersionConflict,
  ApiException(code: 'task_fixed') => l10n.taskFixed,
  ApiException(code: 'product_not_found') => l10n.materialsErrorProduct,
  ApiException(code: 'product_not_fertiliser') => l10n.materialsErrorFertiliser,
  ApiException(code: 'materials_not_allowed' || 'treatment_not_allowed') =>
    l10n.materialsErrorWorkType,
  _ => errorText(l10n, error),
};

/// Marks a task only `admin` sees (ADR-124) or may still erase (ADR-126).
class TaskBadge extends StatelessWidget {
  const TaskBadge(this.text, {super.key});

  static Widget? of(AppLocalizations l10n, TaskInfo task) => !task.released
      ? TaskBadge(l10n.taskDraft)
      : task.provisional
      ? TaskBadge(l10n.taskProvisional)
      : null;

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Text(
          text,
          style: Theme.of(context).textTheme.labelMedium
              ?.copyWith(color: scheme.onSecondaryContainer),
        ),
      ),
    );
  }
}

/// Fetch tasks again after an admin edit: by sync on mobile, from the API on the web.
Future<void> refreshTasks(AppServices services) async {
  await services.tasks.refresh();
  await services.scheduler?.runNow();
}

/// The two halves of the one list of work: still open or done (ADR-125).
class WorkAreaSwitch extends StatelessWidget implements PreferredSizeWidget {
  const WorkAreaSwitch({required this.open, super.key});

  final bool open;

  @override
  Size get preferredSize => const Size.fromHeight(60);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PageTabs<bool>(
      tabs: {true: l10n.workTabOpen, false: l10n.workTabDone},
      current: open,
      onChanged: (open) => context.go(open ? '/tasks' : '/work'),
    );
  }
}

/// "0,82 von 1,73 ha" for a task's progress by area.
String taskAreaText(AppLocalizations l10n, TaskProgressInfo? p, String locale) => l10n.taskAreaDone(
  Units.decimal((p?.doneAreaM2 ?? 0) / Units.m2PerHa, locale),
  Units.decimal((p?.totalAreaM2 ?? 0) / Units.m2PerHa, locale),
);

/// When it is due or was done, in words where that is near; null without a date.
String? taskWhenText(AppLocalizations l10n, TaskInfo t, TaskProgressInfo? p, String locale) {
  if (p?.doneOn case final day?) return l10n.taskDoneOnDay(dayWords(l10n, day, locale));
  final due = t.dueDate;
  if (due == null) return null;
  final days = due.difference(berlinToday()).inDays;
  return switch (p?.status) {
    TaskStatus.done || TaskStatus.cancelled => l10n.taskDueOn(formatDate(due, locale)),
    // Nobody has to do a draft yet, so it is never late.
    _ when !t.released => l10n.taskDueOn(formatDate(due, locale)),
    _ when days < 0 => l10n.overviewOverdueSince(-days),
    _ when days == 0 => l10n.overviewDueNow,
    _ when days < 7 => l10n.overviewDueIn(days),
    _ => l10n.taskDueOn(formatDate(due, locale)),
  };
}

/// How far a task is, in words: "Started · 0,82 von 1,73 ha done".
String taskStateText(AppLocalizations l10n, TaskProgressInfo? p, String locale) {
  // Numbers and their unit stay on one line.
  String whole(String text) => text.replaceAll(' ', '\u00a0');
  return switch (p?.status ?? TaskStatus.open) {
    TaskStatus.open => l10n.taskStateOpen(whole(Units.area(p?.totalAreaM2 ?? 0, locale))),
    TaskStatus.inProgress => l10n.taskStateStarted(whole(taskAreaText(l10n, p, locale))),
    TaskStatus.done => whole(Units.area(p?.totalAreaM2 ?? 0, locale)),
    TaskStatus.cancelled => l10n.taskStateCancelled,
  };
}

/// The done part of a begun task; what it shows stands in words above it.
class TaskProgressBar extends StatelessWidget {
  const TaskProgressBar(this.progress, {super.key});

  final TaskProgressInfo? progress;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 4),
      child: LinearProgressIndicator(
        value: progress?.areaFraction ?? 0,
        minHeight: 6,
        borderRadius: BorderRadius.circular(3),
        backgroundColor: Theme.of(context).colorScheme.outlineVariant,
      ),
    ),
  );
}
