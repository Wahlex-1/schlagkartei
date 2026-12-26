import 'dart:convert';

import 'package:drift/native.dart';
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
import 'package:schlagkartei/data/database.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/l10n/gen/app_localizations_de.dart';
import 'package:schlagkartei/plots/plot.dart';
import 'package:schlagkartei/spray/spray_application.dart';
import 'package:schlagkartei/sync/server_features.dart';
import 'package:schlagkartei/tasks/done_task.dart';
import 'package:schlagkartei/tasks/task.dart';
import 'package:schlagkartei/ui/fertilising/fert_record_screen.dart';
import 'package:schlagkartei/ui/spray/spray_application_edit_screen.dart';
import 'package:schlagkartei/ui/tasks/task_edit_screen.dart';
import 'package:schlagkartei/ui/tasks/task_screen.dart';
import 'package:schlagkartei/ui/theme.dart';
import 'package:schlagkartei/ui/work/work_session_edit_screen.dart';
import 'package:schlagkartei/ui/work/work_session_screen.dart';
import 'package:schlagkartei/work/work_session.dart';

/// Tasks created as already done (ADR-112): what is sent, and the forms against a
/// small farm server in memory.
PlotInfo _plot(String id, double m2) => PlotInfo(
  id: id,
  name: id,
  kind: PlotKind.vineyard,
  polygons: const [],
  areaM2Calc: m2,
  status: PlotStatus.active,
  validFrom: DateTime.utc(2020),
  needsReview: false,
  version: 1,
);

DoneTaskDraft _draft({
  DoneTime? time,
  DoneTaskSender? sender,
  String? title,
  List<String> crew = const ['anna', 'ben'],
}) => DoneTaskDraft(
  sender: sender ?? DoneTaskSender(),
  workTypeId: 'pruning',
  plotIds: const ['p1', 'p2', 'p3'],
  day: DateTime.utc(2026, 6, 2),
  crewIds: crew,
  title: title,
  time: time,
);

class _Server {
  var offline = false;

  /// Answers with this code instead of storing.
  (int, String)? refusal;
  final done = <Map<String, dynamic>>[];
  final pushed = <Map<String, dynamic>>[];
  var tasks = <Map<String, Object?>>[];
  var events = <Map<String, Object?>>[];
  var sessions = <Map<String, Object?>>[];

  static Map<String, Object?> _plotJson(String id, String name, double m2) => {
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

  static Map<String, Object?> _type(String key, String name) => {
    'id': key,
    'key': key,
    'name_l10n': {'de': name},
    'category': 'manual',
    'counts_area': true,
    'active': true,
    'version': 1,
  };

  static Map<String, Object?> _product(String id, String name, String kind) => {
    'id': id,
    'kind': kind,
    'name': name,
    'unit': 'kg',
    'source': 'manual',
    'registration_number': kind == 'ppp' ? '1' : null,
    'version': 1,
    'active': true,
  };

  (int, Object?) _answer(String method, String path, Object? body) {
    switch ((method, path)) {
      case ('POST', '/api/v1/auth/refresh'):
        return (200, {'access_token': 'a', 'expires_in': 3600, 'refresh_token': 'r'});
      case ('GET', '/api/v1/settings/modules'):
        return (200, {'spray': true, 'stock': true, 'fertilising': true, 'version': 1});
      case ('GET', '/api/v1/admin/plots'):
        return (200, [_plotJson('p1', 'Kirchberg', 20000), _plotJson('p2', 'Sonnenhang', 10000)]);
      case ('GET', '/api/v1/work-types') || ('GET', '/api/v1/admin/work-types'):
        return (
          200,
          [
            _type('pruning', 'Rebschnitt'),
            _type('plant_protection', 'Pflanzenschutz'),
            _type('fertilising', 'Düngung'),
            _type('herbicide', 'Herbizid'),
            _type('mating_disruption', 'Pheromon-Dispenser'),
            _type('slurry_spreading', 'Gülle'),
            _type('manure_spreading', 'Kompost'),
            _type('liming', 'Kalken'),
          ],
        );
      case ('GET', '/api/v1/admin/products'):
        return (
          200,
          [
            _product('sulphur', 'Netzschwefel', 'ppp'),
            _product('kas', 'KAS', 'fertilizer'),
            _product('kali', 'Patentkali', 'fertilizer'),
          ],
        );
      case ('GET', '/api/v1/tasks'):
        return (200, tasks);
      case ('GET', '/api/v1/tasks/events'):
        return (200, events);
      case ('GET', '/api/v1/work-sessions'):
        return (200, sessions);
      case ('POST', '/api/v1/admin/tasks/done'):
        if (refusal case (final code, final reason)) return (code, {'code': reason});
        final task = body! as Map<String, dynamic>;
        done.add(task);
        return (201, {...task, 'due_date': task['done_on'], 'active': true, 'version': 1});
      case ('POST', '/api/v1/sync/push'):
        final changes = (body! as Map<String, dynamic>)['changes'] as List<dynamic>;
        pushed.addAll(changes.cast());
        return (
          200,
          {
            'results': [
              for (final c in changes) {'id': (c as Map)['id'], 'status': 'accepted'},
            ],
          },
        );
      case ('GET', _):
        return (200, const <Object?>[]);
      default:
        return (200, null);
    }
  }

  http.Client get client => MockClient((request) async {
    if (offline) throw http.ClientException('offline');
    final body = request.body.isEmpty ? null : jsonDecode(request.body);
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
  final plots = [_plot('p1', 1000), _plot('p2', 2000), _plot('p3', 3000)];

  test('hours are typed as decimals or as hours and minutes', () {
    expect(parseHours('1,5'), const Duration(minutes: 90));
    expect(parseHours(' 1.5 '), const Duration(minutes: 90));
    expect(parseHours('1:30'), const Duration(minutes: 90));
    expect(parseHours('24'), const Duration(hours: 24));
    for (final wrong in ['', '0', '-1', '24,1', 'zwei', '1:75', '1.000,5']) {
      expect(parseHours(wrong), isNull, reason: wrong);
    }
  });

  test('from-to is shared over the plots one after another, for everyone in full', () {
    final start = DateTime.utc(2026, 6, 2, 6);
    final work = _draft(time: DoneSpan(start, start.add(const Duration(hours: 1, seconds: 1))))
        .work(plots, userId: 'anna', hasRecord: false)!;
    expect(work.source, 'manual');
    expect(work.records, hasLength(6));
    expect(work.segments.first.startedAt, start);
    for (final (i, s) in work.segments.indexed.skip(1)) {
      expect(s.startedAt, work.segments[i - 1].endedAt);
    }
    expect(work.fieldTime, const Duration(hours: 1, seconds: 1));
    expect(work.crewTime, const Duration(hours: 2, seconds: 2));
    expect(work.workedAreaM2, 6000);
    expect(work.records.every((r) => r.areaMode == AreaMode.full), isTrue);
  });

  test('hours only stand at noon without a span and add up exactly', () {
    final work = _draft(time: const DoneHours(Duration(seconds: 3601)))
        .work(plots, userId: 'anna', hasRecord: false)!;
    expect(work.hoursOnly, isTrue);
    final noon = DateTime.utc(2026, 6, 2, 10);
    expect(work.startedAt, noon);
    expect(work.endedAt, noon);
    for (final r in work.records) {
      expect((r.startedAt, r.endedAt), (noon, noon));
      expect(r.toJson().containsKey('transit_time_s'), isFalse);
    }
    expect(work.fieldTime, const Duration(seconds: 3601));
    // At no time of the day, so never booked twice.
    final other = _draft(
      time: DoneSpan(noon.subtract(const Duration(hours: 1)), noon.add(const Duration(hours: 1))),
    ).work(plots, userId: 'anna', hasRecord: false)!;
    expect(crewAlreadyBooked(work, [other]), isEmpty);
    expect(crewAlreadyBooked(other, [work]), isEmpty);
  });

  test('without a time ordinary work is ticked, a record stands alone', () {
    final work = _draft().work(plots, userId: 'anna', hasRecord: false)!;
    expect(work.isCheck, isTrue);
    expect(work.fieldTime, Duration.zero);
    expect(_draft().work(plots, userId: 'anna', hasRecord: true), isNull);
  });

  test('an unchanged retry repeats the request, a changed one keeps only the task', () {
    final sender = DoneTaskSender();
    Map<String, Object?> request(Duration hours, {String? title}) {
      final draft = _draft(sender: sender, time: DoneHours(hours), title: title);
      return draft.request(
        plotIds: draft.plotIds,
        work: draft.work(plots, userId: 'anna', hasRecord: false),
      );
    }

    final first = sender.prepare(request(const Duration(hours: 2)));
    expect(sender.prepare(request(const Duration(hours: 2))), same(first));
    expect(first['done_on'], '2026-06-02');
    expect(first.containsKey('due_date'), isFalse);
    final other = sender.prepare(request(const Duration(hours: 3)));
    expect(other, isNot(same(first)));
    expect(other['id'], first['id']);
  });

  test('an update from schema 22 adds the columns and pulls everything again', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.setPullCursor(42);
    await db.customStatement('ALTER TABLE local_tasks DROP COLUMN needs_record');
    await db.customStatement('ALTER TABLE local_spray_applications DROP COLUMN task_id');
    await db.migration.onUpgrade(db.createMigrator(), 22, 24);
    expect(await db.select(db.localTasks).get(), isEmpty);
    expect(await db.select(db.localSprayApplications).get(), isEmpty);
    expect(await db.pullCursor(), 0);
    // Columns already there do no harm.
    await db.migration.onUpgrade(db.createMigrator(), 22, 24);
  });

  test('an update from schema 24 adds the purpose and pulls everything again', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.setPullCursor(42);
    await db.customStatement('ALTER TABLE local_plot_crops DROP COLUMN purpose');
    await db.customStatement('ALTER TABLE local_spray_application_plots DROP COLUMN crop_purpose');
    for (var i = 0; i < 2; i++) {
      await db.migration.onUpgrade(db.createMigrator(), 24, 25);
      expect(await db.select(db.localPlotCrops).get(), isEmpty);
      expect(await db.select(db.localSprayApplicationPlots).get(), isEmpty);
    }
    expect(await db.pullCursor(), 0);
  });

  group('progress of a task that needs its record', () {
    const task = TaskInfo(
      id: 't',
      workTypeId: 'pp',
      plotIds: ['p1', 'p2'],
      active: true,
      version: 1,
      needsRecord: true,
    );
    TaskEventInfo tick(String plot) => TaskEventInfo(
      id: 'e-$plot',
      taskId: 't',
      kind: TaskEventKind.plotDone,
      plotId: plot,
      ts: DateTime.utc(2026, 6, 2, 6),
      createdBy: 'anna',
    );
    final work = const WorkBookings(userId: 'anna').create(
      crewUserIds: ['anna'],
      workTypeId: 'pp',
      taskId: 't',
      segments: [
        for (final (i, id) in ['p1', 'p2'].indexed)
          WorkSegment(
            plotId: id,
            plotAreaM2: 1000,
            startedAt: DateTime.utc(2026, 6, 2, 6 + i),
            endedAt: DateTime.utc(2026, 6, 2, 7 + i),
          ),
      ],
    );

    test('work alone never finishes it', () {
      final p = taskProgress(task, events: const [], sessions: [work], areasM2: {'p1': 1, 'p2': 1});
      expect(p.status, TaskStatus.inProgress);
      expect(p.areaFraction, 0);
      expect(p.workTime, const Duration(hours: 2));
      expect(p.doneOn, isNull);
    });

    test('the ticks of the server do, and nobody can take them back by hand', () {
      final p = taskProgress(task, events: [tick('p1'), tick('p2')], sessions: [work]);
      expect(p.status, TaskStatus.done);
      expect(p.doneBy['p1'], DoneBy.record);
      expect(p.manualDone, isEmpty);
      expect(p.workTime, const Duration(hours: 2));
      expect(p.doneOn, DateTime.utc(2026, 6, 2));
    });

    test('an application counts before it is synchronised, not once reversed', () {
      const bookings = ApplicationBookings(userId: 'anna');
      final record = bookings.create(
        applicatorUserId: 'anna',
        startedAt: DateTime.utc(2026, 6, 2, 6),
        bbchStage: '61',
        taskId: 't',
        plots: [
          (plotId: 'p1', areaM2: 1000, crop: 'VITVI'),
          (plotId: 'p2', areaM2: 1000, crop: 'VITVI'),
        ],
        items: [(productId: 'x', dosePerHa: 1, total: 1)],
      );
      final a = record.application;
      TaskStatus status(List<SprayApplicationInfo> all) =>
          taskProgress(task, events: const [], sessions: const [], applications: all).status;
      expect(status([a]), TaskStatus.done);
      final reversal = bookings.reversal(a, record.stock).application;
      expect(reversal.taskId, 't');
      expect(status([a, reversal]), TaskStatus.open);
    });
  });

  group('forms', () {
    final l10n = AppLocalizationsDe();
    late _Server server;
    setUp(() => server = _Server());

    Future<void> open(
      WidgetTester tester, {
      String at = '/tasks/new',
      TaskPrefill? prefill,
      Set<String> features = const {ServerFeature.doneTasks},
      Size size = const Size(900, 2600),
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final services = await http.runWithClient(
        () => AppServices.create(
          profileId: legacyId,
          session: Session(
            server: Uri.parse('https://hof.invalid'),
            deviceId: 'd',
            user: const SessionUser(id: 'u', displayName: 'Anna', role: Role.admin, language: 'de'),
          ),
          tokens: SecureTokenStore(MemorySecretStorage(), legacyId),
          onRevoked: () async {},
          accessToken: 'a',
          expiresIn: 3600,
          remoteOnly: true,
        ),
        () => server.client,
      );
      DoneTaskDraft? draft(GoRouterState s) =>
          s.extra is DoneTaskDraft ? s.extra! as DoneTaskDraft : null;
      final router = GoRouter(
        initialLocation: at,
        initialExtra: prefill,
        routes: [
          GoRoute(
            path: '/tasks/new',
            builder: (_, s) =>
                TaskEditScreen(prefill: s.extra is TaskPrefill ? s.extra! as TaskPrefill : null),
          ),
          GoRoute(
            path: '/tasks/:id/edit',
            builder: (_, s) => TaskEditScreen(taskId: s.pathParameters['id']),
          ),
          GoRoute(
            path: '/tasks/:id',
            builder: (_, s) => at.startsWith('/tasks/t')
                ? TaskScreen(taskId: s.pathParameters['id']!)
                : Scaffold(body: Text('Aufgabe ${s.pathParameters['id']}')),
          ),
          GoRoute(
            path: '/spray-applications/new',
            builder: (_, s) => SprayApplicationEditScreen(draft: draft(s)),
          ),
          GoRoute(
            path: '/fertilising/records/new',
            builder: (_, s) => FertRecordScreen(draft: draft(s)),
          ),
          GoRoute(
            path: '/work/:id/edit',
            builder: (_, s) => WorkSessionEditScreen(correctsId: s.pathParameters['id']),
          ),
          GoRoute(
            path: '/entry/:id',
            builder: (_, s) => WorkSessionScreen(sessionId: s.pathParameters['id']!),
          ),
          GoRoute(
            path: '/work/:id',
            builder: (_, _) => const Scaffold(body: Text('Arbeit')),
          ),
        ],
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            servicesProvider.overrideWithValue(services),
            serverFeaturesProvider.overrideWith((ref) => Stream.value(features)),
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

    TaskPrefill prefill(String type) =>
        TaskPrefill(done: true, workTypeKey: type, plotIds: const ['p1', 'p2']);

    testWidgets('the switch is missing on older servers and when editing', (tester) async {
      await open(tester, features: const {});
      expect(find.text(l10n.taskDoneSwitch), findsNothing);
    });

    testWidgets('editing a task does not show the switch', (tester) async {
      server.tasks = [
        {
          'id': 't1',
          'work_type_id': 'pruning',
          'plot_ids': ['p1'],
          'version': 1,
        },
      ];
      await open(tester, at: '/tasks/t1/edit');
      expect(find.text(l10n.taskEdit), findsOneWidget);
      expect(find.text(l10n.taskDoneSwitch), findsNothing);
    });

    testWidgets('an empty task asks for work type and plots, the title is optional', (
      tester,
    ) async {
      await open(tester);
      expect(find.text(l10n.workType), findsWidgets);
      expect(find.text(l10n.sprayPlots), findsWidgets);
      expect(find.text(l10n.taskTitleLabel).hitTestable(), findsNothing);
      await tap(tester, l10n.save);
      expect(find.text(l10n.workTypeRequired), findsOneWidget);
      expect(find.text(l10n.sprayPlotsRequired), findsOneWidget);
      expect(server.done, isEmpty);
    });

    testWidgets('forms and details fit a small phone with large text', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final work = _draft(
        crew: const ['u'],
        time: const DoneHours(Duration(hours: 2)),
      ).work([_plot('p1', 20000)], userId: 'u', hasRecord: false)!;
      server
        ..tasks = [
          {
            'id': 't1',
            'work_type_id': 'pruning',
            'title': 'Rebschnitt am Kirchberg fertigstellen',
            'plot_ids': ['p1', 'p2'],
            'due_date': '2026-06-02',
            'version': 1,
          },
        ]
        ..sessions = [
          {...work.toPayload(), 'id': work.id, 'created_by': 'u'},
        ];
      // An overflow anywhere fails the test by itself.
      for (final at in ['/tasks/new', '/tasks/t1', '/tasks/t1/edit', '/entry/${work.id}']) {
        await open(tester, at: at, size: const Size(360, 740));
        expect(find.byType(Scaffold), findsWidgets);
        await tester.pumpWidget(const SizedBox());
      }
      await open(
        tester,
        size: const Size(360, 740),
        prefill: const TaskPrefill(done: true, workTypeId: 'pruning', plotIds: ['p1', 'p2']),
      );
      await tester.scrollUntilVisible(
        find.text(l10n.formMoreDetails),
        300,
        scrollable: find.byType(Scrollable).first,
      );
    });

    testWidgets('ordinary work with hours is stored at once', (tester) async {
      await open(
        tester,
        prefill: const TaskPrefill(workTypeId: 'pruning', plotIds: ['p1', 'p2']),
      );
      await tap(tester, l10n.formMoreDetails);
      expect(find.text(l10n.taskPriority), findsOneWidget);
      await tap(tester, l10n.taskDoneSwitch);
      expect(find.text(l10n.taskPriority), findsNothing);
      await tap(tester, l10n.taskDoneTimeHours);
      await tester.enterText(find.widgetWithText(TextField, l10n.doneHoursPerPerson), '30');
      await tester.pumpAndSettle();
      expect(find.text(l10n.doneHoursInvalid), findsOneWidget);
      await tap(tester, l10n.save);
      expect(server.done, isEmpty);
      await tester.enterText(find.widgetWithText(TextField, l10n.doneHoursPerPerson), '3');
      await tester.pumpAndSettle();
      await tap(tester, l10n.save);

      final [body] = server.done;
      final [work] = body['changes'] as List<dynamic>;
      final payload = (work as Map)['payload'] as Map;
      expect((work['table'], payload['source']), ('work_sessions', 'hours'));
      expect(payload['task_id'], body['id']);
      expect(
        [for (final r in payload['records'] as List) (r as Map)['field_time_s']],
        [5400, 5400],
      );
      expect(body['assigned_user_ids'], ['u']);
      expect(find.text('Aufgabe ${body['id']}'), findsOneWidget);
    });

    testWidgets('offline the entries stay and the retry repeats the same request', (tester) async {
      await open(tester, prefill: prefill('pruning'));
      await tap(tester, l10n.formMoreDetails);
      await tester.enterText(find.widgetWithText(TextField, l10n.taskTitleLabel), 'Nachschnitt');
      server.offline = true;
      await tap(tester, l10n.save);
      expect(find.text(l10n.taskDoneOffline), findsOneWidget);
      expect(find.text('Nachschnitt'), findsOneWidget);
      server.offline = false;
      await tap(tester, l10n.save);
      final [body] = server.done;
      final [work] = body['changes'] as List<dynamic>;
      expect(((work as Map)['payload'] as Map)['source'], 'check');
      expect(body['title'], 'Nachschnitt');
    });

    testWidgets('plant protection asks for the whole record before anything is stored', (
      tester,
    ) async {
      await open(tester, prefill: prefill('plant_protection'));
      expect(find.text(l10n.taskDoneNextSpray), findsOneWidget);
      await tap(tester, l10n.taskDoneNext);
      expect(find.text(l10n.applAdd), findsOneWidget);

      await tap(tester, l10n.sprayProductAdd);
      await tap(tester, 'Netzschwefel');
      await tester.enterText(field(l10n.sprayDose('kg')), '2');
      await tester.enterText(field(l10n.applBbch), '61');
      await tester.pumpAndSettle();
      await tap(tester, l10n.save);
      // No time was given, and none is made up for the record.
      expect(find.text(l10n.applStartRequired), findsOneWidget);
      expect(server.done, isEmpty);

      await tester.tap(find.textContaining(l10n.applStartChoose));
      await tester.pumpAndSettle();
      await tap(tester, 'OK');
      server.refusal = (422, 'applicator_unknown');
      await tap(tester, l10n.save);
      expect(find.text(l10n.applAdd), findsOneWidget);
      server.refusal = null;
      await tap(tester, l10n.save);

      final [body] = server.done;
      final changes = (body['changes'] as List).cast<Map<String, dynamic>>();
      expect([for (final c in changes) c['table']], ['spray_applications', 'stock_movements']);
      final application = changes.first['payload'] as Map;
      expect(application['task_id'], body['id']);
      expect(application['bbch_stage'], '61');
      expect((changes.last['payload'] as Map)['quantity'], -6);
      expect((changes.last['payload'] as Map)['spray_application_id'], changes.first['id']);
      expect(server.pushed, isEmpty);
      expect(find.text('Aufgabe ${body['id']}'), findsOneWidget);
    });

    testWidgets('herbicide, dispensers, slurry and compost ask for a record, liming not', (
      tester,
    ) async {
      for (final (type, spray, fertiliser) in [
        ('herbicide', true, false),
        ('mating_disruption', true, false),
        ('slurry_spreading', false, true),
        ('manure_spreading', false, true),
        ('liming', false, false),
      ]) {
        await open(tester, prefill: prefill(type));
        Matcher shown(bool yes) => yes ? findsOneWidget : findsNothing;
        expect(find.text(l10n.taskDoneNextSpray), shown(spray), reason: type);
        expect(find.text(l10n.taskDoneNextFertiliser), shown(fertiliser), reason: type);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('fertilising stores every fertiliser for every plot', (tester) async {
      await open(tester, prefill: prefill('fertilising'));
      await tap(tester, l10n.taskDoneTimeHours);
      await tester.enterText(find.widgetWithText(TextField, l10n.doneHoursPerPerson), '2');
      await tester.pumpAndSettle();
      await tap(tester, l10n.taskDoneNext);

      Future<void> choose(int index, String name) async {
        await tester.tap(
          find.widgetWithText(DropdownButtonFormField<String>, l10n.fertFertiliser).at(index),
        );
        await tester.pumpAndSettle();
        await tap(tester, name);
      }

      await choose(0, 'KAS');
      await tester.enterText(field(l10n.fertAmountPerHa).first, '100');
      await tap(tester, l10n.fertMore);
      await choose(1, 'KAS');
      await tester.enterText(field(l10n.fertAmountPerHa).last, '200');
      await tester.pumpAndSettle();
      expect(find.text(l10n.fertTwice), findsOneWidget);
      await tap(tester, l10n.save);
      expect(server.done, isEmpty);
      await choose(1, 'Patentkali');
      await tap(tester, l10n.save);

      final [body] = server.done;
      final changes = (body['changes'] as List).cast<Map<String, dynamic>>();
      expect(
        [
          for (final c in changes)
            if (c['payload'] case final Map<String, dynamic> p)
              (c['table'], p['product_id'], p['plot_id'], p['amount_kg_per_ha']),
        ],
        [
          ('fertiliser_records', 'kas', 'p1', '100.00'),
          ('fertiliser_records', 'kas', 'p2', '100.00'),
          ('fertiliser_records', 'kali', 'p1', '200.00'),
          ('fertiliser_records', 'kali', 'p2', '200.00'),
          ('work_sessions', null, null, null),
        ],
      );
      expect(changes.every((c) => (c['payload'] as Map)['task_id'] == body['id']), isTrue);
    });

    testWidgets('a reopened task asks for its record, not for a tick', (tester) async {
      server.tasks = [
        {
          'id': 't1',
          'work_type_id': 'plant_protection',
          'plot_ids': ['p1'],
          'needs_record': true,
          'version': 1,
        },
      ];
      await open(tester, at: '/tasks/t1');
      expect(find.text(l10n.taskRecordApplication), findsOneWidget);
      expect(find.text(l10n.taskNeedsRecordHint), findsOneWidget);
      expect(tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).onChanged, isNull);
      expect(find.text(l10n.taskMarkDone), findsNothing);
      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();
      expect(find.text(l10n.taskMarkDone), findsNothing);
    });

    testWidgets('an entry without clock times shows none', (tester) async {
      for (final time in [const DoneHours(Duration(hours: 2)), null]) {
        final work = _draft(
          crew: const ['u'],
          time: time,
        ).work([_plot('p1', 20000)], userId: 'u', hasRecord: false)!;
        server.sessions = [
          {...work.toPayload(), 'id': work.id, 'created_by': 'u'},
        ];
        await open(tester, at: '/entry/${work.id}');
        expect(find.text('Kirchberg'), findsOneWidget);
        expect(find.textContaining('12:00'), findsNothing);
        expect(find.textContaining('2:00 h'), time == null ? findsNothing : findsWidgets);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('changing work without clock times asks for hours again', (tester) async {
      final work = _draft(
        crew: const ['u'],
        time: const DoneHours(Duration(hours: 2)),
      ).work([_plot('p1', 20000)], userId: 'u', hasRecord: false)!;
      server.sessions = [
        {...work.toPayload(), 'id': work.id, 'created_by': 'u'},
      ];
      await open(tester, at: '/work/${work.id}/edit');
      expect(find.textContaining('12:00'), findsNothing);
      await tester.enterText(find.widgetWithText(TextField, l10n.doneHoursPerPerson), '2,5');
      await tester.pumpAndSettle();
      await tap(tester, l10n.save);

      final [reversal, changed] = server.pushed;
      expect((reversal['payload'] as Map)['is_reversal'], isTrue);
      final payload = changed['payload'] as Map;
      expect(payload['source'], 'hours');
      expect(payload['started_at'], payload['ended_at']);
      expect(((payload['records'] as List).single as Map)['field_time_s'], 9000);
    });
  });
}
