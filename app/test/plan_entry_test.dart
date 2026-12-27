import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:schlagkartei/app.dart';
import 'package:schlagkartei/assistant/assistant.dart';
import 'package:schlagkartei/assistant/prefill.dart';
import 'package:schlagkartei/auth/app_services.dart';
import 'package:schlagkartei/auth/auth_controller.dart';
import 'package:schlagkartei/auth/farm_profiles.dart';
import 'package:schlagkartei/auth/session.dart';
import 'package:schlagkartei/auth/token_store.dart';
import 'package:schlagkartei/core/time.dart';
import 'package:schlagkartei/farm/farm_type.dart';
import 'package:schlagkartei/farm/modules.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/l10n/gen/app_localizations_de.dart';
import 'package:schlagkartei/spray/spray_application.dart';
import 'package:schlagkartei/sync/server_features.dart';
import 'package:schlagkartei/tasks/task.dart';
import 'package:schlagkartei/ui/fertilising/fert_texts.dart';
import 'package:schlagkartei/ui/fertilising/fertilising_screen.dart';
import 'package:schlagkartei/ui/shell/destinations.dart';
import 'package:schlagkartei/ui/spray/application_texts.dart';
import 'package:schlagkartei/ui/spray/spray_application_screen.dart';
import 'package:schlagkartei/ui/spray/spray_applications_screen.dart';
import 'package:schlagkartei/ui/spray/spray_area_switcher.dart';
import 'package:schlagkartei/ui/tasks/task_texts.dart';
import 'package:schlagkartei/ui/theme.dart';
import 'package:schlagkartei/ui/widgets/app_page.dart';

/// Without plans, plant protection and fertilising show the records, and what is still
/// to do starts as a task (ADR-124).
class _Auth extends AuthController {
  _Auth(this.services);

  final AppServices services;

  @override
  AuthState build() => SignedIn(services);
}

Future<AppServices> _services(Role role) => http.runWithClient(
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
  () => MockClient((_) async => http.Response('{}', 500)),
);

MaterialApp _app(GoRouter router, {double textScale = 1}) => MaterialApp.router(
  theme: AppTheme.light(),
  locale: const Locale('de'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  routerConfig: router,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
    child: child!,
  ),
);

void main() {
  setUpAll(AppTime.init);
  final l10n = AppLocalizationsDe();

  for (final role in Role.values) {
    testWidgets('old addresses of plans lead to the tasks (${role.name})', (tester) async {
      final services = await _services(role);
      final container = ProviderContainer(
        retry: (_, _) => null,
        overrides: [
          authControllerProvider.overrideWith(() => _Auth(services)),
          servicesProvider.overrideWithValue(services),
          currentUserProvider.overrideWithValue(services.session.user),
          farmTypeProvider.overrideWith((ref) => Stream.value(FarmType.all)),
          farmModulesProvider.overrideWith(
            (ref) => Stream.value(const FarmModules(fertilising: true)),
          ),
          assistantStatusProvider.overrideWith((ref) async => AssistantStatus.unavailable),
        ],
      );
      addTearDown(container.dispose);
      final router = container.read(routerProvider);
      await tester.pumpWidget(UncontrolledProviderScope(container: container, child: _app(router)));
      for (final path in [
        '/spray-plans',
        '/spray-plans/new',
        '/spray-plans/x1',
        '/spray-plans/x1/edit',
        '/spray-plans?from=x',
        '/fertilising/plans',
        '/fertilising/plans/new',
        '/fertilising/plans/x1',
      ]) {
        router.go('/');
        await tester.pump(const Duration(milliseconds: 400));
        router.go(path);
        await tester.pump(const Duration(milliseconds: 400));
        expect(router.state.uri.path, '/tasks', reason: path);
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });
  }

  test('plant protection opens the applications', () {
    expect(Area.spray.path, '/spray-applications');
    expect(Area.of('/spray-applications/x1'), Area.spray);
    expect(Area.of('/products'), Area.spray);
    expect(SprayPart.values, [SprayPart.applications, SprayPart.products]);
  });

  testWidgets('an old application leads to the task made from its plan', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final services = await _services(Role.admin);
    final application = const ApplicationBookings(userId: 'u')
        .create(
          planId: 's1',
          applicatorUserId: 'u',
          startedAt: DateTime.utc(2026, 6, 2, 8),
          bbchStage: '61',
          plots: [(plotId: 'p1', areaM2: 100, crop: 'VITVI')],
          items: [(productId: 'x', dosePerHa: 1, total: 0.01)],
        )
        .application;
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => SprayApplicationScreen(applicationId: application.id),
        ),
        GoRoute(
          path: '/tasks/:id',
          builder: (_, s) => Scaffold(body: Text('Aufgabe ${s.pathParameters['id']}')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          servicesProvider.overrideWithValue(services),
          sprayApplicationsProvider.overrideWith((ref) => Stream.value([application])),
          tasksProvider.overrideWith(
            (ref) => Stream.value(const [
              TaskInfo(
                id: 't1',
                workTypeId: 'pp',
                plotIds: ['p1'],
                sprayPlanId: 's1',
                active: true,
                version: 1,
              ),
            ]),
          ),
        ],
        child: _app(router),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.applOpenTask));
    await tester.pumpAndSettle();
    expect(find.text('Aufgabe t1'), findsOneWidget);
  });

  group('the way to something new', () {
    late List<(String, Object?)> opened;
    setUp(() => opened = []);

    Future<void> open(
      WidgetTester tester,
      Widget screen, {
      Role role = Role.admin,
      Set<String> features = const {ServerFeature.doneTasks, ServerFeature.taskMaterials},
      List<SprayApplicationInfo> applications = const [],
      Size size = const Size(420, 900),
      double textScale = 1,
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final services = await _services(role);
      Widget target(BuildContext _, GoRouterState s) {
        opened.add((s.uri.path, s.extra));
        return const Scaffold(body: Text('Ziel'));
      }

      final router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => screen),
          for (final path in ['/tasks/new', '/spray-applications/new', '/fertilising/records/new'])
            GoRoute(path: path, builder: target),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            servicesProvider.overrideWithValue(services),
            currentUserProvider.overrideWithValue(services.session.user),
            farmTypeProvider.overrideWith((ref) => Stream.value(FarmType.all)),
            farmModulesProvider.overrideWith(
              (ref) => Stream.value(const FarmModules(fertilising: true)),
            ),
            serverFeaturesProvider.overrideWith((ref) => Stream.value(features)),
            sprayApplicationsProvider.overrideWith((ref) => Stream.value(applications)),
            fertRecordsProvider.overrideWith((ref, _) => Stream.value(const [])),
          ],
          child: _app(router, textScale: textScale),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> tap(WidgetTester tester, Finder finder) async {
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    for (final (screen, type, record) in [
      (const SprayApplicationsScreen(), 'plant_protection', '/spray-applications/new'),
      (const FertilisingScreen(), 'fertilising', '/fertilising/records/new'),
    ]) {
      testWidgets('an empty list tells admin to create a task ($type)', (tester) async {
        await open(tester, screen);
        expect(find.textContaining(l10n.recordTaskHint), findsOneWidget);
        expect(find.text('Pläne'), findsNothing);
        await tap(tester, find.text(l10n.taskAdd));
        final (path, extra) = opened.single;
        expect(path, '/tasks/new');
        expect((extra! as TaskPrefill).workTypeKey, type);
        expect((extra as TaskPrefill).done, isFalse);
      });

      testWidgets('a record without a task stays possible ($type)', (tester) async {
        await open(tester, screen);
        await tap(tester, find.text(l10n.recordWithoutTask));
        expect(opened.single.$1, record);
      });

      testWidgets('the "+" of admin offers all ways ($type)', (tester) async {
        await open(tester, screen);
        await tap(tester, find.byType(AddAction));
        final menu = find.byType(MenuItemButton);
        expect(
          [
            l10n.taskAdd,
            l10n.taskAddDone,
            l10n.recordWithoutTask,
          ].map((t) => find.descendant(of: menu, matching: find.text(t)).evaluate().length),
          [1, 1, 1],
        );
        await tap(tester, find.descendant(of: menu, matching: find.text(l10n.taskAddDone)));
        final extra = opened.single.$2! as TaskPrefill;
        expect((extra.workTypeKey, extra.done), (type, true));
      });

      testWidgets('staff only record ($type)', (tester) async {
        await open(tester, screen, role: Role.staff);
        expect(find.textContaining(l10n.recordTaskHint), findsNothing);
        expect(find.text(l10n.taskAdd), findsNothing);
        await tap(tester, find.byType(AddAction));
        expect(opened.single.$1, record);
      });

      testWidgets('hint and menu fit a small phone with large text ($type)', (tester) async {
        await open(tester, screen, size: const Size(320, 568), textScale: 1.6);
        expect(tester.takeException(), isNull);
        await tap(tester, find.byType(AddAction));
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('an older server without finished tasks does not offer them', (tester) async {
      await open(tester, const SprayApplicationsScreen(), features: const {});
      await tap(tester, find.byType(AddAction));
      expect(find.text(l10n.taskAddDone), findsNothing);
      expect(find.byType(MenuItemButton), findsNWidgets(2));
    });

    testWidgets('plant protection has applications and products, fertilising no plans', (
      tester,
    ) async {
      await open(tester, const SprayApplicationsScreen());
      expect(find.text(l10n.navProducts), findsOneWidget);
      expect(find.text('Pläne'), findsNothing);
      await open(tester, const FertilisingScreen());
      expect(find.text(l10n.fertNeeds), findsOneWidget);
      expect(find.text(l10n.fertRecords), findsOneWidget);
      expect(find.text(l10n.fertEvaluation), findsOneWidget);
      expect(find.text('Pläne'), findsNothing);
    });
  });
}
