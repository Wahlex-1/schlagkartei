import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/data/database.dart';
import 'package:schlagkartei/sync/sync_api.dart';
import 'package:schlagkartei/sync/sync_service.dart';
import 'package:schlagkartei/work/work_master.dart';
import 'package:schlagkartei/work/work_repository.dart';

class _Server implements SyncApi {
  _Server(this.changes);

  final List<PulledChange> changes;

  @override
  Future<List<PushResult>> push(List<PushItem> items) async => const [];

  @override
  Future<PullPage> pull(int cursor) async => cursor > 0
      ? PullPage(changes: const [], cursor: cursor, hasMore: false)
      : PullPage(changes: changes, cursor: changes.length, hasMore: false);
}

const _master = {
  'created_at': '2026-10-31T10:00:00+00:00',
  'updated_at': '2026-10-31T10:00:00+00:00',
  'version': 1,
};

void main() {
  test('pulled work types and machines are offered while active', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final sync = SyncService(
      db: db,
      api: _Server(const [
        PulledChange(
          table: 'work_types',
          id: 'wt-1',
          serverSeq: 1,
          data: {
            ..._master,
            'active': true,
            'key': 'pruning',
            'name_l10n': {'de': 'Rebschnitt', 'en': 'Pruning'},
            'category': 'manual',
            'counts_area': true,
          },
        ),
        PulledChange(
          table: 'work_types',
          id: 'wt-2',
          serverSeq: 2,
          data: {
            ..._master,
            'active': false,
            'key': null,
            'name_l10n': {'de': 'Alt'},
            'category': 'other',
            'counts_area': false,
          },
        ),
        PulledChange(
          table: 'machines',
          id: 'm-1',
          serverSeq: 3,
          data: {
            ..._master,
            'active': true,
            'name': 'Fendt 109 V Vario',
            'kind': null,
            'hour_meter_start': 1200.5,
            'notes': null,
          },
        ),
      ]),
    );
    addTearDown(sync.dispose);

    await sync.run();
    final repo = LocalWorkRepository(db);

    final types = await repo.watchWorkTypes().first;
    expect(types.single.key, 'pruning');
    expect(types.single.nameIn('en'), 'Pruning');
    expect(types.single.nameIn('ro'), 'Rebschnitt');
    final machine = (await repo.watchMachines().first).single;
    expect(machine.kind, isNull);
    expect(machine.hourMeterStart, 1200.5);
  });

  test('the admin API sends prices as decimal strings', () {
    final m = MachineInfo.fromJson({
      'id': 'm',
      'name': 'Claas Arion 530',
      'kind': 'tractor',
      'hour_meter_start': null,
      'notes': null,
      'purchase_date': '2019-03-18',
      'purchase_price': '107100.00',
      'service_life_years': 10,
      'active': true,
      'version': 2,
    });

    expect(m.kind, MachineKind.tractor);
    expect(m.purchaseDate, DateTime.utc(2019, 3, 18));
    expect(m.purchasePrice, 107100);
  });

  test('an update from schema 7 adds the tables and pulls everything again', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.setPullCursor(42);
    final migrator = db.createMigrator();
    await migrator.deleteTable('local_work_types');
    await migrator.deleteTable('local_machines');

    await db.migration.onUpgrade(migrator, 7, 8);

    expect(await db.pullCursor(), 0);
    expect(await db.select(db.localMachines).get(), isEmpty);
  });

  test('an update from schema 13 adds the helpers to the entries', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.customStatement('ALTER TABLE local_work_sessions DROP COLUMN helpers');
    await db.migration.onUpgrade(db.createMigrator(), 13, 14);

    final columns = await db.customSelect('PRAGMA table_info(local_work_sessions)').get();
    expect(columns.map((c) => c.read<String>('name')), contains('helpers'));
    expect(await db.pullCursor(), 0);
  });

  test('an update from schema 17 adds group and branch to the work types (ADR-097)', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.setPullCursor(42);
    await db.customStatement('ALTER TABLE local_work_types DROP COLUMN work_group');
    await db.customStatement('ALTER TABLE local_work_types DROP COLUMN branch');
    await db.migration.onUpgrade(db.createMigrator(), 17, 18);

    final columns = await db.customSelect('PRAGMA table_info(local_work_types)').get();
    expect(columns.map((c) => c.read<String>('name')), containsAll(['work_group', 'branch']));
    expect(await db.pullCursor(), 0);
  });
}
