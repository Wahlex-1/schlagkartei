import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/data/database.dart';
import 'package:schlagkartei/farm/farm_type.dart';
import 'package:schlagkartei/plots/plot.dart';
import 'package:schlagkartei/sync/sync_api.dart';
import 'package:schlagkartei/sync/sync_service.dart';
import 'package:schlagkartei/ui/admin/farm_setup_screen.dart';
import 'package:schlagkartei/work/work_master.dart';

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

WorkTypeInfo _type(String id, String? key) => WorkTypeInfo.fromJson({
  'id': id,
  'key': key,
  'name_l10n': {'de': id},
  'category': 'manual',
  'counts_area': true,
  'active': true,
  'version': 1,
});

void main() {
  test('reads the choice; before it everything is shown', () {
    final before = FarmType.fromJson({
      'chosen': false,
      'vineyard': true,
      'arable': true,
      'version': null,
    });
    expect(before.chosen, isFalse);
    expect(before.onlyKind, isNull);

    final arable = FarmType.fromJson({'vineyard': false, 'arable': true});
    expect(arable.chosen, isTrue);
    expect(arable.onlyKind, PlotKind.arable);
    expect(arable.allows(PlotKind.vineyard), isFalse);
    expect(FarmTypeChoice.of(arable), FarmTypeChoice.arableOnly);
    expect(FarmTypeChoice.of(FarmType.all), FarmTypeChoice.both);
  });

  test('only the work types of the own branch are offered, own types always', () {
    final types = [
      _type('pruning', 'pruning'),
      _type('harvest', 'arable_harvest'),
      _type('spray', 'plant_protection'),
      _type('own', null),
    ];
    const vineyard = FarmType(vineyard: true, arable: false);
    const arable = FarmType(vineyard: false, arable: true);

    expect(vineyard.pickable(types).map((t) => t.id), ['pruning', 'spray', 'own']);
    expect(arable.pickable(types).map((t) => t.id), ['harvest', 'spray', 'own']);
    // An entry recorded before keeps its type.
    expect(arable.pickable(types, keep: 'pruning').map((t) => t.id), contains('pruning'));
    expect(FarmType.all.pickable(types), hasLength(4));
  });

  test('devices receive the farm type by pull', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    expect(await watchLocalFarmType(db).first, isA<FarmType>().having((t) => t.both, 'both', true));

    final sync = SyncService(
      db: db,
      api: _Server([
        PulledChange(
          table: 'farm_settings',
          id: 'f1',
          serverSeq: 1,
          data: {
            'version': 1,
            'active': true,
            'key': 'farm_type',
            'value': {'vineyard': false, 'arable': true},
          },
        ),
      ]),
    );
    await sync.run();
    await sync.dispose();

    final type = await watchLocalFarmType(db).first;
    expect(type.onlyKind, PlotKind.arable);
  });

  test('later rows of one page win, and a setting switched off is removed', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    PulledChange setting(int seq, {required bool active, required bool vineyard}) => PulledChange(
      table: 'farm_settings',
      id: 'f1',
      serverSeq: seq,
      data: {
        'version': seq,
        'active': active,
        'key': 'farm_type',
        'value': {'vineyard': vineyard, 'arable': !vineyard},
      },
    );
    Future<void> pull(List<PulledChange> changes) async {
      final sync = SyncService(db: db, api: _Server(changes));
      expect((await sync.run()).outcome, SyncOutcome.done);
      await sync.dispose();
    }

    await pull([
      setting(1, active: true, vineyard: false),
      setting(2, active: true, vineyard: true),
    ]);
    expect((await watchLocalFarmType(db).first).onlyKind, PlotKind.vineyard);

    await pull([setting(3, active: false, vineyard: true)]);
    expect((await watchLocalFarmType(db).first).both, isTrue);
  });
}
