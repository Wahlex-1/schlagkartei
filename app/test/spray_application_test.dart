import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/data/database.dart';
import 'package:schlagkartei/plots/plot.dart';
import 'package:schlagkartei/products/product.dart';
import 'package:schlagkartei/spray/plan_checks.dart';
import 'package:schlagkartei/spray/spray_application.dart';
import 'package:schlagkartei/spray/spray_application_repository.dart';
import 'package:schlagkartei/stock/stock.dart';
import 'package:schlagkartei/stock/stock_repository.dart';
import 'package:schlagkartei/sync/sync_api.dart';
import 'package:schlagkartei/sync/sync_service.dart';

class _Server implements SyncApi {
  final pushed = <PushItem>[];
  final rejectWith = <String, String>{};
  var changes = <PulledChange>[];
  var features = <String>{};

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
  Future<PullPage> pull(int cursor) async => cursor > 0
      ? PullPage(changes: const [], cursor: cursor, hasMore: false, features: features)
      : PullPage(changes: changes, cursor: changes.length, hasMore: false, features: features);
}

final _start = DateTime.utc(2026, 6, 12, 5, 30);
const _bookings = ApplicationBookings(userId: 'user-1');

ApplicationRecord _record({String? planId = 'plan-1'}) => _bookings.create(
  planId: planId,
  applicatorUserId: 'user-1',
  startedAt: _start,
  bbchStage: '61',
  waterLPerHa: 400,
  plots: [
    (plotId: 'a', areaM2: 4999.96, crop: 'VITVI'),
    (plotId: 'b', areaM2: 2500, crop: 'VITVI'),
  ],
  items: [(productId: 'fungicide', dosePerHa: 0.4, total: 0.29999999)],
);

PlotInfo _plot(String id, {PlotKind kind = PlotKind.vineyard}) => PlotInfo(
  id: id,
  name: 'Schlag $id',
  kind: kind,
  polygons: const [],
  areaM2Calc: 5000,
  status: PlotStatus.active,
  validFrom: DateTime.utc(2020),
  needsReview: false,
  version: 1,
);

ProductInfo _ppp({String? registrationNumber = '024567-00', String? from, String? to}) =>
    ProductInfo(
      id: 'fungicide',
      kind: ProductKind.ppp,
      name: 'Fungizid',
      registrationNumber: registrationNumber,
      unit: ProductUnit.l,
      isFromBvl: true,
      version: 1,
      active: true,
      approvalStatus: ApprovalStatus.authorized,
      authorizedUntil: DateTime.utc(2027, 12, 31),
      uses: [
        ProductUse(
          id: 'u1',
          crops: const [],
          pests: const [],
          doses: const [UseDose(amount: 0.4, unit: 'l/ha')],
          waitingPeriods: const [],
          restrictions: const [],
          farmCrops: const ['VITVI'],
          bbchFrom: from,
          bbchTo: to,
        ),
      ],
    );

void main() {
  group('bookings', () {
    test('a new application rounds like the server and books the consumption', () {
      final r = _record();
      final a = r.application;

      expect(a.plots.map((p) => p.treatedAreaM2), [5000, 2500]);
      expect(a.treatedAreaM2, 7500);
      expect(a.items.single.totalQuantity, 0.3);
      expect(a.syncState, RowSyncState.pending);
      final m = r.stock.single;
      expect(m.kind, StockMovementKind.consumption);
      expect(m.quantity, -0.3);
      expect(m.ts, _start);
      expect(m.sprayApplicationId, a.id);
    });

    test('a reversal mirrors the original with new sub-row ids', () {
      final original = _record();
      final r = _bookings.reversal(original.application, original.stock);
      final a = r.application;

      expect(a.isReversal, isTrue);
      expect(a.correctsId, original.application.id);
      expect(a.planId, 'plan-1');
      expect(a.plots.map((p) => (p.plotId, p.treatedAreaM2)), [('a', 5000.0), ('b', 2500.0)]);
      expect(
        a.plots.map((p) => p.id).toSet().intersection({
          for (final p in original.application.plots) p.id,
        }),
        isEmpty,
      );
      expect(a.items.single.totalQuantity, 0.3);
      // The stock goes back, booked for the reversal (staff may only book their own).
      final m = r.stock.single;
      expect(m.isReversal, isTrue);
      expect(m.correctsId, original.stock.single.id);
      expect(m.quantity, 0.3);
      expect(m.sprayApplicationId, a.id);
    });

    test('recorded plots of a plan leave out reversed and rejected applications', () {
      final first = _record().application;
      final reversal = _bookings.reversal(first, const []).application;
      final second = _bookings
          .create(
            planId: 'plan-1',
            applicatorUserId: 'user-1',
            startedAt: _start,
            bbchStage: '61',
            plots: [(plotId: 'c', areaM2: 100, crop: 'VITVI')],
            items: [(productId: 'fungicide', dosePerHa: 0.4, total: 0.004)],
          )
          .application;

      expect(recordedPlots([first], 'plan-1'), {'a', 'b'});
      expect(recordedPlots([first, reversal, second], 'plan-1'), {'c'});
      expect(recordedPlots([first], 'plan-2'), isEmpty);
    });
  });

  group('local repository', () {
    late AppDatabase db;
    late LocalSprayApplicationRepository repo;
    late _Server server;
    late SyncService sync;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      final stock = LocalStockRepository(db: db, deviceId: 'device-1', onWritten: () {});
      repo = LocalSprayApplicationRepository(
        db: db,
        deviceId: 'device-1',
        stock: stock,
        onWritten: () {},
      );
      server = _Server();
      sync = SyncService(db: db, api: server);
    });
    tearDown(() async {
      await sync.dispose();
      await db.close();
    });

    test('records offline; application and consumption go to the outbox in order', () async {
      final r = _record();
      await repo.record(r);

      final outbox = await (db.select(db.outbox)).get();
      expect(outbox.map((o) => o.targetTable), ['spray_applications', 'stock_movements']);
      final payload = jsonDecode(outbox.first.payload) as Map<String, dynamic>;
      expect(payload['bbch_stage'], '61');
      expect(payload['plan_id'], 'plan-1');
      expect(payload['started_at'], '2026-06-12T05:30:00.000Z');
      expect((payload['plots'] as List).length, 2);
      expect((payload['items'] as List).single, containsPair('total_quantity', 0.3));
      final stock = jsonDecode(outbox.last.payload) as Map<String, dynamic>;
      expect(stock['spray_application_id'], r.application.id);
      // Without a height the field is left out, as older servers reject unknown fields.
      expect(payload.containsKey('plant_height_cm'), isFalse);
      expect(payload.containsKey('machine_id'), isFalse);
      expect(payload.containsKey('implement_id'), isFalse);

      final stored = (await repo.watchAll().first).single;
      expect(stored.id, r.application.id);
      expect(stored.plots.map((p) => p.plotId).toSet(), {'a', 'b'});
      expect(stored.items.single.dosePerHa, 0.4);
      expect(stored.syncState, RowSyncState.pending);
      expect((await repo.consumptionOf(r.application.id)).single.quantity, -0.3);
    });

    test('a plant height is stored, sent and kept in a reversal (ADR-076)', () async {
      final r = _bookings.create(
        applicatorUserId: 'user-1',
        startedAt: _start,
        bbchStage: '38',
        plantHeightCm: 30.04,
        plots: [(plotId: 'a', areaM2: 5000, crop: 'BEAVA')],
        items: [(productId: 'fungicide', dosePerHa: 0.4, total: 0.2)],
      );
      expect(r.application.plantHeightCm, 30);
      await repo.record(r);

      final payload =
          jsonDecode((await db.select(db.outbox).get()).first.payload) as Map<String, dynamic>;
      expect(payload['plant_height_cm'], 30);
      final stored = (await repo.watchAll().first).single;
      expect(stored.plantHeightCm, 30);
      expect(_bookings.reversal(stored, r.stock).application.plantHeightCm, 30);
    });

    test('machine and implement are stored, sent and kept in a reversal (ADR-120)', () async {
      final r = _bookings.create(
        applicatorUserId: 'user-1',
        startedAt: _start,
        bbchStage: '61',
        machineId: 'tractor',
        implementId: 'sprayer',
        plots: [(plotId: 'a', areaM2: 5000, crop: 'VITVI')],
        items: [(productId: 'fungicide', dosePerHa: 0.4, total: 0.2)],
      );
      await repo.record(r);

      final payload =
          jsonDecode((await db.select(db.outbox).get()).first.payload) as Map<String, dynamic>;
      expect((payload['machine_id'], payload['implement_id']), ('tractor', 'sprayer'));
      final stored = (await repo.watchAll().first).single;
      expect((stored.machineId, stored.implementId), ('tractor', 'sprayer'));
      final reversal = _bookings.reversal(stored, r.stock).application;
      expect((reversal.machineId, reversal.implementId), ('tractor', 'sprayer'));
    });

    test("the server's features are kept after a pull, empty for older servers", () async {
      await sync.run();
      expect(await db.keyValue(AppDatabase.serverFeaturesKey), '');

      server.features = {'plant_height'};
      await sync.run();
      expect(await db.keyValue(AppDatabase.serverFeaturesKey), 'plant_height');
    });

    test('push marks the application synced or rejected with the reason', () async {
      final ok = _record();
      final bad = _record(planId: null);
      server.rejectWith[bad.application.id] = 'registration_number_missing';
      await repo.record(ok);
      await repo.record(bad);

      await sync.run();

      expect(server.pushed.map((p) => p.table), [
        'spray_applications',
        'stock_movements',
        'spray_applications',
        'stock_movements',
      ]);
      final byId = {for (final a in await repo.watchAll().first) a.id: a};
      expect(byId[ok.application.id]!.syncState, RowSyncState.synced);
      expect(byId[bad.application.id]!.syncState, RowSyncState.rejected);
      expect(byId[bad.application.id]!.rejectReason, 'registration_number_missing');
    });

    test('pull stores applications with plots and products', () async {
      server.changes = [
        const PulledChange(
          table: 'spray_applications',
          id: 'app-1',
          serverSeq: 1,
          data: {
            'plan_id': null,
            'task_id': 't1',
            'applicator_user_id': 'user-2',
            'started_at': '2026-06-12T05:30:00+00:00',
            'ended_at': '2026-06-12T07:00:00+00:00',
            'bbch_stage': '65',
            'plant_height_cm': 35.0,
            'water_l_per_ha': 400.0,
            'target': 'Peronospora',
            'weather_note': null,
            'notes': null,
            'created_at': '2026-06-12T08:00:00+00:00',
            'created_by': 'user-2',
            'device_id': null,
            'corrects_id': null,
            'is_reversal': false,
          },
        ),
        const PulledChange(
          table: 'spray_application_plots',
          id: 'ap-1',
          serverSeq: 2,
          data: {
            'created_at': '2026-06-12T08:00:00+00:00',
            'application_id': 'app-1',
            'plot_id': 'a',
            'treated_area_m2': 5000.0,
            'crop_eppo_code': 'VITVI',
          },
        ),
        const PulledChange(
          table: 'spray_application_items',
          id: 'ai-1',
          serverSeq: 3,
          data: {
            'created_at': '2026-06-12T08:00:00+00:00',
            'application_id': 'app-1',
            'product_id': 'fungicide',
            'dose_per_ha': 0.4,
            'total_quantity': 0.2,
            'product_name': 'Fungizid',
            'registration_number': '024567-00',
          },
        ),
      ];

      await sync.run();

      final a = (await repo.watchAll().first).single;
      expect(a.applicatorUserId, 'user-2');
      expect(a.taskId, 't1');
      expect(a.endedAt, DateTime.utc(2026, 6, 12, 7));
      expect(a.target, 'Peronospora');
      expect(a.plantHeightCm, 35);
      expect(a.syncState, RowSyncState.synced);
      expect(a.plots.single.treatedAreaM2, 5000);
      expect(a.items.single.registrationNumber, '024567-00');
    });
  });

  test('an update from schema 6 adds the application tables and the stock column', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.setPullCursor(42);
    final migrator = db.createMigrator();
    for (final t in [
      'local_spray_applications',
      'local_spray_application_plots',
      'local_spray_application_items',
      'local_stock_movements',
    ]) {
      await migrator.deleteTable(t);
    }
    await db.customStatement(
      'CREATE TABLE local_stock_movements (id TEXT NOT NULL PRIMARY KEY, product_id TEXT NOT NULL, '
      'kind TEXT NOT NULL, quantity REAL NOT NULL, package_count INTEGER, package_size REAL, '
      'unit_price REAL, counted_quantity REAL, ts INTEGER NOT NULL, notes TEXT, '
      'created_at INTEGER NOT NULL, created_by TEXT NOT NULL, device_id TEXT, corrects_id TEXT, '
      'is_reversal INTEGER NOT NULL DEFAULT 0, server_seq INTEGER, sync_state TEXT NOT NULL, '
      'reject_reason TEXT)',
    );
    await db.migration.onUpgrade(migrator, 6, 7);

    expect(await db.pullCursor(), 0);
    expect(await db.select(db.localSprayApplications).get(), isEmpty);
    expect(await db.select(db.localStockMovements).get(), isEmpty);
  });

  group('checks', () {
    test('BBCH outside every authorised range warns, inside or without range does not', () {
      List<PlanWarning> check(String stage, ProductInfo p) => checkPlan(
        day: _start,
        bbchStage: stage,
        plots: [_plot('a')],
        items: [(p, 0.4)],
        totals: const {'fungicide': 0.2},
        stock: const {'fungicide': 10},
      );

      final outside = check('85', _ppp(from: '13', to: '81'));
      expect(outside.single, isA<BbchOutsideWarning>());
      expect((outside.single as BbchOutsideWarning).ranges, ['13–81']);
      expect(check('61', _ppp(from: '13', to: '81')), isEmpty);
      expect(check('85', _ppp()), isEmpty);
    });

    test('arable plots without crop and products without registration number block', () {
      final blockers = applicationBlockers(
        day: _start,
        plots: [
          _plot('a'),
          _plot('b', kind: PlotKind.arable),
        ],
        products: [_ppp(registrationNumber: null)],
      );

      expect(blockers, hasLength(2));
      expect((blockers.first as NoCropBlocker).plot.id, 'b');
      expect(blockers.last, isA<NoRegistrationBlocker>());
      expect(applicationBlockers(day: _start, plots: [_plot('a')], products: [_ppp()]), isEmpty);
    });
  });

  test('an update from schema 15 adds the plant height and pulls again', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.setPullCursor(42);
    await db.customStatement('ALTER TABLE local_spray_applications DROP COLUMN plant_height_cm');
    await db.migration.onUpgrade(db.createMigrator(), 15, 16);

    final columns = await db.customSelect('PRAGMA table_info(local_spray_applications)').get();
    expect(columns.map((c) => c.read<String>('name')), contains('plant_height_cm'));
    expect(await db.pullCursor(), 0);
  });

  test('an update from schema 25 adds machine and implement and pulls again (ADR-120)', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.setPullCursor(42);
    for (final column in ['machine_id', 'implement_id']) {
      await db.customStatement('ALTER TABLE local_spray_applications DROP COLUMN $column');
    }
    await db.migration.onUpgrade(db.createMigrator(), 25, 26);

    final columns = await db.customSelect('PRAGMA table_info(local_spray_applications)').get();
    expect(columns.map((c) => c.read<String>('name')), containsAll(['machine_id', 'implement_id']));
    expect(await db.pullCursor(), 0);
  });
}
