import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/auth/auth_controller.dart';
import 'package:schlagkartei/auth/session.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/ui/shell/app_shell.dart';
import 'package:schlagkartei/ui/shell/destinations.dart';
import 'package:schlagkartei/ui/theme.dart';

SessionUser _user(Role role) =>
    SessionUser(id: 'u1', displayName: 'Erika Muster', role: role, language: 'de');

Future<void> _pump(WidgetTester tester, Role role, Size size, String location) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [currentUserProvider.overrideWithValue(_user(role))],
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
}

void main() {
  test('at most five tabs; seasonal workers have neither plant protection nor admin pages', () {
    expect(tabsFor(Role.admin), [Area.plots, Area.work, Area.spray, Area.alerts, Area.more]);
    expect(tabsFor(Role.seasonal), [Area.plots, Area.work, Area.alerts, Area.more]);
    final seasonal = groupsFor(Role.seasonal, withTabs: true).expand((g) => g).toSet();
    expect(seasonal, {Area.plots, Area.work, Area.alerts, Area.machines, Area.probes});
    final staff = groupsFor(Role.staff, withTabs: false).expand((g) => g).toSet();
    expect(staff, {Area.machines, Area.probes});
  });

  test('every location belongs to its area', () {
    expect(Area.of('/'), Area.plots);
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
    expect(find.text('Spritzen'), findsOneWidget);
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
