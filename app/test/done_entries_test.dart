import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/tasks/done_entries.dart';
import 'package:schlagkartei/tasks/task.dart';
import 'package:schlagkartei/work/work_session.dart';

/// The list of what was done: work entries and tasks without any (ADR-125).
void main() {
  TaskInfo task(String id) =>
      TaskInfo(id: id, workTypeId: 'w', plotIds: const ['p'], active: true, version: 1);
  WorkSessionInfo work(DateTime at, {String? task}) => const WorkBookings(userId: 'u').create(
    crewUserIds: const ['u'],
    workTypeId: 'w',
    taskId: task,
    source: 'manual',
    segments: [
      WorkSegment(
        plotId: 'p',
        plotAreaM2: 1000,
        startedAt: at,
        endedAt: at.add(const Duration(hours: 1)),
      ),
    ],
  );
  TaskEventInfo event(String task, TaskEventKind kind, DateTime ts) =>
      const TaskBookings(userId: 'u').event(task, kind, ts: ts);

  test('newest day first, a task with work only by its entries, cancelled ones too', () {
    final tasks = [
      for (final id in ['open', 'worked', 'ticked', 'cancelled']) task(id),
    ];
    // 23:30 UTC is the next day in Berlin.
    final late = work(DateTime.utc(2026, 6, 3, 23, 30), task: 'worked');
    final morning = work(DateTime.utc(2026, 6, 2, 6));
    final reversed = work(DateTime.utc(2026, 6, 5, 6), task: 'open');
    final sessions = [const WorkBookings(userId: 'u').reversal(reversed), reversed, late, morning];
    final events = [
      event('ticked', TaskEventKind.done, DateTime.utc(2026, 6, 2, 10)),
      event('cancelled', TaskEventKind.cancelled, DateTime.utc(2026, 6, 1, 10)),
    ];
    final entries = doneEntries(
      sessions: sessions,
      tasks: tasks,
      progress: {for (final t in tasks) t.id: taskProgress(t, events: events, sessions: sessions)},
      events: events,
      today: DateTime.utc(2026, 7),
    );
    expect(
      [for (final e in entries) (e.day, e.work?.id, e.task?.id)],
      [
        (DateTime.utc(2026, 6, 4), late.id, 'worked'),
        (DateTime.utc(2026, 6, 2), null, 'ticked'),
        (DateTime.utc(2026, 6, 2), morning.id, null),
        (DateTime.utc(2026, 6), null, 'cancelled'),
      ],
    );
  });
}
