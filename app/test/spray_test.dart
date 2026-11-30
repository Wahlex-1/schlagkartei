import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/data/database.dart';
import 'package:schlagkartei/plots/plot.dart';
import 'package:schlagkartei/products/product.dart';
import 'package:schlagkartei/spray/plan_checks.dart';
import 'package:schlagkartei/spray/spray_plan.dart';
import 'package:schlagkartei/spray/spray_plan_repository.dart';
import 'package:schlagkartei/spray/tank_calculator.dart';
import 'package:schlagkartei/sync/sync_api.dart';
import 'package:schlagkartei/sync/sync_service.dart';

PlotInfo _plot(
  String id, {
  PlotKind kind = PlotKind.vineyard,
  List<PlotCropInfo> crops = const [],
}) => PlotInfo(
  id: id,
  name: 'Schlag $id',
  kind: kind,
  polygons: const [],
  areaM2Calc: 5000,
  status: PlotStatus.active,
  validFrom: DateTime.utc(2020),
  needsReview: false,
  version: 1,
  crops: crops,
);

ProductInfo _ppp({
  ApprovalStatus status = ApprovalStatus.authorized,
  List<String> crops = const ['VITVI'],
  List<UseDose> doses = const [UseDose(amount: 0.4, unit: 'l/ha')],
}) => ProductInfo(
  id: 'fungicide',
  kind: ProductKind.ppp,
  name: 'Fungizid',
  unit: ProductUnit.l,
  isFromBvl: true,
  version: 1,
  active: true,
  approvalStatus: status,
  authorizedUntil: DateTime.utc(2027, 12, 31),
  uses: [
    ProductUse(
      id: 'u1',
      crops: const [],
      pests: const [],
      doses: doses,
      waitingPeriods: const [],
      restrictions: const [],
      farmCrops: crops,
    ),
  ],
);

void main() {
  group('tank calculator', () {
    test('full tanks plus a rest filling, products in proportion', () {
      final r = calculateTank(
        plotAreasM2: {'a': 12000, 'b': 5000},
        sharePct: 100,
        waterPerHa: 400,
        tankVolumeL: 300,
        doses: {'p': 0.4, 'q': 3.2},
      );

      expect(r.totalM2, closeTo(17000, 1e-6));
      expect(r.waterL, closeTo(680, 1e-9));
      expect(r.products['p'], closeTo(0.68, 1e-9));
      expect(r.products['q'], closeTo(5.44, 1e-9));
      expect(r.fills.map((f) => f.waterL), [300, 300, closeTo(80, 1e-9)]);
      expect(r.fills.map((f) => f.isRest), [false, false, true]);
      expect(r.fills.first.products['p'], closeTo(0.3, 1e-9));
      expect(r.fills.last.products['q'], closeTo(3.2 * 0.2, 1e-9));
      final sum = r.fills.fold<double>(0, (s, f) => s + f.products['q']!);
      expect(sum, closeTo(5.44, 1e-9));
    });

    test('the treated share reduces area, water and products', () {
      final r = calculateTank(
        plotAreasM2: {'a': 10000},
        sharePct: 33,
        waterPerHa: 300,
        tankVolumeL: 1000,
        doses: {'h': 2},
      );

      expect(r.treatedM2['a'], closeTo(3300, 1e-9));
      expect(r.waterL, closeTo(99, 1e-9));
      expect(r.products['h'], closeTo(0.66, 1e-9));
      expect(r.fills.single.isRest, isTrue);
    });

    test('an exact multiple gives no empty rest filling', () {
      final r = calculateTank(
        plotAreasM2: {'a': 50000},
        sharePct: 100,
        waterPerHa: 400,
        tankVolumeL: 1000,
        doses: const {},
      );

      expect(r.fills.length, 2);
      expect(r.fills.every((f) => !f.isRest), isTrue);
    });
  });

  group('plan checks', () {
    final day = DateTime.utc(2026, 6, 2);

    test('a fitting plan has no warnings', () {
      final warnings = checkPlan(
        day: day,
        plots: [_plot('a')],
        items: [(_ppp(), 0.4)],
        totals: {'fungicide': 0.2},
        stock: {'fungicide': 5},
      );

      expect(warnings, isEmpty);
    });

    test('dose above the authorised maximum, ml converted to l', () {
      final product = _ppp(doses: const [UseDose(amount: 250, unit: 'ml/ha')]);
      final warnings = checkPlan(
        day: day,
        plots: [_plot('a')],
        items: [(product, 0.3)],
        totals: const {},
        stock: {'fungicide': 5},
      );

      final w = warnings.single as DoseTooHighWarning;
      expect(w.maxDose, 0.25);
    });

    test('expired product, missing crop and short stock are reported', () {
      final wheat = _plot(
        'b',
        kind: PlotKind.arable,
        crops: const [
          PlotCropInfo(
            id: 'c',
            season: 2026,
            cropEppoCode: 'TRZAW',
            cropName: 'Winterweizen',
            version: 1,
          ),
        ],
      );
      final warnings = checkPlan(
        day: day,
        plots: [_plot('a'), wheat],
        items: [(_ppp(status: ApprovalStatus.unknown), 0.4)],
        totals: {'fungicide': 2},
        stock: {'fungicide': 1.5},
      );

      expect(warnings.whereType<NotUsableWarning>(), hasLength(1));
      expect(warnings.whereType<NoUseForCropWarning>().single.plots, [wheat]);
      final stock = warnings.whereType<StockShortWarning>().single;
      expect((stock.needed, stock.available), (2, 1.5));
    });

    test('autumn treatment of a winter crop uses the next harvest year', () {
      final plot = _plot(
        'b',
        kind: PlotKind.arable,
        crops: const [
          PlotCropInfo(
            id: 'c',
            season: 2027,
            cropEppoCode: 'TRZAW',
            cropName: 'Winterweizen',
            version: 1,
          ),
        ],
      );

      expect(cropOf(plot, DateTime.utc(2026, 10, 15)), 'TRZAW');
      expect(cropOf(_plot('a'), day), 'VITVI');
    });
  });

  group('offline copy', () {
    late AppDatabase db;
    setUp(() => db = AppDatabase(NativeDatabase.memory()));
    tearDown(() => db.close());

    PulledChange item(int seq, String id, String product, double dose, {bool active = true}) =>
        PulledChange(
          table: 'spray_plan_items',
          id: id,
          serverSeq: seq,
          data: {
            'created_at': '2026-10-31T10:00:00+00:00',
            'updated_at': '2026-10-31T10:00:00+00:00',
            'version': 1,
            'active': active,
            'plan_id': 'plan-1',
            'product_id': product,
            'dose_per_ha': dose,
            'position': seq,
          },
        );

    test('pulled plans come with their active items', () async {
      final server = _Server([
        PulledChange(
          table: 'spray_plans',
          id: 'plan-1',
          serverSeq: 1,
          data: {
            'created_at': '2026-10-31T10:00:00+00:00',
            'updated_at': '2026-10-31T10:00:00+00:00',
            'version': 2,
            'active': true,
            'planned_date': '2026-06-02',
            'plot_ids': ['a', 'b'],
            'treated_share_pct': 100.0,
            'water_l_per_ha': '400.0',
            'tank_volume_l': 1000.0,
            'notes': null,
            'status': 'released',
          },
        ),
        item(2, 'i-1', 'p', 3.2),
        item(3, 'i-2', 'q', 0.4),
        item(4, 'i-3', 'r', 1, active: false),
      ]);
      final sync = SyncService(db: db, api: server);
      await sync.run();
      await sync.dispose();

      final plan = (await LocalSprayPlanRepository(db).load()).single;
      expect(plan.plannedDate, DateTime.utc(2026, 6, 2));
      expect(plan.status, SprayPlanStatus.released);
      expect(plan.plotIds, ['a', 'b']);
      expect(plan.waterLPerHa, 400);
      expect(plan.items.map((i) => (i.productId, i.dosePerHa)), [('p', 3.2), ('q', 0.4)]);
    });

    test('an update from schema 4 adds the plan tables and pulls everything again', () async {
      await db.setPullCursor(42);
      final migrator = db.createMigrator();
      await migrator.deleteTable('local_spray_plans');
      await migrator.deleteTable('local_spray_plan_items');
      await db.migration.onUpgrade(migrator, 4, 5);

      expect(await db.pullCursor(), 0);
      expect(await db.select(db.localSprayPlans).get(), isEmpty);
    });
  });

  test('the draft is sent as the API expects', () {
    final draft = SprayPlanDraft(
      plannedDate: DateTime.utc(2026, 6, 2),
      plotIds: const ['a'],
      treatedSharePct: 33,
      waterLPerHa: 400,
      tankVolumeL: 1000,
      items: const [SprayPlanItemInfo(productId: 'p', dosePerHa: 0.4)],
    );

    expect(draft.toJson(), {
      'planned_date': '2026-06-02',
      'plot_ids': ['a'],
      'treated_share_pct': 33.0,
      'water_l_per_ha': 400.0,
      'tank_volume_l': 1000.0,
      'notes': null,
      'items': [
        {'product_id': 'p', 'dose_per_ha': 0.4},
      ],
    });
  });
}

class _Server implements SyncApi {
  _Server(this.changes);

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
