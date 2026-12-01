import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/map/base_map.dart';
import 'package:schlagkartei/map/fertiliser_areas.dart';
import 'package:schlagkartei/map/map_style_store.dart';

// Excerpt of the LfU service's capabilities (December 2026).
const _capabilities = '''
<Layer queryable="1"><Name>Phosphat-belastete_Gebiete20001</Name><Title>Phosphat</Title></Layer>
<Layer queryable="1"><Name>Nitrat-belastete_Gebiete30002</Name><Title>Nitrat</Title></Layer>
''';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory support;
  setUpAll(() {
    support = Directory.systemTemp.createTempSync('fertiliser_areas');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => support.path,
    );
  });
  tearDownAll(() => support.deleteSync(recursive: true));
  tearDown(() {
    fertiliserLayers.value = fallbackFertiliserLayers;
    resetFertiliserLookUp();
  });

  test('layer names come from the capabilities, phosphate below nitrate', () {
    expect(fertiliserLayersFrom(_capabilities), [
      'Phosphat-belastete_Gebiete20001',
      'Nitrat-belastete_Gebiete30002',
    ]);
    expect(fertiliserLayersFrom('<Name>Nitrat-belastete_Gebiete1</Name>'), [
      'Nitrat-belastete_Gebiete1',
    ]);
    expect(fertiliserLayersFrom('<Name>Wasserschutzgebiete</Name>'), isNull);
  });

  test('the look-up replaces the known names and keeps them when offline', () async {
    await lookUpFertiliserLayers(
      client: MockClient((_) async => http.Response(_capabilities, 200)),
    );
    expect(fertiliserLayers.value.last, 'Nitrat-belastete_Gebiete30002');

    fertiliserLayers.value = fallbackFertiliserLayers;
    resetFertiliserLookUp();
    await lookUpFertiliserLayers(client: MockClient((_) async => throw const SocketException('x')));
    expect(fertiliserLayers.value, fallbackFertiliserLayers);
  });

  test('a tile is a transparent PNG of both layers, filed by the layer names', () {
    final url = fertiliserTileUrl(15, 17060, 11240, fallbackFertiliserLayers);
    expect(url.queryParameters['LAYERS'], fallbackFertiliserLayers.join(','));
    expect(url.queryParameters['FORMAT'], 'image/png');
    expect(url.queryParameters['TRANSPARENT'], 'true');
    expect(url.queryParameters['CRS'], 'EPSG:3857');
    final bbox = url.queryParameters['BBOX']!.split(',').map(double.parse).toList();
    expect(bbox[2] - bbox[0], closeTo(1222.99, 0.01)); // one tile at level 15
    expect(url.queryParameters['tile'], endsWith('/15/17060/11240'));

    // New layer names, new cache files.
    final renamed = fertiliserTileUrl(15, 17060, 11240, ['Nitrat-belastete_Gebiete9']);
    expect(renamed.queryParameters['tile'], isNot(url.queryParameters['tile']));
  });

  test('the switch is kept for the next start', () async {
    await writeMapSetting('fertiliser_areas', 'off');
    await loadFertiliserAreasSetting();
    expect(showFertiliserAreas.value, isFalse);

    showFertiliserAreas.value = true;
    await pumpEventQueue();
    expect(await readMapSetting('fertiliser_areas'), 'on');
  });

  Widget app(Widget map) => MaterialApp(
    locale: const Locale('de'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: map),
  );

  testWidgets('only fertilising maps offer the areas, and the button hides them', (tester) async {
    // No network in tests; the known names stay.
    await lookUpFertiliserLayers(client: MockClient((_) async => http.Response('', 500)));
    showFertiliserAreas.value = true;

    await tester.pumpWidget(app(BaseMap(controller: MapController())));
    await tester.pump();
    expect(find.byTooltip('Rote und gelbe Gebiete (DüV)'), findsNothing);
    expect(find.text('Nitrat (rot)'), findsNothing);

    await tester.pumpWidget(app(BaseMap(controller: MapController(), fertiliserAreas: true)));
    await tester.pump();
    expect(find.byTooltip('Rote und gelbe Gebiete (DüV)'), findsOneWidget);
    expect(find.text('Nitrat (rot)'), findsOneWidget);
    expect(find.text('Phosphat (gelb)'), findsOneWidget);
    final withAreas = find.byType(TileLayer).evaluate().length;

    await tester.tap(find.byTooltip('Rote und gelbe Gebiete (DüV)'));
    await tester.pump();
    expect(showFertiliserAreas.value, isFalse);
    expect(find.text('Nitrat (rot)'), findsNothing);
    expect(find.byType(TileLayer).evaluate().length, withAreas - 1);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpWidget(const SizedBox());
    showFertiliserAreas.value = true;
  });
}
