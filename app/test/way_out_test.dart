import 'dart:async';
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:schlagkartei/api/product_admin_api.dart';
import 'package:schlagkartei/app.dart';
import 'package:schlagkartei/assistant/assistant.dart';
import 'package:schlagkartei/auth/app_services.dart';
import 'package:schlagkartei/auth/auth_controller.dart';
import 'package:schlagkartei/auth/farm_profiles.dart';
import 'package:schlagkartei/auth/session.dart';
import 'package:schlagkartei/auth/token_store.dart';
import 'package:schlagkartei/farm/farm_type.dart';
import 'package:schlagkartei/farm/modules.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/plots/plot.dart';
import 'package:schlagkartei/plots/plot_description.dart';
import 'package:schlagkartei/products/product.dart';
import 'package:schlagkartei/ui/assistant/assistant_chat.dart';
import 'package:schlagkartei/ui/fertilising/fert_settings_screens.dart';
import 'package:schlagkartei/ui/plots/crop_picker.dart';
import 'package:schlagkartei/ui/plots/plot_admin_dialogs.dart';
import 'package:schlagkartei/ui/plots/plot_description_section.dart';
import 'package:schlagkartei/ui/plots/plot_picker_dialog.dart';
import 'package:schlagkartei/ui/plots/purpose_texts.dart';
import 'package:schlagkartei/ui/plots/variety_picker.dart';
import 'package:schlagkartei/ui/products/product_dialogs.dart';
import 'package:schlagkartei/ui/shell/app_shell.dart';
import 'package:schlagkartei/ui/spray/export_applications_picker.dart';
import 'package:schlagkartei/ui/spray/spray_plan_edit_screen.dart';
import 'package:schlagkartei/ui/text_input_dialog.dart';
import 'package:schlagkartei/ui/theme.dart';
import 'package:schlagkartei/ui/widgets/select_field.dart';
import 'package:schlagkartei/ui/widgets/sheet.dart';

final _session = Session(
  server: Uri.parse('https://hof.example'),
  deviceId: 'd',
  user: const SessionUser(id: 'u', displayName: 'Erika Muster', role: Role.admin, language: 'de'),
);

class _Auth extends AuthController {
  _Auth(this.services);

  final AppServices services;

  @override
  AuthState build() => SignedIn(services);
}

class _NoProducts extends Fake implements ProductAdminApi {}

final _products = [
  for (var i = 0; i < 30; i++)
    ProductInfo(
      id: '$i',
      kind: ProductKind.ppp,
      name: 'Mittel $i',
      unit: ProductUnit.l,
      isFromBvl: false,
      version: 1,
      active: true,
    ),
];

/// Every address of the app, with made-up ids.
Iterable<String> _paths(List<RouteBase> routes, [String parent = '']) sync* {
  for (final r in routes) {
    if (r is GoRoute) {
      final path = r.path.startsWith('/') || parent.isEmpty
          ? r.path
          : '${parent == '/' ? '' : parent}/${r.path}';
      yield path.replaceAll(RegExp(':[a-z]+'), 'x1');
      yield* _paths(r.routes, path);
    } else {
      yield* _paths(r.routes, parent);
    }
  }
}

/// Letters as wide as on the device; those of the test font are twice as wide.
Future<void> _loadFonts() async {
  final bytes = File('assets/fonts/Inter-Regular.ttf').readAsBytesSync();
  for (final family in ['Inter', 'CupertinoSystemText', 'CupertinoSystemDisplay']) {
    await (FontLoader(family)..addFont(Future.value(ByteData.sublistView(bytes)))).load();
  }
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('every page opened by its address on a phone can be left (ADR-121)', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // Nothing answers: every page shows its bar around an error or a spinner.
    final services = await http.runWithClient(
      () => AppServices.create(
        profileId: legacyId,
        session: _session,
        tokens: SecureTokenStore(MemorySecretStorage(), legacyId),
        onRevoked: () async {},
        accessToken: 'a',
        expiresIn: 3600,
        remoteOnly: true,
      ),
      () => MockClient((_) async => http.Response('{}', 500)),
    );
    final container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        authControllerProvider.overrideWith(() => _Auth(services)),
        servicesProvider.overrideWithValue(services),
        currentUserProvider.overrideWithValue(_session.user),
        farmTypeProvider.overrideWith((ref) => Stream.value(FarmType.all)),
        farmModulesProvider.overrideWith((ref) => Stream.value(const FarmModules(research: false))),
        assistantStatusProvider.overrideWith((ref) async => AssistantStatus.unavailable),
      ],
    );
    addTearDown(container.dispose);
    final router = container.read(routerProvider);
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
    const before = {'/splash', '/enroll', '/login', '/setup'};
    final paths = _paths(router.configuration.routes).where((p) => !before.contains(p)).toList();
    expect(paths.length, greaterThan(60));
    final stuck = <String>[];
    for (final path in paths) {
      router.go(path);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      final error = tester.takeException();
      final out = [
        find.byType(GlassTabBar),
        find.byType(BackButton),
        find.byType(CloseButton),
      ].any((f) => f.hitTestable().evaluate().isNotEmpty);
      if (!out) stuck.add('$path (${router.state.uri.path}) $error');
    }
    expect(stuck, isEmpty);
    await tester.pumpWidget(const SizedBox());
  });

  // Every sheet, dialog and full-screen picker that can be opened by itself; the
  // others are made of the same SheetForm, SheetList or AppAlert.
  final openers = <String, Future<Object?> Function(BuildContext)>{
    'choice': (c) => pickOption<int>(
      c,
      title: 'Arbeitsart',
      options: [for (var i = 0; i < 55; i++) SelectOption(i, 'Arbeit $i')],
    ),
    'variety': (c) => pickVariety(c, [
      for (var i = 0; i < 80; i++) VarietyOption(name: 'Sorte $i', isRed: i.isEven),
    ]),
    'crop': (c) => pickCrop(c, searchBvl: (_) async => const []),
    'purpose': (c) => pickPurpose(c, (code: 'ZEAMX', name: 'Mais', purpose: null)),
    'text': (c) => showTextInputDialog(c, title: 'Name', label: 'Name', confirmLabel: 'Speichern'),
    'new product': (c) => showManualProductDialog(c, _NoProducts()),
    'product picker': (c) =>
        showAppSheet<Object>(c, builder: (_) => ProductPickerDialog(products: _products)),
    'fertiliser catalogue': (c) =>
        showAppSheet<Object>(c, builder: (_) => const CatalogPicker(fertilisers: [], single: true)),
    'new fertiliser': (c) =>
        showAppSheet<Object>(c, builder: (_) => const FertiliserForm(fertiliser: null)),
    'crop of a season': (c) => showAppSheet<Object>(
      c,
      builder: (_) => AddCropForm(searchBvl: (_) async => const [], onSave: (_, _) async {}),
    ),
    'plot description': (c) => showAppSheet<Object>(
      c,
      builder: (_) => SeasonForm(
        kind: PlotKind.vineyard,
        season: 2027,
        initial: const SeasonValues(),
        ownTraining: const [],
        ownSoil: const [],
        onSave: (_, _) async {},
      ),
    ),
    'a form without actions': (c) =>
        showAppSheet<Object>(c, builder: (_) => const SheetForm(title: Text('Leer'))),
    'a form with "Done" only': (c) => showAppSheet<Object>(
      c,
      builder: (_) => SheetForm(
        title: const Text('Filter'),
        actions: [FilledButton(onPressed: () {}, child: const Text('Anzeigen'))],
      ),
    ),
    'a form whose own cancel is switched off': (c) => showAppSheet<Object>(
      c,
      builder: (_) => const SheetForm(
        title: Text('Speichert'),
        actions: [
          TextButton(onPressed: null, child: Text('Abbrechen')),
          FilledButton(onPressed: null, child: Text('Speichern')),
        ],
      ),
    ),
    'a very long title and action': (c) => showAppSheet<Object>(
      c,
      builder: (c) => SheetForm(
        title: const Text('Bodenbearbeitung für alle ausgewählten Schläge'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Abbrechen')),
          FilledButton(onPressed: () {}, child: const Text('Alle 123 übernehmen')),
        ],
      ),
    ),
    'plots': (c) => showPlotPicker(c, plots: const [], selected: const []),
    'applications to export': (c) => showExportApplicationsPicker(
      c,
      applications: const [],
      selected: const {},
      plots: const {},
      products: const {},
    ),
    'assistant': (c) => openAssistant(c, const {}),
    'day': (c) => pickDate(
      context: c,
      initialDate: DateTime(2026, 12, 27),
      firstDate: DateTime(2026),
      lastDate: DateTime(2027),
    ),
    'time': (c) => pickTime(context: c, initialTime: const TimeOfDay(hour: 7, minute: 0)),
    'period': (c) => pickDateRange(
      context: c,
      initial: DateTimeRange(start: DateTime(2026, 9, 20), end: DateTime(2026, 12, 20)),
      firstDate: DateTime(2026),
      lastDate: DateTime(2027),
    ),
  };
  const close = ['Abbrechen', 'Schließen', 'Zurück'];
  final ways = find.byWidgetPredicate(
    (w) => switch (w) {
      TextButton(child: Text(:final data)) => close.contains(data),
      CupertinoButton(child: Text(:final data)) => close.contains(data),
      IconButton(:final tooltip) => close.contains(tooltip),
      _ => false,
    },
  );

  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    for (final MapEntry(key: name, value: opener) in openers.entries) {
      testWidgets('${platform.name}: $name can be left without a choice', (tester) async {
        debugDefaultTargetPlatformOverride = platform;
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 1.6;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        late BuildContext context;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              servicesProvider.overrideWithValue(null),
              assistantStatusProvider.overrideWith((ref) async => AssistantStatus.unavailable),
            ],
            child: MaterialApp(
              theme: AppTheme.light(),
              locale: const Locale('de'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: Builder(
                  builder: (c) {
                    context = c;
                    return const SizedBox();
                  },
                ),
              ),
            ),
          ),
        );
        var typing = false;
        for (final keyboard in [0.0, 260.0]) {
          tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
          Object? result = 'open';
          unawaited(opener(context).then((r) => result = r));
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          if (keyboard == 0) typing = find.byType(EditableText).evaluate().isNotEmpty;
          expect(ways.hitTestable(), findsWidgets, reason: 'keyboard $keyboard');
          await tester.tap(ways.hitTestable().first);
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          expect(result, anyOf(isNull, isFalse), reason: 'keyboard $keyboard');
          expect(tester.takeException(), isNull, reason: 'keyboard $keyboard');
          // The keyboard opens only where something can be typed.
          if (!typing) break;
        }
        debugDefaultTargetPlatformOverride = null;
      });
    }
  }
}
