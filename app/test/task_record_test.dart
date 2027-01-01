import 'dart:convert';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:schlagkartei/auth/app_services.dart';
import 'package:schlagkartei/auth/auth_controller.dart';
import 'package:schlagkartei/auth/farm_profiles.dart';
import 'package:schlagkartei/auth/session.dart';
import 'package:schlagkartei/auth/token_store.dart';
import 'package:schlagkartei/core/time.dart';
import 'package:schlagkartei/data/database.dart';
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
import 'package:schlagkartei/tasks/task.dart';
import 'package:schlagkartei/tasks/task_record.dart';
import 'package:schlagkartei/tasks/task_repository.dart';
import 'package:schlagkartei/ui/fertilising/fert_record_screen.dart';
import 'package:schlagkartei/ui/fertilising/fert_texts.dart';
import 'package:schlagkartei/ui/plots/plots_screen.dart';
import 'package:schlagkartei/ui/spray/spray_application_edit_screen.dart';
import 'package:schlagkartei/ui/tasks/material_task.dart';
import 'package:schlagkartei/ui/tasks/task_screen.dart';
import 'package:schlagkartei/ui/tasks/task_texts.dart';
import 'package:schlagkartei/ui/tasks/tasks_screen.dart';
import 'package:schlagkartei/ui/theme.dart';
import 'package:schlagkartei/ui/widgets/form_parts.dart';
import 'package:schlagkartei/ui/work/live_work_screen.dart';
import 'package:schlagkartei/ui/work/work_session_edit_screen.dart';
import 'package:schlagkartei/ui/work/work_session_texts.dart';
import 'package:schlagkartei/ui/work/work_sessions_screen.dart';
import 'package:schlagkartei/work/live_work.dart';
import 'package:schlagkartei/work/work_master.dart';
import 'package:schlagkartei/work/work_session.dart';
import 'package:schlagkartei/work/work_session_repository.dart';

/// Finishing a plant protection or fertilising task leads to its record (ADR-114).

typedef Json = Map<String, Object?>;

Json _task(String id, String type, {String? spray, String? fert, bool needsRecord = false}) => {
  'id': id,
  'work_type_id': type,
  'plot_ids': ['p1', 'p2'],
  'spray_plan_id': spray,
  'fertiliser_plan_id': fert,
  'needs_record': needsRecord,
  'version': 1,
};

/// A farm in memory for the browser: what is pushed can be read back.
class _Server {
  var tasks = <Json>[];

  /// Replanted: its period has ended, a new plot follows (ADR-003).
  var replanted = false;

  /// Further plots, "Lage 1" and so on.
  var further = 0;

  /// Changes of this table are not taken.
  String? failing;
  final rows = <String, List<Json>>{};
  final pushed = <(String, Json)>[];

  List<Json> of(String table) => rows[table] ??= [];
  List<Json> pushedTo(String table) => [
    for (final (t, row) in pushed)
      if (t == table) row,
  ];

  void add(String table, String id, Json payload) =>
      of(table).add({...payload, 'id': id, 'created_by': 'u', 'version': 1});

  void tick(String task, String plot, DateTime ts) => add('task_events', 'tick-$plot', {
    'task_id': task,
    'kind': 'plot_done',
    'plot_id': plot,
    'ts': ts.toIso8601String(),
  });

  static Json _plot(String id, String name, double m2) => {
    'id': id,
    'name': name,
    'kind': 'vineyard',
    'geometry': {'type': 'MultiPolygon', 'coordinates': <Object?>[]},
    'area_m2_calc': m2,
    'area_m2_official': m2,
    'crop_eppo_code': 'VITVI',
    'status': 'active',
    'valid_from': '2020-01-01',
    'geometry_needs_review': false,
    'version': 1,
    'parcels': <Object?>[],
    'crops': <Object?>[],
  };

  static Json _type(String key, String name) => {
    'id': key,
    'key': key,
    'name_l10n': {'de': name},
    'category': 'manual',
    'counts_area': true,
    'active': true,
    'version': 1,
  };

  static Json _product(String id, String name, String kind) => {
    'id': id,
    'kind': kind,
    'name': name,
    'unit': 'kg',
    'source': 'manual',
    'registration_number': kind == 'ppp' ? '1' : null,
    'version': 1,
    'active': true,
  };

  /// As the server: only what counts.
  List<Json> get _fertiliserRecords {
    final reversed = {for (final r in of('fertiliser_records')) r['corrects_id']};
    return [
      for (final r in of('fertiliser_records'))
        if (r['is_reversal'] != true && !reversed.contains(r['id'])) r,
    ];
  }

  bool _recorded(String plan, String plot) =>
      _fertiliserRecords.any((r) => r['plan_id'] == plan && r['plot_id'] == plot);

  Object? _answer(Uri url, Object? body) {
    switch (url.path) {
      case '/api/v1/auth/refresh':
        return {'access_token': 'a', 'expires_in': 3600, 'refresh_token': 'r'};
      case '/api/v1/settings/modules':
        return {'spray': true, 'stock': true, 'fertilising': true, 'version': 1};
      case '/api/v1/admin/plots':
        return [
          if (!replanted)
            _plot('p1', 'Kirchberg', 20000)
          else if (url.queryParameters['include_closed'] == 'true')
            {..._plot('p1', 'Kirchberg', 20000), 'valid_to': '2026-11-30'},
          _plot('p2', 'Sonnenhang', 10000),
          for (var i = 1; i <= further; i++) _plot('x$i', 'Lage $i', 10000),
        ];
      case '/api/v1/work-types' || '/api/v1/admin/work-types':
        return [
          _type('pruning', 'Rebschnitt'),
          _type('plant_protection', 'Pflanzenschutz'),
          _type('fertilising', 'Düngung'),
          _type('herbicide', 'Herbizid'),
          _type('mating_disruption', 'Pheromon-Dispenser'),
          _type('manure_spreading', 'Kompost'),
        ];
      case '/api/v1/admin/products':
        return [
          _product('sulphur', 'Netzschwefel', 'ppp'),
          _product('kas', 'KAS', 'fertilizer'),
          {
            ..._product('rak', 'RAK 1+2 M', 'ppp'),
            'unit': 'pcs',
            'uses': [
              {
                'id': 'rak-1',
                'crops': [
                  {'code': 'VITVI', 'name': 'Weinrebe', 'excluded': false},
                ],
                'farm_crops': ['VITVI'],
                'doses': [
                  {'amount': 500, 'unit': 'Dispenser je ha', 'unit_code': 'AD'},
                ],
              },
            ],
          },
        ];
      case '/api/v1/admin/fertilising/plans':
        return [
          {
            'id': 'f1',
            'planned_date': '2027-03-01',
            'plot_ids': ['p1', 'p2'],
            'product_id': 'kas',
            'amount_kg_per_ha': 100,
            'status': 'released',
            'active': true,
            'version': 1,
            'plots': [
              for (final p in ['p1', 'p2']) {'plot_id': p, 'recorded': _recorded('f1', p)},
            ],
          },
        ];
      case '/api/v1/admin/fertilising/records':
        return [
          for (final r in _fertiliserRecords)
            if ('${r['season']}' == url.queryParameters['season']) r,
        ];
      case '/api/v1/admin/spray-applications':
        return of('spray_applications');
      case '/api/v1/tasks':
        return tasks;
      case '/api/v1/tasks/events':
        return of('task_events');
      case '/api/v1/work-sessions':
        return of('work_sessions');
      case '/api/v1/sync/push':
        final changes = ((body! as Map)['changes'] as List).cast<Map<String, dynamic>>();
        if (changes.any((c) => c['table'] == failing)) return null;
        for (final c in changes) {
          final payload = c['payload'] as Json;
          pushed.add((c['table'] as String, payload));
          add(c['table'] as String, c['id'] as String, payload);
        }
        return {
          'results': [
            for (final c in changes) {'id': c['id'], 'status': 'accepted'},
          ],
        };
      default:
        return const <Object?>[];
    }
  }

  http.Client get client => MockClient((request) async {
    final answer = _answer(
      request.url,
      request.body.isEmpty ? null : jsonDecode(request.body) as Object?,
    );
    return http.Response(
      jsonEncode(answer),
      answer == null ? 503 : 200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  });
}

/// The app of a staff member: everything goes to the local database.
class _Mobile extends Fake implements AppServices {
  _Mobile(this.db);

  @override
  final AppDatabase db;
  void _written() {}
  @override
  final session = Session(
    server: Uri.parse('https://hof.invalid'),
    deviceId: 'd',
    user: const SessionUser(id: 'u', displayName: 'Anna', role: Role.staff, language: 'de'),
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
}

PlotInfo _plotInfo(String id, String name, double m2) => PlotInfo(
  id: id,
  name: name,
  kind: PlotKind.vineyard,
  polygons: const [],
  areaM2Calc: m2,
  status: PlotStatus.active,
  validFrom: DateTime.utc(2020),
  needsReview: false,
  version: 1,
);

WorkTypeInfo _typeInfo(String key) => WorkTypeInfo(
  id: key,
  key: key,
  names: {'de': key},
  category: WorkCategory.manual,
  countsArea: true,
  active: true,
  version: 1,
);

WorkSessionInfo _work(
  Map<String, DateTime> plots, {
  String type = 'plant_protection',
  String source = 'manual',
  List<String> crew = const ['u'],
  String? machine,
}) => const WorkBookings(userId: 'u').create(
  crewUserIds: crew,
  workTypeId: type,
  taskId: 't1',
  source: source,
  machineId: machine,
  segments: [
    for (final MapEntry(:key, :value) in plots.entries)
      WorkSegment(
        plotId: key,
        plotAreaM2: 1000,
        startedAt: value,
        endedAt: value.add(const Duration(hours: 1)),
      ),
  ],
);

void main() {
  setUpAll(() {
    AppTime.init();
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });
  final l10n = AppLocalizationsDe();
  final day = DateTime.utc(2027, 3, 2);

  group('derived', () {
    const byHand = TaskInfo(
      id: 't1',
      workTypeId: 'plant_protection',
      plotIds: ['p1', 'p2'],
      active: true,
      version: 1,
    );
    final types = [
      for (final k in [
        'pruning',
        'liming',
        'bird_nets',
        'plant_protection',
        'herbicide',
        'mating_disruption',
        'fertilising',
        'slurry_spreading',
        'manure_spreading',
      ])
        _typeInfo(k),
      const WorkTypeInfo(
        id: 'own',
        names: {'de': 'Herbizid'},
        category: WorkCategory.spray,
        countsArea: true,
        active: true,
        version: 1,
      ),
    ];
    TaskInfo ofType(String type) =>
        TaskInfo(id: 't', workTypeId: type, plotIds: const ['p1'], active: true, version: 1);

    test('only plant protection and fertilising with their module need a record', () {
      const on = FarmModules(fertilising: true);
      const off = FarmModules(spray: false);
      for (final type in ['pruning', 'liming', 'bird_nets', 'own']) {
        expect(recordKindOf(ofType(type), types, on), isNull, reason: type);
      }
      for (final type in ['plant_protection', 'herbicide', 'mating_disruption']) {
        expect(recordKindOf(ofType(type), types, on), RecordKind.spray, reason: type);
        expect(recordKindOf(ofType(type), types, off), isNull, reason: type);
      }
      for (final type in ['fertilising', 'slurry_spreading', 'manure_spreading']) {
        expect(recordKindOf(ofType(type), types, on), RecordKind.fertiliser, reason: type);
        expect(recordKindOf(ofType(type), types, off), isNull, reason: type);
      }
    });

    TaskProgressInfo done(DateTime? on, {TaskStatus status = TaskStatus.done}) => TaskProgressInfo(
      status: status,
      plots: const {'p1': PlotProgress.done, 'p2': PlotProgress.done},
      doneBy: const {},
      manualDone: const {},
      workTime: Duration.zero,
      doneOn: on,
    );
    const none = TaskRecords(kind: RecordKind.spray);

    test('a finished task without a record says so, not one from before the change', () {
      expect(missingRecordPlots(byHand, done(day), none), ['p1', 'p2']);
      expect(missingRecordPlots(byHand, done(recordNoticeFrom), none), ['p1', 'p2']);
      final before = recordNoticeFrom.subtract(const Duration(days: 1));
      expect(missingRecordPlots(byHand, done(before), none), isEmpty);
      expect(missingRecordPlots(byHand, done(null, status: TaskStatus.cancelled), none), isEmpty);
    });

    test('nothing is claimed where the device cannot know', () {
      expect(missingRecordPlots(byHand, done(day), null), isEmpty);
      const loading = TaskRecords(kind: RecordKind.spray, known: false);
      expect(missingRecordPlots(byHand, done(day), loading), isEmpty);
      // A record without a task on the same day may be the one.
      final unlinked = TaskRecords(kind: RecordKind.spray, unlinked: {(day, 'p1')});
      expect(missingRecordPlots(byHand, done(day), unlinked), ['p2']);
      expect(unlinked.maybeRecorded(['p1', 'p2'], day), ['p1']);
    });

    test('records of the task or its plan count until they are reversed', () {
      const bookings = ApplicationBookings(userId: 'u');
      ApplicationRecord application({String? plan, String? task}) => bookings.create(
        planId: plan,
        taskId: task,
        applicatorUserId: 'u',
        startedAt: DateTime.utc(2027, 3, 2, 8),
        bbchStage: '61',
        plots: [(plotId: 'p1', areaM2: 1000, crop: 'VITVI')],
        items: [(productId: 'x', dosePerHa: 1, total: 1)],
      );
      final own = application(task: 't1');
      final reversal = bookings.reversal(own.application, own.stock).application;
      expect(TaskRecords.spray(byHand, [own.application]).recorded, {'p1'});
      expect(TaskRecords.spray(byHand, [own.application, reversal]).recorded, isEmpty);
      final foreign = TaskRecords.spray(byHand, [
        application(plan: 's9').application,
        application().application,
      ]);
      expect(foreign.recorded, isEmpty);
      expect(foreign.unlinked, {(day, 'p1')});
    });

    test('the machine of the work is known where the entries agree (ADR-120)', () {
      final eight = DateTime.utc(2027, 3, 2, 8);
      final first = _work({'p1': eight}, machine: 'm1');
      expect(taskWork('t1', [first], ['p1', 'p2'])!.machineId, 'm1');
      expect(taskWork('t1', [first], ['p1', 'p2'])!.implementId, isNull);
      final same = _work({'p2': eight}, machine: 'm1');
      expect(taskWork('t1', [first, same], ['p1', 'p2'])!.machineId, 'm1');
      final other = _work({'p2': eight}, machine: 'm2');
      expect(taskWork('t1', [first, other], ['p1', 'p2'])!.machineId, isNull);
    });

    test('recorded work tells day, time and people of its last day', () {
      final work = _work({'p1': DateTime.utc(2027, 3, 1, 8), 'p2': DateTime.utc(2027, 3, 2, 9)});
      final w = taskWork('t1', [work], ['p1', 'p2'])!;
      expect((w.day, w.plotIds.single, w.otherDays.single), (day, 'p2', 'p1'));
      expect((w.start, w.end), (DateTime.utc(2027, 3, 2, 9), DateTime.utc(2027, 3, 2, 10)));
      expect(w.crewIds, ['u']);
      final reversal = const WorkBookings(userId: 'u').reversal(work);
      expect(taskWork('t1', [work, reversal], ['p1', 'p2']), isNull);
      // Ticked work stands at noon, which is no start.
      final ticked = taskWork(
        't1',
        [
          _work({'p1': DateTime.utc(2027, 3, 2, 11)}, source: checkSource),
        ],
        ['p1'],
      )!;
      expect((ticked.day, ticked.start, ticked.end), (day, null, null));
    });
  });

  Future<void> show(
    WidgetTester tester,
    AppServices services,
    String at, {
    Set<String> features = const {ServerFeature.doneTasks},
  }) async {
    tester.view.physicalSize = const Size(900, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    List<String>? plots(GoRouterState s) => s.uri.queryParameters['plots']?.split(',');
    final router = GoRouter(
      initialLocation: at,
      routes: [
        GoRoute(path: '/tasks', builder: (_, _) => const TasksScreen()),
        GoRoute(path: '/work', builder: (_, _) => const WorkSessionsScreen()),
        GoRoute(
          path: '/tasks/:id',
          builder: (_, s) => TaskScreen(taskId: s.pathParameters['id']!),
        ),
        GoRoute(path: '/live', builder: (_, _) => const LiveWorkScreen()),
        GoRoute(
          path: '/spray-applications/new',
          builder: (_, s) => SprayApplicationEditScreen(
            taskId: s.uri.queryParameters['task'],
            plotIds: plots(s),
            stated: s.extra as TaskWork?,
          ),
        ),
        GoRoute(
          path: '/spray-applications/:id',
          builder: (_, _) => const Scaffold(body: Text('Anwendung')),
        ),
        GoRoute(
          path: '/fertilising/records/new',
          builder: (_, s) => FertRecordScreen(
            taskId: s.uri.queryParameters['task'],
            plotIds: plots(s),
            stated: s.extra as TaskWork?,
          ),
        ),
        GoRoute(
          path: '/work/:id/edit',
          builder: (_, s) => WorkSessionEditScreen(correctsId: s.pathParameters['id']),
        ),
        GoRoute(
          path: '/work/:id',
          builder: (_, _) => const Scaffold(body: Text('Arbeit')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          servicesProvider.overrideWithValue(services),
          serverFeaturesProvider.overrideWith((ref) => Stream.value(features)),
          if (services.db != null) ...[
            farmModulesProvider.overrideWith(
              (ref) => Stream.value(const FarmModules(fertilising: true)),
            ),
            plotsProvider.overrideWith(
              (ref) => AsyncData([
                _plotInfo('p1', 'Kirchberg', 20000),
                _plotInfo('p2', 'Sonnenhang', 10000),
              ]),
            ),
            workTypesProvider.overrideWith(
              (ref) => Stream.value([_typeInfo('plant_protection'), _typeInfo('fertilising')]),
            ),
            fertiliserProductsProvider.overrideWithValue(const <ProductInfo>[]),
            personNamesProvider.overrideWith((ref) async => {'u': 'Anna'}),
            tasksProvider.overrideWith(
              (ref) => Stream.value(const [
                TaskInfo(
                  id: 't1',
                  workTypeId: 'fertilising',
                  plotIds: ['p1', 'p2'],
                  fertiliserPlanId: 'f1',
                  active: true,
                  version: 1,
                ),
              ]),
            ),
          ] else if (!features.contains(ServerFeature.taskMaterials))
            // As a device next to an older server reads them from its database.
            planMaterialsProvider.overrideWith(
              (ref) => Stream.value(const {
                'f1': (
                  materials: [TaskMaterial(productId: 'kas', amountPerHa: 100)],
                  treatment: null,
                ),
              }),
            ),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light(),
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  group('in the browser', () {
    late _Server server;
    setUp(() => server = _Server());

    Future<void> open(
      WidgetTester tester, {
      String at = '/tasks/t1',
      Role role = Role.admin,
      Set<String> features = const {ServerFeature.doneTasks},
    }) async {
      final services = await http.runWithClient(
        () => AppServices.create(
          profileId: legacyId,
          session: Session(
            server: Uri.parse('https://hof.invalid'),
            deviceId: 'd',
            user: SessionUser(id: 'u', displayName: 'Anna', role: role, language: 'de'),
          ),
          tokens: SecureTokenStore(MemorySecretStorage(), legacyId),
          onRevoked: () async {},
          accessToken: 'a',
          expiresIn: 3600,
          remoteOnly: true,
        ),
        () => server.client,
      );
      await show(tester, services, at, features: features);
    }

    Future<void> pickYesterday(WidgetTester tester) async {
      final day = berlinDay(AppTime.nowUtc()).subtract(const Duration(days: 1));
      await tester.tap(find.widgetWithText(PickField, l10n.taskDoneOnLabel));
      await tester.pumpAndSettle();
      if (day.month != berlinDay(AppTime.nowUtc()).month) {
        await tester.tap(find.byIcon(Icons.chevron_left));
        await tester.pumpAndSettle();
      }
      await tap(tester, '${day.day}');
      await tap(tester, 'OK');
    }

    Future<void> enterHour(WidgetTester tester, String hour) async {
      await tester.tap(find.byIcon(Icons.keyboard_outlined));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField).at(find.byType(TextField).evaluate().length - 2),
        hour,
      );
      await tester.pumpAndSettle();
    }

    Future<void> menuDone(WidgetTester tester) async {
      // One button for every task (ADR-125).
      await tap(tester, l10n.taskFinish);
    }

    testWidgets('a task still names a plot that was replanted since', (tester) async {
      server
        ..tasks = [_task('t1', 'pruning')]
        ..replanted = true;
      await open(tester);
      expect(find.text('Kirchberg'), findsOneWidget);
      expect(find.text(l10n.sprayUnknown), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await open(tester, at: '/tasks');
      expect(find.text('Kirchberg, Sonnenhang'), findsOneWidget);
      expect(find.textContaining('3,00 ha'), findsOneWidget);
    });

    testWidgets('every task is finished with the same button', (tester) async {
      for (final type in ['pruning', 'plant_protection', 'fertilising']) {
        server = _Server()..tasks = [_task('t1', type)];
        await open(tester);
        final filled = find.bySubtype<FilledButton>();
        expect(filled, findsOneWidget, reason: type);
        expect(find.descendant(of: filled, matching: find.text(l10n.liveStart)), findsOneWidget);
        expect(find.widgetWithText(OutlinedButton, l10n.taskFinish), findsOneWidget);
        expect(find.text(l10n.workAdd), findsNothing);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('ordinary work: one tap more and it is done, without a time', (tester) async {
      server.tasks = [_task('t1', 'pruning')];
      await open(tester);
      await menuDone(tester);
      expect(find.text(l10n.finishWithoutRecord), findsNothing);
      await tap(tester, l10n.save);
      final [work] = server.pushedTo('work_sessions');
      expect((work['source'], work['task_id']), (checkSource, 't1'));
      expect(work['crew_user_ids'], ['u']);
      expect(work['records'], hasLength(2));
      expect(server.pushed, hasLength(1));
      expect(find.textContaining(l10n.taskDoneOnDay('')), findsOneWidget);
      // The entry can be opened, to correct it or take it back.
      expect(find.textContaining(l10n.checkTicked), findsOneWidget);
    });

    testWidgets('only some plots, with hours: the others stay open', (tester) async {
      server.tasks = [_task('t1', 'pruning')];
      await open(tester);
      await menuDone(tester);
      await tap(tester, 'Sonnenhang');
      await tap(tester, l10n.taskDoneTimeHours);
      await tester.enterText(find.widgetWithText(TextField, l10n.doneHoursPerPerson), 'x');
      await tester.pumpAndSettle();
      await tap(tester, l10n.save);
      expect(server.pushed, isEmpty);
      await tester.enterText(find.widgetWithText(TextField, l10n.doneHoursPerPerson), '1,5');
      await tester.pumpAndSettle();
      await tap(tester, l10n.save);
      final [work] = server.pushedTo('work_sessions');
      final [row] = (work['records']! as List).cast<Map<String, Object?>>();
      expect((work['source'], row['plot_id'], row['field_time_s']), (hoursSource, 'p1', 5400));
      expect(find.textContaining(l10n.taskDoneOnDay('')), findsNothing);
      expect(find.text(l10n.taskFinish), findsOneWidget);
    });

    testWidgets('of many plots the finished ones are picked, none is ticked before', (
      tester,
    ) async {
      server
        ..further = 20
        ..tasks = [
          {
            ..._task('t1', 'pruning'),
            'plot_ids': ['p1', 'p2', for (var i = 1; i <= 20; i++) 'x$i'],
          },
        ];
      await open(tester);
      await menuDone(tester);
      expect(find.text(l10n.finishPlotsNone(22)), findsOneWidget);
      await tap(tester, l10n.save);
      expect(server.pushed, isEmpty);

      // All at once and, after looking again, only two of them.
      await tap(tester, l10n.finishPlotsAll(22));
      expect(find.text(l10n.plotPickSummary(22, '23,00 ha')), findsOneWidget);
      expect(find.textContaining(l10n.workPlotsMore(14)), findsOneWidget);
      await tap(tester, l10n.finishPlotsPick);
      for (final box in [
        for (final b in tester.widgetList<CheckboxListTile>(find.byType(CheckboxListTile))) b.value,
      ]) {
        expect(box, isTrue);
      }
      await tester.tap(find.byTooltip(l10n.cancel));
      await tester.pumpAndSettle();
      await tap(tester, l10n.cancel);
      expect(server.pushed, isEmpty);

      await menuDone(tester);
      await tap(tester, l10n.finishPlotsPick);
      await tester.enterText(find.widgetWithText(TextField, l10n.sprayPlotsSearch), 'lage 1');
      await tester.pumpAndSettle();
      await tap(tester, 'Lage 13');
      await tap(tester, 'Lage 17');
      await tap(tester, '${l10n.sprayDone} (2)');
      expect(find.text('Lage 13, Lage 17'), findsOneWidget);
      await pickYesterday(tester);
      await tap(tester, l10n.save);

      final [work] = server.pushedTo('work_sessions');
      final rows = (work['records']! as List).cast<Map<String, Object?>>();
      expect([for (final r in rows) r['plot_id']], ['x13', 'x17']);
      expect((work['source'], work['task_id']), (checkSource, 't1'));
      final day = berlinDay(AppTime.nowUtc()).subtract(const Duration(days: 1));
      expect(berlinDay(DateTime.parse(work['started_at']! as String)), day);
      // The other plots stay open and are all that is offered next.
      await menuDone(tester);
      expect(find.text(l10n.finishPlotsNone(20)), findsOneWidget);
    });

    testWidgets('a failed attempt sends the same entry again, not a second one', (tester) async {
      server
        ..tasks = [_task('t1', 'fertilising', fert: 'f1')]
        ..failing = 'fertiliser_records';
      await open(tester);
      await menuDone(tester);
      await tap(tester, l10n.taskDoneTimeHours);
      await tester.enterText(find.widgetWithText(TextField, l10n.doneHoursPerPerson), '2');
      await tester.pumpAndSettle();
      await tap(tester, l10n.save);
      expect(server.pushedTo('work_sessions'), hasLength(1));
      expect(server.pushedTo('fertiliser_records'), isEmpty);
      await tap(tester, 'OK');
      server.failing = null;
      await tap(tester, l10n.save);
      expect(server.pushedTo('work_sessions'), hasLength(1));
      expect(server.pushedTo('fertiliser_records'), hasLength(2));
      // The work finished the plots.
      expect(server.pushedTo('task_events'), isEmpty);
      expect(find.text(l10n.recordMissing), findsNothing);
    });

    testWidgets('the list names two people and how many more, only for admin', (tester) async {
      server.tasks = [
        {
          ..._task('t1', 'pruning'),
          'assigned_user_ids': ['u', 'x', 'y', 'z'],
        },
      ];
      await open(tester, at: '/tasks');
      expect(find.text(' +2'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await open(tester, at: '/tasks', role: Role.staff);
      expect(find.text(' +2'), findsNothing);
    });

    testWidgets('ticking plant protection asks; closing changes nothing', (tester) async {
      server.tasks = [_task('t1', 'plant_protection')];
      await open(tester);
      await tap(tester, 'Kirchberg');
      expect(find.text(l10n.finishNextSpray), findsOneWidget);
      await tap(tester, l10n.cancel);
      expect(server.pushed, isEmpty);
      await tap(tester, 'Kirchberg');
      await tester.ensureVisible(find.text(l10n.finishWithoutRecord));
      await tap(tester, l10n.finishWithoutRecord);
      final [work] = server.pushedTo('work_sessions');
      expect((work['records']! as List).map((r) => (r as Map)['plot_id']), ['p1']);
      expect(server.pushed, hasLength(1));
    });

    testWidgets('the record finishes the task: day and time of the sheet are taken over', (
      tester,
    ) async {
      for (final timed in [false, true]) {
        server = _Server()..tasks = [_task('t1', 'plant_protection')];
        await open(tester);
        await menuDone(tester);
        await pickYesterday(tester);
        if (timed) {
          for (final label in [l10n.timeFrom, l10n.timeTo]) {
            await tester.tap(find.widgetWithText(PickField, label));
            await tester.pumpAndSettle();
            if (label == l10n.timeTo) await enterHour(tester, '09');
            await tap(tester, 'OK');
          }
        }
        await tap(tester, l10n.taskDoneNext);
        // Work is kept with a time only.
        expect(server.pushedTo('work_sessions'), hasLength(timed ? 1 : 0));
        await tap(tester, l10n.sprayProductAdd);
        await tap(tester, 'Netzschwefel');
        await tester.enterText(field(l10n.sprayDose('kg')), '2');
        await tester.enterText(field(l10n.applBbch), '61');
        await tester.pumpAndSettle();
        await tap(tester, l10n.save);
        if (!timed) {
          expect(find.text(l10n.applStartRequired), findsOneWidget);
          expect(server.pushed, isEmpty);
          await tester.tap(find.text(l10n.applStart));
          await tester.pumpAndSettle();
          await tap(tester, 'OK');
          await tap(tester, 'OK');
          await tap(tester, l10n.save);
        }
        expect(find.text('Anwendung'), findsOneWidget);
        final [application] = server.pushedTo('spray_applications');
        expect(application['task_id'], 't1');
        expect(application['plots'], hasLength(2));
        expect(
          berlinDay(DateTime.parse('${application['started_at']}').toUtc()),
          berlinDay(AppTime.nowUtc()).subtract(const Duration(days: 1)),
        );
        expect(server.pushedTo('stock_movements').single['quantity'], -6);
        expect([
          for (final e in server.pushedTo('task_events')) (e['kind'], e['plot_id']),
        ], timed ? isEmpty : [('plot_done', 'p1'), ('plot_done', 'p2')]);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('a planned fertilising is confirmed with changed amount', (tester) async {
      server.tasks = [_task('t1', 'fertilising', fert: 'f1')];
      await open(tester);
      await menuDone(tester);
      expect(find.text('KAS'), findsWidgets);
      await tester.enterText(find.widgetWithText(TextField, l10n.fertAmountPerHa), '120');
      await tester.pumpAndSettle();
      await tap(tester, l10n.save);

      final records = server.pushedTo('fertiliser_records');
      expect(
        [for (final r in records) (r['plot_id'], r['plan_id'], r['task_id'])],
        [('p1', 'f1', 't1'), ('p2', 'f1', 't1')],
      );
      expect(records.every((r) => double.parse('${r['amount_kg_per_ha']}') == 120), isTrue);
      expect(server.pushedTo('task_events').map((e) => e['kind']), ['plot_done', 'plot_done']);
      expect(find.textContaining(l10n.taskDoneOnDay('')), findsOneWidget);
      expect(find.text(l10n.recordMissing), findsNothing);
      expect(find.text(l10n.taskPlotDoneByRecord), findsNWidgets(2));
    });

    testWidgets('only plots without a record are offered', (tester) async {
      server.tasks = [_task('t1', 'fertilising', fert: 'f1')];
      final now = AppTime.nowUtc();
      server.add('fertiliser_records', 'r1', {
        'plot_id': 'p1',
        'product_id': 'kas',
        'applied_on': dayText(now),
        'season': seasonOf(now),
        'amount_kg_per_ha': 100,
        'area_m2': 20000,
        'plan_id': 'f1',
        'applicator_user_id': 'u',
      });
      await open(tester);
      // Recorded already: a plain tick.
      await tap(tester, 'Kirchberg');
      expect(server.pushedTo('task_events').single['plot_id'], 'p1');
      await menuDone(tester);
      await tap(tester, l10n.save);
      expect(server.pushedTo('fertiliser_records').single['plot_id'], 'p2');
    });

    testWidgets('finished without a record can be made up for, and a reversal shows it again', (
      tester,
    ) async {
      server.tasks = [_task('t1', 'fertilising', fert: 'f1')];
      final now = AppTime.nowUtc();
      server
        ..tick('t1', 'p1', now)
        ..tick('t1', 'p2', now);
      await open(tester);
      expect(find.text(l10n.recordMissing), findsOneWidget);
      expect(find.text(l10n.recordMissingFor('Kirchberg, Sonnenhang')), findsOneWidget);
      await tap(tester, l10n.recordAddMissing);
      expect(find.text(l10n.finishWithoutRecord), findsNothing);
      expect(find.text(l10n.taskDoneTime), findsNothing);
      await tap(tester, l10n.save);
      expect(find.text(l10n.recordMissing), findsNothing);
      // The ticks were there already.
      expect(server.pushedTo('task_events'), isEmpty);

      final first = server.of('fertiliser_records').first;
      server.add('fertiliser_records', 'rev', {
        ...first,
        'is_reversal': true,
        'corrects_id': first['id'],
      });
      await tester.pumpWidget(const SizedBox());
      await open(tester);
      expect(find.text(l10n.recordMissingFor('Kirchberg')), findsOneWidget);
    });

    testWidgets('the list puts a missing record on top, not one from before', (tester) async {
      server.tasks = [_task('t1', 'plant_protection')];
      final now = AppTime.nowUtc();
      server
        ..tick('t1', 'p1', now)
        ..tick('t1', 'p2', now);
      await open(tester, at: '/tasks');
      expect(find.text(l10n.recordMissing.toUpperCase()), findsOneWidget);
      expect(find.byIcon(Icons.check_circle), findsOneWidget);
      await tester.pumpWidget(const SizedBox());

      server.of('task_events').clear();
      final before = DateTime.utc(2026, 8, 1, 10);
      server
        ..tick('t1', 'p1', before)
        ..tick('t1', 'p2', before);
      await open(tester, at: '/tasks');
      expect(find.text(l10n.recordMissing.toUpperCase()), findsNothing);
      expect(find.byIcon(Icons.check_circle), findsNothing);
      // It stands among what was done.
      await tap(tester, l10n.workTabDone);
      expect(find.byIcon(Icons.check_circle), findsOneWidget);
      expect(find.textContaining(l10n.recordMissing), findsNothing);
    });

    testWidgets('herbicide and compost ask for their record, too', (tester) async {
      for (final (type, table, form) in [
        ('herbicide', 'spray_applications', l10n.applAdd),
        ('manure_spreading', 'fertiliser_records', l10n.fertRecordAdd),
      ]) {
        server = _Server()..tasks = [_task('t1', type)];
        await open(tester);
        await menuDone(tester);
        await tap(tester, l10n.taskDoneNext);
        expect(find.text(form), findsWidgets);
        expect(server.pushedTo(table), isEmpty);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('pheromone dispensers are recorded by the piece, without water', (tester) async {
      server.tasks = [_task('t1', 'mating_disruption')];
      await open(tester);
      await menuDone(tester);
      await tap(tester, l10n.taskDoneNext);
      await tap(tester, l10n.sprayProductAdd);
      await tap(tester, 'RAK 1+2 M');
      // The authorised number of dispensers per hectare is suggested.
      expect(
        tester.widget<TextFormField>(field(l10n.sprayDose(l10n.productUnitPcs))).controller!.text,
        '500',
      );
      await tester.enterText(field(l10n.applBbch), '12');
      await tester.tap(find.text(l10n.applStart));
      await tester.pumpAndSettle();
      await tap(tester, 'OK');
      await tap(tester, 'OK');
      await tap(tester, l10n.save);
      final [application] = server.pushedTo('spray_applications');
      expect(application['water_l_per_ha'], isNull);
      final [item] = application['items']! as List<Object?>;
      expect(num.parse('${(item! as Map)['total_quantity']}'), 1500);
      expect(server.pushedTo('stock_movements').single['quantity'], -1500);
    });

    testWidgets('staff in the browser and seasonal workers just tick', (tester) async {
      for (final role in [Role.staff, Role.seasonal]) {
        server = _Server()
          ..tasks = [
            {
              ..._task('t1', 'plant_protection'),
              'assigned_user_ids': ['u'],
            },
          ];
        await open(tester, role: role);
        for (final box in [0, 1]) {
          await tester.tap(find.byType(Checkbox).at(box));
          await tester.pumpAndSettle();
        }
        expect(server.pushedTo('task_events'), hasLength(2));
        expect(find.textContaining(l10n.taskDoneOnDay('')), findsOneWidget);
        expect(find.text(l10n.recordMissing), findsNothing);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('an older server cannot link the record: ticked as before', (tester) async {
      server.tasks = [_task('t1', 'plant_protection')];
      await open(tester, features: const {});
      await tap(tester, 'Kirchberg');
      expect(server.pushedTo('task_events'), hasLength(1));
    });

    testWidgets('the form takes day, start and end from the work', (tester) async {
      server.tasks = [_task('t1', 'plant_protection')];
      final start = DateTime.utc(2026, 12, 20, 8);
      final work = _work({'p1': start});
      server.add('work_sessions', work.id, work.toPayload());
      await open(tester, at: '/spray-applications/new?task=t1');
      expect(find.text(l10n.applStartHint), findsNothing);
      expect(
        find.descendant(
          of: find.widgetWithText(PickField, l10n.applStart),
          matching: find.textContaining('20.12.2026, 09:00'),
        ),
        findsOneWidget,
      );
      final end = tester.widget<PickField>(find.widgetWithText(PickField, l10n.applEndNone));
      expect(end.value, isNotNull);
      // Never guessed: the stage stays empty.
      expect(tester.widget<TextFormField>(field(l10n.applBbch)).controller!.text, isEmpty);
    });

    testWidgets('a work entry that finishes plots leads on to the record', (tester) async {
      server.tasks = [_task('t1', 'plant_protection')];
      for (final later in [true, false]) {
        server.rows.clear();
        final work = _work({'p1': DateTime.utc(2026, 12, 20, 8)});
        server.add('work_sessions', work.id, work.toPayload());
        await open(tester, at: '/work/${work.id}/edit');
        await tap(tester, l10n.save);
        expect(find.text(l10n.recordDueTitle), findsOneWidget);
        if (later) {
          await tap(tester, l10n.recordLater);
          expect(find.text('Arbeit'), findsOneWidget);
        } else {
          await tester.tap(find.textContaining('Aufzeichnung erfassen:'));
          await tester.pumpAndSettle();
          expect(find.text(l10n.applAdd), findsOneWidget);
          expect(find.text(l10n.applStartHint), findsNothing);
        }
        // No tick beside the work.
        expect(server.pushedTo('task_events'), isEmpty);
        await tester.pumpWidget(const SizedBox());
      }
    });
  });

  group('in the app, offline', () {
    late AppDatabase db;
    late _Mobile services;
    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      services = _Mobile(db);
    });

    Future<List<(String, Json)>> outbox() async => [
      for (final o in await db.select(db.outbox).get())
        (o.targetTable, jsonDecode(o.payload) as Json),
    ];

    Future<void> close(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
      await db.close();
    }

    /// The plan of a server before ADR-124, as the sync stored it.
    Future<void> storePlan() => db
        .into(db.localFertiliserPlans)
        .insert(
          LocalFertiliserPlansCompanion.insert(
            id: 'f1',
            plannedDate: DateTime.utc(2027, 3),
            plotIds: '["p1","p2"]',
            productId: 'kas',
            amountKgPerHa: 100,
            status: 'released',
            active: true,
            version: 1,
            serverSeq: 1,
          ),
        );

    test('an older server: products and treatment come from the spray plan', () async {
      await db
          .into(db.localSprayPlans)
          .insert(
            LocalSprayPlansCompanion.insert(
              id: 's1',
              plannedDate: DateTime.utc(2027, 3),
              status: 'released',
              data: '{"treated_share_pct": 50, "water_l_per_ha": 300, "tank_volume_l": 1000}',
              active: true,
              version: 1,
              serverSeq: 1,
            ),
          );
      await db
          .into(db.localSprayPlanItems)
          .insert(
            LocalSprayPlanItemsCompanion.insert(
              id: 'i1',
              planId: 's1',
              productId: 'sulphur',
              dosePerHa: 2,
              position: 0,
              active: true,
              version: 1,
              serverSeq: 2,
            ),
          );
      final container = ProviderContainer(
        overrides: [
          servicesProvider.overrideWithValue(services),
          serverFeaturesProvider.overrideWith((ref) => Stream.value(const <String>{})),
          tasksProvider.overrideWith(
            (ref) => Stream.value(const [
              TaskInfo(
                id: 't1',
                workTypeId: 'plant_protection',
                plotIds: ['p1'],
                sprayPlanId: 's1',
                active: true,
                version: 1,
              ),
            ]),
          ),
        ],
      );
      container.listen(materialTaskProvider('t1'), (_, _) {});
      await container.read(planMaterialsProvider.future);
      final task = container.read(materialTaskProvider('t1'))!;
      expect((task.materials.single.productId, task.materials.single.amountPerHa), ('sulphur', 2));
      expect(task.treatment!.treatedSharePct, 50);
      container.dispose();
      await db.close();
    });

    testWidgets('a new server: what its old plans say is not used any more', (tester) async {
      await storePlan();
      await show(
        tester,
        services,
        '/tasks/t1',
        features: const {ServerFeature.doneTasks, ServerFeature.taskMaterials},
      );
      final context = tester.element(find.byType(TaskScreen));
      final container = ProviderScope.containerOf(context);
      expect(container.read(planMaterialsProvider).value, isEmpty);
      expect(container.read(materialTaskProvider('t1'))!.materials, isEmpty);
      await close(tester);
    });

    testWidgets('staff confirm a planned fertilising, the records go first', (tester) async {
      await storePlan();
      await show(tester, services, '/tasks/t1');
      await tester.tap(find.byType(Checkbox).first);
      await tester.pumpAndSettle();
      await tap(tester, l10n.save);
      final rows = await outbox();
      expect([for (final (t, _) in rows) t], ['fertiliser_records', 'task_events']);
      expect(rows.every((r) => r.$2['plot_id'] == 'p1'), isTrue);
      // The older server counts the record at the plan.
      expect((rows.first.$2['plan_id'], rows.first.$2['task_id']), ('f1', 't1'));
      // Again on the other plot; the first is not offered any more.
      await tester.tap(find.byType(Checkbox).last);
      await tester.pumpAndSettle();
      await tap(tester, l10n.save);
      expect((await outbox()).skip(2).every((r) => r.$2['plot_id'] == 'p2'), isTrue);
      expect(find.textContaining(l10n.taskDoneOnDay('')), findsOneWidget);
      expect(find.text(l10n.recordMissing), findsNothing);
      await close(tester);
    });

    testWidgets('finishing live work leads on to the confirmation', (tester) async {
      await storePlan();
      final now = AppTime.nowUtc();
      await services.liveWork.save(
        LiveWork.start(
          crewUserIds: const ['u'],
          workTypeId: 'fertilising',
          taskId: 't1',
          now: now.subtract(const Duration(minutes: 5)),
          check: true,
        ).toggle('p1', now.subtract(const Duration(minutes: 2))),
      );
      await show(tester, services, '/live');
      await tap(tester, l10n.checkFinish);
      await tap(tester, l10n.save);
      expect(find.text(l10n.recordLater), findsOneWidget);
      await tap(tester, l10n.save);
      expect([for (final (t, _) in await outbox()) t], ['work_sessions', 'fertiliser_records']);
      expect(find.text('Arbeit'), findsOneWidget);
      await close(tester);
    });
  });
}
