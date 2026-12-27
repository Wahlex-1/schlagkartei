import 'dart:convert';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:schlagkartei/api/api_client.dart';
import 'package:schlagkartei/api/task_admin_api.dart';
import 'package:schlagkartei/assistant/assistant.dart';
import 'package:schlagkartei/assistant/prefill.dart';
import 'package:schlagkartei/auth/app_services.dart';
import 'package:schlagkartei/auth/auth_controller.dart';
import 'package:schlagkartei/auth/session.dart';
import 'package:schlagkartei/core/ids.dart';
import 'package:schlagkartei/core/time.dart';
import 'package:schlagkartei/data/database.dart';
import 'package:schlagkartei/farm/farm_type.dart';
import 'package:schlagkartei/farm/modules.dart';
import 'package:schlagkartei/fertilising/fertilising.dart';
import 'package:schlagkartei/fertilising/fertilising_repository.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/l10n/gen/app_localizations_de.dart';
import 'package:schlagkartei/plots/plot.dart';
import 'package:schlagkartei/products/product.dart';
import 'package:schlagkartei/spray/spray_application.dart';
import 'package:schlagkartei/spray/spray_application_repository.dart';
import 'package:schlagkartei/stock/stock_repository.dart';
import 'package:schlagkartei/sync/server_features.dart';
import 'package:schlagkartei/sync/sync_api.dart';
import 'package:schlagkartei/sync/sync_service.dart';
import 'package:schlagkartei/tasks/done_task.dart';
import 'package:schlagkartei/tasks/task.dart';
import 'package:schlagkartei/tasks/task_repository.dart';
import 'package:schlagkartei/ui/fertilising/fert_record_screen.dart';
import 'package:schlagkartei/ui/plots/plots_screen.dart';
import 'package:schlagkartei/ui/products/products_screen.dart';
import 'package:schlagkartei/ui/spray/spray_application_edit_screen.dart';
import 'package:schlagkartei/ui/spray/spray_applications_screen.dart';
import 'package:schlagkartei/ui/tasks/task_edit_screen.dart';
import 'package:schlagkartei/ui/tasks/task_screen.dart';
import 'package:schlagkartei/ui/theme.dart';
import 'package:schlagkartei/ui/widgets/app_page.dart';
import 'package:schlagkartei/ui/widgets/select_field.dart';
import 'package:schlagkartei/ui/work/work_session_edit_screen.dart';
import 'package:schlagkartei/ui/work/work_session_texts.dart';
import 'package:schlagkartei/work/live_work.dart';
import 'package:schlagkartei/work/work_master.dart';
import 'package:schlagkartei/work/work_session.dart';
import 'package:schlagkartei/work/work_session_repository.dart';

/// Tasks of `staff`: created on the device, provisional for a week, erased completely by
/// `admin` (ADR-126).
typedef Json = Map<String, dynamic>;

class _Api extends Fake implements ApiClient {
  final deleted = <String>[];

  @override
  Future<Object?> delete(String path) async {
    deleted.add(path);
    return null;
  }
}

class _Phone extends Fake implements AppServices {
  _Phone(this.db, {this.role = Role.staff});

  final Role role;
  @override
  final AppDatabase db;
  @override
  final _Api api = _Api();
  @override
  late final taskAdmin = TaskAdminApi(api);
  void _written() {}
  @override
  late final session = Session(
    server: Uri.parse('https://hof.invalid'),
    deviceId: 'd',
    user: SessionUser(id: 'u', displayName: 'Anna', role: role, language: 'de'),
  );
  @override
  late final tasks = LocalTaskRepository(db: db, deviceId: 'd', onWritten: _written);
  @override
  late final fertilising = LocalFertilisingRepository(db: db, deviceId: 'd', onWritten: _written);
  @override
  late final LocalStockRepository stock = LocalStockRepository(
    db: db,
    deviceId: 'd',
    onWritten: _written,
  );
  @override
  late final sprayApplications = LocalSprayApplicationRepository(
    db: db,
    deviceId: 'd',
    stock: stock,
    onWritten: _written,
  );
  @override
  late final workSessions = LocalWorkSessionRepository(
    db: db,
    userId: 'u',
    deviceId: 'd',
    onWritten: _written,
  );
  @override
  late final LiveWorkStore liveWork = LiveWorkStore(db);
  @override
  Null get tracks => null;
  @override
  Null get liveTrackSharer => null;
  @override
  Null get scheduler => null;
  @override
  Null get sync => null;
}

class _Sync implements SyncApi {
  final pushed = <PushItem>[];
  String? refusal;
  List<PulledChange> changes = [];

  @override
  Future<List<PushResult>> push(List<PushItem> items) async {
    pushed.addAll(items);
    return [
      for (final i in items)
        PushResult(
          id: i.id,
          status: refusal == null ? PushStatus.accepted : PushStatus.rejected,
          reason: refusal,
        ),
    ];
  }

  @override
  Future<PullPage> pull(int cursor) async =>
      PullPage(changes: changes, cursor: 99, hasMore: false, features: const {});
}

PlotInfo _plot(String id, String name, double m2) => PlotInfo(
  id: id,
  name: name,
  kind: PlotKind.vineyard,
  polygons: const [],
  areaM2Calc: m2,
  status: PlotStatus.active,
  validFrom: DateTime.utc(2020),
  cropEppoCode: 'VITVI',
  needsReview: false,
  version: 1,
);

WorkTypeInfo _type(String key, String name) => WorkTypeInfo(
  id: key,
  key: key,
  names: {'de': name},
  category: WorkCategory.manual,
  countsArea: true,
  active: true,
  version: 1,
);

ProductInfo _product(String id, String name, ProductKind kind) => ProductInfo(
  id: id,
  kind: kind,
  name: name,
  unit: ProductUnit.kg,
  registrationNumber: kind == ProductKind.ppp ? '1' : null,
  isFromBvl: false,
  version: 1,
  active: true,
);

TaskInfo _task() => const TaskInfo(
  id: 't1',
  title: 'Nachschnitt',
  workTypeId: 'pruning',
  plotIds: ['p1'],
  active: true,
  version: 1,
);

void main() {
  setUpAll(() {
    AppTime.init();
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });
  final l10n = AppLocalizationsDe();
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));

  Future<List<(String, Json)>> outbox() async => [
    for (final o in await db.select(db.outbox).get())
      (o.targetTable, jsonDecode(o.payload) as Json),
  ];

  group('on the device', () {
    tearDown(() => db.close());

    test('a new task is there at once, and what the server says of it later', () async {
      final repo = LocalTaskRepository(db: db, deviceId: 'd', onWritten: () {});
      final api = _Sync()..refusal = 'plot_unknown';
      final sync = SyncService(db: db, api: api);
      final entered = TaskInfo(
        id: newId(),
        workTypeId: 'plant_protection',
        plotIds: const ['p1'],
        materials: const [TaskMaterial(productId: 'x', amountPerHa: 1.5)],
        treatment: const TaskTreatment(waterLPerHa: 400),
        active: true,
        version: 1,
      );
      await repo.create(entered, userId: 'u');

      var [task] = await repo.watchTasks().first;
      expect((task.createdBy, task.provisional, task.rejectReason), ('u', true, null));
      expect(task.materials.single.amountPerHa, 1.5);
      expect(task.treatment!.waterLPerHa, 400);
      final [(table, payload)] = await outbox();
      expect(table, 'tasks');
      // The server refuses fields it does not know, and staff make no drafts.
      expect(payload.keys, isNot(contains('released')));
      expect(payload.keys, isNot(contains('created_by')));

      await sync.run();
      [task] = await repo.watchTasks().first;
      expect(task.rejectReason, 'plot_unknown');
      await sync.dispose();
    });

    test('an erased task takes along what was booked for it, but nothing unsent', () async {
      final phone = _Phone(db);
      const bookings = WorkBookings(userId: 'u');
      WorkSessionInfo work(String? task) => bookings.create(
        crewUserIds: const ['u'],
        workTypeId: 'pruning',
        taskId: task,
        segments: [
          WorkSegment(
            plotId: 'p1',
            plotAreaM2: 1000,
            startedAt: DateTime.utc(2026, 12, 1, 8),
            endedAt: DateTime.utc(2026, 12, 1, 9),
          ),
        ],
      );
      ApplicationRecord spraying(String? task) => const ApplicationBookings(userId: 'u').create(
        taskId: task,
        applicatorUserId: 'u',
        startedAt: DateTime.utc(2026, 12, 1, 8),
        bbchStage: '61',
        plots: [(plotId: 'p1', areaM2: 1000, crop: 'VITVI')],
        items: [(productId: 'x', dosePerHa: 1, total: 1)],
      );
      FertiliserRecordInfo spreading(String? task) => FertiliserRecordInfo(
        id: newId(),
        plotId: 'p1',
        productId: 'k',
        appliedOn: DateTime.utc(2026, 12),
        season: 2027,
        amountKgPerHa: 100,
        areaM2: 1000,
        taskId: task,
        applicatorUserId: 'u',
        createdBy: 'u',
      );
      await phone.tasks.create(_task(), userId: 'u');
      final records = [spreading('t1'), spreading('t2')];
      for (final id in ['t1', 't2', null]) {
        await phone.workSessions.record(work(id));
        await phone.sprayApplications.record(spraying(id));
      }
      await phone.fertilising.save(records);
      await phone.tasks.recordEvent(
        const TaskBookings(userId: 'u')
            .event('t1', TaskEventKind.comment, ts: DateTime.utc(2026, 12), text: 'x'),
      );
      final api = _Sync();
      final sync = SyncService(db: db, api: api);
      expect((await sync.run()).outcome, SyncOutcome.done);
      // The consumption the server booked for the fertiliser record.
      await db
          .into(db.localStockMovements)
          .insert(
            LocalStockMovementsCompanion.insert(
              id: 'served',
              productId: 'k',
              kind: 'consumption',
              quantity: -10,
              ts: DateTime.utc(2026, 12),
              fertiliserRecordId: Value(records.first.id),
              createdAt: DateTime.utc(2026, 12),
              createdBy: 'u',
              syncState: RowSyncState.synced,
            ),
          );
      // Finished without a connection, after the task was erased.
      final unsent = work('t1');
      await phone.workSessions.record(unsent);
      final gone = PulledChange(
        table: 'tasks',
        id: 't1',
        serverSeq: 50,
        data: const {'erased_at': '2026-12-02T08:00:00Z'},
      );
      api.changes = [gone];
      await _pullOnly(sync, db, unsent.id);

      Future<int> count(String table, [String where = '1']) async =>
          (await db.customSelect('SELECT count(*) AS n FROM $table WHERE $where').getSingle())
              .read<int>('n');
      expect(await count('local_tasks'), 0);
      expect(await count('local_task_events'), 0);
      expect(await count('local_work_sessions'), 3);
      expect(await count('local_work_sessions', "id = '${unsent.id}'"), 1);
      expect(await count('local_work_records'), 3);
      expect(await count('local_spray_applications'), 2);
      expect(await count('local_spray_application_plots'), 2);
      expect(await count('local_spray_application_items'), 2);
      expect(await count('local_stock_movements'), 2);
      expect(await count('local_fertiliser_records'), 1);
      await sync.dispose();
    });
  });

  Future<_Phone> open(
    WidgetTester tester,
    String at, {
    Object? extra,
    Role role = Role.staff,
    Set<String> features = const {
      ServerFeature.doneTasks,
      ServerFeature.taskMaterials,
      ServerFeature.staffTasks,
    },
    Size size = const Size(900, 2600),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final services = _Phone(db, role: role);
    DoneTaskDraft? draft(GoRouterState s) =>
        s.extra is DoneTaskDraft ? s.extra! as DoneTaskDraft : null;
    final router = GoRouter(
      initialLocation: at,
      initialExtra: extra,
      routes: [
        GoRoute(
          path: '/tasks',
          builder: (_, _) => const Scaffold(body: Text('Liste')),
        ),
        GoRoute(
          path: '/tasks/new',
          builder: (_, s) => TaskEditScreen(prefill: s.extra as TaskPrefill?),
        ),
        GoRoute(
          path: '/tasks/:id',
          builder: (_, s) => TaskScreen(taskId: s.pathParameters['id']!),
        ),
        GoRoute(path: '/work/new', builder: (_, _) => const WorkSessionEditScreen()),
        GoRoute(path: '/sprayings', builder: (_, _) => const SprayApplicationsScreen()),
        GoRoute(
          path: '/spray-applications/new',
          builder: (_, s) => draft(s) == null
              ? const Scaffold(body: Text('Ohne Aufgabe'))
              : SprayApplicationEditScreen(draft: draft(s)),
        ),
        GoRoute(
          path: '/fertilising/records/new',
          builder: (_, s) => FertRecordScreen(draft: draft(s)),
        ),
      ],
    );
    addTearDown(router.dispose);
    final products = [
      _product('s', 'Netzschwefel', ProductKind.ppp),
      _product('k', 'KAS', ProductKind.fertilizer),
    ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          servicesProvider.overrideWithValue(services),
          currentUserProvider.overrideWithValue(services.session.user),
          assistantStatusProvider.overrideWith((ref) async => AssistantStatus.unavailable),
          serverFeaturesProvider.overrideWith((ref) => Stream.value(features)),
          farmTypeProvider.overrideWith((ref) => Stream.value(FarmType.all)),
          farmModulesProvider.overrideWith(
            (ref) => Stream.value(const FarmModules(fertilising: true)),
          ),
          plotsProvider.overrideWith(
            (ref) => AsyncData([_plot('p1', 'Kirchberg', 20000), _plot('p2', 'Sonnenhang', 10000)]),
          ),
          workTypesProvider.overrideWith(
            (ref) => Stream.value([
              _type('pruning', 'Rebschnitt'),
              _type('plant_protection', 'Pflanzenschutz'),
              _type('fertilising', 'Düngung'),
            ]),
          ),
          machinesProvider.overrideWith((ref) => Stream.value(const <MachineInfo>[])),
          productsProvider.overrideWith((ref) => Stream.value(products)),
          crewCandidatesProvider.overrideWith((ref) async => [(id: 'u', name: 'Anna')]),
          personNamesProvider.overrideWith((ref) async => {'u': 'Anna', 'b': 'Ben'}),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light(),
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return services;
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    await db.close();
  }

  group('staff', () {
    testWidgets('plan a task, which is no draft and says how long it is provisional', (
      tester,
    ) async {
      await open(
        tester,
        '/tasks/new',
        extra: const TaskPrefill(workTypeKey: 'pruning', plotIds: ['p1']),
      );
      expect(find.text(l10n.taskProvisionalFormHint), findsOneWidget);
      expect(find.text(l10n.taskDraft), findsNothing);
      await tap(tester, l10n.save);
      final [(table, payload)] = await outbox();
      expect((table, payload['work_type_id']), ('tasks', 'pruning'));
      expect(find.byType(TaskScreen), findsOneWidget);
      expect(find.textContaining('Angelegt von Anna.'), findsOneWidget);
      // Only admin changes or deletes it.
      expect(find.byType(PopupMenuButton<String>), findsNothing);
      await close(tester);
    });

    testWidgets('enter finished work: the task goes before its hours', (tester) async {
      await open(
        tester,
        '/tasks/new',
        extra: const TaskPrefill(done: true, workTypeKey: 'pruning', plotIds: ['p1', 'p2']),
      );
      await tap(tester, l10n.taskDoneTimeHours);
      await tester.enterText(find.widgetWithText(TextField, l10n.doneHoursPerPerson), '3');
      await tester.pumpAndSettle();
      await tap(tester, l10n.save);
      final rows = await outbox();
      // The work finishes the plots, ticks would only stand beside it.
      expect([for (final (t, _) in rows) t], ['tasks', 'work_sessions']);
      final id = (await db.select(db.localTasks).getSingle()).id;
      expect(rows.last.$2['task_id'], id);
      expect(find.textContaining(l10n.taskDoneOnDay('')), findsOneWidget);
      await close(tester);
    });

    testWidgets('enter a finished spraying with stock and ticks for everybody', (tester) async {
      await open(
        tester,
        '/tasks/new',
        extra: const TaskPrefill(
          done: true,
          workTypeKey: 'plant_protection',
          plotIds: ['p1', 'p2'],
        ),
      );
      await tap(tester, l10n.taskDoneNext);
      expect(await outbox(), isEmpty);
      await tap(tester, l10n.sprayProductAdd);
      await tap(tester, 'Netzschwefel');
      await tester.enterText(find.widgetWithText(TextFormField, l10n.sprayDose('kg')), '2');
      await tester.enterText(find.widgetWithText(TextFormField, l10n.applBbch), '61');
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.applStart));
      await tester.pumpAndSettle();
      await tap(tester, 'OK');
      await tap(tester, l10n.save);
      final rows = await outbox();
      expect(
        [for (final (t, _) in rows) t],
        ['tasks', 'spray_applications', 'stock_movements', 'task_events', 'task_events'],
      );
      final id = (await db.select(db.localTasks).getSingle()).id;
      expect(rows[1].$2['task_id'], id);
      expect(rows.skip(3).map((r) => r.$2['plot_id']), ['p1', 'p2']);
      expect(find.text(l10n.recordMissing), findsNothing);
      await close(tester);
    });

    testWidgets('enter a finished fertilising with a record per plot', (tester) async {
      await open(
        tester,
        '/tasks/new',
        extra: const TaskPrefill(done: true, workTypeKey: 'fertilising', plotIds: ['p1', 'p2']),
      );
      await tap(tester, l10n.taskDoneNext);
      await tester.tap(find.widgetWithText(SelectField<String>, l10n.fertFertiliser));
      await tester.pumpAndSettle();
      await tap(tester, 'KAS');
      await tester.enterText(find.widgetWithText(TextFormField, l10n.fertAmountPerHa), '100');
      await tester.pumpAndSettle();
      await tap(tester, l10n.save);
      expect(
        [for (final (t, _) in await outbox()) t],
        ['tasks', 'fertiliser_records', 'fertiliser_records', 'task_events', 'task_events'],
      );
      await close(tester);
    });

    testWidgets('come from the applications to a task, never to a record alone', (tester) async {
      await open(tester, '/sprayings');
      await tester.tap(find.byType(AddAction));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(MenuItemButton, l10n.taskAdd), findsOneWidget);
      expect(find.widgetWithText(MenuItemButton, l10n.taskAddDone), findsOneWidget);
      expect(find.text(l10n.recordWithoutTask), findsNothing);
      await close(tester);
    });

    testWidgets('next to an older server still record without a task', (tester) async {
      await open(
        tester,
        '/sprayings',
        features: const {ServerFeature.doneTasks, ServerFeature.taskMaterials},
      );
      expect(find.text(l10n.taskAdd), findsNothing);
      await tester.tap(find.byType(AddAction));
      await tester.pumpAndSettle();
      expect(find.text('Ohne Aufgabe'), findsOneWidget);
      await close(tester);
    });

    testWidgets('are led from plain work to the finished task where a record belongs to it', (
      tester,
    ) async {
      await open(tester, '/work/new');
      expect(find.text(l10n.workNeedsRecordHint), findsNothing);
      await tester.tap(find.widgetWithText(SelectField<String>, l10n.workType));
      await tester.pumpAndSettle();
      await tap(tester, 'Pflanzenschutz');
      expect(find.text(l10n.workNeedsRecordHint), findsOneWidget);
      await tap(tester, l10n.taskAddDone);
      expect(find.text(l10n.taskDoneNextSpray), findsOneWidget);
      await close(tester);
    });

    testWidgets('form and task fit a small phone with large text', (tester) async {
      await open(
        tester,
        '/tasks/new',
        extra: const TaskPrefill(workTypeKey: 'pruning', plotIds: ['p1']),
        size: const Size(320, 568),
        textScale: 1.6,
      );
      await tester.tap(find.byType(SaveAction));
      await tester.pumpAndSettle();
      expect(find.byType(TaskScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      await close(tester);
    });
  });

  group('admin', () {
    Future<void> store(DateTime? until) => db
        .into(db.localTasks)
        .insert(
          LocalTasksCompanion.insert(
            id: 't1',
            title: const Value('Nachschnitt'),
            workTypeId: 'pruning',
            plotIds: '["p1"]',
            priority: 'normal',
            assignedUserIds: '[]',
            createdBy: const Value('b'),
            provisionalUntil: Value(until),
            active: true,
            version: 1,
            serverSeq: 1,
          ),
        );

    testWidgets('erases a task of staff within the week, after a warning', (tester) async {
      await store(AppTime.nowUtc().add(const Duration(days: 2)));
      final services = await open(tester, '/tasks/t1', role: Role.admin);
      expect(find.text(l10n.taskProvisional), findsNWidgets(2));
      expect(find.textContaining('Angelegt von Ben.'), findsOneWidget);
      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();
      await tap(tester, l10n.taskDelete);
      expect(find.text(l10n.taskEraseConfirm(0)), findsOneWidget);
      await tap(tester, l10n.cancel);
      expect(services.api.deleted, isEmpty);
      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();
      await tap(tester, l10n.taskDelete);
      await tap(tester, l10n.taskDelete);
      expect(services.api.deleted, ['/api/v1/admin/tasks/t1']);
      expect(find.text('Liste'), findsOneWidget);
      await close(tester);
    });

    testWidgets('can only cancel it afterwards', (tester) async {
      await store(AppTime.nowUtc().subtract(const Duration(minutes: 1)));
      await open(tester, '/tasks/t1', role: Role.admin);
      expect(find.text(l10n.taskProvisional), findsNothing);
      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();
      expect(find.text(l10n.taskDelete), findsNothing);
      expect(find.text(l10n.taskCancel), findsOneWidget);
      await close(tester);
    });
  });
}

/// A pull while the row [unsent] cannot be sent: it is held back in the outbox.
Future<void> _pullOnly(SyncService sync, AppDatabase db, String unsent) async {
  await (db.update(db.outbox)..where((o) => o.rowId.equals(unsent))).write(
    const OutboxCompanion(status: Value(OutboxStatus.rejected)),
  );
  await sync.run();
}
