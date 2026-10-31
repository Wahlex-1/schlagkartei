import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';

import '../api/api_client.dart';
import '../data/database.dart';
import '../sync/sync_api.dart';
import 'stock.dart';

/// Stock and bookings, independent of the platform (ADR-013, ADR-025).
abstract class StockRepository {
  /// Stock per product id; products without bookings are missing.
  Stream<Map<String, double>> watchStock();

  /// Bookings of one product, newest first.
  Stream<List<StockMovement>> watchMovements(String productId);

  Future<void> book(StockMovement movement);

  void dispose() {}
}

/// Mobile: bookings land in the local database and the outbox (rule 1).
class LocalStockRepository implements StockRepository {
  LocalStockRepository({required this.db, required this.deviceId, required this.onWritten});

  final AppDatabase db;
  final String deviceId;

  /// Asks the sync to run soon; must not block the caller.
  final void Function() onWritten;

  @override
  Stream<Map<String, double>> watchStock() => db.select(db.localStockMovements).watch().map((rows) {
    final byProduct = <String, List<StockMovement>>{};
    for (final r in rows) {
      (byProduct[r.productId] ??= []).add(_movement(r, null));
    }
    return {for (final e in byProduct.entries) e.key: stockOf(e.value)};
  });

  @override
  Stream<List<StockMovement>> watchMovements(String productId) {
    final m = db.localStockMovements;
    final query =
        db.select(m).join([leftOuterJoin(db.localUsers, db.localUsers.id.equalsExp(m.createdBy))])
          ..where(m.productId.equals(productId))
          ..orderBy([OrderingTerm.desc(m.ts), OrderingTerm.desc(m.id)]);
    return query.watch().map(
      (rows) => [
        for (final r in rows)
          _movement(r.readTable(m), r.readTableOrNull(db.localUsers)?.displayName),
      ],
    );
  }

  StockMovement _movement(LocalStockMovement r, String? author) => StockMovement(
    id: r.id,
    productId: r.productId,
    kind: StockMovementKind.fromWire(r.kind),
    quantity: r.quantity,
    packageCount: r.packageCount,
    packageSize: r.packageSize,
    unitPrice: r.unitPrice,
    countedQuantity: r.countedQuantity,
    ts: r.ts,
    notes: r.notes,
    isReversal: r.isReversal,
    correctsId: r.correctsId,
    sprayApplicationId: r.sprayApplicationId,
    createdBy: r.createdBy,
    createdByName: author,
    syncState: r.syncState,
    rejectReason: r.rejectReason,
  );

  @override
  Future<void> book(StockMovement movement) async {
    await db.transaction(() => insert(movement));
    onWritten();
  }

  /// Stores [m] with its outbox entry; the caller provides the transaction.
  Future<void> insert(StockMovement m) async {
    await db
        .into(db.localStockMovements)
        .insert(
          LocalStockMovementsCompanion.insert(
            id: m.id,
            productId: m.productId,
            kind: m.kind.wire,
            quantity: m.quantity,
            packageCount: Value(m.packageCount),
            packageSize: Value(m.packageSize),
            unitPrice: Value(m.unitPrice),
            countedQuantity: Value(m.countedQuantity),
            ts: m.ts,
            notes: Value(m.notes),
            sprayApplicationId: Value(m.sprayApplicationId),
            createdAt: DateTime.now().toUtc(),
            createdBy: m.createdBy,
            deviceId: Value(deviceId),
            correctsId: Value(m.correctsId),
            isReversal: Value(m.isReversal),
            syncState: RowSyncState.pending,
          ),
        );
    await db
        .into(db.outbox)
        .insert(
          OutboxCompanion.insert(
            targetTable: 'stock_movements',
            rowId: m.id,
            payload: jsonEncode(m.toPayload()),
            createdAt: DateTime.now().toUtc(),
            status: OutboxStatus.pending,
          ),
        );
  }

  @override
  void dispose() {}
}

/// A booking the server did not accept; [reason] as in the push result.
class StockBookingRejected implements Exception {
  const StockBookingRejected(this.reason);

  final String reason;

  @override
  String toString() => 'StockBookingRejected($reason)';
}

/// Web: online only (ADR-013); reads the admin API and books through sync push.
class RemoteStockRepository implements StockRepository {
  RemoteStockRepository(this.api, {required this.enabled});

  final ApiClient api;

  /// The stock API is admin-only; others see no stock.
  final bool enabled;
  final _changes = StreamController<void>.broadcast();
  late final SyncApi _sync = HttpSyncApi(api);

  Stream<T> _reloading<T>(Future<T> Function() load) async* {
    yield await load();
    await for (final _ in _changes.stream) {
      yield await load();
    }
  }

  @override
  Stream<Map<String, double>> watchStock() => _reloading(() async {
    if (!enabled) return const <String, double>{};
    return {
      for (final s in await api.get('/api/v1/admin/stock') as List<dynamic>)
        (s as Map<String, dynamic>)['product_id'] as String: (s['quantity'] as num).toDouble(),
    };
  });

  @override
  Stream<List<StockMovement>> watchMovements(String productId) => _reloading(() async {
    if (!enabled) return const <StockMovement>[];
    return [
      for (final m in await api.get('/api/v1/admin/stock/$productId/movements') as List<dynamic>)
        StockMovement.fromJson(m as Map<String, dynamic>),
    ];
  });

  @override
  Future<void> book(StockMovement movement) async {
    final result = (await _sync.push([
      PushItem(table: 'stock_movements', id: movement.id, payload: movement.toPayload()),
    ])).single;
    if (result.status == PushStatus.rejected || result.status == PushStatus.conflict) {
      throw StockBookingRejected(result.reason ?? result.status.name);
    }
    _changes.add(null);
  }

  @override
  void dispose() => unawaited(_changes.close());
}
