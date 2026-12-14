import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/ui/admin/cadastre_screen.dart';
import 'package:schlagkartei/ui/admin/server_screen.dart';
import 'package:schlagkartei/ui/overview/setup_checklist.dart';

Map<String, dynamic> _json({bool hidden = false, bool allDone = false}) => {
  'hidden': hidden,
  'items': [
    {'key': 'farm', 'done': true, 'manual': false, 'count': null},
    {'key': 'plots', 'done': true, 'manual': false, 'count': 12},
    {'key': 'outlines', 'done': allDone, 'manual': false, 'count': allDone ? 0 : 3},
  ],
};

void main() {
  test('the checklist counts what is done', () {
    final list = SetupChecklist.fromJson(_json());
    expect(list.done, 2);
    expect(list.complete, isFalse);
    expect(SetupChecklist.fromJson(_json(allDone: true)).complete, isTrue);
    expect(setupStepRoute('backup'), '/admin/farm/server');
  });

  test('server state reads the helper report', () {
    final state = ServerState.fromJson({
      'installed': true,
      'available': true,
      'repository': 'sftp:u@h:/sk',
      'public_key': 'ssh-ed25519 AAA',
      'auto_update': true,
      'backup': {'configured': true, 'last_success': '2026-12-12T01:31:00Z', 'failing_since': null},
      'requests': {
        'r1': {'state': 'failed', 'message': 'nope'},
      },
      'emergency': null,
    });
    expect(state.available, isTrue);
    expect(state.lastSuccess, DateTime.utc(2026, 12, 12, 1, 31));
    expect(state.failingSince, isNull);
    expect(state.requests['r1']?.message, 'nope');
    expect(state.emergency, isNull);
  });

  test('a storage box target gives back its user', () {
    expect(
      storageBoxUser('sftp://u12345-sub1@u12345.your-storagebox.de:23//schlagkartei'),
      'u12345-sub1',
    );
    expect(storageBoxUser('sftp:u9@u9.your-storagebox.de:23//sk'), 'u9');
    expect(storageBoxUser('sftp:benutzer@nas.example.de:/sk'), isNull);
  });

  test('stored districts read the server list', () {
    final d = StoredDistrict.fromJson({
      'number': '5355',
      'name': 'Kapsweyer',
      'county': 'Südliche Weinstraße',
      'parcels': 1234,
      'imported_at': '2026-12-14T10:00:00Z',
    });
    expect((d.name, d.parcels), ('Kapsweyer', 1234));
    expect(d.importedAt, DateTime.utc(2026, 12, 14, 10));
  });

  Widget app(Map<String, dynamic> json, {required bool web}) => ProviderScope(
    overrides: [setupChecklistProvider.overrideWith((ref) async => SetupChecklist.fromJson(json))],
    child: MaterialApp.router(
      locale: const Locale('de'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => Scaffold(body: SetupChecklistCard(web: web)),
          ),
        ],
      ),
    ),
  );

  testWidgets('the web app lists the open steps', (tester) async {
    await tester.pumpWidget(app(_json(), web: true));
    await tester.pumpAndSettle();
    expect(find.text('Einrichtung: 2 von 3 erledigt'), findsOneWidget);
    expect(find.text('Umrisse prüfen: noch 3 Schläge'), findsOneWidget);
    expect(find.byType(Checkbox), findsNothing);
  });

  testWidgets('nothing when hidden, complete or on a phone', (tester) async {
    for (final (json, web) in [
      (_json(hidden: true), true),
      (_json(allDone: true), true),
      (_json(), false),
    ]) {
      await tester.pumpWidget(app(json, web: web));
      await tester.pumpAndSettle();
      expect(find.textContaining('Einrichtung:'), findsNothing);
    }
  });
}
