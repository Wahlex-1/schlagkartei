import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/data/database.dart';
import 'package:schlagkartei/fertilising/fertilising.dart';
import 'package:schlagkartei/fertilising/fertilising_repository.dart';
import 'package:schlagkartei/products/product.dart';
import 'package:schlagkartei/reports/report.dart';
import 'package:schlagkartei/stock/material_need.dart';
import 'package:schlagkartei/stock/stock.dart';
import 'package:schlagkartei/stock/stock_repository.dart';
import 'package:schlagkartei/sync/server_features.dart';
import 'package:schlagkartei/sync/sync_api.dart';
import 'package:schlagkartei/sync/sync_service.dart';

/// Needed, in stock, to buy, and the stock of fertiliser records offline (ADR-110).

ProductInfo _product(
  String id, {
  ProductUnit unit = ProductUnit.kg,
  double? package,
  double? density,
}) => ProductInfo(
  id: id,
  kind: ProductKind.fertilizer,
  name: id,
  unit: unit,
  isFromBvl: false,
  version: 1,
  active: true,
  packageSize: package,
  densityKgPerL: density,
);

/// 300 kg/ha on 2 ha: 600 kg.
FertiliserRecordInfo _record(
  String id, {
  String product = 'kas',
  double amount = 300,
  String? plan,
  String plot = 'p1',
  String? corrects,
  RowSyncState state = RowSyncState.pending,
}) => FertiliserRecordInfo(
  id: id,
  plotId: plot,
  productId: product,
  appliedOn: DateTime.utc(2026, 4, 10),
  season: 2026,
  amountKgPerHa: amount,
  areaM2: 20000,
  planId: plan,
  applicatorUserId: 'staff',
  createdBy: 'staff',
  correctsId: corrects,
  syncState: state,
);

class _Server implements SyncApi {
  var changes = <PulledChange>[];
  String? reject;

  @override
  Future<List<PushResult>> push(List<PushItem> items) async => [
    for (final i in items)
      i.id == reject
          ? PushResult(id: i.id, status: PushStatus.rejected, reason: 'no')
          : PushResult(id: i.id, status: PushStatus.accepted),
  ];

  @override
  Future<PullPage> pull(int cursor) async {
    final page = [
      for (final c in changes)
        if (c.serverSeq > cursor) c,
    ];
    return PullPage(
      changes: page,
      cursor: page.isEmpty ? cursor : page.last.serverSeq,
      hasMore: false,
      features: const {ServerFeature.materialCosts},
    );
  }
}

void main() {
  group('table', () {
    final products = {
      'sulphur': _product('sulphur', package: 5),
      'uan': _product('uan', unit: ProductUnit.l),
    };

    test('to buy is what this and the other open plans need beyond the stock', () {
      const plan = PlanNeed(planId: 'a', quantities: {'sulphur': 12});
      final [row] = materialNeeds(
        plan: plan,
        // The plan itself is among the open ones and must not count twice.
        open: const [
          PlanNeed(planId: 'a', quantities: {'sulphur': 10}),
          PlanNeed(planId: 'b', quantities: {'sulphur': 4}),
          PlanNeed(planId: 'c', quantities: {'copper': 9}),
        ],
        products: products,
        stock: const {'sulphur': 5},
      );
      expect((row.needed, row.stock, row.others, row.toBuy), (12, 5, 4, 11));
      expect(row.packages, 3);
    });

    test('enough, no figures, negative stock, exact packages', () {
      MaterialNeed row(double needed, Map<String, double>? stock) => materialNeeds(
        plan: PlanNeed(quantities: {'sulphur': needed}),
        open: const [],
        products: products,
        stock: stock,
      ).single;
      expect(
        (row(3, const {'sulphur': 3}).toBuy, row(3, const {'sulphur': 3}).packages),
        (0, null),
      );
      expect((row(3, null).stock, row(3, null).toBuy), (null, null));
      expect(row(3, const {'sulphur': -2}).toBuy, 5);
      expect(row(15, const {}).packages, 3);
      expect(row(15.001, const {}).packages, 4);
    });

    test('recorded plots need nothing more; litres need the density', () {
      PlanNeed need(ProductInfo p, {Set<String> recorded = const {}}) => PlanNeed.fertiliser(
        product: p,
        amountKgPerHa: 300,
        areasM2: const {'p1': 20000, 'p2': 10000},
        recorded: recorded,
      );
      expect(need(products['sulphur']!).quantities, {'sulphur': 900});
      expect(need(products['sulphur']!, recorded: {'p1'}).quantities, {'sulphur': 300});
      expect(need(_product('x', unit: ProductUnit.l, density: 1.25)).quantities, {'x': 720});
      final unknown = need(products['uan']!);
      expect(unknown.quantities, isEmpty);
      expect(unknown.unknownKg, {'uan': 900});
      final [row] = materialNeeds(
        plan: unknown,
        open: const [],
        products: products,
        stock: const {'uan': 50},
      );
      expect((row.neededKg, row.toBuy, row.densityMissing), (900, null, true));
      // Everything recorded: no line at all.
      expect(
        materialNeeds(
          plan: need(products['sulphur']!, recorded: {'p1', 'p2'}),
          open: const [],
          products: products,
          stock: const {},
        ),
        isEmpty,
      );
    });

    test('rejected and reversed records leave the plot open', () {
      final a = _record('a', plan: 'x');
      final b = _record('b', plan: 'x', plot: 'p2');
      final all = [
        a,
        b,
        b.reversal(id: 'c', createdBy: 'staff'),
        _record('d', plan: 'x', plot: 'p3', state: RowSyncState.rejected),
        _record('e', plot: 'p4'),
      ];
      expect(recordedFertiliserPlots(all), {
        'x': {'p1'},
      });
    });
  });

  group('stock on the device', () {
    late AppDatabase db;
    late LocalStockRepository stock;
    late LocalFertilisingRepository records;
    late _Server server;
    late SyncService sync;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      stock = LocalStockRepository(db: db, deviceId: 'd', onWritten: () {});
      records = LocalFertilisingRepository(db: db, deviceId: 'd', onWritten: () {});
      server = _Server();
      sync = SyncService(db: db, api: server);
      for (final (id, unit, density) in [
        ('kas', 'kg', null),
        ('uan', 'l', 1.25),
        ('no', 'l', null),
      ]) {
        server.changes.add(
          PulledChange(
            table: 'products',
            id: id,
            serverSeq: server.changes.length + 1,
            data: {
              'kind': 'fertilizer',
              'name': id,
              'unit': unit,
              'source': 'manual',
              'density_kg_per_l': density,
              'version': 1,
              'active': true,
            },
          ),
        );
      }
      await sync.run();
      await stock.book(
        const StockBookings(userId: 'admin').packages(
          productId: 'kas',
          kind: StockMovementKind.purchase,
          quantity: 1000,
          ts: DateTime.utc(2026),
        ),
      );
    });
    tearDown(() async {
      await sync.dispose();
      await db.close();
    });

    Map<String, dynamic> pulled(FertiliserRecordInfo r) => {
      ...r.toPayload(),
      'product_name': r.productId,
      'created_at': '2026-04-10T10:00:00Z',
      'created_by': 'staff',
      'device_id': 'd',
    };

    Map<String, dynamic> booking(FertiliserRecordInfo r, double quantity) => {
      'product_id': r.productId,
      'kind': 'consumption',
      'quantity': '$quantity',
      'ts': '2026-04-10T10:00:00Z',
      'fertiliser_record_id': r.id,
      'is_reversal': r.isReversal,
      'corrects_id': null,
      'created_at': '2026-04-10T10:00:00Z',
      'created_by': 'staff',
    };

    Future<double?> of(String product) async => (await stock.watchStock().first)[product];

    test('counts a new record at once and once only after the server booked it', () async {
      final first = _record('r1');
      await records.save([first, _record('r2', product: 'uan'), _record('r3', product: 'no')]);
      expect(await of('kas'), 400);
      expect(await of('uan'), -480);
      // Without a density nothing is guessed.
      expect(await of('no'), isNull);
      final [shown, _] = await stock.watchMovements('kas').first;
      expect((shown.fertiliserRecordId, shown.syncState), ('r1', RowSyncState.pending));

      server.changes = [
        PulledChange(table: 'fertiliser_records', id: 'r1', serverSeq: 10, data: pulled(first)),
        PulledChange(table: 'stock_movements', id: 'm1', serverSeq: 11, data: booking(first, -600)),
      ];
      await sync.run();
      expect(await of('kas'), 400);
      expect((await stock.watchMovements('kas').first).map((m) => m.id), contains('m1'));

      // Corrected offline: the booked consumption back, the new one off.
      await records.save([
        first.reversal(id: 'r4', createdBy: 'staff'),
        _record('r5', amount: 100, corrects: 'r1'),
      ]);
      expect(await of('kas'), 800);
      // And deleted, still offline.
      await records.save([
        _record('r5', amount: 100, corrects: 'r1').reversal(id: 'r6', createdBy: 'staff'),
      ]);
      expect(await of('kas'), 1000);
    });

    test('correcting or deleting an old record without a booking leaves the stock', () async {
      final old = _record('r1');
      server.changes = [
        PulledChange(table: 'fertiliser_records', id: 'r1', serverSeq: 10, data: pulled(old)),
      ];
      await sync.run();
      expect(await of('kas'), 1000);
      await records.save([
        old.reversal(id: 'r2', createdBy: 'staff'),
        _record('r3', amount: 100, corrects: 'r1'),
      ]);
      expect(await of('kas'), 1000);
    });

    test('a rejected record and an older server take nothing off', () async {
      server.reject = 'r1';
      await records.save([_record('r1')]);
      expect(await of('kas'), 400);
      await sync.run();
      expect(await of('kas'), 1000);

      await db.setKeyValue(AppDatabase.serverFeaturesKey, ServerFeature.plantHeight);
      await records.save([_record('r2')]);
      expect(await of('kas'), 1000);
    });

    test('plots with a record, over all harvest years', () async {
      await records.save([_record('r1', plan: 'x')]);
      expect(await records.watchRecordedPlots().first, {
        'x': {'p1'},
      });
    });
  });

  test('an update from schema 20 keeps bookings and pulls everything again', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db
        .into(db.localStockMovements)
        .insert(
          LocalStockMovementsCompanion.insert(
            id: 'm',
            productId: 'kas',
            kind: 'purchase',
            quantity: 5,
            ts: DateTime.utc(2026),
            createdAt: DateTime.utc(2026),
            createdBy: 'u',
            syncState: RowSyncState.pending,
            unitPrice: const Value(2),
          ),
        );
    await db.customStatement('ALTER TABLE local_stock_movements DROP COLUMN fertiliser_record_id');
    await db.setPullCursor(42);
    await db.migration.onUpgrade(db.createMigrator(), 20, 22);

    final row = await db.select(db.localStockMovements).getSingle();
    expect((row.quantity, row.fertiliserRecordId), (5, null));
    expect(await db.pullCursor(), 0);
  });

  test('fertiliser without a density is counted as a gap; older servers send none', () {
    Map<String, dynamic> line(Map<String, dynamic> extra) => {
      'plot_id': 'p1',
      'product_id': 'uan',
      'quantity': 0,
      'cost': 0,
      'quantity_without_price': 0,
      ...extra,
    };
    expect(MaterialLine.fromJson(line({'kg_not_converted': 600})).kgNotConverted, 600);
    expect(MaterialLine.fromJson(line({})).kgNotConverted, 0);
  });
}
