import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/data/database.dart';
import 'package:schlagkartei/spray/spray_application.dart';
import 'package:schlagkartei/sync/sync_api.dart';
import 'package:schlagkartei/sync/sync_service.dart';
import 'package:schlagkartei/tasks/task.dart';
import 'package:schlagkartei/tasks/task_repository.dart';
import 'package:schlagkartei/work/live_work.dart';
import 'package:schlagkartei/work/work_session.dart';

class _Server implements SyncApi {
  final pushed = <PushItem>[];
  var changes = <PulledChange>[];

  @override
  Future<List<PushResult>> push(List<PushItem> items) async {
    pushed.addAll(items);
    return [for (final i in items) PushResult(id: i.id, status: PushStatus.accepted)];
  }

  @override
  Future<PullPage> pull(int cursor) async => cursor > 0
      ? PullPage(changes: const [], cursor: cursor, hasMore: false)
      : PullPage(changes: changes, cursor: changes.length, hasMore: false);
}

DateTime _at(int hour, [int minute = 0, int second = 0]) =>
    DateTime.utc(2026, 5, 4, hour, minute, second);

const _task = TaskInfo(
  id: 't1',
  workTypeId: 'pruning',
  plotIds: ['p1', 'p2', 'p3'],
  active: true,
  version: 1,
  assignedUserIds: ['anna'],
);

const _leader = WorkBookings(userId: 'leader');
const _events = TaskBookings(userId: 'anna');

WorkSessionInfo _work(
  String plot, {
  AreaMode mode = AreaMode.full,
  String? task = 't1',
  num amount = 3,
}) => _leader.create(
  crewUserIds: ['leader', 'anna'],
  workTypeId: 'pruning',
  taskId: task,
  segments: [
    WorkSegment(
      plotId: plot,
      plotAreaM2: 1000,
      plotRowCount: 10,
      startedAt: _at(6),
      endedAt: _at(8),
      areaMode: mode,
      rows: mode == AreaMode.rows ? amount.toInt() : null,
      sharePct: mode == AreaMode.share ? amount.toDouble() : null,
    ),
  ],
);

void main() {
  group('task progress', () {
    test('a new task is open', () {
      final p = taskProgress(_task, events: const [], sessions: const []);

      expect(p.status, TaskStatus.open);
      expect(p.plots.values.toSet(), {PlotProgress.open});
    });

    test('full work finishes a plot, partial work starts it', () {
      final p = taskProgress(
        _task,
        events: const [],
        sessions: [
          _work('p1'),
          _work('p2', mode: AreaMode.rows),
          _work('p3', task: null),
        ],
      );

      expect(p.plots, {
        'p1': PlotProgress.done,
        'p2': PlotProgress.started,
        'p3': PlotProgress.open,
      });
      expect(p.doneBy, {'p1': DoneBy.work});
      expect(p.status, TaskStatus.inProgress);
      expect(p.workTime, const Duration(hours: 8));
    });

    test('parts that add up to the whole plot finish it', () {
      final p = taskProgress(
        _task,
        events: const [],
        sessions: [
          _work('p1', mode: AreaMode.rows, amount: 4),
          _work('p1', mode: AreaMode.rows, amount: 6),
          _work('p2', mode: AreaMode.share, amount: 33.3),
          _work('p2', mode: AreaMode.share, amount: 33.3),
          _work('p2', mode: AreaMode.share, amount: 33.4),
          _work('p3', mode: AreaMode.rows, amount: 4),
          _work('p3', mode: AreaMode.share, amount: 50),
        ],
        rowCounts: const {'p1': 10, 'p3': 10},
      );

      expect(p.plots, {
        'p1': PlotProgress.done,
        'p2': PlotProgress.done,
        'p3': PlotProgress.started,
      });
      expect(p.doneBy, {'p1': DoneBy.work, 'p2': DoneBy.work});
    });

    test('progress by area: done plots in full, started ones by their share', () {
      final p = taskProgress(
        _task,
        events: const [],
        sessions: [
          _work('p1'),
          _work('p2', mode: AreaMode.rows, amount: 4),
        ],
        rowCounts: const {'p2': 10},
        areasM2: const {'p1': 5000, 'p2': 10000, 'p3': 2000},
      );

      expect(p.totalAreaM2, 17000);
      expect(p.doneAreaM2, closeTo(9000, 0.001));
      expect(p.areaFraction, closeTo(9000 / 17000, 0.001));
    });

    test('a reversed part no longer adds up', () {
      final part = _work('p1', mode: AreaMode.rows, amount: 6);
      final p = taskProgress(
        _task,
        events: const [],
        sessions: [
          _work('p1', mode: AreaMode.rows, amount: 4),
          part,
          _leader.reversal(part),
        ],
        rowCounts: const {'p1': 10},
      );

      expect(p.plots['p1'], PlotProgress.started);
    });

    test('reversed work no longer counts', () {
      final work = _work('p1');
      final p = taskProgress(_task, events: const [], sessions: [work, _leader.reversal(work)]);

      expect(p.plots['p1'], PlotProgress.open);
      expect(p.workTime, Duration.zero);
    });

    test('a manual tick finishes a plot until it is taken back', () {
      final tick = _events.event('t1', TaskEventKind.plotDone, ts: _at(9), plotId: 'p2');
      final ticked = taskProgress(
        _task,
        events: [tick],
        sessions: [_work('p2', mode: AreaMode.rows)],
      );
      expect(ticked.plots['p2'], PlotProgress.done);
      expect(ticked.doneBy['p2'], DoneBy.manual);
      expect(ticked.manualDone['p2']?.id, tick.id);

      final back = _events.reversal(tick, ts: _at(10));
      final undone = taskProgress(_task, events: [tick, back], sessions: const []);
      expect(undone.plots['p2'], PlotProgress.open);
    });

    test('all plots done makes the task done; cancelled wins', () {
      final sessions = [_work('p1'), _work('p2'), _work('p3')];
      expect(taskProgress(_task, events: const [], sessions: sessions).status, TaskStatus.done);
      final cancel = const TaskBookings(userId: 'admin')
          .event('t1', TaskEventKind.cancelled, ts: _at(12));
      expect(
        taskProgress(_task, events: [cancel], sessions: sessions).status,
        TaskStatus.cancelled,
      );
    });

    test('started events and done events of admin', () {
      final started = _events.event('t1', TaskEventKind.started, ts: _at(5));
      expect(
        taskProgress(_task, events: [started], sessions: const []).status,
        TaskStatus.inProgress,
      );
      final done = const TaskBookings(userId: 'admin').event('t1', TaskEventKind.done, ts: _at(5));
      expect(taskProgress(_task, events: [done], sessions: const []).status, TaskStatus.done);
    });

    test('the task of a spray plan is done by its applications', () {
      const sprayTask = TaskInfo(
        id: 't2',
        workTypeId: 'plant_protection',
        plotIds: ['p1', 'p2'],
        sprayPlanId: 'plan',
        active: true,
        version: 1,
      );
      final application = const ApplicationBookings(userId: 'staff')
          .create(
            planId: 'plan',
            applicatorUserId: 'staff',
            startedAt: _at(6),
            bbchStage: '61',
            plots: [(plotId: 'p1', areaM2: 1000, crop: 'VITVI')],
            items: [(productId: 'x', dosePerHa: 1, total: 0.1)],
          )
          .application;

      final p = taskProgress(
        sprayTask,
        events: const [],
        sessions: const [],
        applications: [application],
      );

      expect(p.plots, {'p1': PlotProgress.done, 'p2': PlotProgress.open});
      expect(p.doneBy['p1'], DoneBy.application);
    });

    test('seasonal workers only work on tasks assigned to them', () {
      expect(_task.mayWorkOn(userId: 'anna', seasonal: true), isTrue);
      expect(_task.mayWorkOn(userId: 'bogdan', seasonal: true), isFalse);
      expect(_task.mayWorkOn(userId: 'bogdan', seasonal: false), isTrue);
    });

    test('tasks are sorted by due date, then priority', () {
      final tasks = sortTasks([
        TaskInfo(id: 'none', workTypeId: 'w', plotIds: const [], active: true, version: 1),
        TaskInfo(
          id: 'late',
          workTypeId: 'w',
          plotIds: const [],
          active: true,
          version: 1,
          dueDate: DateTime.utc(2026, 6),
        ),
        TaskInfo(
          id: 'early-low',
          workTypeId: 'w',
          plotIds: const [],
          active: true,
          version: 1,
          dueDate: DateTime.utc(2026, 5),
          priority: TaskPriority.low,
        ),
        TaskInfo(
          id: 'early-high',
          workTypeId: 'w',
          plotIds: const [],
          active: true,
          version: 1,
          dueDate: DateTime.utc(2026, 5),
          priority: TaskPriority.high,
        ),
      ]);
      expect([for (final t in tasks) t.id], ['early-high', 'early-low', 'late', 'none']);
    });
  });

  group('live work', () {
    test('switching plots ends the running part at the tap', () {
      var work = LiveWork.start(
        crewUserIds: ['leader', 'anna'],
        workTypeId: 'pruning',
        taskId: 't1',
        plotId: 'p1',
        now: _at(6, 0, 30).add(const Duration(milliseconds: 400)),
      );
      expect(work.running, isTrue);
      expect(work.current?.plotId, 'p1');

      work = work.switchTo('p2', _at(8));
      work = work.pause(_at(9));
      expect(work.running, isFalse);
      expect(work.elapsedAt(_at(12)), const Duration(hours: 2, minutes: 59, seconds: 30));
      work = work.switchTo('p2', _at(9, 30));
      work = work.switchTo('p3', _at(9, 30, 40));

      final parts = work.finish(_at(11));
      expect(
        [for (final p in parts) (p.plotId, p.startedAt, p.endedAt)],
        [('p1', _at(6, 0, 30), _at(8)), ('p2', _at(8), _at(9)), ('p3', _at(9, 30, 40), _at(11))],
      );
      expect(LiveWork.fromJson(work.toJson()).toJson(), work.toJson());
    });

    test('ticking off keeps the plots and when, without times', () {
      var work = LiveWork.start(
        crewUserIds: ['anna'],
        workTypeId: 'pruning',
        taskId: 't1',
        check: true,
        gps: true,
        now: _at(6),
      );
      expect(work.gps, isFalse);
      work = work.toggle('p1', _at(7)).toggle('p2', _at(8)).toggle('p1', _at(9));
      work = work.toggle('p3', _at(10, 0, 0).add(const Duration(milliseconds: 700)));
      expect(work.checked, {'p2': _at(8), 'p3': _at(10)});
      expect(LiveWork.fromJson(work.toJson()).toJson(), work.toJson());

      // Booked like the work mode does: one moment per plot, nothing in the reports.
      final segments = [
        for (final e in work.checked.entries)
          WorkSegment(
            plotId: e.key,
            plotAreaM2: 1000,
            plotRowCount: 10,
            startedAt: e.value,
            endedAt: e.value,
          ),
      ];
      expect(checkSegments(segments, countsArea: true, untimed: true), isEmpty);
      expect(checkSegments(segments, countsArea: true), hasLength(2));
      expect(
        checkSegments(
          [WorkSegment(startedAt: _at(8), endedAt: _at(8))],
          countsArea: false,
          untimed: true,
        ),
        [isA<PlotMissing>()],
      );
      final session = _leader.create(
        crewUserIds: ['anna'],
        workTypeId: 'pruning',
        taskId: 't1',
        source: checkSource,
        segments: segments,
      );
      expect(session.isCheck, isTrue);
      expect((session.startedAt, session.endedAt), (_at(8), _at(10)));
      expect(session.fieldTime, Duration.zero);
      expect(session.toPayload()['source'], 'check');

      // It still finishes the plots of the task.
      final p = taskProgress(_task, events: const [], sessions: [session]);
      expect(p.plots, {'p1': PlotProgress.open, 'p2': PlotProgress.done, 'p3': PlotProgress.done});
    });

    test('survives a restart in the local database', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final store = LiveWorkStore(db);
      final work = LiveWork.start(crewUserIds: ['anna'], workTypeId: 'pruning', now: _at(6));

      await store.save(work);
      expect((await store.load())?.toJson(), work.toJson());
      await store.save(null);
      expect(await store.load(), isNull);
    });
  });

  group('local task repository', () {
    late AppDatabase db;
    late _Server server;
    late SyncService sync;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      server = _Server();
      sync = SyncService(db: db, api: server);
    });

    tearDown(() async {
      await sync.dispose();
      await db.close();
    });

    test('pulls tasks and pushes events recorded offline', () async {
      server.changes = [
        const PulledChange(
          table: 'tasks',
          id: 't1',
          serverSeq: 1,
          data: {
            'title': null,
            'work_type_id': 'pruning',
            'plot_ids': ['p1'],
            'due_date': '2026-02-28',
            'priority': 'high',
            'assigned_user_ids': ['anna'],
            'notes': null,
            'spray_plan_id': null,
            'needs_record': true,
            'active': true,
            'version': 1,
          },
        ),
      ];
      await sync.run();
      final repo = LocalTaskRepository(db: db, deviceId: 'd1', onWritten: () {});

      final [task] = await repo.watchTasks().first;
      expect(task.dueDate, DateTime.utc(2026, 2, 28));
      expect(task.priority, TaskPriority.high);
      expect(task.assignedUserIds, ['anna']);
      expect(task.needsRecord, isTrue);

      final tick = _events.event('t1', TaskEventKind.plotDone, ts: _at(9), plotId: 'p1');
      await repo.recordEvent(tick);
      final [stored] = await repo.watchEvents().first;
      expect(stored.kind, TaskEventKind.plotDone);
      expect(stored.syncState, RowSyncState.pending);

      await sync.run();
      expect(server.pushed.single.table, 'task_events');
      expect(server.pushed.single.payload['kind'], 'plot_done');
      expect((await repo.watchEvents().first).single.syncState, RowSyncState.synced);
    });
  });
}
