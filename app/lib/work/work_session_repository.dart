import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';

import '../api/api_client.dart';
import '../data/database.dart';
import '../sync/sync_api.dart';
import 'work_session.dart';

/// A person who can be entered in a crew.
typedef CrewMember = ({String id, String name});

/// Recorded work, independent of the platform (ADR-013, ADR-031).
abstract class WorkSessionRepository {
  /// All entries including reversals, newest first.
  Stream<List<WorkSessionInfo>> watchAll();

  /// People the signed-in person may enter as crew; only themselves unless they
  /// may lead a crew.
  Future<List<CrewMember>> crewCandidates();

  /// Names of all people the signed-in person may see, for display.
  Future<Map<String, String>> names();

  Future<void> record(WorkSessionInfo session);

  void dispose() {}
}

/// Mobile: everything lands in the local database and the outbox (rule 1).
class LocalWorkSessionRepository implements WorkSessionRepository {
  LocalWorkSessionRepository({
    required this.db,
    required this.userId,
    required this.deviceId,
    required this.onWritten,
  });

  final AppDatabase db;
  final String userId;
  final String deviceId;

  /// Asks the sync to run soon; must not block the caller.
  final void Function() onWritten;

  @override
  Stream<List<WorkSessionInfo>> watchAll() => db
      .customSelect('SELECT 1', readsFrom: {db.localWorkSessions, db.localWorkRecords})
      .watch()
      .asyncMap((_) => _load());

  Future<List<WorkSessionInfo>> _load() async {
    final rows = await (db.select(
      db.localWorkSessions,
    )..orderBy([(s) => OrderingTerm.desc(s.startedAt), (s) => OrderingTerm.desc(s.id)])).get();
    final records = <String, List<WorkRecordInfo>>{};
    for (final r in await db.select(db.localWorkRecords).get()) {
      records
          .putIfAbsent(r.sessionId, () => [])
          .add(
            WorkRecordInfo(
              id: r.id,
              userId: r.userId,
              plotId: r.plotId,
              startedAt: r.startedAt.toUtc(),
              endedAt: r.endedAt.toUtc(),
              workedAreaM2: r.workedAreaM2,
              workedRows: r.workedRows,
              workedSharePct: r.workedSharePct,
              fieldTimeS: r.fieldTimeS,
              transitTimeS: r.transitTimeS,
            ),
          );
    }
    return [
      for (final s in rows)
        WorkSessionInfo(
          id: s.id,
          crewUserIds: [for (final id in jsonDecode(s.crewUserIds) as List<dynamic>) id as String],
          helpers: s.helpers,
          workTypeId: s.workTypeId,
          machineId: s.machineId,
          implementId: s.implementId,
          taskId: s.taskId,
          startedAt: s.startedAt.toUtc(),
          endedAt: s.endedAt.toUtc(),
          source: s.source,
          note: s.note,
          isReversal: s.isReversal,
          correctsId: s.correctsId,
          createdBy: s.createdBy,
          syncState: s.syncState,
          rejectReason: s.rejectReason,
          records: (records[s.id] ?? [])..sort((a, b) => a.id.compareTo(b.id)),
        ),
    ];
  }

  @override
  Future<List<CrewMember>> crewCandidates() async {
    final users =
        await (db.select(db.localUsers)
              ..where((u) => u.active.equals(true))
              ..orderBy([(u) => OrderingTerm.asc(u.displayName)]))
            .get();
    final me = users.where((u) => u.id == userId).firstOrNull;
    // The device may still know everyone after the permission was taken away.
    final mayLead = me != null && (me.role != 'seasonal' || me.canLeadCrew);
    return [
      for (final u in users)
        if (mayLead || u.id == userId) (id: u.id, name: u.displayName),
    ];
  }

  @override
  Future<Map<String, String>> names() async => {
    for (final u in await db.select(db.localUsers).get()) u.id: u.displayName,
  };

  @override
  Future<void> record(WorkSessionInfo s) async {
    await db.transaction(() async {
      await db
          .into(db.localWorkSessions)
          .insert(
            LocalWorkSessionsCompanion.insert(
              id: s.id,
              crewUserIds: jsonEncode(s.crewUserIds),
              helpers: Value(s.helpers),
              workTypeId: s.workTypeId,
              machineId: Value(s.machineId),
              implementId: Value(s.implementId),
              taskId: Value(s.taskId),
              startedAt: s.startedAt,
              endedAt: s.endedAt,
              source: s.source,
              note: Value(s.note),
              createdAt: DateTime.now().toUtc(),
              createdBy: s.createdBy,
              deviceId: Value(deviceId),
              correctsId: Value(s.correctsId),
              isReversal: Value(s.isReversal),
              syncState: RowSyncState.pending,
            ),
          );
      for (final r in s.records) {
        await db
            .into(db.localWorkRecords)
            .insert(
              LocalWorkRecordsCompanion.insert(
                id: r.id,
                sessionId: s.id,
                userId: r.userId,
                plotId: Value(r.plotId),
                startedAt: r.startedAt,
                endedAt: r.endedAt,
                workedAreaM2: Value(r.workedAreaM2),
                workedRows: Value(r.workedRows),
                workedSharePct: Value(r.workedSharePct),
                fieldTimeS: Value(r.fieldTimeS),
                transitTimeS: Value(r.transitTimeS),
              ),
            );
      }
      await db
          .into(db.outbox)
          .insert(
            OutboxCompanion.insert(
              targetTable: 'work_sessions',
              rowId: s.id,
              payload: jsonEncode(s.toPayload()),
              createdAt: DateTime.now().toUtc(),
              status: OutboxStatus.pending,
            ),
          );
    });
    onWritten();
  }

  @override
  void dispose() {}
}

/// An entry the server did not accept; [reason] as in the push result.
class WorkSessionRejected implements Exception {
  const WorkSessionRejected(this.reason);

  final String reason;

  @override
  String toString() => 'WorkSessionRejected($reason)';
}

/// Web: online only (ADR-013); reads the work API and records through sync push.
class RemoteWorkSessionRepository implements WorkSessionRepository {
  RemoteWorkSessionRepository(this.api);

  final ApiClient api;
  final _changes = StreamController<void>.broadcast();
  late final SyncApi _sync = HttpSyncApi(api);

  @override
  Stream<List<WorkSessionInfo>> watchAll() async* {
    yield await _load();
    await for (final _ in _changes.stream) {
      yield await _load();
    }
  }

  Future<List<WorkSessionInfo>> _load() async => [
    for (final s in await api.get('/api/v1/work-sessions') as List<dynamic>)
      WorkSessionInfo.fromJson(s as Map<String, dynamic>),
  ];

  Future<List<Map<String, dynamic>>> _people() async => [
    for (final u in await api.get('/api/v1/work-sessions/people') as List<dynamic>)
      u as Map<String, dynamic>,
  ];

  @override
  Future<List<CrewMember>> crewCandidates() async => [
    for (final u in await _people())
      if (u['active'] as bool) (id: u['id'] as String, name: u['display_name'] as String),
  ];

  @override
  Future<Map<String, String>> names() async => {
    for (final u in await _people()) u['id'] as String: u['display_name'] as String,
  };

  @override
  Future<void> record(WorkSessionInfo s) async {
    final [result] = await _sync.push([
      PushItem(table: 'work_sessions', id: s.id, payload: s.toPayload()),
    ]);
    _changes.add(null);
    if (result.status == PushStatus.rejected || result.status == PushStatus.conflict) {
      throw WorkSessionRejected(result.reason ?? result.status.name);
    }
  }

  @override
  void dispose() => unawaited(_changes.close());
}
