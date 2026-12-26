import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/app_services.dart';
import '../../auth/auth_controller.dart';
import '../../core/time.dart';
import '../../tasks/task.dart';
import 'record_flow.dart';
import 'task_texts.dart';

/// The open task a record belongs to: the given one, or that of its plan.
TaskInfo? taskOfRecord(
  WidgetRef ref, {
  TaskInfo? task,
  String? sprayPlanId,
  String? fertiliserPlanId,
}) =>
    task ??
    ref
        .read(tasksProvider)
        .value
        ?.where(
          (t) =>
              (sprayPlanId != null && t.sprayPlanId == sprayPlanId) ||
              (fertiliserPlanId != null && t.fertiliserPlanId == fertiliserPlanId),
        )
        .firstOrNull;

/// The ticks that finish the plots of a record about to be stored (ADR-114).
///
/// Ticks like those by hand, so that everybody sees the task finished, also those
/// who do not get the records. Where the server keeps them (`needsRecord`, ADR-112)
/// and for plots already ticked or worked there are none.
List<TaskEventInfo> recordTicks(
  WidgetRef ref,
  TaskInfo? task,
  Iterable<String> plotIds, {
  required DateTime day,
}) {
  final me = ref.read(servicesProvider)?.session.user;
  if (task == null || task.needsRecord || me == null) return const [];
  final events = ref.read(taskEventsProvider).value ?? const <TaskEventInfo>[];
  final closed = validEvents(
    events,
    task.id,
  ).any((e) => e.kind == TaskEventKind.done || e.kind == TaskEventKind.cancelled);
  if (closed) return const [];
  final progress = ref.read(taskProgressProvider)[task.id];
  final now = AppTime.nowUtc();
  final at = AppTime.onDay(day);
  return [
    // Also plots recorded before that nobody ticked.
    for (final id in {...plotIds, ...?ref.read(taskRecordsProvider)[task.id]?.recorded})
      if (task.plotIds.contains(id) &&
          progress?.manualDone[id] == null &&
          progress?.doneBy[id] != DoneBy.work)
        TaskBookings(userId: me.id)
            .event(task.id, TaskEventKind.plotDone, ts: at.isAfter(now) ? now : at, plotId: id),
  ];
}

/// Stores [ticks] once their record is stored; the record stays valid if this fails,
/// and the error is returned.
Future<Object?> storeTicks(AppServices services, List<TaskEventInfo> ticks) async {
  try {
    for (final t in ticks) {
      await services.tasks.recordEvent(t);
    }
    return null;
  } on Object catch (e) {
    return e;
  }
}
