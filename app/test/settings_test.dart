import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/api/api_client.dart';
import 'package:schlagkartei/app.dart';
import 'package:schlagkartei/assistant/assistant.dart';
import 'package:schlagkartei/auth/app_services.dart';
import 'package:schlagkartei/auth/auth_controller.dart';
import 'package:schlagkartei/auth/session.dart';
import 'package:schlagkartei/data/database.dart';
import 'package:schlagkartei/farm/farm_type.dart';
import 'package:schlagkartei/farm/modules.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/sync/sync_scheduler.dart';
import 'package:schlagkartei/ui/shell/settings_screen.dart';
import 'package:schlagkartei/ui/theme.dart';
import 'package:schlagkartei/ui/widgets/app_page.dart';
import 'package:schlagkartei/ui/work/gps_settings_screen.dart';

/// Answers with stored settings and notes what is saved.
class _Api extends Fake implements ApiClient {
  final puts = <String, Object?>{};

  @override
  Future<Object?> get(String path, {Map<String, String>? query}) async => switch (path) {
    '/api/v1/admin/settings/gps' => {
      'version': 4,
      'params': {'max_accuracy_m': 40, 'buffer_m': 9, 'interval_s': 20, 'study': true},
    },
    '/api/v1/admin/study' => {'sessions': 2, 'points': 700},
    _ => throw StateError(path),
  };

  @override
  Future<Object?> put(String path, {Object? body}) async {
    puts[path] = body;
    return {'version': 5};
  }
}

class _Services extends Fake implements AppServices {
  _Services(Role role, this.api)
    : session = Session(
        server: Uri.parse('https://hof.example'),
        deviceId: 'd',
        user: SessionUser(id: 'u', displayName: 'Erika Muster', role: role, language: 'de'),
      );

  @override
  Session session;
  @override
  final ApiClient api;
  @override
  AppDatabase? get db => null;
  @override
  SyncScheduler? get scheduler => null;
}

class _Auth extends AuthController {
  _Auth(this.services);

  final AppServices services;

  @override
  AuthState build() => SignedIn(services);
}

void main() {
  late _Api api;

  Future<ProviderContainer> open(
    WidgetTester tester,
    String path, {
    Role role = Role.admin,
    Size size = const Size(430, 1400),
    double textScale = 1,
  }) async {
    api = _Api();
    final services = _Services(role, api);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final container = ProviderContainer(
      overrides: [
        authControllerProvider.overrideWith(() => _Auth(services)),
        servicesProvider.overrideWithValue(services),
        currentUserProvider.overrideWithValue(services.session.user),
        farmTypeProvider.overrideWith((ref) => Stream.value(FarmType.all)),
        farmModulesProvider.overrideWith((ref) => Stream.value(const FarmModules(costs: true))),
        assistantStatusProvider.overrideWith((ref) async => AssistantStatus.unavailable),
      ],
    );
    addTearDown(container.dispose);
    final router = container.read(routerProvider)..go(path);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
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
    return container;
  }

  String at(ProviderContainer c) => c.read(routerProvider).state.uri.path;

  testWidgets('every address from before still leads somewhere (ADR-116)', (tester) async {
    final container = await open(tester, '/settings');
    final configuration = container.read(routerProvider).configuration;
    for (final path in [
      '/more',
      '/more/maps',
      '/more/sources',
      '/assistant/connections',
      '/admin',
      '/admin/users/u1',
      '/admin/work-types',
      '/admin/machines',
      '/admin/cost-rates',
      '/admin/gps',
      '/admin/farm',
      '/admin/farm/guidance',
      '/admin/farm/server',
      '/admin/farm/cadastre',
      '/admin/farm/assistant',
      '/admin/research',
      '/admin/alert-subtypes',
      '/admin/land',
      '/admin/land/parcels/new',
      '/admin/land/parcels/p1',
      '/admin/land/lessors/new',
      '/admin/land/lessors/l1/edit',
      '/admin/land/leases/new',
      '/admin/land/leases/l1',
      '/admin/land/swaps/new',
      '/admin/land/agreements/a1',
      '/reports/benchmark',
    ]) {
      expect(configuration.findMatch(Uri.parse(path)).isError, isFalse, reason: path);
    }
  });

  testWidgets('the farm manager finds GPS only behind "Erweitert", the last entry', (tester) async {
    final container = await open(tester, '/settings', size: const Size(430, 2000));
    expect(find.text('GPS-Einstellungen'), findsNothing);
    final last = tester.getTopLeft(find.text('Erweitert')).dy;
    for (final entry in ['Betriebsdaten', 'Module', 'Personen und Geräte', 'Stundensätze']) {
      expect(tester.getTopLeft(find.text(entry)).dy, lessThan(last), reason: entry);
    }

    await tester.tap(find.text('Erweitert'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Nur ändern, wenn Sie wissen'), findsOneWidget);
    await tester.tap(find.text('GPS-Einstellungen'));
    await tester.pumpAndSettle();
    expect(find.byType(GpsSettingsScreen), findsOneWidget);
    expect(at(container), '/admin/gps');
  });

  testWidgets('workers find their own settings and none of the farm', (tester) async {
    for (final role in [Role.seasonal, Role.staff]) {
      final container = await open(tester, '/settings', role: role);
      expect(find.text('Sprache'), findsOneWidget);
      expect(find.text('Schläge nach Gewanne benennen'), findsOneWidget);
      expect(find.text('Karten offline speichern'), findsOneWidget);
      expect(find.text('Abmelden'), findsOneWidget);
      expect(find.byType(AreaRow), findsNothing);
      // The router keeps them out as before, also of the new pages.
      final router = container.read(routerProvider);
      for (final path in ['/admin/advanced', '/admin/farm/modules', '/admin/gps', '/admin']) {
        final matches = await router.routeInformationParser.parseRouteInformationWithDependencies(
          RouteInformation(uri: Uri.parse(path)),
          tester.element(find.byType(SettingsScreen)),
        );
        expect(matches.uri.path, '/', reason: '$role $path');
      }
    }
  });

  testWidgets('a settings page opened by a link leads back to the settings', (tester) async {
    final container = await open(tester, '/admin/gps');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(at(container), '/admin/advanced');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(at(container), '/settings');
  });

  testWidgets('a wrong value far above the button stops saving', (tester) async {
    await open(tester, '/admin/gps', size: const Size(430, 500));
    await tester.enterText(find.widgetWithText(TextFormField, '40'), '');
    await tester.scrollUntilVisible(
      find.text('Speichern').last,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Speichern').last);
    await tester.pumpAndSettle();
    expect(api.puts, isEmpty);
  });

  testWidgets('defaults are only filled in; saving stores them and keeps the study', (
    tester,
  ) async {
    await open(tester, '/admin/gps', size: const Size(430, 2000));
    expect(find.widgetWithText(TextFormField, '40'), findsOneWidget);
    expect(find.textContaining('Vorgabe: 15'), findsNWidgets(2));

    await tester.tap(find.text('Vorgaben eintragen'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextFormField, '40'), findsNothing);
    expect(api.puts, isEmpty, reason: 'nothing is stored before saving');

    await tester.tap(find.text('Speichern').last);
    await tester.pumpAndSettle();
    expect(api.puts['/api/v1/admin/settings/gps'], {
      'version': 4,
      'params': {
        'max_accuracy_m': 15.0,
        'buffer_m': 3.0,
        'enter_points': 3,
        'enter_dwell_s': 15,
        'exit_after_s': 30,
        'interval_s': 5,
        'distance_m': 3,
        'study': true,
      },
    });
  });

  testWidgets('settings lay out with large text on phone, tablet and desktop', (tester) async {
    for (final size in [const Size(360, 740), const Size(1024, 768), const Size(1366, 850)]) {
      for (final path in ['/settings', '/more', '/admin/advanced', '/admin/gps']) {
        await open(tester, path, size: size, textScale: 1.6);
        expect(tester.takeException(), isNull, reason: '$path $size');
      }
    }
  });

  testWidgets('the main action has its text next to the sidebar, a plus on phones', (tester) async {
    Future<void> pump(double width) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: AppPage(
            title: 'Arbeit',
            actions: [AddAction(tooltip: 'Aufgabe anlegen', onPressed: () {})],
            body: const SizedBox(),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await pump(1366);
    expect(find.widgetWithText(FilledButton, 'Aufgabe anlegen'), findsOneWidget);
    await pump(430);
    expect(find.text('Aufgabe anlegen'), findsNothing);
    expect(find.byTooltip('Aufgabe anlegen'), findsOneWidget);
  });
}
