import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';

import '../api/api_exception.dart';
import '../core/time.dart';
import '../data/database.dart';
import 'sync_api.dart';

enum SyncOutcome { done, offline, failed }

class SyncReport {
  const SyncReport(this.outcome, {this.at, this.error});

  final SyncOutcome outcome;
  final DateTime? at;
  final Object? error;
}

/// Pushes the outbox and pulls server changes (docs/SPEC.md §5).
///
/// Runs decoupled from the UI: screens only write to the local database and
/// never wait for this (CLAUDE.md rule 1).
class SyncService {
  SyncService({required this.db, required this.api, this.batchSize = 500});

  final AppDatabase db;
  final SyncApi api;
  final int batchSize;

  Future<SyncReport>? _running;
  final _reports = StreamController<SyncReport>.broadcast();

  Stream<SyncReport> get reports => _reports.stream;

  /// Starts a sync run or joins the one already running.
  Future<SyncReport> run() => _running ??= _run().whenComplete(() => _running = null);

  Future<SyncReport> _run() async {
    SyncReport report;
    try {
      await _push();
      await _pull();
      report = SyncReport(SyncOutcome.done, at: AppTime.nowUtc());
    } on NetworkException catch (e) {
      report = SyncReport(SyncOutcome.offline, error: e);
    } on DeviceRevokedException {
      rethrow; // handled by the auth layer, which wipes the device
    } on Object catch (e) {
      report = SyncReport(SyncOutcome.failed, error: e);
    }
    if (!_reports.isClosed) _reports.add(report);
    return report;
  }

  Future<void> _push() async {
    while (true) {
      final batch =
          await (db.select(db.outbox)
                ..where((o) => o.status.equalsValue(OutboxStatus.pending))
                ..orderBy([(o) => OrderingTerm.asc(o.id)])
                ..limit(batchSize))
              .get();
      if (batch.isEmpty) return;

      await db.customUpdate(
        'UPDATE outbox SET attempts = attempts + 1 WHERE id IN (${batch.map((e) => e.id).join(',')})',
        updates: {db.outbox},
      );
      final results = await api.push([
        for (final entry in batch)
          PushItem(
            table: entry.targetTable,
            id: entry.rowId,
            payload: jsonDecode(entry.payload) as Map<String, Object?>,
          ),
      ]);
      final byId = {for (final r in results) r.id: r};

      await db.transaction(() async {
        for (final entry in batch) {
          final result = byId[entry.rowId];
          if (result == null) continue;
          switch (result.status) {
            case PushStatus.accepted:
            case PushStatus.duplicate:
              await (db.delete(db.outbox)..where((o) => o.id.equals(entry.id))).go();
              await _setRowState(entry.targetTable, entry.rowId, RowSyncState.synced, null);
            case PushStatus.conflict:
            case PushStatus.rejected:
              final reason = result.reason ?? result.status.name;
              await (db.update(db.outbox)..where((o) => o.id.equals(entry.id))).write(
                OutboxCompanion(status: const Value(OutboxStatus.rejected), reason: Value(reason)),
              );
              await _setRowState(entry.targetTable, entry.rowId, RowSyncState.rejected, reason);
          }
        }
      });
      if (batch.length < batchSize) return;
    }
  }

  Future<void> _setRowState(String table, String id, RowSyncState state, String? reason) async {
    if (table != 'sync_probes') return;
    await (db.update(db.syncProbes)..where((p) => p.id.equals(id))).write(
      SyncProbesCompanion(syncState: Value(state), rejectReason: Value(reason)),
    );
  }

  Future<void> _pull() async {
    var cursor = await db.pullCursor();
    while (true) {
      final page = await api.pull(cursor);
      // Rows and cursor are stored together, so an interrupted pull resumes cleanly.
      await db.transaction(() async {
        for (final change in page.changes) {
          await _apply(change);
        }
        await db.setPullCursor(page.cursor);
      });
      cursor = page.cursor;
      if (!page.hasMore) return;
    }
  }

  Future<void> _apply(PulledChange change) async {
    final d = change.data;
    switch (change.table) {
      case 'users':
        await db
            .into(db.localUsers)
            .insertOnConflictUpdate(
              LocalUsersCompanion.insert(
                id: change.id,
                displayName: d['display_name'] as String,
                role: d['role'] as String,
                language: d['language'] as String,
                active: d['active'] as bool,
                version: d['version'] as int,
                serverSeq: change.serverSeq,
              ),
            );
      case 'sync_probes':
        await db
            .into(db.syncProbes)
            .insertOnConflictUpdate(
              SyncProbesCompanion.insert(
                id: change.id,
                note: d['note'] as String,
                recordedAt: DateTime.parse(d['recorded_at'] as String),
                createdAt: DateTime.parse(d['created_at'] as String),
                createdBy: d['created_by'] as String,
                deviceId: Value(d['device_id'] as String?),
                correctsId: Value(d['corrects_id'] as String?),
                isReversal: Value(d['is_reversal'] as bool),
                serverSeq: Value(change.serverSeq),
                syncState: RowSyncState.synced,
              ),
            );
      default:
        // Table from a newer server. The cursor still advances, so an app update
        // that adds a table must reset the cursor in its Drift migration.
        break;
    }
  }

  Future<void> dispose() => _reports.close();
}
