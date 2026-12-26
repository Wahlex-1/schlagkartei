import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';

import '../api/api_client.dart';
import '../data/database.dart';
import '../sync/sync_api.dart';
import 'fertilising.dart';

/// Fertiliser plans and records, independent of the platform (ADR-013, ADR-091).
abstract class FertilisingRepository {
  /// Active plans, newest first.
  Stream<List<FertiliserPlanInfo>> watchPlans();

  /// All records of a harvest year including reversals.
  Stream<List<FertiliserRecordInfo>> watchRecords(int season);

  /// Plots with a record per plan, over all harvest years.
  Stream<Map<String, Set<String>>> watchRecordedPlots();

  /// Stores rows together, in the given order (a reversal before its new row).
  Future<void> save(List<FertiliserRecordInfo> rows);

  void dispose() {}
}

/// A record as kept on the device.
FertiliserRecordInfo fertiliserRecordOf(LocalFertiliserRecord r) => FertiliserRecordInfo(
  id: r.id,
  plotId: r.plotId,
  productId: r.productId,
  appliedOn: r.appliedOn.toUtc(),
  season: r.season,
  amountKgPerHa: r.amountKgPerHa,
  areaM2: r.areaM2,
  planId: r.planId,
  taskId: r.taskId,
  applicatorUserId: r.applicatorUserId,
  notes: r.notes,
  productName: r.productName,
  isReversal: r.isReversal,
  correctsId: r.correctsId,
  createdBy: r.createdBy,
  syncState: r.syncState,
  rejectReason: r.rejectReason,
);

/// Mobile: everything lands in the local database and the outbox (rule 1).
class LocalFertilisingRepository implements FertilisingRepository {
  LocalFertilisingRepository({required this.db, required this.deviceId, required this.onWritten});

  final AppDatabase db;
  final String deviceId;

  /// Asks the sync to run soon; must not block the caller.
  final void Function() onWritten;

  @override
  Stream<List<FertiliserPlanInfo>> watchPlans() =>
      (db.select(db.localFertiliserPlans)
            ..where((p) => p.active.equals(true))
            ..orderBy([(p) => OrderingTerm.desc(p.plannedDate)]))
          .watch()
          .map(
            (rows) => [
              for (final r in rows)
                FertiliserPlanInfo(
                  id: r.id,
                  plannedDate: r.plannedDate.toUtc(),
                  plotIds: [for (final p in jsonDecode(r.plotIds) as List<dynamic>) p as String],
                  productId: r.productId,
                  amountKgPerHa: r.amountKgPerHa,
                  notes: r.notes,
                  status: FertiliserPlanStatus.fromWire(r.status),
                  active: r.active,
                  version: r.version,
                ),
            ],
          );

  @override
  Stream<List<FertiliserRecordInfo>> watchRecords(int season) =>
      (db.select(db.localFertiliserRecords)..where((r) => r.season.equals(season))).watch().map(
        (rows) => [for (final r in rows) fertiliserRecordOf(r)],
      );

  @override
  Stream<Map<String, Set<String>>> watchRecordedPlots() => db
      .select(db.localFertiliserRecords)
      .watch()
      .map((rows) => recordedFertiliserPlots(rows.map(fertiliserRecordOf)));

  @override
  Future<void> save(List<FertiliserRecordInfo> rows) async {
    await db.transaction(() async {
      for (final r in rows) {
        await db
            .into(db.localFertiliserRecords)
            .insert(
              LocalFertiliserRecordsCompanion.insert(
                id: r.id,
                plotId: r.plotId,
                productId: r.productId,
                appliedOn: r.appliedOn,
                season: r.season,
                amountKgPerHa: r.amountKgPerHa,
                areaM2: r.areaM2,
                planId: Value(r.planId),
                taskId: Value(r.taskId),
                applicatorUserId: r.applicatorUserId,
                notes: Value(r.notes),
                productName: Value(r.productName),
                createdAt: DateTime.now().toUtc(),
                createdBy: r.createdBy,
                deviceId: Value(deviceId),
                correctsId: Value(r.correctsId),
                isReversal: Value(r.isReversal),
                syncState: RowSyncState.pending,
              ),
            );
        // The outbox is pushed in id order: reversal ids are made before new rows.
        await db
            .into(db.outbox)
            .insert(
              OutboxCompanion.insert(
                targetTable: 'fertiliser_records',
                rowId: r.id,
                payload: jsonEncode(r.toPayload()),
                createdAt: DateTime.now().toUtc(),
                status: OutboxStatus.pending,
              ),
            );
      }
    });
    onWritten();
  }

  @override
  void dispose() {}
}

/// A record the server did not accept; [reason] as in the push result.
class FertiliserRecordRejected implements Exception {
  const FertiliserRecordRejected(this.reason);

  final String reason;

  @override
  String toString() => 'FertiliserRecordRejected($reason)';
}

/// Web: online only (ADR-013); reads the admin API and records through sync push.
class RemoteFertilisingRepository implements FertilisingRepository {
  RemoteFertilisingRepository(this.api, {required this.enabled});

  final ApiClient api;

  /// The fertilising API is admin-only; others see empty lists.
  final bool enabled;
  final _changes = StreamController<void>.broadcast();
  late final SyncApi _sync = HttpSyncApi(api);

  Stream<T> _watch<T>(Future<T> Function() load) async* {
    yield await load();
    await for (final _ in _changes.stream) {
      yield await load();
    }
  }

  @override
  Stream<List<FertiliserPlanInfo>> watchPlans() => _watch(() async {
    if (!enabled) return const <FertiliserPlanInfo>[];
    return [
      for (final p in await api.get('/api/v1/admin/fertilising/plans') as List<dynamic>)
        FertiliserPlanInfo.fromJson(p as Map<String, dynamic>),
    ];
  });

  @override
  Stream<List<FertiliserRecordInfo>> watchRecords(int season) => _watch(() async {
    if (!enabled) return const <FertiliserRecordInfo>[];
    return [
      for (final r
          in await api.get('/api/v1/admin/fertilising/records?season=$season') as List<dynamic>)
        FertiliserRecordInfo.fromJson(r as Map<String, dynamic>),
    ];
  });

  @override
  Stream<Map<String, Set<String>>> watchRecordedPlots() => _watch(() async {
    if (!enabled) return const <String, Set<String>>{};
    return {
      for (final p in await api.get('/api/v1/admin/fertilising/plans') as List<dynamic>)
        (p as Map<String, dynamic>)['id'] as String: {
          for (final plot in p['plots'] as List<dynamic>? ?? const [])
            if ((plot as Map<String, dynamic>)['recorded'] == true) plot['plot_id'] as String,
        },
    };
  });

  /// Something changed on the server (e.g. by the admin screens): read again.
  void refresh() => _changes.add(null);

  @override
  Future<void> save(List<FertiliserRecordInfo> rows) async {
    final results = await _sync.push([
      for (final r in rows) PushItem(table: 'fertiliser_records', id: r.id, payload: r.toPayload()),
    ]);
    _changes.add(null);
    for (final r in results) {
      if (r.status == PushStatus.rejected || r.status == PushStatus.conflict) {
        throw FertiliserRecordRejected(r.reason ?? r.status.name);
      }
    }
  }

  @override
  void dispose() => unawaited(_changes.close());
}
