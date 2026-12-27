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
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/l10n/gen/app_localizations_de.dart';
import 'package:schlagkartei/products/product.dart';
import 'package:schlagkartei/stock/material_need.dart';
import 'package:schlagkartei/sync/server_features.dart';
import 'package:schlagkartei/ui/alerts/alert_edit_screen.dart';
import 'package:schlagkartei/ui/fertilising/fert_need_screen.dart';
import 'package:schlagkartei/ui/fertilising/fert_plan_screen.dart';
import 'package:schlagkartei/ui/fertilising/fert_record_screen.dart';
import 'package:schlagkartei/ui/fertilising/fert_settings_screens.dart';
import 'package:schlagkartei/ui/land/land_forms.dart';
import 'package:schlagkartei/ui/machines/defect_edit_screen.dart';
import 'package:schlagkartei/ui/plots/plot_edit_screens.dart';
import 'package:schlagkartei/ui/products/product_detail_screen.dart';
import 'package:schlagkartei/ui/products/product_prices.dart';
import 'package:schlagkartei/ui/products/products_screen.dart';
import 'package:schlagkartei/ui/reports/cost_rates_screen.dart';
import 'package:schlagkartei/ui/reports/reports_screen.dart';
import 'package:schlagkartei/ui/spray/product_picker.dart';
import 'package:schlagkartei/ui/spray/spray_application_edit_screen.dart';
import 'package:schlagkartei/ui/spray/spray_plan_edit_screen.dart';
import 'package:schlagkartei/ui/spray/spray_texts.dart';
import 'package:schlagkartei/ui/spray/treatment_item_card.dart';
import 'package:schlagkartei/ui/stock/material_need_view.dart';
import 'package:schlagkartei/ui/tasks/task_edit_screen.dart';
import 'package:schlagkartei/ui/tasks/tasks_screen.dart';
import 'package:schlagkartei/ui/theme.dart';
import 'package:schlagkartei/ui/widgets/discard_guard.dart';
import 'package:schlagkartei/ui/widgets/form_parts.dart';
import 'package:schlagkartei/ui/work/work_session_edit_screen.dart';

/// Forms against a small farm server in memory: adding a product while planning and
/// the table "needed, in stock, to buy" (ADR-110).
class _FarmServer {
  var offline = false;
  var stockModule = true;
  final requests = <(String, String, Object?)>[];
  final prices = <Map<String, Object?>>[];
  var pricesFail = false;
  final stock = <String, double>{'sulphur': 3};
  final tasks = <Map<String, Object?>>[];

  static Map<String, Object?> product(
    String id,
    String name,
    String kind, {
    String unit = 'kg',
    double? package,
    String? registration,
  }) => {
    'id': id,
    'kind': kind,
    'name': name,
    'unit': unit,
    'source': 'manual',
    'registration_number': registration,
    'package_size': package,
    'version': 1,
    'active': true,
  };

  late final products = <Map<String, Object?>>[
    product('sulphur', 'Netzschwefel', 'ppp', package: 5, registration: '1'),
    product('kas', 'KAS', 'fertilizer'),
  ];

  static Map<String, Object?> fertiliser(String id, String name, {String unit = 'kg'}) => {
    'id': id,
    'name': name,
    'n_per_dt': 27,
    'n_effect_pct': 100,
    'p2o5_per_dt': 0,
    'k2o_per_dt': 0,
    'solid_organic': false,
    'unit': unit,
    'package_size': null,
    'density_kg_per_l': null,
    'active': true,
    'version': 1,
  };

  late final fertilisers = <Map<String, Object?>>[fertiliser('kas', 'KAS')];

  static Map<String, Object?> _plot(String id, String name, double m2) => {
    'id': id,
    'name': name,
    'kind': 'vineyard',
    // Without an outline the plot picker shows only its list.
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

  Map<String, Object?> _fertPlan(String id, List<String> recorded) => {
    'id': id,
    'planned_date': '2026-04-10',
    'plot_ids': ['p1', 'p2'],
    'product_id': 'kas',
    'product_name': 'KAS',
    'amount_kg_per_ha': 100,
    'status': 'released',
    'version': 1,
    'total_kg': 300,
    'plots': [
      for (final p in ['p1', 'p2'])
        {
          'plot_id': p,
          'plot_name': p,
          'area_m2': 1,
          'amount_kg': 1,
          'applied': <String, Object?>{},
          'planned': <String, Object?>{},
          'recorded': recorded.contains(p),
        },
    ],
  };

  Object? _answer(String method, String path, Object? body) {
    switch ((method, path)) {
      case ('POST', '/api/v1/auth/refresh'):
        return {'access_token': 'a', 'expires_in': 3600, 'refresh_token': 'r'};
      case ('GET', '/api/v1/settings/modules'):
        return {
          'spray': true,
          'stock': stockModule,
          'fertilising': true,
          'costs': true,
          'version': 1,
        };
      case ('GET', '/api/v1/admin/plots'):
        return [_plot('p1', 'Kirchberg', 20000), _plot('p2', 'Sonnenhang', 10000)];
      case ('GET', '/api/v1/admin/products'):
        return products;
      case ('POST', '/api/v1/admin/products'):
        final created = {...product('new', 'x', 'other'), ...(body! as Map<String, dynamic>)};
        products.add(created);
        return created;
      case ('POST', '/api/v1/admin/products/from-bvl'):
        final created = product('bvl', 'Vivando', 'ppp', unit: 'l', registration: '025984-00');
        products.add(created);
        return created;
      case ('GET', '/api/v1/admin/bvl/status'):
        return {'data_as_of': '2026-12-01', 'synced_at': '2026-12-01T00:00:00Z', 'products': 1};
      case ('GET', '/api/v1/admin/bvl/products') || ('GET', '/api/v1/admin/bvl/products/025984-00'):
        final p = {
          'registration_number': '025984-00',
          'name': 'Vivando',
          'status': 'authorized',
          'farm_use_count': 1,
        };
        return path.endsWith('products') ? [p] : p;
      case ('GET', '/api/v1/tasks'):
        return tasks;
      case ('GET', '/api/v1/work-types'):
        return [
          {
            'id': 'fert',
            'key': 'fertilising',
            'name_l10n': {'de': 'Düngung'},
            'category': 'machine',
            'counts_area': true,
            'active': true,
            'version': 1,
          },
        ];
      case ('GET', '/api/v1/admin/stock'):
        return [
          for (final e in stock.entries) {'product_id': e.key, 'quantity': e.value},
        ];
      case ('GET', '/api/v1/admin/spray-plans'):
        // An open plan: 1 kg/ha on 3 ha, Kirchberg (2 ha) is treated already.
        return [
          {
            'id': 'plan-1',
            'planned_date': '2026-06-02',
            'plot_ids': ['p1', 'p2'],
            'treated_share_pct': 100,
            'water_l_per_ha': 400,
            'tank_volume_l': 1000,
            'status': 'released',
            'version': 1,
            'items': [
              {'product_id': 'sulphur', 'dose_per_ha': 1, 'position': 0},
            ],
          },
        ];
      case ('GET', '/api/v1/admin/spray-applications'):
        return [
          {
            'id': 'a1',
            'plan_id': 'plan-1',
            'applicator_user_id': 'u',
            'started_at': '2026-06-02T06:00:00Z',
            'bbch_stage': '61',
            'created_by': 'u',
            'is_reversal': false,
            'plots': [
              {'id': 'ap', 'plot_id': 'p1', 'treated_area_m2': 20000, 'crop_eppo_code': 'VITVI'},
            ],
            'items': [
              {'id': 'ai', 'product_id': 'sulphur', 'dose_per_ha': 1, 'total_quantity': 2},
            ],
          },
        ];
      case ('GET', '/api/v1/admin/fertilising/fertilisers'):
        return fertilisers;
      case ('GET', '/api/v1/admin/fertilising/catalog'):
        return {
          'needs': <String, Object?>{},
          'fertilisers': [
            {'name': 'KAS', 'n_per_dt': 27},
            {'name': 'Harnstoff', 'n_per_dt': 46},
          ],
        };
      case ('POST', '/api/v1/admin/fertilising/fertilisers/from-catalog'):
        final f = fertiliser('urea', 'Harnstoff');
        fertilisers.add(f);
        return [f];
      case ('POST', '/api/v1/admin/fertilising/fertilisers'):
        final f = {...fertiliser('uan', 'AHL'), ...(body! as Map<String, dynamic>)};
        fertilisers.add(f);
        return f;
      case ('GET', '/api/v1/admin/fertilising/plans'):
        return [
          _fertPlan('fp1', const ['p1']),
        ];
      case ('GET', '/api/v1/admin/product-prices'):
        return prices;
      case ('POST', '/api/v1/admin/product-prices'):
        prices.add({'id': 'pr1', 'version': 1, ...(body! as Map<String, dynamic>)});
        return prices.last;
      case ('GET', _):
        return const <Object?>[];
      default:
        return null;
    }
  }

  http.Client get client => MockClient((request) async {
    if (offline || (pricesFail && request.url.path.endsWith('product-prices'))) {
      throw http.ClientException('offline');
    }
    final body = request.body.isEmpty ? null : jsonDecode(request.body);
    requests.add((request.method, request.url.path, body));
    final answer = _answer(request.method, request.url.path, body);
    return http.Response(
      jsonEncode(answer),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  });
}

void main() {
  final l10n = AppLocalizationsDe();
  late _FarmServer server;

  setUp(() => server = _FarmServer());

  Future<void> open(
    WidgetTester tester,
    Widget screen, {
    Role role = Role.admin,
    // A server before ADR-124 has open plans.
    bool plans = false,
  }) async {
    tester.view.physicalSize = const Size(900, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final session = Session(
      server: Uri.parse('https://hof.invalid'),
      deviceId: 'd',
      user: SessionUser(id: 'u', displayName: 'Anna', role: role, language: 'de'),
    );
    final tokens = SecureTokenStore(MemorySecretStorage(), legacyId);
    final services = await http.runWithClient(
      () => AppServices.create(
        profileId: legacyId,
        session: session,
        tokens: tokens,
        onRevoked: () async {},
        accessToken: 'a',
        expiresIn: 3600,
        remoteOnly: true,
      ),
      () => server.client,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          servicesProvider.overrideWithValue(services),
          if (plans)
            serverFeaturesProvider.overrideWith((ref) => Stream.value({ServerFeature.doneTasks})),
        ],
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

  Future<void> choosePlots(WidgetTester tester, List<String> names) async {
    await tester.tap(find.text(l10n.sprayPlotsChoose));
    await tester.pumpAndSettle();
    for (final name in names) {
      await tester.tap(find.text(name).last);
      await tester.pumpAndSettle();
    }
    await tester.tap(find.textContaining('Fertig ('));
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  testWidgets('a spray plan shows live what is needed, in stock and to buy', (tester) async {
    await open(tester, const SprayPlanEditScreen(), plans: true);
    expect(find.text(l10n.needTitle), findsNothing);
    await choosePlots(tester, ['Kirchberg']);
    await tester.tap(find.text(l10n.sprayProductAdd));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Netzschwefel'));
    await tester.pumpAndSettle();
    await tester.enterText(field(l10n.sprayDose('kg')), '4');
    await tester.pumpAndSettle();

    // 4 kg/ha on 2 ha; the open plan needs 1 kg for the plot not yet treated.
    expect(find.text(l10n.needTitle), findsOneWidget);
    expect(find.text('8 kg'), findsOneWidget);
    expect(find.text('3 kg'), findsOneWidget);
    expect(find.text('1 kg'), findsOneWidget);
    expect(find.text('6 kg (2 × 5 kg)'), findsOneWidget);
    // The table replaces the shortage warning.
    expect(find.textContaining('im Lager 3 kg'), findsNothing);
    await tester.enterText(field(l10n.sprayDose('kg')), '1');
    await tester.pumpAndSettle();
    expect(find.text(l10n.needEnough), findsOneWidget);
  });

  testWidgets('a product made by hand while planning is chosen, the entries stay', (tester) async {
    await open(tester, const SprayPlanEditScreen());
    await choosePlots(tester, ['Kirchberg']);
    await tester.enterText(field(l10n.sprayWater), '321');
    await tester.tap(find.text(l10n.sprayProductAdd));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.productAddNew));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.productAddManual));
    await tester.pumpAndSettle();
    await tester.enterText(field(l10n.productName), 'Haftmittel');
    await tester.tap(find.text(l10n.save).last);
    await tester.pumpAndSettle();

    expect(find.byType(ProductPickerDialog), findsNothing);
    expect(find.text('Haftmittel'), findsWidgets);
    expect(field(l10n.sprayDose('kg')), findsOneWidget);
    expect(find.text('321'), findsOneWidget);
    expect(find.text('Kirchberg'), findsWidgets);
    // It counts in the table right away, with nothing in stock.
    await tester.enterText(field(l10n.sprayDose('kg')), '1');
    await tester.pumpAndSettle();
    expect(find.text('0 kg'), findsOneWidget);
  });

  testWidgets('a product from the BVL search comes back to the application', (tester) async {
    await open(tester, const SprayApplicationEditScreen());
    await tester.ensureVisible(find.text(l10n.formMore));
    await tester.tap(find.text(l10n.formMore));
    await tester.pumpAndSettle();
    await tester.enterText(field(l10n.applTarget), 'Oidium');
    await tester.ensureVisible(find.text(l10n.sprayProductAdd));
    await tester.tap(find.text(l10n.sprayProductAdd));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.productAddNew));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.productAddFromBvl));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'viva');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vivando'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.bvlAdd));
    await tester.pumpAndSettle();

    expect(find.text(l10n.applAdd), findsOneWidget);
    expect(find.text('Vivando · 025984-00'), findsOneWidget);
    expect(find.text('Oidium'), findsOneWidget);
  });

  testWidgets('offline says why nothing can be added', (tester) async {
    await open(tester, const SprayPlanEditScreen());
    await tester.tap(find.text(l10n.sprayProductAdd));
    await tester.pumpAndSettle();
    server.offline = true;
    await tester.tap(find.text(l10n.productAddNew));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.productAddManual));
    await tester.pumpAndSettle();
    expect(find.text(l10n.productAddOffline), findsOneWidget);
    expect(find.text('Netzschwefel'), findsOneWidget);
  });

  testWidgets('staff cannot add products', (tester) async {
    await open(
      tester,
      const Scaffold(body: ProductPickerDialog(products: [])),
      role: Role.staff,
    );
    expect(find.text(l10n.productsEmpty), findsOneWidget);
    expect(find.text(l10n.productAddNew), findsNothing);
  });

  testWidgets('a fertiliser of the RLP list is added and chosen in the plan', (tester) async {
    await open(tester, const FertPlanScreen());
    await tester.enterText(field(l10n.fertAmountPerHa), '100');
    await choosePlots(tester, ['Kirchberg']);
    await tester.tap(find.text(l10n.productAddNew));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.fertFromCatalog));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Harnstoff'));
    await tester.pumpAndSettle();

    expect(find.text('Harnstoff'), findsWidgets);
    expect(find.text('100'), findsOneWidget);
    // 100 kg/ha on 2 ha, none in stock: all of it to buy.
    expect(find.text(l10n.needTitle), findsOneWidget);
    expect(find.text('200 kg'), findsNWidgets(2));
    expect(find.text('0 kg'), findsOneWidget);
  });

  testWidgets('an own liquid fertiliser without a density says so in the record', (tester) async {
    await open(tester, const FertRecordScreen());
    await tester.enterText(field(l10n.fertAmountPerHa), '100');
    await tester.tap(find.text(l10n.productAddNew));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.fertFertiliserAdd));
    await tester.pumpAndSettle();
    await tester.enterText(field(l10n.fertName), 'AHL');
    await tester.enterText(field(l10n.fertN), '28');
    await tester.tap(find.text('l'));
    await tester.pumpAndSettle();
    expect(field(l10n.productDensity), findsOneWidget);
    await tester.tap(find.text(l10n.save).last);
    await tester.pumpAndSettle();

    final (_, _, body) = server.requests.singleWhere(
      (r) => r.$1 == 'POST' && r.$2.endsWith('/fertilisers'),
    );
    expect((body! as Map<String, dynamic>)['unit'], 'l');
    expect(find.text('AHL'), findsWidgets);
    expect(find.text('100'), findsOneWidget);
    expect(find.text(l10n.productDensityMissing), findsOneWidget);
  });

  testWidgets('a saved fertiliser plan counts only plots without a record', (tester) async {
    server.stock['kas'] = 30;
    await open(tester, const Scaffold(body: SavedPlanNeedCard(planId: 'fp1')), plans: true);
    // 100 kg/ha on the one hectare left.
    expect(find.text('100 kg'), findsOneWidget);
    expect(find.text('30 kg'), findsOneWidget);
    expect(find.text('70 kg'), findsOneWidget);
    // The plan itself is no "other" plan.
    expect(find.text(l10n.needOthers), findsNothing);
  });

  testWidgets('a task with materials counts instead of the plans (ADR-124)', (tester) async {
    server.stock['kas'] = 30;
    server.tasks.add({
      'id': 't1',
      'work_type_id': 'fert',
      'plot_ids': ['p1', 'p2'],
      'fertiliser_plan_id': 'fp1',
      'materials': [
        {'product_id': 'kas', 'amount_per_ha': 50, 'use_ids': <String>[]},
      ],
      'released': false,
      'version': 1,
    });
    await open(tester, const Scaffold(body: SavedPlanNeedCard(planId: 't1')));
    // 50 kg/ha on the hectare its plan has no record for.
    expect(find.text('50 kg'), findsOneWidget);
    expect(find.text('20 kg'), findsOneWidget);
    expect(find.text(l10n.needOthers), findsNothing);
  });

  testWidgets('no stock figures without the module or for others in the browser', (tester) async {
    const card = Scaffold(
      body: MaterialNeedCard(
        need: PlanNeed(quantities: {'x': 7}),
        products: {
          'x': ProductInfo(
            id: 'x',
            kind: ProductKind.ppp,
            name: 'X',
            unit: ProductUnit.kg,
            isFromBvl: false,
            version: 1,
            active: true,
          ),
        },
      ),
    );
    server.stockModule = false;
    await open(tester, card);
    expect(find.text('7 kg'), findsOneWidget);
    expect(find.text(l10n.needStock), findsNothing);
    expect(find.text(l10n.needToBuy), findsNothing);

    server.stockModule = true;
    await tester.pumpWidget(const SizedBox());
    await open(tester, card, role: Role.staff);
    expect(find.text('7 kg'), findsOneWidget);
    expect(find.text(l10n.needStock), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await open(tester, card, role: Role.seasonal);
    expect(find.text('7 kg'), findsNothing);
  });

  testWidgets('the table fits a small phone with large text', (tester) async {
    server.stock['kas'] = 30;
    await open(
      tester,
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.6)),
        child: Scaffold(
          body: ListView(children: const [SavedPlanNeedCard(planId: 'fp1')]),
        ),
      ),
      plans: true,
    );
    tester.view.physicalSize = const Size(320, 568);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('70 kg'), findsOneWidget);
  });

  testWidgets('a fixed price is added with its first day', (tester) async {
    await open(
      tester,
      Scaffold(
        body: ListView(
          children: [
            ProductPricesSection(
              product: ProductInfo.fromJson({..._FarmServer.product('kas', 'KAS', 'fertilizer')}),
            ),
          ],
        ),
      ),
    );
    expect(find.text(l10n.priceNone), findsOneWidget);
    await tester.tap(find.text(l10n.priceAdd));
    await tester.pumpAndSettle();
    await tester.enterText(field(l10n.priceLabel('kg')), '0,004');
    await tester.tap(find.text(l10n.save));
    await tester.pumpAndSettle();
    expect(server.prices.single['price'], 0.004);
    expect(server.prices.single['product_id'], 'kas');
    expect(find.text('0,004 €/kg'), findsOneWidget);
  });

  testWidgets('the list says which product lacks price or density; only for admin', (tester) async {
    server.products.add(_FarmServer.product('uan', 'AHL', 'fertilizer', unit: 'l'));
    server.prices.add({
      'id': 'x',
      'product_id': 'kas',
      'price': 0.36,
      'valid_from': '2026-01-01',
      'version': 1,
    });
    server.stock['kas'] = 30;
    Finder tile(String name) => find.widgetWithText(ListTile, name);
    Finder inTile(String name, String text) =>
        find.descendant(of: tile(name), matching: find.textContaining(text, findRichText: true));
    await open(tester, const ProductsScreen());
    expect(inTile('KAS', '30 kg im Lager · 0,36 €/kg'), findsOneWidget);
    expect(inTile('KAS', l10n.priceMissing), findsNothing);
    expect(inTile('AHL', '${l10n.priceMissing} · ${l10n.productDensityShort}'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await open(tester, const ProductsScreen(), role: Role.staff);
    expect(find.textContaining(l10n.priceMissing), findsNothing);
    expect(find.textContaining('€/kg', findRichText: true), findsNothing);
  });

  testWidgets('a missing price and density are entered from the product page', (tester) async {
    server.products.add(_FarmServer.product('uan', 'AHL', 'fertilizer', unit: 'l'));
    await open(tester, const ProductDetailScreen(productId: 'uan'));
    expect(find.text(l10n.priceMissingHint), findsOneWidget);
    await tester.tap(find.text(l10n.productDensityEnter));
    await tester.pumpAndSettle();
    expect(field(l10n.productDensity), findsOneWidget);
    await tester.tap(find.text(l10n.cancel));
    await tester.pumpAndSettle();

    await tester.tap(find.text(l10n.priceAdd).first);
    await tester.pumpAndSettle();
    await tester.enterText(field(l10n.priceLabel('l')), '0,40');
    await tester.tap(find.text(l10n.save));
    await tester.pumpAndSettle();
    expect(server.prices.single['product_id'], 'uan');
    expect(find.text(l10n.priceMissingHint), findsNothing);
  });

  testWidgets('without the prices of the server nothing is called missing', (tester) async {
    server.pricesFail = true;
    await open(tester, const ProductsScreen());
    expect(find.text('KAS'), findsOneWidget);
    expect(find.textContaining(l10n.priceMissing), findsNothing);
  });

  testWidgets('warnings stand in the card of the product, between amount and rules', (
    tester,
  ) async {
    server.stock['sulphur'] = 1;
    await open(tester, const SprayApplicationEditScreen());
    await choosePlots(tester, ['Kirchberg']);
    await tester.ensureVisible(find.text(l10n.sprayProductAdd));
    await tester.tap(find.text(l10n.sprayProductAdd));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Netzschwefel'));
    await tester.pumpAndSettle();
    await tester.enterText(field(l10n.sprayDose('kg')), '4');
    await tester.pumpAndSettle();
    final warning = find.descendant(
      of: find.byType(TreatmentItemCard),
      matching: find.byType(WarningsView),
    );
    expect(warning, findsOneWidget);
    expect(find.byType(WarningsView), findsOneWidget);
    expect(find.ancestor(of: warning, matching: find.byType(MoreFields)), findsNothing);
    expect(
      tester.getTopLeft(warning).dy,
      greaterThan(tester.getTopLeft(field(l10n.applTotal('kg'))).dy),
    );
    // Required fields are never in the fold.
    for (final required in [
      field(l10n.applBbch),
      find.text(l10n.applStart),
      find.text(l10n.applApplicator),
    ]) {
      expect(required, findsOneWidget);
      expect(find.ancestor(of: required, matching: find.byType(MoreFields)), findsNothing);
    }

    // The stage, now far below, is asked for and nothing is stored.
    await tester.tap(find.text(l10n.save).first);
    await tester.pumpAndSettle();
    expect(find.text(l10n.applBbchInvalid).hitTestable(), findsOneWidget);
    expect(server.requests.where((r) => r.$2.contains('sync')), isEmpty);
  });

  testWidgets('leaving a form with input asks first, an untouched one closes', (tester) async {
    await open(tester, const SprayPlanEditScreen());
    DiscardGuard guard() => tester.widget<DiscardGuard>(find.byType(DiscardGuard));
    expect(guard().dirty, isFalse);
    await tester.enterText(field(l10n.sprayWater), '400');
    await tester.pumpAndSettle();
    expect(guard().dirty, isTrue);
  });

  testWidgets('the forms fit a narrow phone with large text', (tester) async {
    server.products.add(_FarmServer.product('uan', 'AHL', 'fertilizer', unit: 'l'));
    for (final screen in <Widget>[
      const SprayApplicationEditScreen(),
      const SprayPlanEditScreen(),
      const FertRecordScreen(),
      const FertPlanScreen(),
      const FertNeedScreen(season: 2027),
      const FertRulesScreen(),
      const TaskEditScreen(),
      const TaskEditScreen(prefill: TaskPrefill(done: true, workTypeKey: 'plant_protection')),
      const WorkSessionEditScreen(),
      const AlertEditScreen(),
      const DefectEditScreen(machineId: 'm1'),
      const PlotCreateScreen(),
      const LeaseFormScreen(),
      const LessorFormScreen(),
      const TasksScreen(),
      const ProductsScreen(),
      const ProductDetailScreen(productId: 'uan'),
      const ReportsScreen(),
      const CostRatesScreen(),
    ]) {
      for (final size in const [Size(360, 780), Size(1366, 850)]) {
        await open(
          tester,
          MediaQuery(
            data: MediaQueryData(size: size, textScaler: const TextScaler.linear(1.6)),
            child: screen,
          ),
        );
        tester.view.physicalSize = size;
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$screen $size');
        await tester.pumpWidget(const SizedBox());
      }
    }
  });
}
