import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/auth/app_services.dart';
import 'package:schlagkartei/auth/auth_controller.dart';
import 'package:schlagkartei/auth/session.dart';
import 'package:schlagkartei/data/database.dart';
import 'package:schlagkartei/fertilising/fertilising.dart';
import 'package:schlagkartei/plots/plot.dart';
import 'package:schlagkartei/products/product.dart';
import 'package:schlagkartei/spray/spray_application.dart';
import 'package:schlagkartei/spray/tank_calculator.dart';
import 'package:schlagkartei/stock/material_need.dart';
import 'package:schlagkartei/sync/sync_api.dart';
import 'package:schlagkartei/sync/sync_service.dart';
import 'package:schlagkartei/tasks/done_task.dart';
import 'package:schlagkartei/tasks/last_treatment.dart';
import 'package:schlagkartei/tasks/task.dart';
import 'package:schlagkartei/tasks/task_record.dart';
import 'package:schlagkartei/tasks/task_repository.dart';
import 'package:schlagkartei/ui/stock/material_need_view.dart';
import 'package:schlagkartei/ui/tasks/task_texts.dart';

import 'support/overview_farm.dart' as farm;

/// Products and amounts in the task itself (ADR-124).

const _wire = {
  'id': 't1',
  'work_type_id': 'pp',
  'plot_ids': ['p1', 'p2'],
  'priority': 'normal',
  'assigned_user_ids': ['anna'],
  'active': true,
  'version': 3,
  'materials': [
    {
      'product_id': 'x',
      'amount_per_ha': '0.4',
      'use_ids': ['u1'],
      'product_name': 'Vivando',
      'unit': 'l',
    },
    {'product_id': 'y', 'amount_per_ha': 3},
  ],
  'treatment': {
    'treated_share_pct': 50,
    'water_l_per_ha': '400.0',
    'tank_volume_l': 1000,
    'bbch_stage': '61',
    'plot_crops': [
      {'plot_id': 'p2', 'season': 2027, 'crop_eppo_code': 'TRZAW'},
    ],
  },
  'released': false,
};

TaskInfo _task(
  String id, {
  List<TaskMaterial> materials = const [TaskMaterial(productId: 'x', amountPerHa: 2)],
  TaskTreatment? treatment,
  bool released = true,
  String type = 'pp',
  String? spray,
  String? fert,
  DateTime? due,
}) => TaskInfo(
  id: id,
  workTypeId: type,
  plotIds: const ['p1', 'p2'],
  active: true,
  version: 1,
  materials: materials,
  treatment: treatment,
  released: released,
  sprayPlanId: spray,
  fertiliserPlanId: fert,
  dueDate: due,
);

const _bookings = ApplicationBookings(userId: 'u');

ApplicationRecord _spray(
  int day, {
  String? plan,
  String? task,
  Map<String, (double, String)> plots = const {'p1': (10000, 'VITVI')},
  Map<String, double> doses = const {'x': 1},
  double? water = 400,
}) => _bookings.create(
  planId: plan,
  taskId: task,
  applicatorUserId: 'u',
  startedAt: DateTime.utc(2027, 5, day, 8),
  bbchStage: '61',
  waterLPerHa: water,
  plots: [for (final e in plots.entries) (plotId: e.key, areaM2: e.value.$1, crop: e.value.$2)],
  items: [for (final e in doses.entries) (productId: e.key, dosePerHa: e.value, total: 1)],
);

FertiliserRecordInfo _fert(
  String id,
  int day, {
  String plot = 'p1',
  String product = 'kas',
  double amount = 100,
  String? task,
  String? plan,
  int season = 2027,
  RowSyncState state = RowSyncState.synced,
}) => FertiliserRecordInfo(
  id: id,
  plotId: plot,
  productId: product,
  appliedOn: DateTime.utc(2027, 3, day),
  season: season,
  amountKgPerHa: amount,
  areaM2: 10000,
  taskId: task,
  planId: plan,
  applicatorUserId: 'u',
  createdBy: 'u',
  syncState: state,
);

ProductInfo _product(String id, {ProductUnit unit = ProductUnit.kg, double? density}) =>
    ProductInfo(
      id: id,
      kind: ProductKind.fertilizer,
      name: id,
      unit: unit,
      isFromBvl: false,
      version: 1,
      active: true,
      densityKgPerL: density,
    );

PlotInfo _plot(String id, {PlotKind kind = PlotKind.vineyard, String? crop}) => PlotInfo(
  id: id,
  name: id,
  kind: kind,
  polygons: const [],
  areaM2Calc: 10000,
  status: PlotStatus.active,
  validFrom: DateTime.utc(2020),
  needsReview: false,
  version: 1,
  crops: [
    if (crop != null)
      PlotCropInfo(id: 'c', season: 2027, cropEppoCode: crop, cropName: crop, version: 1),
  ],
);

class _Server implements SyncApi {
  _Server(this.changes);

  final List<PulledChange> changes;

  @override
  Future<List<PushResult>> push(List<PushItem> items) async => const [];

  @override
  Future<PullPage> pull(int cursor) async =>
      PullPage(changes: cursor > 0 ? const [] : changes, cursor: changes.length, hasMore: false);
}

class _Tasks extends Fake implements TaskRepository {
  @override
  Stream<List<TaskInfo>> watchTasks() => Stream.value([
    const TaskInfo(
      id: 'open',
      workTypeId: 'pp',
      plotIds: [],
      assignedUserIds: ['u'],
      active: true,
      version: 1,
    ),
    const TaskInfo(
      id: 'draft',
      workTypeId: 'pp',
      plotIds: [],
      assignedUserIds: ['u'],
      released: false,
      active: true,
      version: 1,
    ),
  ]);
}

class _Services extends Fake implements AppServices {
  _Services(this.role);

  final Role role;

  @override
  late final session = Session(
    server: Uri.parse('https://hof.invalid'),
    deviceId: 'd',
    user: SessionUser(id: 'u', displayName: 'Anna', role: role, language: 'de'),
  );
  @override
  final TaskRepository tasks = _Tasks();
}

void main() {
  group('wire', () {
    test('materials, treatment and draft are read, also as text of the database', () {
      for (final t in [
        TaskInfo.fromJson(_wire),
        TaskInfo.fromJson({
          ..._wire,
          'materials': jsonEncode(_wire['materials']),
          'treatment': jsonEncode(_wire['treatment']),
        }),
      ]) {
        final [x, y] = t.materials;
        expect(
          (x.productId, x.amountPerHa, x.productName, x.unit),
          ('x', 0.4, 'Vivando', ProductUnit.l),
        );
        expect(x.useIds, ['u1']);
        expect((y.amountPerHa, y.useIds.length, y.productName, y.unit), (3, 0, null, null));
        final treatment = t.treatment!;
        expect(
          (
            treatment.treatedSharePct,
            treatment.waterLPerHa,
            treatment.tankVolumeL,
            treatment.bbchStage,
          ),
          (50, 400, 1000, '61'),
        );
        expect(treatment.cropSeasons, {'p2': 2027});
        expect(t.released, isFalse);
      }
    });

    test('an older server sends none of it', () {
      final t = TaskInfo.fromJson(const {
        'id': 't',
        'work_type_id': 'pp',
        'plot_ids': ['p1'],
        'version': 1,
      });
      expect((t.materials.length, t.treatment, t.released), (0, null, true));
      expect(TaskTreatment.fromJson(const {}).treatedSharePct, 100);
    });

    test('they are sent only to a server that knows them, without the copies', () {
      final t = TaskInfo.fromJson(_wire);
      final old = t.toJson(withMaterials: false);
      expect(old.keys.toSet().intersection({'materials', 'treatment', 'released'}), isEmpty);
      final body = t.toJson(withMaterials: true);
      expect((body['materials']! as List).first, {
        'product_id': 'x',
        'amount_per_ha': 0.4,
        'use_ids': ['u1'],
      });
      expect(body['treatment'], {
        'treated_share_pct': 50,
        'water_l_per_ha': 400,
        'tank_volume_l': 1000,
        'bbch_stage': '61',
        'plot_crops': [
          {'plot_id': 'p2', 'season': 2027, 'crop_eppo_code': 'TRZAW'},
        ],
      });
      expect(body['released'], isFalse);
      expect(_task('t').toJson(withMaterials: true)['treatment'], isNull);
    });

    test('a finished task names its materials, never a draft state', () {
      Map<String, Object?> request(List<TaskMaterial> materials) => DoneTaskDraft(
        sender: DoneTaskSender(),
        workTypeId: 'pp',
        plotIds: const ['p1'],
        day: DateTime.utc(2027, 5),
        crewIds: const ['u'],
        materials: materials,
      ).request(plotIds: const ['p1']);
      expect(request(const []).containsKey('materials'), isFalse);
      final body = request(const [TaskMaterial(productId: 'x', amountPerHa: 2)]);
      expect(body['materials'], hasLength(1));
      expect(body.containsKey('released'), isFalse);
    });
  });

  group('on the device', () {
    test('a pull keeps the fields, and defaults without them', () async {
      final db = AppDatabase(NativeDatabase.memory());
      final older = {
        for (final e in _wire.entries)
          if (!{'materials', 'treatment', 'released'}.contains(e.key)) e.key: e.value,
      };
      final sync = SyncService(
        db: db,
        api: _Server([
          const PulledChange(table: 'tasks', id: 't1', serverSeq: 1, data: _wire),
          PulledChange(table: 'tasks', id: 't2', serverSeq: 2, data: older),
        ]),
      );
      addTearDown(() async {
        await sync.dispose();
        await db.close();
      });
      await sync.run();
      final repo = LocalTaskRepository(db: db, deviceId: 'd', onWritten: () {});
      final tasks = {for (final t in await repo.watchTasks().first) t.id: t};
      expect(tasks['t1']!.materials.map((m) => m.productId), ['x', 'y']);
      expect(tasks['t1']!.treatment!.plotCrops.single.cropEppoCode, 'TRZAW');
      expect(tasks['t1']!.released, isFalse);
      final t2 = tasks['t2']!;
      expect((t2.materials.length, t2.treatment, t2.released), (0, null, true));
    });

    test('an update from schema 26 keeps the tasks and pulls everything again', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db
          .into(db.localTasks)
          .insert(
            LocalTasksCompanion.insert(
              id: 't',
              workTypeId: 'pp',
              plotIds: '["p1"]',
              priority: 'normal',
              assignedUserIds: '[]',
              active: true,
              version: 1,
              serverSeq: 1,
            ),
          );
      await db.setPullCursor(42);
      for (final column in ['materials', 'treatment', 'released']) {
        await db.customStatement('ALTER TABLE local_tasks DROP COLUMN $column');
      }
      // The second time the columns are there already.
      for (var i = 0; i < 2; i++) {
        await db.migration.onUpgrade(db.createMigrator(), 26, 27);
        final row = await db.select(db.localTasks).getSingle();
        expect((row.materials, row.treatment, row.released), ('[]', null, true));
      }
      expect(await db.pullCursor(), 0);
      expect(db.schemaVersion, 27);
    });
  });

  group('drafts', () {
    test('only admin sees them, where all lists read their tasks', () async {
      for (final (role, ids) in [
        (Role.admin, ['open', 'draft']),
        (Role.staff, ['open']),
        (Role.seasonal, ['open']),
      ]) {
        final container = ProviderContainer(
          overrides: [servicesProvider.overrideWithValue(_Services(role))],
        );
        addTearDown(container.dispose);
        container.listen(tasksProvider, (_, _) {});
        final tasks = await container.read(tasksProvider.future);
        expect([for (final t in tasks) t.id], ids, reason: role.name);
      }
    });
  });

  group('need', () {
    const areas = {'p1': 20000.0, 'p2': 10000.0};
    final products = {
      'kas': _product('kas'),
      'ahl': _product('ahl', unit: ProductUnit.l, density: 1.25),
      'nodensity': _product('nodensity', unit: ProductUnit.l),
    };

    test('plant protection for the treated share of the plots without a record', () {
      final t = _task('t', treatment: const TaskTreatment(treatedSharePct: 50));
      PlanNeed need({Set<String> recorded = const {}}) => taskNeed(
        t,
        kind: RecordKind.spray,
        areasM2: areas,
        products: const {},
        recorded: recorded,
      );
      expect((need().planId, need().quantities['x']), ('t', 3));
      expect(need(recorded: {'p1'}).quantities, {'x': 1});
      // Without details the whole area is treated.
      expect(
        taskNeed(_task('t'), kind: RecordKind.spray, areasM2: areas, products: const {}).quantities,
        {'x': 6},
      );
    });

    test('fertiliser in kg, converted by its density', () {
      final need = taskNeed(
        _task(
          't',
          materials: const [
            TaskMaterial(productId: 'kas', amountPerHa: 100),
            TaskMaterial(productId: 'ahl', amountPerHa: 100),
            TaskMaterial(productId: 'nodensity', amountPerHa: 100),
            TaskMaterial(productId: 'unknown', amountPerHa: 100),
          ],
        ),
        kind: RecordKind.fertiliser,
        areasM2: areas,
        products: products,
        recorded: {'p2'},
      );
      expect(need.quantities, {'kas': 200, 'ahl': 160});
      expect(need.unknownKg, {'nodensity': 200});
    });

    test('open tasks and drafts count; finished, cancelled and empty ones do not', () {
      TaskProgressInfo progress(TaskStatus status, [Map<String, DoneBy> doneBy = const {}]) =>
          TaskProgressInfo(
            status: status,
            plots: const {},
            doneBy: doneBy,
            manualDone: const {},
            workTime: Duration.zero,
          );
      final needs = openTaskNeeds(
        [
          _task('open'),
          _task('draft', released: false),
          _task('begun'),
          _task('done'),
          _task('cancelled'),
          _task('empty', materials: const []),
          _task('off', type: 'fert'),
        ],
        kindOf: (t) => t.workTypeId == 'pp' ? RecordKind.spray : null,
        progress: {
          'done': progress(TaskStatus.done),
          'cancelled': progress(TaskStatus.cancelled),
          // Recorded elsewhere, and worked without a record.
          'begun': progress(TaskStatus.inProgress, {'p1': DoneBy.record, 'p2': DoneBy.manual}),
        },
        records: const {
          'open': TaskRecords(kind: RecordKind.spray, recorded: {'p2'}),
        },
        areasM2: areas,
        products: products,
      );
      expect(
        {for (final n in needs) n.planId: n.quantities['x']},
        {'open': 4, 'draft': 6, 'begun': 2},
      );
    });

    test('a plan that became a task is not counted twice', () async {
      expect(
        convertedPlans([_task('a', spray: 's1'), _task('b', spray: 's2', materials: const [])]),
        {'s1'},
      );
      Future<Map<String?, double?>> needs(Role role, {required bool released}) async {
        final container = ProviderContainer(
          overrides: farm.OverviewFarm(
            role: role,
            plots: [farm.plot('p1', 'Kirchberg'), farm.plot('p2', 'Sonnenhang')],
            tasks: [_task('t', type: 'plant_protection', spray: 's1', released: released)],
            plans: [
              farm.sprayPlan('s1', 1, {'x': 2}),
              farm.sprayPlan('s2', 1, {'x': 2}),
            ],
          ).overrides,
        );
        addTearDown(container.dispose);
        container.listen(openPlanNeedsProvider, (_, _) {});
        for (var i = 0; i < 30; i++) {
          await Future<void>.delayed(Duration.zero);
        }
        return {for (final n in container.read(openPlanNeedsProvider)) n.planId: n.quantities['x']};
      }

      final admin = await needs(Role.admin, released: false);
      expect(admin.keys, ['t', 's2']);
      expect(admin['t'], admin['s2']);
      expect((await needs(Role.staff, released: true)).keys, ['t', 's2']);
    });
  });

  group('records', () {
    test('applications of the task and older ones of its plan finish the plots', () {
      final t = _task('t', spray: 's1');
      final own = _spray(2, task: 't');
      final older = _spray(1, plan: 's1', plots: {'p2': (10000, 'VITVI')});
      TaskProgressInfo progress(List<ApplicationRecord> records) => taskProgress(
        t,
        events: const [],
        sessions: const [],
        applications: [for (final r in records) r.application],
      );
      final p = progress([own, older]);
      expect((p.status, p.doneOn), (TaskStatus.done, DateTime.utc(2027, 5, 2)));
      expect(p.doneBy.values.toSet(), {DoneBy.application});
      expect(TaskRecords.spray(t, [own.application, older.application]).recorded, {'p1', 'p2'});

      final reversed = progress([own, older, _bookings.reversal(own.application, own.stock)]);
      expect(reversed.plots, {'p1': PlotProgress.open, 'p2': PlotProgress.done});
      expect(progress([_spray(1, plan: 'other'), _spray(1)]).status, TaskStatus.open);
    });

    test('fertiliser records of the task and older ones of its plan', () {
      final t = _task('t', type: 'fert', fert: 'f1');
      final records = TaskRecords.fertiliser(t, [
        _fert('a', 1, task: 't'),
        _fert('b', 1, plan: 'f1', plot: 'p2'),
        _fert('c', 1, plan: 'f9', plot: 'p3'),
      ]);
      expect(records.recorded, {'p1', 'p2'});
    });
  });

  group('like last time', () {
    final plots = {
      'p1': _plot('p1'),
      'p2': _plot('p2'),
      'w': _plot('w', kind: PlotKind.arable, crop: 'TRZAW'),
      'm': _plot('m', kind: PlotKind.arable, crop: 'ZEAMX'),
    };
    const vines = TreatedCrops(branch: PlotKind.vineyard);

    test('the latest valid application of the branch or crop', () {
      final first = _spray(1, doses: {'x': 0.4, 'y': 3});
      final reversed = _spray(3, doses: {'z': 1});
      final all = [
        first.application,
        reversed.application,
        _bookings.reversal(reversed.application, reversed.stock).application,
        _spray(4, plots: {'w': (10000, 'TRZAW')}, doses: {'w': 1}, water: 200).application,
        _spray(5, plots: {'m': (10000, 'ZEAMX')}, doses: {'m': 1}).application,
        // Rejected by the server.
        SprayApplicationInfo(
          id: 'r',
          applicatorUserId: 'u',
          startedAt: DateTime.utc(2027, 5, 9),
          bbchStage: '61',
          plots: first.application.plots,
          items: first.application.items,
          createdBy: 'u',
          syncState: RowSyncState.rejected,
        ),
      ];
      final tasks = [
        _task('a', due: DateTime.utc(2027, 4), treatment: const TaskTreatment(tankVolumeL: 800)),
        _task('b', due: DateTime.utc(2027, 5), treatment: const TaskTreatment(tankVolumeL: 1000)),
        _task('c', due: DateTime.utc(2027, 6), treatment: const TaskTreatment()),
        _task('d', treatment: const TaskTreatment(tankVolumeL: 1)),
      ];
      final last = lastSpray(all, target: vines, plots: plots, tasks: tasks)!;
      expect(last.day, DateTime.utc(2027, 5));
      expect(
        [for (final m in last.materials) (m.productId, m.amountPerHa, m.useIds.length)],
        [('x', 0.4, 0), ('y', 3, 0)],
      );
      final t = last.treatment!;
      expect(
        (t.treatedSharePct, t.waterLPerHa, t.tankVolumeL, t.bbchStage),
        (100, 400, 1000, null),
      );

      String? product(TreatedCrops target) =>
          lastSpray(all, target: target, plots: plots)?.materials.first.productId;
      expect(product(const TreatedCrops(branch: PlotKind.arable)), 'm');
      expect(product(const TreatedCrops(branch: PlotKind.arable, crops: {'TRZAW'})), 'w');
      expect(product(const TreatedCrops(crops: {'BEAVA'})), isNull);
      // A plot no longer on the device still counts by its crop.
      expect(lastSpray(all, target: vines, plots: const {})!.day, last.day);
    });

    test('the share comes from the task, else from the areas', () {
      final strip = _spray(1, task: 't', plots: {'p1': (3334, 'VITVI')}).application;
      double share(List<TaskInfo> tasks) =>
          lastSpray([strip], target: vines, plots: plots, tasks: tasks)!.treatment!.treatedSharePct;
      expect(share(const []), 33);
      expect(share([_task('t', treatment: const TaskTreatment(treatedSharePct: 33.3))]), 33.3);
    });

    test('all fertilisers of the same day for the same task or plots', () {
      List<(String, double)>? last(
        List<FertiliserRecordInfo> records, [
        TreatedCrops target = vines,
      ]) => [
        for (final m
            in lastFertilising(records, target: target, plots: plots)?.materials ??
                const <TaskMaterial>[])
          (m.productId, m.amountPerHa),
      ];
      final wrong = _fert('i', 20, product: 'wrong');
      final records = [
        _fert('a', 1, product: 'old', task: 't0'),
        _fert('b', 10, task: 't1'),
        _fert('c', 10, task: 't1', plot: 'p2'),
        _fert('d', 10, task: 't1', product: 'lime', amount: 500),
        _fert('e', 10, product: 'other', task: 't2', plot: 'w'),
        _fert('f', 25, product: 'no', state: RowSyncState.rejected),
        wrong,
        wrong.reversal(id: 'j', createdBy: 'u'),
      ];
      expect(last(records), [('kas', 100), ('lime', 500)]);
      expect(lastFertilising(records, target: vines, plots: plots)!.treatment, isNull);
      expect(last(records, const TreatedCrops(crops: {'TRZAW'})), [('other', 100)]);
      expect(last(records, const TreatedCrops(crops: {'ZEAMX'})), isEmpty);

      // Without a task: what went on the same plots.
      expect(
        last([
          for (final (i, plot) in ['p1', 'p2'].indexed) ...[
            _fert('a$i', 10, plot: plot),
            _fert('b$i', 10, plot: plot, product: 'lime'),
          ],
          _fert('a9', 10, plot: 'p1', product: 'extra'),
        ]),
        [('kas', 100), ('lime', 100)],
      );
    });
  });

  test('the tank mix of a task', () {
    const areas = {'p1': 20000.0, 'p2': 10000.0, 'p3': 99999.0};
    final t = _task(
      't',
      treatment: const TaskTreatment(treatedSharePct: 50, waterLPerHa: 1000, tankVolumeL: 1000),
    );
    final r = taskTank(t, areas);
    expect((r.totalM2, r.waterL, r.products['x']), (15000, 1500, 3));
    expect([for (final f in r.fills) (f.waterL, f.products['x'])], [(1000, 2), (500, 1)]);
    // Amounts are known without water, fillings are not.
    final dry = taskTank(_task('t'), areas);
    expect((dry.products['x'], dry.waterL, dry.fills.length), (6, 0, 0));
  });
}
