import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/auth/auth_controller.dart';
import 'package:schlagkartei/auth/session.dart';
import 'package:schlagkartei/farm/farm_type.dart';
import 'package:schlagkartei/farm/modules.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/ui/admin/farm_setup_screen.dart';
import 'package:schlagkartei/ui/shell/app_shell.dart';
import 'package:schlagkartei/ui/shell/destinations.dart';
import 'package:schlagkartei/ui/theme.dart';

SessionUser _user(Role role) =>
    SessionUser(id: 'u1', displayName: 'Erika Muster', role: role, language: 'de');

Future<void> _pump(
  WidgetTester tester,
  Role role,
  Size size,
  String location, {
  FarmType farm = FarmType.all,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWithValue(_user(role)),
        farmTypeProvider.overrideWith((ref) => Stream.value(farm)),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('de'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: AppShell(
          location: location,
          child: const Scaffold(body: Text('Inhalt')),
        ),
      ),
    ),
  );
  // The farm type arrives with the next frame.
  await tester.pump();
}

void main() {
  test('at most five tabs; seasonal workers have neither plant protection nor admin pages', () {
    expect(tabsFor(Role.admin), [Area.overview, Area.plots, Area.work, Area.spray, Area.more]);
    expect(tabsFor(Role.seasonal), [Area.overview, Area.plots, Area.work, Area.alerts, Area.more]);
    final seasonal = groupsFor(Role.seasonal, withTabs: true).expand((g) => g).toSet();
    expect(seasonal, {
      Area.overview,
      Area.plots,
      Area.work,
      Area.alerts,
      Area.machines,
      Area.probes,
    });
    // Alerts move to "More" where plant protection takes their tab.
    final staff = groupsFor(Role.staff, withTabs: false).expand((g) => g).toSet();
    expect(staff, {Area.alerts, Area.machines, Area.probes});
  });

  test('leases show for the farm manager only where switched on (ADR-089)', () {
    bool land(Role role, FarmModules modules) =>
        groupsFor(role, withTabs: true, modules: modules).expand((g) => g).contains(Area.land);
    expect(land(Role.admin, FarmModules.defaults), isFalse);
    expect(land(Role.admin, const FarmModules(leases: true)), isTrue);
    expect(land(Role.staff, const FarmModules(leases: true)), isFalse);
    expect(Area.of('/admin/land/parcels/x'), Area.land);
  });

  test('fertilising shows for admin and staff where switched on (ADR-091)', () {
    bool shown(Role role, FarmModules modules) => groupsFor(
      role,
      withTabs: true,
      modules: modules,
    ).expand((g) => g).contains(Area.fertilising);
    expect(shown(Role.admin, FarmModules.defaults), isFalse);
    expect(shown(Role.admin, const FarmModules(fertilising: true)), isTrue);
    expect(shown(Role.staff, const FarmModules(fertilising: true)), isTrue);
    expect(shown(Role.seasonal, const FarmModules(fertilising: true)), isFalse);
    expect(Area.of('/fertilising/records/new'), Area.fertilising);
  });

  test('the data donation is offered to vineyards only', () {
    bool research(FarmType farm) => groupsFor(
      Role.admin,
      withTabs: true,
      farm: farm,
      modules: const FarmModules(research: true),
    ).expand((g) => g).contains(Area.research);
    expect(research(const FarmType(vineyard: false, arable: true)), isFalse);
  });

  test('switched-off modules leave tabs and menus (ADR-093)', () {
    Set<Area> areas(Role role, FarmModules modules) =>
        groupsFor(role, withTabs: true, modules: modules).expand((g) => g).toSet();
    const lean = FarmModules(spray: false, machines: false, alerts: false, gps: false);
    expect(tabsFor(Role.admin, modules: lean), [Area.overview, Area.plots, Area.work, Area.more]);
    final admin = areas(Role.admin, lean);
    expect(admin, containsAll([Area.products, Area.reports, Area.farm]));
    expect(
      admin.intersection({
        Area.spray,
        Area.machines,
        Area.alerts,
        Area.alertSubtypes,
        Area.gps,
        Area.costRates,
        Area.research,
      }),
      isEmpty,
    );
    // Without plant protection and stock, products are gone altogether.
    expect(areas(Role.admin, lean.copyWith({'stock': false})), isNot(contains(Area.products)));
    expect(Area.of('/products', modules: lean), Area.products);
    expect(Area.of('/products'), Area.spray);
    // Without plant protection alerts take the fourth tab again.
    expect(tabsFor(Role.admin, modules: const FarmModules(spray: false))[3], Area.alerts);
    // The defaults keep what every farm had.
    expect(areas(Role.admin, FarmModules.defaults), containsAll([Area.spray, Area.machines]));
    expect(areas(Role.admin, FarmModules.defaults), isNot(contains(Area.products)));
  });

  test('modules read from an older server keep costs; the comparison is on', () {
    final old = FarmModules.fromJson({'leases': true, 'fertilising': false, 'version': 3});
    expect(old.costs, isTrue);
    expect(old.research, isTrue);
    expect(FarmModules.defaults.research, isTrue);
    expect(old.spray, isTrue);
    final now = FarmModules.fromJson({'leases': false, 'spray': true, 'version': 4});
    expect(now.costs, isFalse);
    expect(now.copyWith({'gps': false}).version, 4);
  });

  testWidgets('a new installation first asks what the farm is used for', (tester) async {
    const unchosen = FarmType(vineyard: true, arable: true, chosen: false);
    await _pump(tester, Role.admin, const Size(1200, 800), '/', farm: unchosen);
    expect(find.byType(FarmSetupScreen), findsOneWidget);
    expect(find.byType(Sidebar), findsNothing);
    expect(find.text('Wofür nutzen Sie die Schlagkartei?'), findsOneWidget);

    // Other people are never asked.
    await _pump(tester, Role.staff, const Size(1200, 800), '/', farm: unchosen);
    expect(find.byType(FarmSetupScreen), findsNothing);
  });

  test('every location belongs to its area', () {
    expect(Area.of('/'), Area.plots);
    expect(Area.of('/overview'), Area.overview);
    expect(Area.of('/plots/abc/outline'), Area.plots);
    expect(Area.of('/live/start'), Area.work);
    expect(Area.of('/products/bvl'), Area.spray);
    expect(Area.of('/admin/machines'), Area.machines);
    expect(Area.of('/admin/users/u1'), Area.users);
    expect(Area.of('/admin/farm'), Area.farm);
    expect(Area.of('/alerts/new'), Area.alerts);
  });

  testWidgets('phones get the tab bar on the main lists only', (tester) async {
    await _pump(tester, Role.admin, const Size(400, 800), '/');
    expect(find.byType(GlassTabBar), findsOneWidget);
    expect(find.text('Pflanzenschutz'), findsOneWidget);
    expect(find.text('Mehr'), findsOneWidget);

    await _pump(tester, Role.admin, const Size(400, 800), '/plots/abc');
    expect(find.byType(GlassTabBar), findsNothing);
  });

  testWidgets('tablets and the web get the sidebar with every area', (tester) async {
    await _pump(tester, Role.admin, const Size(1200, 800), '/spray-plans');
    expect(find.byType(Sidebar), findsOneWidget);
    expect(find.byType(GlassTabBar), findsNothing);
    expect(find.text('Pflanzenschutz'), findsOneWidget);
    expect(find.text('Personen'), findsOneWidget);

    await _pump(tester, Role.seasonal, const Size(1200, 800), '/');
    expect(find.text('Personen'), findsNothing);
    expect(find.text('Maschinen'), findsOneWidget);
  });
}
