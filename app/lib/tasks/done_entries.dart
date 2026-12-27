import '../work/work_session.dart';
import 'task.dart';

/// A line in the list of what was done: a work entry, or a finished or cancelled task
/// no work was booked for (ADR-125).
typedef DoneEntry = ({DateTime day, WorkSessionInfo? work, TaskInfo? task});

/// Everything done, newest day first. A task with work shows by its entries, so nothing
/// stands there twice; a cancelled one stands there as well. [today] is for a task whose
/// day nobody knows.
List<DoneEntry> doneEntries({
  required List<WorkSessionInfo> sessions,
  required Iterable<TaskInfo> tasks,
  required Map<String, TaskProgressInfo> progress,
  required Iterable<TaskEventInfo> events,
  required DateTime today,
}) {
  final shown = visibleSessions(sessions);
  final byId = {for (final t in tasks) t.id: t};
  final worked = {for (final s in shown) ?s.taskId};
  final cancelled = <String, DateTime>{};
  for (final t in tasks) {
    if (progress[t.id]?.status != TaskStatus.cancelled) continue;
    for (final e in validEvents(events, t.id)) {
      if (e.kind == TaskEventKind.cancelled) cancelled[t.id] = berlinDay(e.ts);
    }
  }
  final entries = <DoneEntry>[
    for (final t in tasks)
      if (progress[t.id] case final p?)
        if (p.status == TaskStatus.cancelled ||
            (p.status == TaskStatus.done && !worked.contains(t.id)))
          (day: p.doneOn ?? cancelled[t.id] ?? t.dueDate ?? today, work: null, task: t),
    for (final s in shown) (day: berlinDay(s.startedAt), work: s, task: byId[s.taskId]),
  ];
  final order = {for (final (i, e) in entries.indexed) e: i};
  // Within a day tasks first, then the entries in their order, newest first.
  return entries..sort((a, b) {
    final byDay = b.day.compareTo(a.day);
    return byDay != 0 ? byDay : order[a]!.compareTo(order[b]!);
  });
}
