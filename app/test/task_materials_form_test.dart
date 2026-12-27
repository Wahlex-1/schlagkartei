import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:schlagkartei/assistant/prefill.dart';
import 'package:schlagkartei/auth/app_services.dart';
import 'package:schlagkartei/auth/auth_controller.dart';
import 'package:schlagkartei/auth/farm_profiles.dart';
import 'package:schlagkartei/auth/session.dart';
import 'package:schlagkartei/auth/token_store.dart';
import 'package:schlagkartei/core/time.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/l10n/gen/app_localizations_de.dart';
import 'package:schlagkartei/plots/plot.dart';
import 'package:schlagkartei/sync/server_features.dart';
import 'package:schlagkartei/tasks/done_task.dart';
import 'package:schlagkartei/ui/fertilising/fert_record_screen.dart';
import 'package:schlagkartei/ui/plots/plots_screen.dart';
import 'package:schlagkartei/ui/products/product_texts.dart';
import 'package:schlagkartei/ui/spray/spray_application_edit_screen.dart';
import 'package:schlagkartei/ui/tasks/task_edit_screen.dart';
import 'package:schlagkartei/ui/tasks/task_screen.dart';
import 'package:schlagkartei/ui/tasks/tasks_screen.dart';
import 'package:schlagkartei/ui/theme.dart';
import 'package:schlagkartei/ui/widgets/discard_guard.dart';
import 'package:schlagkartei/ui/widgets/form_parts.dart';

/// Products and amounts from the task form to the record (ADR-124), against a small
/// farm server in memory.

typedef Json = Map<String, Object?>;

const _materials = {ServerFeature.doneTasks, ServerFeature.taskMaterials};

Json _material(String id, num amount, {String? name, String unit = 'kg'}) => {
  'product_id': id,
  'amount_per_ha': amount,
  'use_ids': <String>[],
  'product_name': name ?? id,
  'unit': unit,
};

Json _task(
  String type, {
  List<Json> materials = const [],
  Json? treatment,
  bool released = true,
  String? due,
  String? sprayPlan,
  List<String> assigned = const [],
}) => {
  'id': 't1',
  'work_type_id': type,
  'plot_ids': ['p1', 'p2'],
  'due_date': due,
  'materials': materials,
  'treatment': treatment,
  'released': released,
  'spray_plan_id': sprayPlan,
  'assigned_user_ids': assigned,
  'version': 3,
};

const _treatment = {
  'treated_share_pct': 50,
  'water_l_per_ha': 400,
  'tank_volume_l': 400,
  'bbch_stage': '61',
  'plot_crops': <Object?>[],
};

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

class _Server {
  var tasks = <Json>[];
  var applications = <Json>[];
  var records = <Json>[];

  /// Products deactivated since are not in the list.
  var inactive = <String>{};
  var previewFails = false;

  /// Answers saving a task with this code.
  String? refusal;
  final requests = <(String, String, Json)>[];

  List<Json> sent(String method, String path) => [
    for (final (m, p, body) in requests)
      if (m == method && p == path) body,
  ];

  List<Json> pushedTo(String table) => [
    for (final body in sent('POST', '/api/v1/sync/push'))
      for (final c in (body['changes']! as List).cast<Json>())
        if (c['table'] == table) c['payload']! as Json,
  ];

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

  (int, Object?) _answer(String method, String path, Json? body) {
    switch ((method, path)) {
      case ('POST', '/api/v1/auth/refresh'):
        return (200, {'access_token': 'a', 'expires_in': 3600, 'refresh_token': 'r'});
      case ('GET', '/api/v1/settings/modules'):
        return (200, {'spray': true, 'stock': true, 'fertilising': true, 'version': 1});
      case ('GET', '/api/v1/admin/plots') || ('GET', '/api/v1/plots'):
        return (200, [_plot('p1', 'Kirchberg', 20000), _plot('p2', 'Sonnenhang', 10000)]);
      case ('GET', '/api/v1/work-types') || ('GET', '/api/v1/admin/work-types'):
        return (
          200,
          [
            _type('pruning', 'Rebschnitt'),
            _type('plant_protection', 'Pflanzenschutz'),
            _type('herbicide', 'Herbizid'),
            _type('fertilising', 'Düngung'),
          ],
        );
      case ('GET', '/api/v1/admin/products'):
        return (
          200,
          [
            for (final p in [
              _product('sulphur', 'Netzschwefel', 'ppp'),
              _product('copper', 'Kupfer', 'ppp'),
              _product('kas', 'KAS', 'fertilizer'),
              _product('kali', 'Patentkali', 'fertilizer'),
            ])
              if (!inactive.contains(p['id'])) p,
          ],
        );
      case ('GET', '/api/v1/admin/spray-applications'):
        return (200, applications);
      case ('GET', '/api/v1/admin/fertilising/records'):
        return (200, records);
      case ('POST', '/api/v1/admin/fertilising/preview'):
        if (previewFails) return (404, {'code': 'not_found'});
        return (
          200,
          [
            {
              'plot_id': 'p1',
              'plot_name': 'Kirchberg',
              'area_m2': 20000,
              'amount_kg': 1,
              'need_name': 'Reben',
              'n_limit': 60,
              'applied': {'n_available': 0},
              'planned': {'n_available': 40},
              'remaining_n': 20,
              'recorded': false,
              'warnings': <Object?>[],
            },
          ],
        );
      case ('GET', '/api/v1/tasks'):
        return (200, tasks);
      case ('POST', '/api/v1/admin/tasks') || ('PUT', '/api/v1/admin/tasks/t1'):
        if (refusal case final code?) return (422, {'code': code});
        final saved = {...body!, 'id': 't1', 'version': 4};
        tasks = [saved];
        return (200, saved);
      case ('POST', '/api/v1/admin/tasks/done'):
        return (201, {...body!, 'active': true, 'version': 1});
      case ('POST', '/api/v1/sync/push'):
        return (
          200,
          {
            'results': [
              for (final c in (body!['changes']! as List).cast<Json>())
                {'id': c['id'], 'status': 'accepted'},
            ],
          },
        );
      default:
        return (200, const <Object?>[]);
    }
  }

  http.Client get client => MockClient((request) async {
    final body = request.body.isEmpty ? null : jsonDecode(request.body) as Json;
    if (body != null) requests.add((request.method, request.url.path, body));
    final (status, answer) = _answer(request.method, request.url.path, body);
    return http.Response(
      jsonEncode(answer),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  });
}

void main() {
  setUpAll(AppTime.init);
  final l10n = AppLocalizationsDe();
  late _Server server;
  setUp(() => server = _Server());

  Future<void> open(
    WidgetTester tester,
    String at, {
    Role role = Role.admin,
    Set<String> features = _materials,
    TaskPrefill? prefill,
    bool plotsOnDevice = false,
  }) async {
    tester.view.physicalSize = const Size(900, 3600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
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
    List<String>? plots(GoRouterState s) => s.uri.queryParameters['plots']?.split(',');
    DoneTaskDraft? draft(GoRouterState s) =>
        s.extra is DoneTaskDraft ? s.extra! as DoneTaskDraft : null;
    final router = GoRouter(
      initialLocation: at,
      routes: [
        GoRoute(path: '/tasks', builder: (_, _) => const TasksScreen()),
        GoRoute(
          path: '/tasks/new',
          builder: (_, _) => TaskEditScreen(prefill: prefill),
        ),
        GoRoute(
          path: '/tasks/:id',
          builder: (_, s) => TaskScreen(taskId: s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/tasks/:id/edit',
          builder: (_, s) => TaskEditScreen(taskId: s.pathParameters['id']),
        ),
        GoRoute(
          path: '/spray-applications/new',
          builder: (_, s) => SprayApplicationEditScreen(
            taskId: s.uri.queryParameters['task'],
            plotIds: plots(s),
            draft: draft(s),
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
            draft: draft(s),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          servicesProvider.overrideWithValue(services),
          serverFeaturesProvider.overrideWith((ref) => Stream.value(features)),
          if (plotsOnDevice)
            plotsProvider.overrideWith(
              (ref) =>
                  AsyncData([_plotInfo('p1', 'Kirchberg', 20000), _plotInfo('p2', 'Süd', 10000)]),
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

  Finder field(String label) => find.widgetWithText(TextFormField, label);
  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> enter(WidgetTester tester, Finder finder, String text) async {
    await tester.enterText(finder, text);
    await tester.pumpAndSettle();
  }

  Future<void> save(WidgetTester tester) => tap(tester, find.text(l10n.save).first);
  bool dirty(WidgetTester tester) =>
      tester.widget<DiscardGuard>(find.byType(DiscardGuard).last).dirty;
  String text(WidgetTester tester, String label) =>
      tester.widget<TextFormField>(field(label)).controller!.text;

  TaskPrefill forWork(String type, {bool done = false}) =>
      TaskPrefill(workTypeKey: type, plotIds: const ['p1', 'p2'], done: done);

  Json application(String id, String startedAt) => {
    'id': id,
    'applicator_user_id': 'u',
    'started_at': startedAt,
    'bbch_stage': '61',
    'water_l_per_ha': 300,
    'created_by': 'u',
    'is_reversal': false,
    'plots': [
      {'id': 'ap', 'plot_id': 'p1', 'treated_area_m2': 10000, 'crop_eppo_code': 'VITVI'},
    ],
    'items': [
      {
        'id': 'i1',
        'product_id': 'sulphur',
        'product_name': 'Netzschwefel',
        'dose_per_ha': 3,
        'total_quantity': 3,
      },
      {
        'id': 'i2',
        'product_id': 'copper',
        'product_name': 'Kupfer',
        'dose_per_ha': 1,
        'total_quantity': 1,
      },
    ],
  };

  group('form', () {
    testWidgets('a spraying gets its product, amount, water and tank', (tester) async {
      await open(tester, '/tasks/new', prefill: forWork('plant_protection'));
      expect(find.text(l10n.materialsTitle), findsOneWidget);
      expect(dirty(tester), isFalse);
      await tap(tester, find.text(l10n.sprayProductAdd));
      expect(find.text('KAS'), findsOneWidget, reason: 'an additive may be anything');
      await tap(tester, find.text('Netzschwefel'));
      expect(dirty(tester), isTrue);
      // Without an amount it is not saved.
      await save(tester);
      expect(server.sent('POST', '/api/v1/admin/tasks'), isEmpty);
      await enter(tester, field(l10n.sprayDose('kg')), '2,5');
      await enter(tester, field(l10n.sprayWater), '400');
      await enter(tester, field(l10n.sprayTank), '1000');
      // 2.5 kg/ha on 3 ha.
      expect(find.text(l10n.needTitle), findsOneWidget);
      expect(find.text('7,5 kg'), findsWidgets);
      expect(find.textContaining(l10n.sprayFills(2)), findsOneWidget);
      await save(tester);

      final [body] = server.sent('POST', '/api/v1/admin/tasks');
      expect(body['materials'], [
        {'product_id': 'sulphur', 'amount_per_ha': 2.5, 'use_ids': <String>[]},
      ]);
      expect(body['treatment'], {
        'treated_share_pct': 100,
        'water_l_per_ha': 400,
        'tank_volume_l': 1000,
        'bbch_stage': null,
        'plot_crops': <Object?>[],
      });
      expect(body['released'], isTrue);
    });

    testWidgets('a task without products can be saved', (tester) async {
      await open(tester, '/tasks/new', prefill: forWork('plant_protection'));
      await save(tester);
      final [body] = server.sent('POST', '/api/v1/admin/tasks');
      expect(body['materials'], isEmpty);
      expect(body['treatment'], isNull);
    });

    testWidgets('two fertilisers with the limits of the plots', (tester) async {
      await open(tester, '/tasks/new', prefill: forWork('fertilising'));
      for (final (i, (name, amount)) in [('KAS', '150'), ('Patentkali', '300')].indexed) {
        await tap(tester, find.text(i == 0 ? l10n.materialsAddFertiliser : l10n.fertMore));
        await tap(tester, find.text(l10n.fertFertiliser).last);
        await tap(tester, find.text(name).last);
        await enter(tester, field(l10n.fertAmountPerHa).last, amount);
      }
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      final preview = server.sent('POST', '/api/v1/admin/fertilising/preview').last;
      expect(preview, {
        'planned_date': berlinToday().toIso8601String().substring(0, 10),
        'plot_ids': ['p1', 'p2'],
        'materials': [
          {'product_id': 'kas', 'amount_per_ha': 150.0},
          {'product_id': 'kali', 'amount_per_ha': 300.0},
        ],
      });
      expect(find.textContaining('40 kg/ha von 60 kg/ha'), findsOneWidget);
      await save(tester);
      final [body] = server.sent('POST', '/api/v1/admin/tasks');
      expect(
        [for (final m in (body['materials']! as List).cast<Json>()) m['amount_per_ha']],
        [150, 300],
      );
      expect(body['treatment'], isNull);
    });

    testWidgets('the same fertiliser twice is not saved, a failing preview does not matter', (
      tester,
    ) async {
      server
        ..previewFails = true
        ..tasks = [
          _task('fertilising', materials: [_material('kas', 100), _material('kali', 50)]),
        ];
      await open(tester, '/tasks/t1/edit');
      await tap(tester, find.text('Patentkali').first);
      await tap(tester, find.text('KAS').last);
      expect(find.text(l10n.fertTwice), findsOneWidget);
      await save(tester);
      expect(server.sent('PUT', '/api/v1/admin/tasks/t1'), isEmpty);
      await tap(tester, find.byTooltip(l10n.fertMoreRemove).last);
      await save(tester);
      expect(server.sent('PUT', '/api/v1/admin/tasks/t1').single['materials'], hasLength(1));
    });

    testWidgets('like last time takes over what is still active and names the rest', (
      tester,
    ) async {
      server
        ..applications = [application('a1', '2026-06-02T06:00:00Z')]
        ..inactive = {'copper'};
      await open(tester, '/tasks/new', prefill: forWork('plant_protection'));
      // Water comes by itself and is no input of anybody.
      expect(text(tester, l10n.sprayWater), '300');
      expect(dirty(tester), isFalse);
      await tap(tester, find.text(l10n.materialsLikeLast('2.6.2026')));
      expect(text(tester, l10n.sprayDose('kg')), '3');
      expect(find.text(l10n.materialsSkipped('Kupfer')), findsOneWidget);
      expect(find.text(l10n.materialsLikeLast('2.6.2026')), findsNothing);
      await save(tester);
      final [body] = server.sent('POST', '/api/v1/admin/tasks');
      expect((body['materials']! as List).single, containsPair('product_id', 'sulphur'));
      // Half of Kirchberg was treated.
      expect(body['treatment'], containsPair('treated_share_pct', 50));
    });

    testWidgets('a draft is saved as such, only where the server knows it', (tester) async {
      await open(tester, '/tasks/new', prefill: forWork('pruning'));
      expect(find.text(l10n.materialsTitle), findsNothing);
      await tap(tester, find.text(l10n.taskDraft));
      await save(tester);
      expect(server.sent('POST', '/api/v1/admin/tasks').single['released'], isFalse);
      // The page says so and releases it with one tap.
      expect(find.text(l10n.taskDraft), findsOneWidget);
      expect(find.text(l10n.liveStartButton), findsNothing);
      await tap(tester, find.text(l10n.sprayRelease));
      expect(server.sent('PUT', '/api/v1/admin/tasks/t1').single['released'], isTrue);
      expect(find.text(l10n.liveStartButton), findsOneWidget);
    });

    testWidgets('an older server gets nothing it does not know', (tester) async {
      await open(
        tester,
        '/tasks/new',
        prefill: forWork('plant_protection'),
        features: const {ServerFeature.doneTasks},
      );
      expect(find.text(l10n.materialsTitle), findsNothing);
      expect(find.text(l10n.taskDraft), findsNothing);
      await save(tester);
      final [body] = server.sent('POST', '/api/v1/admin/tasks');
      expect(body.keys, isNot(contains('materials')));
      expect(body.keys, isNot(contains('released')));
    });

    testWidgets('an older server: the task of a plan is locked where it would refuse', (
      tester,
    ) async {
      server.tasks = [_task('plant_protection', sprayPlan: 's1')];
      await open(tester, '/tasks/t1/edit', features: const {ServerFeature.doneTasks});
      expect(find.text(l10n.taskFromPlanHint), findsOneWidget);
      await tap(tester, find.textContaining('Kirchberg').first);
      expect(find.textContaining('Fertig ('), findsNothing);
    });

    testWidgets('another kind of work drops the products only after asking', (tester) async {
      server.tasks = [
        _task('plant_protection', materials: [_material('sulphur', 2)], treatment: _treatment),
      ];
      await open(tester, '/tasks/t1/edit');
      Future<void> choose(String type) async {
        await tap(tester, find.widgetWithText(PickField, l10n.workType));
        await tap(tester, find.text(type).last);
      }

      await choose('Düngung');
      expect(find.textContaining('Netzschwefel'), findsWidgets);
      expect(find.text(l10n.materialsDropTitle), findsOneWidget);
      await tap(tester, find.text(l10n.cancel));
      expect(find.text('Pflanzenschutz'), findsOneWidget);
      expect(find.text('Netzschwefel'), findsWidgets);
      expect(dirty(tester), isFalse);

      // Another kind of plant protection keeps them without a question.
      await choose('Herbizid');
      expect(find.text(l10n.materialsDropTitle), findsNothing);
      expect(find.text('Netzschwefel'), findsWidgets);

      await choose('Rebschnitt');
      await tap(tester, find.text(l10n.materialsDrop));
      expect(find.text(l10n.materialsTitle), findsNothing);
      await save(tester);
      final [body] = server.sent('PUT', '/api/v1/admin/tasks/t1');
      expect(body['materials'], isEmpty);
      expect(body['treatment'], isNull);
    });

    testWidgets('editing keeps products, also inactive ones, and tasks from plans are free', (
      tester,
    ) async {
      server
        ..inactive = {'copper'}
        ..tasks = [
          _task(
            'plant_protection',
            materials: [
              _material('sulphur', 2),
              _material('copper', 0.4, name: 'Kupfer'),
            ],
            treatment: _treatment,
            sprayPlan: 's1',
          ),
        ];
      await open(tester, '/tasks/t1/edit');
      expect(find.text(l10n.taskFromPlanHint), findsNothing);
      expect(find.text('Kupfer'), findsWidgets);
      expect(find.text(l10n.materialsInactive), findsOneWidget);
      // Share and expected stage are entered, so their fold is open.
      expect(field(l10n.sprayShare).hitTestable(), findsOneWidget);
      expect(text(tester, l10n.bbchPlanned), '61');
      await save(tester);
      final [body] = server.sent('PUT', '/api/v1/admin/tasks/t1');
      expect(
        [for (final m in (body['materials']! as List).cast<Json>()) m['product_id']],
        ['sulphur', 'copper'],
      );
      expect(body['treatment'], _treatment);
      expect(body['version'], 3);
    });

    testWidgets('a refusal of the server is said in words', (tester) async {
      server
        ..refusal = 'product_not_found'
        ..tasks = [
          _task('fertilising', materials: [_material('kas', 100)]),
        ];
      await open(tester, '/tasks/t1/edit');
      await save(tester);
      expect(find.text(l10n.materialsErrorProduct), findsOneWidget);
    });
  });

  group('list and page', () {
    testWidgets('drafts have their own group and are never overdue', (tester) async {
      server.tasks = [_task('pruning', released: false, due: '2026-01-02')];
      await open(tester, '/tasks');
      expect(find.text(l10n.taskDrafts.toUpperCase()), findsOneWidget);
      expect(find.text(l10n.taskDraft), findsOneWidget);
      expect(find.text(l10n.overviewKindOverdue.toUpperCase()), findsNothing);
      expect(find.textContaining('überfällig'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await open(tester, '/tasks', role: Role.staff);
      expect(find.text(l10n.taskDrafts.toUpperCase()), findsNothing);
    });

    testWidgets('the page shows amounts per ha, plot and filling', (tester) async {
      server.tasks = [
        _task(
          'plant_protection',
          materials: [_material('sulphur', 2), _material('copper', 1)],
          treatment: _treatment,
        ),
      ];
      await open(tester, '/tasks/t1');
      expect(find.text(l10n.materialsTitle.toUpperCase()), findsOneWidget);
      // Half of 3 ha with 400 l/ha: 600 l in a tank of 400 l.
      expect(find.text(l10n.sprayProductTotal('2 kg', '3 kg')), findsOneWidget);
      expect(find.text(l10n.sprayFills(2)), findsOneWidget);
      expect(find.text(l10n.sprayFill(1, '400 l')), findsOneWidget);
      expect(find.text(l10n.sprayFillRest('200 l')), findsOneWidget);
      // Kirchberg and the full tank are both one hectare.
      expect(find.text('Netzschwefel 2 kg · Kupfer 1 kg'), findsNWidgets(2));
      expect(find.text(l10n.needTitle), findsOneWidget);
      // Work can be started for it, and the record is one tap away.
      expect(find.text(l10n.liveStartButton), findsOneWidget);
      expect(find.text(l10n.taskRecordApplication), findsOneWidget);
      expect(find.bySubtype<FilledButton>(), findsOneWidget);
    });

    testWidgets('a seasonal worker sees the amounts by the copies in the task', (tester) async {
      server
        ..inactive = {'sulphur', 'copper', 'kas', 'kali'}
        ..tasks = [
          _task(
            'plant_protection',
            materials: [_material('oil', 1.5, name: 'Öl', unit: 'l')],
            assigned: ['u'],
          ),
        ];
      // The browser gives them no plots: then only what is known.
      await open(tester, '/tasks/t1', role: Role.seasonal);
      expect(find.text('1,5 l/ha'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await open(tester, '/tasks/t1', role: Role.seasonal, plotsOnDevice: true);
      expect(find.text('Öl'), findsOneWidget);
      expect(find.text(l10n.sprayProductTotal('1,5 l', '4,5 l')), findsOneWidget);
      expect(find.text('2,00 ha · 3 l'), findsOneWidget);
      expect(find.text(l10n.needTitle), findsNothing);
      expect(find.text(l10n.taskRecordApplication), findsNothing);
      expect(find.text(l10n.taskEdit), findsNothing);
    });
  });

  testWidgets('form, page and confirmation fit a small phone with large text', (tester) async {
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final (type, material, record) in [
      ('plant_protection', 'sulphur', l10n.taskRecordApplication),
      ('fertilising', 'kas', l10n.fertRecordAdd),
    ]) {
      server = _Server()
        ..tasks = [
          _task(
            type,
            materials: [_material(material, 1234.5678)],
            treatment: type == 'fertilising' ? null : _treatment,
            released: true,
          ),
        ];
      for (final at in ['/tasks/t1/edit', '/tasks/t1']) {
        await open(tester, at);
        tester.platformDispatcher.textScaleFactorTestValue = 1.6;
        tester.view.physicalSize = const Size(320, 568);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$type $at');
        if (at == '/tasks/t1') {
          await tap(tester, find.text(record));
          expect(tester.takeException(), isNull, reason: record);
        }
        await tester.pumpWidget(const SizedBox());
      }
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    }
  });

  group('finishing', () {
    testWidgets('two fertilisers are confirmed with one tap', (tester) async {
      server.tasks = [
        _task('fertilising', materials: [_material('kas', 150), _material('kali', 300.5)]),
      ];
      await open(tester, '/tasks/t1');
      await tap(tester, find.text(l10n.fertRecordAdd));
      expect(find.text('KAS 300 kg · Patentkali 601 kg'), findsWidgets);
      await tap(tester, find.text(l10n.save));
      final records = server.pushedTo('fertiliser_records');
      expect(
        {
          for (final r in records)
            (r['plot_id'], r['product_id'], r['amount_kg_per_ha'], r['task_id'], r['plan_id']),
        },
        {
          ('p1', 'kas', '150.00', 't1', null),
          ('p2', 'kas', '150.00', 't1', null),
          ('p1', 'kali', '300.50', 't1', null),
          ('p2', 'kali', '300.50', 't1', null),
        },
      );
      expect(server.pushedTo('task_events'), hasLength(2));
    });

    testWidgets('an unreadable amount of one fertiliser keeps from saving', (tester) async {
      server.tasks = [
        _task('fertilising', materials: [_material('kas', 150), _material('kali', 300)]),
      ];
      await open(tester, '/tasks/t1');
      await tap(tester, find.text(l10n.fertRecordAdd));
      await enter(tester, find.widgetWithText(TextField, l10n.fertAmountPerHa).last, 'x');
      expect(find.text(l10n.fertAmountRequired), findsOneWidget);
      await tap(tester, find.text(l10n.save));
      expect(server.pushedTo('fertiliser_records'), isEmpty);
    });

    testWidgets('the application is prefilled, stage and start stay open', (tester) async {
      server
        ..inactive = {'copper'}
        ..tasks = [
          _task(
            'plant_protection',
            materials: [
              _material('sulphur', 2),
              _material('copper', 1, name: 'Kupfer'),
            ],
            treatment: _treatment,
            sprayPlan: 's1',
          ),
        ];
      await open(tester, '/tasks/t1');
      await tap(tester, find.text(l10n.taskRecordApplication));
      expect(text(tester, l10n.sprayDose('kg')), '2');
      expect(text(tester, l10n.applWater), '400');
      expect(text(tester, l10n.sprayShare), '50');
      expect(find.text(l10n.materialsSkipped('Kupfer')), findsOneWidget);
      expect(text(tester, l10n.applBbch), isEmpty);
      expect(find.text(l10n.bbchExpected('61')), findsOneWidget);
      await enter(tester, field(l10n.applBbch), '65');
      await save(tester);
      expect(find.text(l10n.applStartRequired), findsOneWidget);
      expect(server.pushedTo('spray_applications'), isEmpty);

      await tap(tester, find.text(l10n.applStart));
      await tap(tester, find.text('OK'));
      await tap(tester, find.text('OK'));
      await save(tester);
      final [record] = server.pushedTo('spray_applications');
      expect((record['task_id'], record['plan_id'], record['bbch_stage']), ('t1', null, '65'));
    });

    testWidgets('done already: what the task says is not typed again (spraying)', (tester) async {
      await open(tester, '/tasks/new', prefill: forWork('plant_protection', done: true));
      await tap(tester, find.text(l10n.sprayProductAdd));
      await tap(tester, find.text('Netzschwefel'));
      await enter(tester, field(l10n.sprayDose('kg')), '2');
      await enter(tester, field(l10n.sprayWater), '400');
      await tap(tester, find.text(l10n.taskDoneNext).first);
      expect(find.text(l10n.applAdd), findsWidgets);
      expect(text(tester, l10n.sprayDose('kg')), '2');
      expect(text(tester, l10n.applWater), '400');
      expect(text(tester, l10n.applBbch), isEmpty);
    });

    testWidgets('done already: both fertilisers are saved with the task', (tester) async {
      await open(tester, '/tasks/new', prefill: forWork('fertilising', done: true));
      for (final (i, (name, amount)) in [('KAS', '150'), ('Patentkali', '300')].indexed) {
        await tap(tester, find.text(i == 0 ? l10n.materialsAddFertiliser : l10n.fertMore));
        await tap(tester, find.text(l10n.fertFertiliser).last);
        await tap(tester, find.text(name).last);
        await enter(tester, field(l10n.fertAmountPerHa).last, amount);
      }
      await tap(tester, find.text(l10n.taskDoneNext).first);
      expect(find.text(l10n.fertRecordAdd), findsWidgets);
      await save(tester);
      final [body] = server.sent('POST', '/api/v1/admin/tasks/done');
      expect(body['materials'], hasLength(2));
      expect(body.keys, isNot(contains('released')));
      expect(
        {
          for (final c in (body['changes']! as List).cast<Json>())
            if (c['table'] == 'fertiliser_records')
              ((c['payload']! as Json)['product_id'], (c['payload']! as Json)['plot_id']),
        },
        {('kas', 'p1'), ('kas', 'p2'), ('kali', 'p1'), ('kali', 'p2')},
      );
    });
  });
}
