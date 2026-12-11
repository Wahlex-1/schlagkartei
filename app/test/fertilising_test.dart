import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/data/database.dart';
import 'package:schlagkartei/fertilising/fertilising.dart';
import 'package:schlagkartei/fertilising/fertilising_repository.dart';
import 'package:schlagkartei/sync/sync_api.dart';
import 'package:schlagkartei/sync/sync_service.dart';
import 'package:schlagkartei/tasks/task_repository.dart';

class _Server implements SyncApi {
  final pushed = <PushItem>[];
  var changes = <PulledChange>[];

  @override
  Future<List<PushResult>> push(List<PushItem> items) async {
    pushed.addAll(items);
    return [for (final i in items) PushResult(id: i.id, status: PushStatus.accepted)];
  }

  @override
  Future<PullPage> pull(int cursor) async => cursor > 0
      ? PullPage(changes: const [], cursor: cursor, hasMore: false)
      : PullPage(changes: changes, cursor: changes.length, hasMore: false);
}

FertiliserRecordInfo _record(String id, {double amount = 300, String plot = 'p1'}) =>
    FertiliserRecordInfo(
      id: id,
      plotId: plot,
      productId: 'npk',
      appliedOn: DateTime.utc(2026, 4, 10),
      season: 2026,
      amountKgPerHa: amount,
      areaM2: 23030,
      planId: 'plan1',
      taskId: 't1',
      applicatorUserId: 'staff',
      createdBy: 'staff',
      syncState: RowSyncState.pending,
    );

void main() {
  test('a change is a reversal plus a new row; only the new row counts', () {
    final old = _record('a');
    final reversal = old.reversal(id: 'b', createdBy: 'admin');
    final corrected = _record('c', amount: 250);
    expect(reversal.isReversal, isTrue);
    expect(reversal.correctsId, 'a');
    final payload = reversal.toPayload();
    final original = old.toPayload();
    for (final key in ['plot_id', 'product_id', 'applied_on', 'season', 'amount_kg_per_ha']) {
      expect(payload[key], original[key], reason: key);
    }
    expect(payload['amount_kg_per_ha'], '300.00');
    expect(payload['area_m2'], '23030.0');
    expect(payload['applied_on'], '2026-04-10');
    expect(validFertiliserRecords([old, reversal, corrected]).map((r) => r.id), ['c']);
    // 250 kg/ha on 2.303 ha
    expect(corrected.amountKg, closeTo(575.75, 0.001));
  });

  test('a plan gives the kg for each plot', () {
    final plan = FertiliserPlanInfo.fromJson(const {
      'id': 'plan1',
      'planned_date': '2026-04-10',
      'plot_ids': ['p1'],
      'product_id': 'npk',
      'amount_kg_per_ha': '300.00',
      'status': 'released',
      'active': true,
      'version': 2,
    });
    expect(plan.status, FertiliserPlanStatus.released);
    expect(plan.kgFor(8000), 240);
  });

  group('on the device', () {
    late AppDatabase db;
    late _Server server;
    late SyncService sync;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      server = _Server();
      sync = SyncService(db: db, api: server);
    });

    tearDown(() async {
      await sync.dispose();
      await db.close();
    });

    test('pulls plan and task, records offline and corrects as reversal', () async {
      server.changes = [
        const PulledChange(
          table: 'fertiliser_plans',
          id: 'plan1',
          serverSeq: 1,
          data: {
            'planned_date': '2026-04-10',
            'plot_ids': ['p1', 'p2'],
            'product_id': 'npk',
            'amount_kg_per_ha': '300.00',
            'notes': null,
            'status': 'released',
            'active': true,
            'version': 2,
          },
        ),
        const PulledChange(
          table: 'tasks',
          id: 't1',
          serverSeq: 2,
          data: {
            'title': null,
            'work_type_id': 'fertilising',
            'plot_ids': ['p1', 'p2'],
            'due_date': '2026-04-10',
            'priority': 'normal',
            'assigned_user_ids': <String>[],
            'notes': null,
            'spray_plan_id': null,
            'fertiliser_plan_id': 'plan1',
            'active': true,
            'version': 1,
          },
        ),
      ];
      await sync.run();
      final repo = LocalFertilisingRepository(db: db, deviceId: 'd1', onWritten: () {});
      final [plan] = await repo.watchPlans().first;
      expect(plan.plotIds, ['p1', 'p2']);
      expect(plan.amountKgPerHa, 300);
      final tasks = LocalTaskRepository(db: db, deviceId: 'd1', onWritten: () {});
      expect((await tasks.watchTasks().first).single.fertiliserPlanId, 'plan1');

      final first = _record('r1');
      await repo.save([first]);
      await sync.run();
      expect(server.pushed.single.table, 'fertiliser_records');
      expect((await repo.watchRecords(2026).first).single.syncState, RowSyncState.synced);

      await repo.save([first.reversal(id: 'r2', createdBy: 'staff'), _record('r3', amount: 250)]);
      await sync.run();
      expect(server.pushed.map((p) => p.id), ['r1', 'r2', 'r3']);
      expect(server.pushed[1].payload['is_reversal'], isTrue);
      expect(server.pushed[1].payload['corrects_id'], 'r1');
      final valid = validFertiliserRecords(await repo.watchRecords(2026).first);
      expect(valid.single.amountKgPerHa, 250);
      expect(await repo.watchRecords(2025).first, isEmpty);
    });
  });
}
