import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/data/database.dart';
import 'package:schlagkartei/stock/stock.dart';
import 'package:schlagkartei/stock/stock_repository.dart';
import 'package:schlagkartei/sync/sync_api.dart';
import 'package:schlagkartei/sync/sync_service.dart';

class _Server implements SyncApi {
  final pushed = <PushItem>[];
  final rejectWith = <String, String>{};

  @override
  Future<List<PushResult>> push(List<PushItem> items) async {
    pushed.addAll(items);
    return [
      for (final i in items)
        rejectWith.containsKey(i.id)
            ? PushResult(id: i.id, status: PushStatus.rejected, reason: rejectWith[i.id])
            : PushResult(id: i.id, status: PushStatus.accepted),
    ];
  }

  @override
  Future<PullPage> pull(int cursor) async =>
      PullPage(changes: const [], cursor: cursor, hasMore: false);
}

const _product = 'product-1';
final _day = DateTime.utc(2026, 10, 31, 9);

void main() {
  const bookings = StockBookings(userId: 'user-1');
  late AppDatabase db;
  late LocalStockRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = LocalStockRepository(db: db, deviceId: 'device-1', onWritten: () {});
  });
  tearDown(() => db.close());

  StockMovement purchase(int count, double size) => bookings.packages(
    productId: _product,
    kind: StockMovementKind.purchase,
    count: count,
    size: size,
    unitPrice: 12.5,
    ts: _day,
  );

  test('packages times size give the quantity, without float noise', () {
    final m = purchase(3, 0.1);

    expect(m.quantity, 0.3);
    expect(m.packageCount, 3);
    expect(m.packageSize, 0.1);
    final back = bookings.packages(
      productId: _product,
      kind: StockMovementKind.giveBack,
      count: 1,
      size: 5,
      ts: _day,
    );
    expect(back.quantity, -5);
  });

  test('stock follows purchases, give-back, disposal and an inventory correction', () async {
    await repo.book(purchase(4, 5));
    await repo.book(
      bookings.packages(
        productId: _product,
        kind: StockMovementKind.giveBack,
        count: 1,
        size: 5,
        ts: _day,
      ),
    );
    await repo.book(bookings.disposal(productId: _product, quantity: 0.25, ts: _day));
    expect((await repo.watchStock().first)[_product], 14.75);

    final correction = bookings.inventory(
      productId: _product,
      counted: 14,
      booked: 14.75,
      ts: _day,
    )!;
    expect(correction.quantity, -0.75);
    expect(correction.countedQuantity, 14);
    await repo.book(correction);

    expect((await repo.watchStock().first)[_product], 14);
    expect(bookings.inventory(productId: _product, counted: 14, booked: 14, ts: _day), isNull);
  });

  test('a reversal cancels its original and marks it', () async {
    final original = purchase(2, 5);
    await repo.book(original);
    final reversal = bookings.reversal(original);
    await repo.book(reversal);

    expect(reversal.quantity, -10);
    expect(reversal.kind, StockMovementKind.purchase);
    expect(reversal.correctsId, original.id);
    final movements = await repo.watchMovements(_product).first;
    expect(stockOf(movements), 0);
    expect(reversedIds(movements), {original.id});
  });

  test('bookings go through the outbox; rejected ones leave the stock', () async {
    final server = _Server();
    final ok = purchase(4, 5);
    final bad = purchase(1, 5);
    server.rejectWith[bad.id] = 'product_unknown';
    await repo.book(ok);
    await repo.book(bad);
    expect((await repo.watchMovements(_product).first).map((m) => m.syncState), [
      RowSyncState.pending,
      RowSyncState.pending,
    ]);

    final sync = SyncService(db: db, api: server);
    await sync.run();
    await sync.dispose();

    final payload = server.pushed.firstWhere((p) => p.id == ok.id).payload;
    expect(jsonDecode(jsonEncode(payload)), {
      'product_id': _product,
      'kind': 'purchase',
      'quantity': 20.0,
      'package_count': 4,
      'package_size': 5.0,
      'unit_price': 12.5,
      'counted_quantity': null,
      'ts': '2026-10-31T09:00:00.000Z',
      'notes': null,
      'is_reversal': false,
      'corrects_id': null,
      'spray_application_id': null,
    });
    final movements = await repo.watchMovements(_product).first;
    final rejected = movements.firstWhere((m) => m.id == bad.id);
    expect(rejected.syncState, RowSyncState.rejected);
    expect(rejected.rejectReason, 'product_unknown');
    expect(stockOf(movements), 20);
  });

  test('pulled bookings from other devices count as well', () async {
    final server = _PullServer([
      PulledChange(
        table: 'stock_movements',
        id: 'm-1',
        serverSeq: 1,
        data: {
          'created_at': '2026-10-31T08:00:00+00:00',
          'created_by': 'user-2',
          'device_id': 'device-2',
          'corrects_id': null,
          'is_reversal': false,
          'product_id': _product,
          'kind': 'inventory_correction',
          'quantity': '-1.500',
          'package_count': null,
          'package_size': null,
          'unit_price': null,
          'counted_quantity': 8.5,
          'ts': '2026-10-31T08:00:00+00:00',
          'notes': 'Inventur Herbst',
        },
      ),
    ]);
    final sync = SyncService(db: db, api: server);
    await sync.run();
    await sync.dispose();

    final m = (await repo.watchMovements(_product).first).single;
    expect(m.kind, StockMovementKind.inventoryCorrection);
    expect(m.quantity, -1.5);
    expect(m.countedQuantity, 8.5);
    expect(m.syncState, RowSyncState.synced);
  });

  test('an update from schema 3 adds the stock table and pulls everything again', () async {
    await db.setPullCursor(42);
    final migrator = db.createMigrator();
    await migrator.deleteTable('local_stock_movements');
    await db.migration.onUpgrade(migrator, 3, 4);

    expect(await db.pullCursor(), 0);
    expect(await db.select(db.localStockMovements).get(), isEmpty);
  });
}

class _PullServer implements SyncApi {
  _PullServer(this.changes);

  final List<PulledChange> changes;

  @override
  Future<List<PushResult>> push(List<PushItem> items) async => const [];

  @override
  Future<PullPage> pull(int cursor) async {
    final page = changes.where((c) => c.serverSeq > cursor).toList();
    return PullPage(
      changes: page,
      cursor: page.isEmpty ? cursor : page.last.serverSeq,
      hasMore: false,
    );
  }
}
