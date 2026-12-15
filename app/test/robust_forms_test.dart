import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:schlagkartei/api/api_exception.dart';
import 'package:schlagkartei/auth/auth_controller.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/l10n/gen/app_localizations_de.dart';
import 'package:schlagkartei/ui/messages.dart';
import 'package:schlagkartei/ui/plots/plot_fields_form.dart';
import 'package:schlagkartei/ui/products/bvl_search_screen.dart';
import 'package:schlagkartei/ui/theme.dart';
import 'package:schlagkartei/ui/widgets/discard_guard.dart';
import 'package:schlagkartei/ui/widgets/inset_group.dart';
import 'package:schlagkartei/ui/widgets/not_found_view.dart';

/// Findings of the app test of 15.12.2026: small phones with large text,
/// unknown links, half-filled forms, raw error codes.

Widget _app(Widget home, {double textScale = 1}) => MaterialApp(
  theme: AppTheme.light(),
  locale: const Locale('de'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
    child: child!,
  ),
  home: home,
);

void _smallPhone(WidgetTester tester) {
  tester.view.physicalSize = const Size(320, 568);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  final l10n = AppLocalizationsDe();

  testWidgets('a long value in a row does not break a small phone with large text', (tester) async {
    _smallPhone(tester);
    await tester.pumpWidget(
      _app(
        Scaffold(
          body: ListView(
            children: [
              InsetGroup(
                children: [
                  InsetRow(
                    icon: Icons.agriculture,
                    title: 'Betrieb',
                    value: 'Musterweingut GbR (Demo) mit einem sehr langen Namen',
                    onTap: () {},
                  ),
                ],
              ),
            ],
          ),
        ),
        textScale: 1.6,
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Betrieb'), findsOneWidget);
  });

  testWidgets('an unknown entry says so and leads back to the list', (tester) async {
    final router = GoRouter(
      initialLocation: '/plots/unknown',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('Liste')),
        ),
        GoRoute(
          path: '/plots/:id',
          builder: (_, _) => const Scaffold(body: NotFoundView(fallback: '/')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        locale: const Locale('de'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(l10n.entryNotFound), findsOneWidget);

    await tester.tap(find.text(l10n.entryNotFoundBack));
    await tester.pumpAndSettle();
    expect(find.text('Liste'), findsOneWidget);
  });

  group('leaving a form with input', () {
    Future<void> open(WidgetTester tester, {required bool dirty}) async {
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => DiscardGuard(
                      dirty: dirty,
                      child: Scaffold(appBar: AppBar(), body: const Text('Formular')),
                    ),
                  ),
                ),
                child: const Text('Öffnen'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Öffnen'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
    }

    testWidgets('asks first and stays on "keep editing"', (tester) async {
      await open(tester, dirty: true);
      expect(find.text(l10n.discardTitle), findsOneWidget);
      await tester.tap(find.text(l10n.discardKeep));
      await tester.pumpAndSettle();
      expect(find.text('Formular'), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.discardConfirm));
      await tester.pumpAndSettle();
      expect(find.text('Formular'), findsNothing);
    });

    testWidgets('an empty form closes without asking', (tester) async {
      await open(tester, dirty: false);
      expect(find.text(l10n.discardTitle), findsNothing);
      expect(find.text('Formular'), findsNothing);
    });
  });

  test('raw server codes are put into words', () {
    expect(errorText(l10n, const ApiException(422, 'http_422')), l10n.errorInvalidInput);
    expect(errorText(l10n, const ApiException(409, 'module_off')), l10n.errorModuleOff);
    expect(errorText(l10n, const ApiException(500, 'boom')), l10n.errorGeneric('boom'));
  });

  test('plot numbers follow the limits of the server', () {
    expect(plotNumberValid(PlotNumber.year, ''), isTrue);
    expect(plotNumberValid(PlotNumber.year, '1998'), isTrue);
    for (final bad in ['abc', '1e9', '1.5', '1850', '3000', ',']) {
      expect(plotNumberValid(PlotNumber.year, bad), isFalse, reason: bad);
    }
    expect(plotNumberValid(PlotNumber.rows, '42'), isTrue);
    for (final bad in ['0', '1e9', '1,5', '-3']) {
      expect(plotNumberValid(PlotNumber.rows, bad), isFalse, reason: bad);
    }
    expect(plotNumberValid(PlotNumber.spacing, '2,0'), isTrue);
    expect(plotNumberValid(PlotNumber.spacing, '1.2'), isTrue);
    for (final bad in ['0', '1e3', ',', '2,0 m']) {
      expect(plotNumberValid(PlotNumber.spacing, bad), isFalse, reason: bad);
    }
    expect(plotNumberValid(PlotNumber.azimuth, '359,5'), isTrue);
    expect(plotNumberValid(PlotNumber.azimuth, '360'), isFalse);
  });

  testWidgets('long errors wrap instead of ending in "…"', (tester) async {
    await tester.pumpWidget(
      _app(
        const Scaffold(
          body: SizedBox(
            width: 140,
            child: TextField(
              decoration: InputDecoration(
                errorText: 'Bitte einen Punkt auf der Karte oder einen Wingert wählen.',
              ),
            ),
          ),
        ),
      ),
    );
    final error = tester.widget<Text>(
      find.text('Bitte einen Punkt auf der Karte oder einen Wingert wählen.'),
    );
    expect(error.maxLines, greaterThan(1));
  });

  testWidgets('the BVL search fits above an open keyboard on a small phone', (tester) async {
    // 568 pt high, of which the keyboard takes 380.
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = const FakeViewPadding(bottom: 380);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [servicesProvider.overrideWithValue(null)],
        child: _app(const BvlSearchScreen(), textScale: 1.3),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text(l10n.bvlNotLoaded), findsOneWidget);
  });
}
