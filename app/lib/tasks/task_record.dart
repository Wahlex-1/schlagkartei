import '../data/database.dart' show RowSyncState;
import '../farm/modules.dart';
import '../fertilising/fertilising.dart';
import '../spray/spray_application.dart';
import '../work/work_master.dart';
import '../work/work_session.dart';
import 'task.dart';

/// The record a plant protection or fertilising task must lead to (ADR-114).
/// Everything here is derived from the rows the device has; nothing is stored.

enum RecordKind { spray, fertiliser }

/// Tasks finished before this day never show a missing record: they come from the
/// time when ticking one off did not ask for it.
final recordNoticeFrom = DateTime.utc(2026, 12, 26);

/// How long the task list puts a missing record on top. The task itself keeps the
/// notice until there is a record.
const recordNoticeOnTop = Duration(days: 30);

/// Which record [task] needs, null for other work and with the module off.
RecordKind? recordKindOf(TaskInfo task, Iterable<WorkTypeInfo> types, FarmModules modules) {
  final type = types.where((t) => t.id == task.workTypeId).firstOrNull;
  if (task.sprayPlanId != null || (type?.plantProtection ?? false)) {
    return modules.spray ? RecordKind.spray : null;
  }
  if (task.fertiliserPlanId != null || (type?.fertilising ?? false)) {
    return modules.fertilising ? RecordKind.fertiliser : null;
  }
  return null;
}

/// What this device knows of the records of one task.
class TaskRecords {
  const TaskRecords({
    required this.kind,
    this.recorded = const {},
    this.unlinked = const {},
    this.known = true,
  });

  factory TaskRecords.spray(TaskInfo task, Iterable<SprayApplicationInfo> all) {
    final valid = visibleApplications(all);
    return TaskRecords(
      kind: RecordKind.spray,
      recorded: {
        for (final a in valid)
          if (a.taskId == task.id || (a.planId != null && a.planId == task.sprayPlanId))
            for (final p in a.plots) p.plotId,
      },
      unlinked: {
        for (final a in valid)
          if (a.taskId == null && a.planId == null)
            for (final p in a.plots) (berlinDay(a.startedAt), p.plotId),
      },
    );
  }

  /// [planRecorded] are the plots of its plan known to have a record.
  factory TaskRecords.fertiliser(
    TaskInfo task,
    Iterable<FertiliserRecordInfo> all, {
    Set<String> planRecorded = const {},
    bool known = true,
  }) {
    final valid = validFertiliserRecords(all.where((r) => r.syncState != RowSyncState.rejected));
    return TaskRecords(
      kind: RecordKind.fertiliser,
      known: known,
      recorded: {
        ...planRecorded,
        for (final r in valid)
          if (r.taskId == task.id || (r.planId != null && r.planId == task.fertiliserPlanId))
            r.plotId,
      },
      unlinked: {
        for (final r in valid)
          if (r.taskId == null && r.planId == null) (r.appliedOn, r.plotId),
      },
    );
  }

  final RecordKind kind;

  /// Plots with a valid record of the task or of its plan.
  final Set<String> recorded;

  /// Records that belong to no task and no plan. Perhaps they are meant for this
  /// one, which only a person can tell.
  final Set<(DateTime, String)> unlinked;

  /// False while the records are not loaded.
  final bool known;

  /// Plots of [among] with such a record on [day].
  List<String> maybeRecorded(Iterable<String> among, DateTime day) => [
    for (final id in among)
      if (!recorded.contains(id) && unlinked.contains((day, id))) id,
  ];
}

/// Plots of a finished task without a record; empty where nothing is missing or
/// the device cannot tell.
List<String> missingRecordPlots(TaskInfo task, TaskProgressInfo progress, TaskRecords? records) {
  final day = progress.doneOn;
  if (records == null ||
      !records.known ||
      task.needsRecord ||
      progress.status != TaskStatus.done ||
      day == null ||
      day.isBefore(recordNoticeFrom)) {
    return const [];
  }
  return [
    for (final id in task.plotIds)
      if (!records.recorded.contains(id) && !records.unlinked.contains((day, id))) id,
  ];
}

/// What recorded work tells about a task's record.
class TaskWork {
  const TaskWork({
    required this.day,
    required this.plotIds,
    required this.crewIds,
    this.start,
    this.end,
    this.machineId,
    this.implementId,
    this.otherDays = const {},
  });

  /// Last day somebody worked for the task, in Berlin, as UTC midnight.
  final DateTime day;

  /// Plots worked on that day.
  final Set<String> plotIds;
  final List<String> crewIds;

  /// Null where only the hours or nothing about the time is known.
  final DateTime? start;
  final DateTime? end;

  /// Machine and implement of that day, null where the entries differ.
  final String? machineId;
  final String? implementId;

  /// Plots worked on other days only: they need a record of their own.
  final Set<String> otherDays;
}

/// The last day of recorded work for [taskId] on [plotIds]; null without any.
TaskWork? taskWork(String taskId, Iterable<WorkSessionInfo> sessions, Iterable<String> plotIds) {
  final wanted = plotIds.toSet();
  final reversed = reversedSessions(sessions);
  final parts = [
    for (final s in sessions)
      if (s.taskId == taskId &&
          !s.isReversal &&
          !reversed.contains(s.id) &&
          s.syncState != RowSyncState.rejected)
        for (final r in s.records)
          if (wanted.contains(r.plotId)) (session: s, record: r),
  ]..sort((a, b) => a.record.startedAt.compareTo(b.record.startedAt));
  if (parts.isEmpty) return null;
  final day = berlinDay(parts.last.record.startedAt);
  final today = [
    for (final p in parts)
      if (berlinDay(p.record.startedAt) == day) p,
  ];
  // Ticked work and hours stand at noon; that is no time anybody stated.
  final timed = today.every((p) => !p.session.isCheck && !p.session.hoursOnly);
  final plots = {for (final p in today) p.record.plotId!};
  DateTime? end;
  for (final p in today) {
    if (end == null || p.record.endedAt.isAfter(end)) end = p.record.endedAt;
  }
  String? same(Iterable<String?> ids) => ids.toSet().length == 1 ? ids.first : null;
  return TaskWork(
    day: day,
    plotIds: plots,
    crewIds: {for (final p in today) ...p.session.crewUserIds}.toList(),
    start: timed ? today.first.record.startedAt : null,
    end: timed ? end : null,
    machineId: same([for (final p in today) p.session.machineId]),
    implementId: same([for (final p in today) p.session.implementId]),
    otherDays: {for (final p in parts) p.record.plotId!}.difference(plots),
  );
}
