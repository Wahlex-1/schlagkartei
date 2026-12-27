import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';

import '../api/api_client.dart';
import '../data/database.dart';
import '../stock/stock.dart';
import '../stock/stock_repository.dart';
import '../sync/sync_api.dart';
import 'spray_application.dart';

/// A person who may be entered as applicator (admin or staff).
typedef Applicator = ({String id, String name});

/// Spray applications, independent of the platform (ADR-013, ADR-028).
abstract class SprayApplicationRepository {
  /// All applications including reversals, newest first.
  Stream<List<SprayApplicationInfo>> watchAll();

  Future<List<Applicator>> applicators();

  /// Consumption bookings that belong to [applicationId].
  Future<List<StockMovement>> consumptionOf(String applicationId);

  /// Stores the application and its stock bookings together, application first.
  Future<void> record(ApplicationRecord record);

  void dispose() {}
}

/// Mobile: everything lands in the local database and the outbox (rule 1).
class LocalSprayApplicationRepository implements SprayApplicationRepository {
  LocalSprayApplicationRepository({
    required this.db,
    required this.deviceId,
    required this.stock,
    required this.onWritten,
  });

  final AppDatabase db;
  final String deviceId;
  final LocalStockRepository stock;

  /// Asks the sync to run soon; must not block the caller.
  final void Function() onWritten;

  @override
  Stream<List<SprayApplicationInfo>> watchAll() => db
      .customSelect(
        'SELECT 1',
        readsFrom: {
          db.localSprayApplications,
          db.localSprayApplicationPlots,
          db.localSprayApplicationItems,
        },
      )
      .watch()
      .asyncMap((_) => _load());

  Future<List<SprayApplicationInfo>> _load() async {
    final rows = await (db.select(
      db.localSprayApplications,
    )..orderBy([(a) => OrderingTerm.desc(a.startedAt), (a) => OrderingTerm.desc(a.id)])).get();
    final plots = await db.select(db.localSprayApplicationPlots).get();
    final items = await db.select(db.localSprayApplicationItems).get();
    return [
      for (final r in rows)
        SprayApplicationInfo(
          id: r.id,
          planId: r.planId,
          taskId: r.taskId,
          applicatorUserId: r.applicatorUserId,
          machineId: r.machineId,
          implementId: r.implementId,
          startedAt: r.startedAt.toUtc(),
          endedAt: r.endedAt?.toUtc(),
          bbchStage: r.bbchStage,
          waterLPerHa: r.waterLPerHa,
          plantHeightCm: r.plantHeightCm,
          target: r.target,
          weatherNote: r.weatherNote,
          notes: r.notes,
          isReversal: r.isReversal,
          correctsId: r.correctsId,
          createdBy: r.createdBy,
          syncState: r.syncState,
          rejectReason: r.rejectReason,
          plots: [
            for (final p in plots.where((p) => p.applicationId == r.id))
              ApplicationPlot(
                id: p.id,
                plotId: p.plotId,
                treatedAreaM2: p.treatedAreaM2,
                cropEppoCode: p.cropEppoCode,
                cropPurpose: p.cropPurpose,
              ),
          ]..sort((a, b) => a.id.compareTo(b.id)),
          items: [
            for (final i in items.where((i) => i.applicationId == r.id))
              ApplicationItem(
                id: i.id,
                productId: i.productId,
                dosePerHa: i.dosePerHa,
                totalQuantity: i.totalQuantity,
                productName: i.productName,
                registrationNumber: i.registrationNumber,
              ),
          ]..sort((a, b) => a.id.compareTo(b.id)),
        ),
    ];
  }

  @override
  Future<List<Applicator>> applicators() async {
    final users =
        await (db.select(db.localUsers)
              ..where((u) => u.active.equals(true) & u.role.isIn(const ['admin', 'staff']))
              ..orderBy([(u) => OrderingTerm.asc(u.displayName)]))
            .get();
    return [for (final u in users) (id: u.id, name: u.displayName)];
  }

  @override
  Future<List<StockMovement>> consumptionOf(String applicationId) async {
    final rows = await (db.select(
      db.localStockMovements,
    )..where((m) => m.sprayApplicationId.equals(applicationId))).get();
    return [
      for (final r in rows)
        StockMovement(
          id: r.id,
          productId: r.productId,
          kind: StockMovementKind.fromWire(r.kind),
          quantity: r.quantity,
          ts: r.ts,
          isReversal: r.isReversal,
          correctsId: r.correctsId,
          sprayApplicationId: r.sprayApplicationId,
          createdBy: r.createdBy,
          syncState: r.syncState,
        ),
    ];
  }

  @override
  Future<void> record(ApplicationRecord record) async {
    final a = record.application;
    await db.transaction(() async {
      await db
          .into(db.localSprayApplications)
          .insert(
            LocalSprayApplicationsCompanion.insert(
              id: a.id,
              planId: Value(a.planId),
              taskId: Value(a.taskId),
              applicatorUserId: a.applicatorUserId,
              machineId: Value(a.machineId),
              implementId: Value(a.implementId),
              startedAt: a.startedAt,
              endedAt: Value(a.endedAt),
              bbchStage: a.bbchStage,
              waterLPerHa: Value(a.waterLPerHa),
              plantHeightCm: Value(a.plantHeightCm),
              target: Value(a.target),
              weatherNote: Value(a.weatherNote),
              notes: Value(a.notes),
              createdAt: DateTime.now().toUtc(),
              createdBy: a.createdBy,
              deviceId: Value(deviceId),
              correctsId: Value(a.correctsId),
              isReversal: Value(a.isReversal),
              syncState: RowSyncState.pending,
            ),
          );
      for (final p in a.plots) {
        await db
            .into(db.localSprayApplicationPlots)
            .insert(
              LocalSprayApplicationPlotsCompanion.insert(
                id: p.id,
                applicationId: a.id,
                plotId: p.plotId,
                treatedAreaM2: p.treatedAreaM2,
                cropEppoCode: p.cropEppoCode,
                cropPurpose: Value(p.cropPurpose),
              ),
            );
      }
      for (final i in a.items) {
        await db
            .into(db.localSprayApplicationItems)
            .insert(
              LocalSprayApplicationItemsCompanion.insert(
                id: i.id,
                applicationId: a.id,
                productId: i.productId,
                dosePerHa: i.dosePerHa,
                totalQuantity: i.totalQuantity,
              ),
            );
      }
      // The outbox is pushed in id order, so the stock bookings find their application.
      await db
          .into(db.outbox)
          .insert(
            OutboxCompanion.insert(
              targetTable: 'spray_applications',
              rowId: a.id,
              payload: jsonEncode(a.toPayload()),
              createdAt: DateTime.now().toUtc(),
              status: OutboxStatus.pending,
            ),
          );
      for (final m in record.stock) {
        await stock.insert(m);
      }
    });
    onWritten();
  }

  @override
  void dispose() {}
}

/// An application the server did not accept; [reason] as in the push result.
class SprayApplicationRejected implements Exception {
  const SprayApplicationRejected(this.reason);

  final String reason;

  @override
  String toString() => 'SprayApplicationRejected($reason)';
}

/// Web: online only (ADR-013); reads the admin API and records through sync push.
class RemoteSprayApplicationRepository implements SprayApplicationRepository {
  RemoteSprayApplicationRepository(this.api, {required this.enabled});

  final ApiClient api;

  /// The application API is admin-only; others see an empty list.
  final bool enabled;
  final _changes = StreamController<void>.broadcast();
  late final SyncApi _sync = HttpSyncApi(api);

  @override
  Stream<List<SprayApplicationInfo>> watchAll() async* {
    yield await _load();
    await for (final _ in _changes.stream) {
      yield await _load();
    }
  }

  Future<List<SprayApplicationInfo>> _load() async {
    if (!enabled) return const [];
    return [
      for (final a in await api.get('/api/v1/admin/spray-applications') as List<dynamic>)
        SprayApplicationInfo.fromJson(a as Map<String, dynamic>),
    ];
  }

  @override
  Future<List<Applicator>> applicators() async {
    if (!enabled) return const [];
    return [
      for (final u in await api.get('/api/v1/admin/applicators') as List<dynamic>)
        (id: (u as Map<String, dynamic>)['id'] as String, name: u['display_name'] as String),
    ];
  }

  @override
  Future<List<StockMovement>> consumptionOf(String applicationId) async {
    final applications = await _load();
    final application = applications.where((a) => a.id == applicationId).firstOrNull;
    if (application == null) return const [];
    return [
      for (final productId in {for (final i in application.items) i.productId})
        for (final m in await api.get('/api/v1/admin/stock/$productId/movements') as List<dynamic>)
          if ((m as Map<String, dynamic>)['spray_application_id'] == applicationId)
            StockMovement.fromJson(m),
    ];
  }

  @override
  Future<void> record(ApplicationRecord record) async {
    final a = record.application;
    final results = await _sync.push([
      PushItem(table: 'spray_applications', id: a.id, payload: a.toPayload()),
      for (final m in record.stock)
        PushItem(table: 'stock_movements', id: m.id, payload: m.toPayload()),
    ]);
    _changes.add(null);
    for (final r in results) {
      if (r.status == PushStatus.rejected || r.status == PushStatus.conflict) {
        throw SprayApplicationRejected(r.reason ?? r.status.name);
      }
    }
  }

  @override
  void dispose() => unawaited(_changes.close());
}
