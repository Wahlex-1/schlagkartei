import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';

import '../api/api_client.dart';
import '../core/ids.dart';
import '../core/time.dart';
import '../sync/sync_api.dart';
import 'database.dart';

/// Access to the Phase 0 test records, independent of the platform (ADR-013).
abstract class ProbeRepository {
  Stream<List<SyncProbe>> watchAll();
  Future<void> create(String note);
}

/// Mobile: write locally plus outbox, never wait for the network (rule 1).
class LocalProbeRepository implements ProbeRepository {
  LocalProbeRepository({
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
  Stream<List<SyncProbe>> watchAll() => (db.select(
    db.syncProbes,
  )..orderBy([(p) => OrderingTerm.desc(p.recordedAt), (p) => OrderingTerm.desc(p.id)])).watch();

  @override
  Future<void> create(String note) async {
    final id = newId();
    final now = AppTime.nowUtc();
    await db.transaction(() async {
      await db
          .into(db.syncProbes)
          .insert(
            SyncProbesCompanion.insert(
              id: id,
              note: note,
              recordedAt: now,
              createdAt: now,
              createdBy: userId,
              deviceId: Value(deviceId),
              syncState: RowSyncState.pending,
            ),
          );
      await db
          .into(db.outbox)
          .insert(
            OutboxCompanion.insert(
              targetTable: 'sync_probes',
              rowId: id,
              payload: jsonEncode({
                'note': note,
                'recorded_at': now.toIso8601String(),
                'is_reversal': false,
              }),
              createdAt: now,
              status: OutboxStatus.pending,
            ),
          );
    });
    onWritten();
  }
}

/// Web: online-only, reads and writes through the API (ADR-013).
class RemoteProbeRepository implements ProbeRepository {
  RemoteProbeRepository({required this.api, required this.userId});

  final ApiClient api;
  final String userId;
  final _changes = StreamController<void>.broadcast();

  late final SyncApi _sync = HttpSyncApi(api);

  @override
  Stream<List<SyncProbe>> watchAll() async* {
    yield await _load();
    await for (final _ in _changes.stream) {
      yield await _load();
    }
  }

  Future<List<SyncProbe>> _load() async {
    final probes = <SyncProbe>[];
    var cursor = 0;
    while (true) {
      final page = await _sync.pull(cursor);
      for (final c in page.changes.where((c) => c.table == 'sync_probes')) {
        final d = c.data;
        probes.add(
          SyncProbe(
            id: c.id,
            note: d['note'] as String,
            recordedAt: DateTime.parse(d['recorded_at'] as String),
            createdAt: DateTime.parse(d['created_at'] as String),
            createdBy: d['created_by'] as String,
            deviceId: d['device_id'] as String?,
            correctsId: d['corrects_id'] as String?,
            isReversal: d['is_reversal'] as bool,
            serverSeq: c.serverSeq,
            syncState: RowSyncState.synced,
          ),
        );
      }
      cursor = page.cursor;
      if (!page.hasMore) break;
    }
    probes.sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
    return probes;
  }

  @override
  Future<void> create(String note) async {
    final results = await _sync.push([
      PushItem(
        table: 'sync_probes',
        id: newId(),
        payload: {
          'note': note,
          'recorded_at': AppTime.nowUtc().toIso8601String(),
          'is_reversal': false,
        },
      ),
    ]);
    final result = results.single;
    if (result.status == PushStatus.rejected || result.status == PushStatus.conflict) {
      throw StateError(result.reason ?? result.status.name);
    }
    _changes.add(null);
  }
}
