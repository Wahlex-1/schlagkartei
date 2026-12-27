import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:schlagkartei/assistant/prefill.dart';
import 'package:schlagkartei/auth/app_services.dart';
import 'package:schlagkartei/auth/auth_controller.dart';
import 'package:schlagkartei/auth/farm_profiles.dart';
import 'package:schlagkartei/auth/session.dart';
import 'package:schlagkartei/auth/token_store.dart';
import 'package:schlagkartei/core/season.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/l10n/gen/app_localizations_de.dart';
import 'package:schlagkartei/ui/products/product_texts.dart';
import 'package:schlagkartei/ui/spray/spray_application_edit_screen.dart';
import 'package:schlagkartei/ui/tasks/task_edit_screen.dart';
import 'package:schlagkartei/ui/theme.dart';
import 'package:schlagkartei/ui/widgets/select_field.dart';
import 'package:schlagkartei/ui/work/work_session_edit_screen.dart';

/// Crop choice, growth stage and authorised uses in the forms (ADR-111), against a
/// small farm server in memory.
class _Server {
  Object? saved;
  final season = seasonOf(berlinToday());
  Map<String, Object?>? task;

  /// Three maize fields and a product for silage maize only.
  var maize = false;

  /// The farm's machines and whether the module is on (ADR-120).
  var machines = <String>[];
  var machinesModule = true;

  Map<String, Object?> _plot(
    String id,
    String name, {
    String? code,
    String? crop,
    String? purpose,
  }) => {
    'id': id,
    'name': name,
    'kind': id.startsWith('v') ? 'vineyard' : 'arable',
    'geometry': {'type': 'MultiPolygon', 'coordinates': <Object?>[]},
    'area_m2_calc': 10000,
    'area_m2_official': 10000,
    'status': 'active',
    'valid_from': '2020-01-01',
    'geometry_needs_review': false,
    'version': 1,
    'parcels': <Object?>[],
    'crops': [
      if (code != null)
        {
          'id': 'c$id',
          'season': season,
          'crop_eppo_code': code,
          'crop_name': crop,
          'purpose': purpose,
          'version': 1,
          'active': true,
        },
    ],
  };

  Map<String, Object?> _product(String id, String name, List<Map<String, Object?>> uses) => {
    'id': id,
    'kind': 'ppp',
    'name': name,
    'unit': 'l',
    'source': 'bvl',
    'registration_number': '02461$id-00',
    'approval_status': 'authorized',
    'authorized_until': '2099-12-31',
    'uses': uses,
    'version': 1,
    'active': true,
  };

  Map<String, Object?> _use(
    String id,
    String pest,
    String from,
    String to,
    String crop, [
    (String, String)? purpose,
  ]) => {
    'id': id,
    'purposes': [
      if (purpose != null) {'code': purpose.$1, 'name': purpose.$2},
    ],
    'crops': [
      {'name': 'Getreide', 'excluded': false},
    ],
    'pests': [
      {'name': pest, 'excluded': false},
    ],
    'bbch_from': from,
    'bbch_to': to,
    'applications_max': 1,
    'doses': [
      {'amount': 1, 'unit': 'l/ha'},
    ],
    'restrictions': [
      {'code': 'NW605', 'text': 'Abstand', 'condition': true, 'distance_m': 5},
      {'code': 'NW263', 'text': 'Giftig', 'condition': false},
    ],
    'farm_crops': [crop],
  };

  Object? answer(String method, String path, Object? body) => switch ((method, path)) {
    ('POST', '/api/v1/auth/refresh') => {
      'access_token': 'a',
      'expires_in': 3600,
      'refresh_token': 'r',
    },
    ('GET', '/api/v1/settings/modules') => {
      'spray': true,
      'stock': false,
      'machines': machinesModule,
      'version': 1,
    },
    ('GET', '/api/v1/settings/farm-type') => {'vineyard': true, 'arable': true, 'version': 1},
    ('GET', '/api/v1/admin/plots') => [
      _plot('v1', 'Kirchberg'),
      _plot('a1', 'Langer Acker', code: 'TRZAW', crop: 'Winterweichweizen'),
      _plot('a2', 'Rübenacker', code: 'BEAVA', crop: 'Zuckerrübe'),
      _plot('a3', 'Leerer Acker'),
      if (maize) ...[
        _plot('m1', 'Maisfeld Silo', code: 'ZEAMX', crop: 'Silomais'),
        _plot('m2', 'Maisfeld Korn', code: 'ZEAMX', crop: 'Körnermais'),
        _plot('m3', 'Maisfeld offen', code: 'ZEAMX', crop: 'Mais'),
      ],
    ],
    ('GET', '/api/v1/admin/products') => [
      _product('1', 'Halmfest', [
        _use('u1', 'Mehltau', '13', '29', 'TRZAW'),
        _use('u2', 'Rost', '31', '69', 'TRZAW'),
      ]),
      if (maize)
        _product('4', 'Silosauber', [
          _use('u4', 'Hirse', '10', '39', 'ZEAMX', ('KO003', 'Silomais')),
        ]),
      _product('2', 'Rübenrein', [_use('u3', 'Unkraut', '10', '39', 'BEAVA')]),
      {
        'id': '3',
        'kind': 'ppp',
        'name': 'Eigenes',
        'unit': 'l',
        'source': 'manual',
        'registration_number': '1',
        'version': 1,
        'active': true,
      },
    ],
    ('GET', '/api/v1/tasks') => [?task],
    ('GET', '/api/v1/work-types') || ('GET', '/api/v1/admin/work-types') => [
      {
        'id': 'pp',
        'key': 'plant_protection',
        'name_l10n': {'de': 'Pflanzenschutz'},
        'category': 'machine',
        'counts_area': true,
        'active': true,
        'version': 1,
      },
    ],
    ('GET', '/api/v1/admin/machines') => [
      for (final name in machines) {'id': name, 'name': name, 'active': true, 'version': 1},
    ],
    ('POST', '/api/v1/admin/tasks') => saved = body,
    ('GET', _) => const <Object?>[],
    _ => null,
  };

  http.Client get client => MockClient((request) async {
    final body = request.body.isEmpty ? null : jsonDecode(request.body);
    return http.Response(
      jsonEncode(answer(request.method, request.url.path, body)),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  });
}

void main() {
  final l10n = AppLocalizationsDe();
  late _Server server;
  setUp(() => server = _Server());

  Future<void> open(WidgetTester tester, Widget screen) async {
    tester.view.physicalSize = const Size(900, 3200);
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
    await tester.pumpWidget(
      ProviderScope(
        overrides: [servicesProvider.overrideWithValue(services)],
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: screen,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Finder chip(String text) => find.widgetWithText(FilterChip, text);

  Future<void> choosePlot(WidgetTester tester, String name) async {
    final button = find.text(l10n.sprayPlotsChoose);
    await tap(tester, button.evaluate().isEmpty ? find.text(l10n.sprayPlots).last : button);
    await tap(tester, find.text(name).last);
    await tap(tester, find.textContaining('Fertig ('));
  }

  testWidgets('the choice narrows plots and products and drops nothing by itself', (tester) async {
    await open(tester, const SprayApplicationEditScreen());
    await tap(tester, find.text(l10n.farmTypeArable));
    // The crops the farm grows this season; the field without one is named.
    expect(chip('Winterweichweizen'), findsOneWidget);
    expect(chip('Zuckerrübe'), findsOneWidget);
    expect(find.text(l10n.treatNoCrop(server.season, 'Leerer Acker')), findsOneWidget);

    await tap(tester, chip('Winterweichweizen'));
    await tap(tester, find.text(l10n.sprayPlotsChoose));
    expect(find.text('Langer Acker'), findsOneWidget);
    expect(find.text('Rübenacker'), findsNothing);
    expect(find.text('Kirchberg'), findsNothing);
    await tap(tester, find.text('Langer Acker'));
    await tap(tester, find.textContaining('Fertig ('));

    await tap(tester, find.text(l10n.sprayProductAdd));
    expect(find.text('Halmfest'), findsOneWidget);
    expect(find.text('Rübenrein'), findsNothing);
    // An own product cannot be checked but stays selectable.
    expect(find.text('Eigenes'), findsOneWidget);
    expect(find.textContaining(l10n.pickUnknown), findsOneWidget);
    await tap(tester, find.text(l10n.pickFitting('Winterweichweizen')));
    expect(find.text('Rübenrein'), findsOneWidget);
    expect(find.textContaining(l10n.pickNone), findsOneWidget);
    await tap(tester, find.text('Halmfest'));

    await tap(tester, chip('Winterweichweizen'));
    await tap(tester, chip('Zuckerrübe'));
    expect(find.text(l10n.treatPlotMismatch('Langer Acker')), findsOneWidget);
    expect(find.text(l10n.treatProductMismatch('Halmfest')), findsOneWidget);
    expect(find.widgetWithText(CheckboxListTile, 'Langer Acker'), findsOneWidget);
    // The product stands above the plots; each notice removes only its own.
    await tap(tester, find.text(l10n.treatRemove).last);
    expect(find.text(l10n.treatProductMismatch('Halmfest')), findsOneWidget);
    expect(find.widgetWithText(CheckboxListTile, 'Langer Acker'), findsNothing);
  });

  testWidgets('a product for silage maize is not offered for grain maize', (tester) async {
    server.maize = true;
    await open(tester, const SprayApplicationEditScreen());
    await tap(tester, find.text(l10n.farmTypeArable));
    await tap(tester, chip('Körnermais'));
    await tap(tester, find.text(l10n.sprayProductAdd));
    expect(find.text('Silosauber'), findsNothing);
    await tap(tester, find.text(l10n.cancel));

    await tap(tester, chip('Körnermais'));
    await tap(tester, chip('Silomais'));
    await tap(tester, find.text(l10n.sprayProductAdd));
    expect(find.textContaining(l10n.pickUnknown), findsOneWidget);
    await tap(tester, find.text('Silosauber'));
    await choosePlot(tester, 'Maisfeld Silo');
    expect(find.textContaining('Zweck: Silomais'), findsOneWidget);
    expect(find.textContaining(l10n.uncheckedPurpose), findsNothing);

    // Field by field: not authorised, and not known.
    await tap(tester, chip('Silomais'));
    await choosePlot(tester, 'Maisfeld Korn');
    expect(
      find.text('• ${l10n.warnPurpose('Silosauber', 'Maisfeld Korn', 'Silomais')}'),
      findsOneWidget,
    );
    await choosePlot(tester, 'Maisfeld offen');
    expect(find.textContaining(l10n.uncheckedPurpose), findsOneWidget);
  });

  testWidgets('stage and use are chosen, checked and saved with the task', (tester) async {
    await open(tester, const TaskEditScreen(prefill: TaskPrefill(workTypeKey: 'plant_protection')));
    await choosePlot(tester, 'Langer Acker');
    await tap(tester, find.text(l10n.sprayProductAdd));
    await tap(tester, find.text('Halmfest'));
    // Two uses: their rules stand side by side.
    expect(find.text(l10n.rulesDiffer), findsOneWidget);
    expect(find.textContaining('Mehltau: BBCH 13 bis 29'), findsOneWidget);
    expect(find.textContaining(l10n.uncheckedStage), findsOneWidget);
    expect(find.text('NW605 · 5 m'), findsOneWidget);
    expect(find.text(l10n.rulesOther(1)), findsOneWidget);
    expect(find.text(l10n.rulesFooter), findsOneWidget);

    await tester.ensureVisible(find.text(l10n.formMore));
    await tap(tester, find.text(l10n.formMore));
    await tap(tester, find.byTooltip(l10n.bbchPick));
    await tap(tester, find.textContaining('3 · '));
    await tap(tester, find.text('2-Knoten-Stadium'));
    expect(find.text('2-Knoten-Stadium'), findsOneWidget);
    expect(find.text(l10n.warnDepends('Halmfest', 'BBCH').replaceFirst('', '• ')), findsOneWidget);

    await tap(tester, find.byType(SelectField<String>).last);
    await tap(tester, find.textContaining('Rost · ').last);
    expect(find.textContaining('Nicht für jeden Schaderreger'), findsNothing);

    await tester.enterText(find.widgetWithText(TextFormField, l10n.sprayWater), '300');
    await tester.enterText(find.widgetWithText(TextFormField, l10n.sprayTank), '1000');
    await tester.tap(find.text(l10n.save));
    await tester.pump();
    final saved = server.saved! as Map<String, dynamic>;
    final treatment = saved['treatment'] as Map<String, dynamic>;
    expect(treatment['bbch_stage'], '32');
    expect(treatment['plot_crops'], [
      {'plot_id': 'a1', 'season': server.season, 'crop_eppo_code': 'TRZAW'},
    ]);
    expect((saved['materials'] as List<dynamic>).single, {
      'product_id': '1',
      'amount_per_ha': 1.0,
      'use_ids': ['u2'],
    });
    await tester.pumpAndSettle();
    tester.takeException(); // Leaving the form needs the router.
  });

  testWidgets('application and task show the use planned; other stages stay possible', (
    tester,
  ) async {
    final today = berlinToday();
    server.task = {
      'id': 't',
      'work_type_id': 'pp',
      'due_date': today.toIso8601String().substring(0, 10),
      'plot_ids': ['a1'],
      'version': 1,
      'treatment': {
        'treated_share_pct': 100,
        'water_l_per_ha': 300,
        'tank_volume_l': 1000,
        'bbch_stage': '32',
        'plot_crops': [
          {'plot_id': 'a1', 'season': server.season, 'crop_eppo_code': 'HORVW'},
        ],
      },
      'materials': [
        {
          'product_id': '1',
          'amount_per_ha': 1,
          'use_ids': ['u2'],
        },
      ],
    };
    await open(tester, const SprayApplicationEditScreen(taskId: 't'));
    // The crop of the plot was changed after planning.
    expect(
      find.text(l10n.treatCropChanged('Langer Acker', 'Wintergerste', 'Winterweichweizen')),
      findsOneWidget,
    );
    final stage = find.widgetWithText(TextFormField, l10n.applBbch);
    // The planned stage is shown, the record needs its own.
    expect(tester.widget<TextFormField>(stage).controller!.text, isEmpty);
    await tester.enterText(stage, '25');
    await tester.pumpAndSettle();
    expect(find.textContaining('5 Bestockungstriebe'), findsOneWidget);
    expect(find.textContaining('außerhalb des zugelassenen Bereichs (31–69)'), findsOneWidget);
    await tester.enterText(stage, '38');
    await tester.pumpAndSettle();
    expect(find.text(l10n.bbchNotListed('38', 'Getreide')), findsOneWidget);
    expect(find.text(l10n.applBbchInvalid), findsNothing);

    await open(tester, const TaskEditScreen(taskId: 't'));
    expect(find.textContaining('BBCH 31 bis 69'), findsWidgets);
    expect(find.textContaining('BBCH 13 bis 29'), findsNothing);
  });

  testWidgets('an application asks for machine and implement, empty at first', (tester) async {
    server.machines = ['Schlepper', 'Tunnelsprühgerät'];
    await open(tester, const SprayApplicationEditScreen());
    expect(find.text(l10n.formWithWhat), findsOneWidget);
    expect(find.text(l10n.workMachineNone), findsNWidgets(2));
    await tap(tester, find.byType(MachineField).last);
    await tap(tester, find.text('Tunnelsprühgerät').last);
    expect(find.text('Tunnelsprühgerät'), findsOneWidget);
    expect(find.text(l10n.workMachineNone), findsOneWidget);
  });

  testWidgets('without machines or their module nothing is asked', (tester) async {
    await open(tester, const SprayApplicationEditScreen());
    expect(find.byType(MachineField), findsNothing);
    expect(find.text(l10n.applStageWeather), findsOneWidget);
  });

  testWidgets('with the module switched off nothing is asked', (tester) async {
    server
      ..machines = ['Schlepper']
      ..machinesModule = false;
    await open(tester, const SprayApplicationEditScreen());
    expect(find.byType(MachineField), findsNothing);
    expect(find.text(l10n.applStageWeather), findsOneWidget);
  });
}
