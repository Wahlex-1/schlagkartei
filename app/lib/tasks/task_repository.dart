import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';

import '../api/api_client.dart';
import '../core/time.dart';
import '../data/database.dart';
import '../sync/sync_api.dart';
import 'task.dart';

/// Tasks and their events, independent of the platform (ADR-013, ADR-032).
abstract class TaskRepository {
  /// Active tasks by due date, drafts included: read them through `tasksProvider`,
  /// which leaves out what this person must not see (ADR-124).
  Stream<List<TaskInfo>> watchTasks();

  Stream<List<TaskEventInfo>> watchEvents();

  Future<void> recordEvent(TaskEventInfo event);

  /// A new task of `staff` (ADR-126), also offline; `admin` uses the admin API.
  Future<void> create(TaskInfo task, {required String userId});

  /// Fetch again after an admin edit; a no-op where data arrives by sync.
  Future<void> refresh();

  void dispose() {}
}

/// Mobile: tasks come by pull, events land in the local database and the outbox.
class LocalTaskRepository implements TaskRepository {
  LocalTaskRepository({required this.db, required this.deviceId, required this.onWritten});

  final AppDatabase db;
  final String deviceId;

  /// Asks the sync to run soon; must not block the caller.
  final void Function() onWritten;

  @override
  Stream<List<TaskInfo>> watchTasks() =>
      (db.select(db.localTasks)..where((t) => t.active.equals(true))).watch().map(
        (rows) => sortTasks([
          for (final r in rows)
            TaskInfo.fromJson({
              'id': r.id,
              'title': r.title,
              'work_type_id': r.workTypeId,
              'plot_ids': r.plotIds,
              'due_date': r.dueDate?.toIso8601String(),
              'priority': r.priority,
              'assigned_user_ids': r.assignedUserIds,
              'notes': r.notes,
              'spray_plan_id': r.sprayPlanId,
              'fertiliser_plan_id': r.fertiliserPlanId,
              'needs_record': r.needsRecord,
              'materials': r.materials,
              'treatment': r.treatment,
              'released': r.released,
              'created_by': r.createdBy,
              'provisional_until': r.provisionalUntil?.toUtc().toIso8601String(),
              'reject_reason': r.rejectReason,
              'active': r.active,
              'version': r.version,
            }),
        ]),
      );

  @override
  Stream<List<TaskEventInfo>> watchEvents() =>
      (db.select(db.localTaskEvents)..orderBy([(e) => OrderingTerm.asc(e.ts)])).watch().map(
        (rows) => [
          for (final r in rows)
            TaskEventInfo(
              id: r.id,
              taskId: r.taskId,
              kind: TaskEventKind.fromWire(r.kind),
              plotId: r.plotId,
              ts: r.ts.toUtc(),
              text: r.eventText,
              isReversal: r.isReversal,
              correctsId: r.correctsId,
              createdBy: r.createdBy,
              syncState: r.syncState,
              rejectReason: r.rejectReason,
            ),
        ],
      );

  @override
  Future<void> recordEvent(TaskEventInfo e) async {
    await db.transaction(() async {
      await db
          .into(db.localTaskEvents)
          .insert(
            LocalTaskEventsCompanion.insert(
              id: e.id,
              taskId: e.taskId,
              kind: e.kind.wire,
              plotId: Value(e.plotId),
              ts: e.ts,
              eventText: Value(e.text),
              createdAt: DateTime.now().toUtc(),
              createdBy: e.createdBy,
              deviceId: Value(deviceId),
              correctsId: Value(e.correctsId),
              isReversal: Value(e.isReversal),
              syncState: RowSyncState.pending,
            ),
          );
      await db
          .into(db.outbox)
          .insert(
            OutboxCompanion.insert(
              targetTable: 'task_events',
              rowId: e.id,
              payload: jsonEncode(e.toPayload()),
              createdAt: DateTime.now().toUtc(),
              status: OutboxStatus.pending,
            ),
          );
    });
    onWritten();
  }

  @override
  Future<void> create(TaskInfo t, {required String userId}) async {
    final body = t.toJson(withMaterials: true);
    await db.transaction(() async {
      await db
          .into(db.localTasks)
          .insert(
            LocalTasksCompanion.insert(
              id: t.id,
              title: Value(t.title),
              workTypeId: t.workTypeId,
              plotIds: jsonEncode(t.plotIds),
              dueDate: Value(t.dueDate),
              priority: t.priority.name,
              assignedUserIds: jsonEncode(t.assignedUserIds),
              notes: Value(t.notes),
              materials: Value(jsonEncode(body['materials'])),
              treatment: Value(t.treatment == null ? null : jsonEncode(body['treatment'])),
              createdBy: Value(userId),
              // The server counts from the arrival there.
              provisionalUntil: Value(AppTime.nowUtc().add(const Duration(days: 7))),
              active: true,
              version: 1,
              serverSeq: 0,
            ),
          );
      await db
          .into(db.outbox)
          .insert(
            OutboxCompanion.insert(
              targetTable: 'tasks',
              rowId: t.id,
              // Never a draft; the server does not take the field.
              payload: jsonEncode(body..remove('released')),
              createdAt: DateTime.now().toUtc(),
              status: OutboxStatus.pending,
            ),
          );
    });
    onWritten();
  }

  @override
  Future<void> refresh() async {}

  @override
  void dispose() {}
}

/// Due tasks first, then without date; high priority first on the same day.
List<TaskInfo> sortTasks(List<TaskInfo> tasks) => tasks
  ..sort((a, b) {
    final da = a.dueDate, db = b.dueDate;
    if (da != db) {
      if (da == null) return 1;
      if (db == null) return -1;
      return da.compareTo(db);
    }
    return b.priority.index.compareTo(a.priority.index);
  });

/// A task event the server did not accept; [reason] as in the push result.
class TaskEventRejected implements Exception {
  const TaskEventRejected(this.reason);

  final String reason;

  @override
  String toString() => 'TaskEventRejected($reason)';
}

/// Web: online only (ADR-013); reads the task API and records through sync push.
class RemoteTaskRepository implements TaskRepository {
  RemoteTaskRepository(this.api);

  final ApiClient api;
  final _changes = StreamController<void>.broadcast();
  late final SyncApi _sync = HttpSyncApi(api);

  Stream<T> _watch<T>(Future<T> Function() load) async* {
    yield await load();
    await for (final _ in _changes.stream) {
      yield await load();
    }
  }

  @override
  Stream<List<TaskInfo>> watchTasks() => _watch(
    () async => sortTasks([
      for (final t in await api.get('/api/v1/tasks') as List<dynamic>)
        TaskInfo.fromJson(t as Map<String, dynamic>),
    ]),
  );

  @override
  Stream<List<TaskEventInfo>> watchEvents() => _watch(
    () async => [
      for (final e in await api.get('/api/v1/tasks/events') as List<dynamic>)
        TaskEventInfo.fromJson(e as Map<String, dynamic>),
    ],
  );

  @override
  Future<void> recordEvent(TaskEventInfo e) async {
    final [result] = await _sync.push([
      PushItem(table: 'task_events', id: e.id, payload: e.toPayload()),
    ]);
    _changes.add(null);
    if (result.status == PushStatus.rejected || result.status == PushStatus.conflict) {
      throw TaskEventRejected(result.reason ?? result.status.name);
    }
  }

  @override
  Future<void> create(TaskInfo task, {required String userId}) =>
      throw UnsupportedError('staff create tasks in the app only');

  @override
  Future<void> refresh() async => _changes.add(null);

  @override
  void dispose() => unawaited(_changes.close());
}
