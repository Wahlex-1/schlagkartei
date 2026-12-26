import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/api/plot_admin_api.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/plots/crop_catalog.dart';
import 'package:schlagkartei/plots/plot_description.dart';
import 'package:schlagkartei/ui/plots/crop_picker.dart';
import 'package:schlagkartei/ui/plots/plot_admin_dialogs.dart';

Widget _app(Widget child) => MaterialApp(
  locale: const Locale('de'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: child),
);

Future<List<BvlCropHit>> _bvl(String query) async => const [
  BvlCropHit(code: 'BEAVA', name: 'Zuckerrübe'),
  BvlCropHit(code: 'BRSRR', name: 'Speiserüben (Stoppelrübe, Mairübe etc.)'),
];

void main() {
  test('every code and name is the one of the BVL code list', () {
    // Extract of https://psm-api.bvl.bund.de/ords/psm/api-v1/kode/?kodeliste=948
    final bvl = {
      for (final c
          in jsonDecode(File('test/fixtures/bvl_kultur.json').readAsStringSync()) as List<dynamic>)
        (c as Map<String, dynamic>)['kode'] as String: c['kodetext'] as String,
    };
    for (final c in arableCrops) {
      expect(bvl[c.code], c.bvlName, reason: c.code);
    }
    expect({for (final c in arableCrops) c.name}, hasLength(arableCrops.length));
  });

  test('groups and search', () {
    expect(cropGroupOf('TRZAW'), CropGroup.cereals);
    expect(cropGroupOf('BEAVA'), CropGroup.rootCrops);
    expect(cropGroupOf('VITVI'), isNull);
    expect(cropCodesIn(CropGroup.maize), {'ZEAMX'});
    for (final group in CropGroup.values) {
      expect(cropsIn(group), isNotEmpty);
    }
    List<String> found(String query) => [for (final c in searchCrops(query)) c.code];
    // The everyday word finds the official name.
    expect(found('Winterweizen'), ['TRZAW']);
    expect(found(' trzaw '), ['TRZAW']);
    expect(found('zuckerrüben'), ['BEAVA']);
    expect(searchCrops(''), hasLength(arableCrops.length));
  });

  test('the answers about the catch crop are those of the need sheet', () {
    final catalog = File('../backend/app/fertilising/catalog.py').readAsStringSync();
    final start = catalog.indexOf('ARABLE_CATCH_CROP = (');
    final table = catalog.substring(start, catalog.indexOf('\n)', start));
    expect([
      for (final m in RegExp(r'Option\("([^"]+)"').allMatches(table)) m.group(1),
    ], catchCropKeys);
  });

  testWidgets('a crop is picked from the list, others from the BVL search', (tester) async {
    (int, PickedCrop)? saved;
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showModalBottomSheet<bool>(
              context: context,
              isScrollControlled: true,
              builder: (_) => AddCropForm(
                searchBvl: _bvl,
                onSave: (season, crop) async => saved = (season, crop),
              ),
            ),
            child: const Text('öffnen'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('öffnen'));
    await tester.pumpAndSettle();
    // Without a crop nothing is saved.
    await tester.tap(find.text('Hinzufügen'));
    await tester.pumpAndSettle();
    expect(saved, isNull);
    expect(find.text('Pflichtfeld'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, '2027');
    await tester.tap(find.byType(CropField));
    await tester.pumpAndSettle();
    expect(find.text('Getreide'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'rübe');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('Hackfrüchte'), findsOneWidget);
    // The list has it already, so it is not repeated.
    expect(find.text('Zuckerrübe'), findsOneWidget);
    expect(find.text('Weitere Kulturen (BVL)'), findsOneWidget);
    await tester.tap(find.text('Speiserüben (Stoppelrübe, Mairübe etc.)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hinzufügen'));
    await tester.pumpAndSettle();
    expect(saved, (
      2027,
      (code: 'BRSRR', name: 'Speiserüben (Stoppelrübe, Mairübe etc.)', purpose: null),
    ));
  });

  testWidgets('the purpose is preselected from the name and left out where nothing depends', (
    tester,
  ) async {
    final changes = <PickedCrop>[];
    Future<void> show(PickedCrop crop, {bool withPurpose = true}) => tester.pumpWidget(
      _app(
        CropField(
          key: UniqueKey(),
          value: crop,
          searchBvl: _bvl,
          withPurpose: withPurpose,
          onChanged: changes.add,
        ),
      ),
    );
    await show((code: 'BEAVA', name: 'Zuckerrübe', purpose: null));
    expect(find.text('Verwendungszweck'), findsNothing);
    await show((code: 'SOLTU', name: 'Kartoffel', purpose: null), withPurpose: false);
    expect(find.text('Verwendungszweck'), findsNothing);

    await show((code: 'ZEAMX', name: 'Körnermais', purpose: null));
    expect(find.text('Körnermais'), findsOneWidget);
    await tester.tap(find.text('Körnermais'));
    await tester.pumpAndSettle();
    expect(find.text('Silomais'), findsNothing);
    expect(find.text('Nicht angegeben'), findsNothing);
    await tester.tap(find.text('Corn-Cob-Mix (CCM)').last);
    await tester.pumpAndSettle();
    expect(changes, [(code: 'ZEAMX', name: 'Körnermais', purpose: 'ccm')]);
  });

  testWidgets('without the server the list still works', (tester) async {
    PickedCrop? picked;
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async => picked = await pickCrop(
              context,
              searchBvl: (_) async => throw const SocketException('offline'),
            ),
            child: const Text('öffnen'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('öffnen'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'silomais');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('Weitere Kulturen lassen sich gerade nicht suchen.'), findsOneWidget);
    await tester.tap(find.text('Silomais'));
    await tester.pumpAndSettle();
    expect(picked, (code: 'ZEAMX', name: 'Silomais', purpose: null));
  });
}
