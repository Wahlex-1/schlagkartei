import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/data/database.dart';
import 'package:schlagkartei/products/product.dart';
import 'package:schlagkartei/products/product_repository.dart';
import 'package:schlagkartei/sync/sync_api.dart';
import 'package:schlagkartei/sync/sync_service.dart';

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

const _use = {
  'id': '004634-00/05-001',
  'crops': [
    {'code': 'VITVI', 'name': 'Weinrebe', 'excluded': false},
  ],
  'pests': [
    {'code': 'EMPOSP', 'name': 'Rebenzikade', 'excluded': false},
    {'code': 'XXX', 'name': 'Testling', 'excluded': true},
  ],
  'field': 'Weinbau',
  'technique': 'spritzen',
  'bbch_from': '71',
  'bbch_to': '89',
  'applications_max': 1,
  'doses': [
    {
      'condition': null,
      'amount': 0.3,
      'unit': 'l/ha',
      'unit_code': 'LH',
      'water_from': 200,
      'water_to': 400,
      'water_unit': 'l/ha',
    },
  ],
  'waiting_periods': [
    {'crop': 'VITVI', 'crop_name': 'Weinrebe', 'days': 14, 'note': null},
  ],
  'restrictions': [
    {'code': 'NW606', 'distance_m': 5, 'condition': true, 'text': 'Mindestabstand 5 m.'},
  ],
  'farm_crops': ['VITVI'],
};

PulledChange _product(
  int seq, {
  String id = 'product-1',
  String name = 'Trebon 30 EC',
  bool active = true,
  String status = 'authorized',
}) => PulledChange(
  table: 'products',
  id: id,
  serverSeq: seq,
  data: {
    'created_at': '2026-10-29T10:00:00+00:00',
    'updated_at': '2026-10-29T10:00:00+00:00',
    'version': seq,
    'active': active,
    'kind': 'ppp',
    'name': name,
    'registration_number': '004634-00',
    'manufacturer': 'Certis Belchim B.V.',
    'unit': 'l',
    'source': 'bvl',
    'approval_status': status,
    'authorized_until': '2026-12-31',
    'use_by': null,
    'active_substances': [
      {'name': 'Etofenprox', 'content': 287.5, 'unit': 'g/l'},
    ],
    'restrictions': <Object>[],
    'uses': [_use],
    'notes': null,
  },
);

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<List<ProductInfo>> pullAndLoad(List<PulledChange> changes) async {
    final sync = SyncService(db: db, api: _Server(changes));
    await sync.run();
    await sync.dispose();
    return LocalProductRepository(db).load();
  }

  test('pulled products keep their uses for offline reading', () async {
    final products = await pullAndLoad([_product(1)]);

    final p = products.single;
    expect(p.name, 'Trebon 30 EC');
    expect(p.kind, ProductKind.ppp);
    expect(p.isFromBvl, isTrue);
    expect(p.authorizedUntil, DateTime.utc(2026, 12, 31));
    expect(p.activeSubstances.single.content, 287.5);
    final use = p.uses.single;
    expect(use.crops, [('Weinrebe', false)]);
    expect(use.pests.last, ('Testling', true));
    expect(use.doses.single.amount, 0.3);
    expect(use.doses.single.waterTo, 400);
    expect(use.waitingPeriods.single.days, 14);
    expect(use.restrictions.single.distanceM, 5);
    expect(use.restrictions.single.condition, isTrue);
  });

  test('deactivated products disappear, the list is sorted by name', () async {
    final products = await pullAndLoad([
      _product(1),
      _product(2, id: 'product-2', name: 'Kumulus WG'),
      _product(3, id: 'product-3', name: 'alt', active: false),
    ]);

    expect(products.map((p) => p.name), ['Kumulus WG', 'Trebon 30 EC']);
  });

  test('authorisation and use-by date decide whether a product may be applied', () {
    ProductInfo product(ApprovalStatus? status, {DateTime? until, DateTime? useBy}) => ProductInfo(
      id: 'p',
      kind: ProductKind.ppp,
      name: 'Test',
      unit: ProductUnit.l,
      isFromBvl: status != null,
      version: 1,
      active: true,
      approvalStatus: status,
      authorizedUntil: until,
      useBy: useBy,
    );
    final day = DateTime.utc(2026, 12, 31);

    expect(product(ApprovalStatus.authorized, until: day).usableOn(day), isTrue);
    expect(product(ApprovalStatus.authorized, until: day).usableOn(DateTime(2027)), isFalse);
    expect(product(ApprovalStatus.expired, useBy: DateTime.utc(2027, 6, 30)).usableOn(day), isTrue);
    expect(product(ApprovalStatus.unknown).usableOn(day), isFalse);
    expect(product(null).usableOn(day), isTrue);
  });

  test('an update from schema 2 adds the product table and pulls everything again', () async {
    await db.setPullCursor(42);
    final migrator = db.createMigrator();
    await migrator.deleteTable('local_products');
    await db.migration.onUpgrade(migrator, 2, 3);

    expect(await db.pullCursor(), 0);
    expect(await db.select(db.localProducts).get(), isEmpty);
  });
}
