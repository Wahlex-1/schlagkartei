import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/api/plot_admin_api.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/ui/plots/plot_fields_form.dart';
import 'package:schlagkartei/ui/plots/variety_picker.dart';

const _farm = [
  Variety(id: 'sb', name: 'Spätburgunder', isRed: true, active: true),
  Variety(id: 'rie', name: 'Riesling', isRed: false, active: true),
  Variety(id: 'alt', name: 'Optima', isRed: false, active: false),
];

const _catalogue = [
  CatalogueVariety(
    name: 'Blauer Spätburgunder',
    isRed: true,
    otherNames: ['Spätburgunder', 'Pinot Noir'],
    varietyId: 'sb',
  ),
  CatalogueVariety(
    name: 'Ruländer',
    isRed: false,
    otherNames: ['Grauer Burgunder', 'Grauburgunder', 'Pinot Gris', 'Pinot Grigio'],
  ),
  CatalogueVariety(
    name: 'Weißer Riesling',
    isRed: false,
    otherNames: ['Riesling'],
    varietyId: 'rie',
  ),
  CatalogueVariety(name: 'Souvignier Gris', isRed: false),
];

void main() {
  test("the farm's varieties come first, the known ones it lacks after", () {
    final options = varietyOptions(_farm, _catalogue);
    expect(
      [for (final o in options) (o.name, o.own)],
      [
        ('Riesling', true),
        ('Spätburgunder', true),
        ('Ruländer', false),
        ('Souvignier Gris', false),
      ],
    );
    expect(options[1].otherNames, ['Blauer Spätburgunder', 'Pinot Noir']);
  });

  test('an inactive variety is only offered when the plot has it', () {
    final names = [for (final o in varietyOptions(_farm, _catalogue, current: 'alt')) o.name];
    expect(names, contains('Optima'));
  });

  test('the search finds other names as well', () {
    final options = varietyOptions(_farm, _catalogue);
    expect(
      [for (final o in filterVarieties(options, ' pinot ')) o.name],
      ['Spätburgunder', 'Ruländer'],
    );
    expect([for (final o in filterVarieties(options, 'grauburg')) o.name], ['Ruländer']);
    expect(filterVarieties(options, ''), options);
  });

  testWidgets('picking in the search list', (tester) async {
    final key = GlobalKey<PlotFieldsFormState>();
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('de'),
          home: Scaffold(
            body: SingleChildScrollView(
              child: PlotFieldsForm(key: key, varieties: _farm, catalogue: _catalogue),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('keine'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'pinot');
    await tester.pumpAndSettle();
    expect(find.text('Im Betrieb'), findsOneWidget);
    expect(find.text('Weitere Sorten'), findsOneWidget);
    expect(find.text('Riesling'), findsNothing);
    await tester.tap(find.text('Spätburgunder'));
    await tester.pumpAndSettle();
    expect(key.currentState!.values()['variety_id'], 'sb');

    // A name not on any list can be added as a new variety.
    await tester.tap(find.text('Spätburgunder'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Calardis Blanc');
    await tester.pumpAndSettle();
    expect(find.text('„Calardis Blanc“ als rote Sorte anlegen'), findsOneWidget);
    await tester.tap(find.text('„Calardis Blanc“ als weiße Sorte anlegen'));
    await tester.pumpAndSettle();
    expect(find.text('Calardis Blanc'), findsOneWidget);
    // Created only on save, so not yet sent with the plot.
    expect(key.currentState!.values()['variety_id'], isNull);
  });
}
