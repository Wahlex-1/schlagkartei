import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:schlagkartei/assistant/assistant.dart';
import 'package:schlagkartei/auth/app_services.dart';
import 'package:schlagkartei/auth/auth_controller.dart';
import 'package:schlagkartei/auth/session.dart';
import 'package:schlagkartei/core/time.dart';
import 'package:schlagkartei/data/database.dart';
import 'package:schlagkartei/farm/farm_type.dart';
import 'package:schlagkartei/farm/modules.dart';
import 'package:schlagkartei/fertilising/fertilising_repository.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/l10n/gen/app_localizations_de.dart';
import 'package:schlagkartei/plots/plot.dart';
import 'package:schlagkartei/spray/spray_application_repository.dart';
import 'package:schlagkartei/stock/stock_repository.dart';
import 'package:schlagkartei/sync/server_features.dart';
import 'package:schlagkartei/tasks/task.dart';
import 'package:schlagkartei/tasks/task_repository.dart';
import 'package:schlagkartei/ui/plots/plots_screen.dart';
import 'package:schlagkartei/ui/tasks/task_screen.dart';
import 'package:schlagkartei/ui/tasks/task_texts.dart';
import 'package:schlagkartei/ui/theme.dart';
import 'package:schlagkartei/ui/work/add_work.dart';
import 'package:schlagkartei/ui/work/live_work_screen.dart';
import 'package:schlagkartei/ui/work/work_session_texts.dart';
import 'package:schlagkartei/work/live_work.dart';
import 'package:schlagkartei/work/work_master.dart';
import 'package:schlagkartei/work/work_session.dart';
import 'package:schlagkartei/work/work_session_repository.dart';

class _Phone extends Fake implements AppServices {
  _Phone(this.db, {this.role = Role.staff});

  final Role role;
  @override
  final AppDatabase db;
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

WorkTypeInfo _type(String key, String name, {bool countsArea = true}) => WorkTypeInfo(
  id: key,
  key: key,
  names: {'de': name},
  category: WorkCategory.manual,
  countsArea: countsArea,
  active: true,
  version: 1,
);

TaskInfo _task(String id, String title, String type, List<String> plots, {DateTime? due}) =>
    TaskInfo(
      id: id,
      title: title,
      workTypeId: type,
      plotIds: plots,
      dueDate: due,
      active: true,
      version: 1,
    );

/// Starting work: with a task or without, and going on right away (ADR-127).
void main() {
  setUpAll(() {
    AppTime.init();
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });
  final l10n = AppLocalizationsDe();
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));

  Future<_Phone> open(
    WidgetTester tester,
    String at, {
    List<TaskInfo> tasks = const [],
    LiveWork? running,
    Size size = const Size(900, 2000),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final services = _Phone(db, role: Role.admin);
    if (running != null) await services.liveWork.save(running);
    final router = GoRouter(
      initialLocation: at,
      routes: [
        GoRoute(
          path: '/tasks',
          builder: (_, _) => const Scaffold(floatingActionButton: AddWorkAction()),
        ),
        GoRoute(
          path: '/tasks/:id',
          builder: (_, s) => TaskScreen(taskId: s.pathParameters['id']!),
        ),
        GoRoute(path: '/running', builder: (_, _) => const LiveWorkScreen()),
        GoRoute(
          path: '/live',
          builder: (_, _) => const Scaffold(body: Text('Läuft')),
          routes: [
            GoRoute(
              path: 'start',
              builder: (_, s) => LiveWorkStartScreen(
                taskId: s.uri.queryParameters['task'],
                plotId: s.uri.queryParameters['plot'],
              ),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          servicesProvider.overrideWithValue(services),
          currentUserProvider.overrideWithValue(services.session.user),
          assistantStatusProvider.overrideWith((ref) async => AssistantStatus.unavailable),
          serverFeaturesProvider.overrideWith(
            (ref) => Stream.value(const {ServerFeature.doneTasks, ServerFeature.taskMaterials}),
          ),
          farmTypeProvider.overrideWith((ref) => Stream.value(FarmType.all)),
          farmModulesProvider.overrideWith((ref) => Stream.value(const FarmModules(gps: false))),
          tasksProvider.overrideWith((ref) => Stream.value(tasks)),
          plotsProvider.overrideWith(
            (ref) => AsyncData([_plot('p1', 'Kirchberg', 20000), _plot('p2', 'Sonnenhang', 10000)]),
          ),
          workTypesProvider.overrideWith(
            (ref) => Stream.value([
              _type('pruning', 'Rebschnitt'),
              _type('plant_protection', 'Pflanzenschutz'),
            ]),
          ),
          machinesProvider.overrideWith((ref) => Stream.value(const <MachineInfo>[])),
          crewCandidatesProvider.overrideWith((ref) async => [(id: 'u', name: 'Anna')]),
          personNamesProvider.overrideWith((ref) async => {'u': 'Anna'}),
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

  final tasks = [
    _task('later', 'Schnitt Süd', 'pruning', ['p2']),
    _task('urgent', 'Schnitt Nord', 'pruning', ['p1'], due: DateTime(2020)),
  ];

  testWidgets('a task is chosen first, the most urgent on top, then it starts', (tester) async {
    final phone = await open(tester, '/live/start', tasks: tasks);
    expect(find.text(l10n.liveStartButton), findsNothing);
    expect(find.text(l10n.workWithoutTask), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Schnitt Nord')).dy,
      lessThan(tester.getTopLeft(find.text('Schnitt Süd')).dy),
    );
    await tap(tester, 'Schnitt Nord');
    // The work type comes with the task.
    expect(find.text('Rebschnitt'), findsOneWidget);
    await tap(tester, l10n.liveStartButton);
    expect(find.text('Läuft'), findsOneWidget);
    final work = await phone.liveWork.load();
    expect((work!.taskId, work.workTypeId), ('urgent', 'pruning'));
    await close(tester);
  });

  testWidgets('without a task, and it can still be changed in the form', (tester) async {
    final phone = await open(tester, '/live/start', tasks: tasks);
    await tap(tester, l10n.workWithoutTask);
    expect(find.text(l10n.liveNoTaskHint), findsOneWidget);
    await tap(tester, l10n.workTask);
    await tap(tester, 'Schnitt Süd');
    expect(find.text(l10n.liveNoTaskHint), findsNothing);
    await tap(tester, 'Schnitt Süd');
    await tap(tester, l10n.workWithoutTask);
    expect(find.text(l10n.liveNoTaskHint), findsOneWidget);
    await tap(tester, l10n.liveStartButton);
    final work = await phone.liveWork.load();
    expect((work!.taskId, work.workTypeId), (null, 'pruning'));
    await close(tester);
  });

  testWidgets('nothing to choose: the form comes at once and warns of a record', (tester) async {
    await open(tester, '/live/start');
    expect(find.text(l10n.liveWhichTask.toUpperCase()), findsNothing);
    expect(find.text(l10n.liveStartButton), findsOneWidget);
    await tap(tester, l10n.workType);
    await tap(tester, 'Pflanzenschutz');
    expect(find.text(l10n.liveNeedsRecordHint), findsOneWidget);
    await close(tester);
  });

  testWidgets('from a plot: only its tasks, and the work begins there', (tester) async {
    final phone = await open(tester, '/live/start?plot=p1', tasks: tasks);
    expect(find.text('Schnitt Süd'), findsNothing);
    await tap(tester, 'Schnitt Nord');
    await tap(tester, l10n.liveStartButton);
    final work = await phone.liveWork.load();
    expect((work!.taskId, work.current?.plotId), ('urgent', 'p1'));
    await close(tester);
  });

  testWidgets('starting is the main button of a task, finishing the second', (tester) async {
    await open(tester, '/tasks/urgent', tasks: tasks);
    final start = find.widgetWithText(FilledButton, l10n.liveStart);
    final finish = find.widgetWithText(OutlinedButton, l10n.taskFinish);
    expect(tester.getTopLeft(start).dx, lessThan(tester.getTopLeft(finish).dx));
    // From here the task is known already.
    await tester.tap(start);
    await tester.pumpAndSettle();
    expect(find.text(l10n.liveStartButton), findsOneWidget);
    expect(find.text('Schnitt Nord'), findsOneWidget);
    await close(tester);
  });

  testWidgets('worked already, only the record is missing: that leads', (tester) async {
    final phone = _Phone(db);
    await phone.workSessions.record(
      const WorkBookings(userId: 'u').create(
        crewUserIds: const ['u'],
        workTypeId: 'plant_protection',
        taskId: 'spray',
        segments: [
          WorkSegment(
            plotId: 'p1',
            plotAreaM2: 20000,
            startedAt: DateTime.utc(2026, 12, 1, 8),
            endedAt: DateTime.utc(2026, 12, 1, 9),
          ),
        ],
      ),
    );
    await open(
      tester,
      '/tasks/spray',
      tasks: const [
        TaskInfo(
          id: 'spray',
          workTypeId: 'plant_protection',
          plotIds: ['p1'],
          needsRecord: true,
          active: true,
          version: 1,
        ),
      ],
    );
    expect(find.widgetWithText(FilledButton, l10n.taskFinish), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, l10n.liveStart), findsOneWidget);
    await close(tester);
  });

  testWidgets('while work runs, the plus opens it instead of starting another', (tester) async {
    await open(
      tester,
      '/tasks',
      running: LiveWork.start(
        crewUserIds: const ['u'],
        workTypeId: 'pruning',
        now: AppTime.nowUtc(),
      ),
    );
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    expect(find.text(l10n.liveStart), findsNothing);
    // Planned, done without being planned, or entered afterwards (ADR-132).
    for (final label in [l10n.workAdd, l10n.taskAddDone, l10n.taskAdd]) {
      expect(find.text(label), findsOneWidget);
    }
    await tap(tester, l10n.liveOpen);
    expect(find.text('Läuft'), findsOneWidget);
    await close(tester);
  });

  testWidgets('nothing recorded: going on is the main button, not discarding', (tester) async {
    await open(
      tester,
      '/running',
      running: LiveWork.start(
        crewUserIds: const ['u'],
        workTypeId: 'pruning',
        check: true,
        now: AppTime.nowUtc(),
      ),
    );
    await tap(tester, l10n.checkFinish);
    expect(find.widgetWithText(FilledButton, l10n.liveDiscard), findsNothing);
    expect(find.widgetWithText(OutlinedButton, l10n.liveDiscard), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, l10n.liveContinue));
    await tester.pumpAndSettle();
    expect(find.text(l10n.checkFinish), findsOneWidget);
    await close(tester);
  });

  testWidgets('no work running: it can be started from there', (tester) async {
    await open(tester, '/running');
    await tester.tap(find.widgetWithText(FilledButton, l10n.liveStart));
    await tester.pumpAndSettle();
    expect(find.text(l10n.liveStartButton), findsOneWidget);
    await close(tester);
  });

  testWidgets('choice and task page fit a small phone with large text', (tester) async {
    await open(tester, '/live/start', tasks: tasks, size: const Size(320, 640), textScale: 2);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await open(tester, '/tasks/urgent', tasks: tasks, size: const Size(320, 640), textScale: 2);
    expect(tester.takeException(), isNull);
    await close(tester);
  });
}
