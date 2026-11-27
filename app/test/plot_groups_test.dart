import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/data/database.dart';
import 'package:schlagkartei/plots/plot.dart';
import 'package:schlagkartei/plots/plot_group.dart';
import 'package:schlagkartei/plots/plot_group_repository.dart';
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

PulledChange _group(int seq, String id, String name, List<String> plots, {bool active = true}) =>
    PulledChange(
      table: 'plot_groups',
      id: id,
      serverSeq: seq,
      data: {
        'created_at': '2026-10-31T10:00:00+00:00',
        'updated_at': '2026-10-31T10:00:00+00:00',
        'version': seq,
        'active': active,
        'name': name,
        'color': '#7B1FA2',
        'plot_ids': plots,
      },
    );

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('pulled groups are kept offline, sorted, removed ones disappear', () async {
    final sync = SyncService(
      db: db,
      api: _Server([
        _group(1, 'g1', 'Sonnenhang', ['a', 'b']),
        _group(2, 'g2', 'kirchberg', ['b']),
        _group(3, 'g3', 'Alt', ['c'], active: false),
      ]),
    );
    await sync.run();
    await sync.dispose();

    final groups = await LocalPlotGroupRepository(db).watchAll().first;
    expect(groups.map((g) => g.name), ['kirchberg', 'Sonnenhang']);
    expect(groups.last.plotIds, ['a', 'b']);
    expect(groups.last.displayColor.toARGB32(), 0xFF7B1FA2);
  });

  test('an update from schema 5 adds the group table and pulls everything again', () async {
    await db.setPullCursor(42);
    final migrator = db.createMigrator();
    await migrator.deleteTable('local_plot_groups');
    await db.migration.onUpgrade(migrator, 5, 6);

    expect(await db.pullCursor(), 0);
    expect(await db.select(db.localPlotGroups).get(), isEmpty);
  });

  test('automatic groups per variety and for plantings of this and last year', () {
    PlotInfo plot(
      String id, {
      String? variety,
      int? planted,
      PlotKind kind = PlotKind.vineyard,
      PlotStatus status = PlotStatus.active,
    }) => PlotInfo(
      id: id,
      name: id,
      kind: kind,
      polygons: const [],
      areaM2Calc: 1000,
      status: status,
      validFrom: DateTime.utc(2020),
      needsReview: false,
      version: 1,
      varietyId: variety,
      varietyName: variety == null ? null : 'Sorte $variety',
      varietyIsRed: variety == 'red',
      plantingYear: planted,
    );

    final groups = autoPlotGroups([
      plot('a', variety: 'white', planted: 2026),
      plot('b', variety: 'red', planted: 2025),
      plot('c', variety: 'white'),
      plot('d'),
      plot('e', kind: PlotKind.arable, planted: 2026),
      plot('f', variety: 'white', planted: 2026, status: PlotStatus.cleared),
    ], DateTime(2026, 10, 31));

    expect(groups.map((g) => (g.auto, g.name, g.plotIds.join(','))), [
      (AutoGroup.newPlanting, '2026', 'a'),
      (AutoGroup.lastPlanting, '2025', 'b'),
      (AutoGroup.variety, 'Sorte red', 'b'),
      (AutoGroup.variety, 'Sorte white', 'a,c'),
    ]);
    expect(
      autoPlotGroups([plot('a', variety: 'white', planted: 2024)], DateTime(2026, 5)).single.auto,
      AutoGroup.variety,
    );
  });

  test('from 1 November this year\'s plantings count as last year\'s', () {
    expect(plantingSeason(DateTime(2026, 10, 31)), 2026);
    expect(plantingSeason(DateTime(2026, 11, 1)), 2027);
    expect(plantingSeason(DateTime(2027, 3, 15)), 2027);
    final groups = autoPlotGroups([
      PlotInfo(
        id: 'a',
        name: 'a',
        kind: PlotKind.vineyard,
        polygons: const [],
        areaM2Calc: 1000,
        status: PlotStatus.active,
        validFrom: DateTime.utc(2020),
        needsReview: false,
        version: 1,
        plantingYear: 2026,
      ),
    ], DateTime(2026, 11, 27));
    expect(groups.single.auto, AutoGroup.lastPlanting);
    expect(groups.single.name, '2026');
  });
}
