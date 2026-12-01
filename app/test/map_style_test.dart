import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/map/base_map.dart';
import 'package:schlagkartei/map/map_style_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory support;
  setUpAll(() {
    support = Directory.systemTemp.createTempSync('map_style');
    // The style file and the tile cache ask for their folder.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => support.path,
    );
  });
  tearDownAll(() => support.deleteSync(recursive: true));

  test('stored names map to a background, anything else to none', () {
    expect(mapStyleNamed('aerial'), MapStyle.aerial);
    expect(mapStyleNamed('map'), MapStyle.map);
    expect(mapStyleNamed(null), isNull);
    expect(mapStyleNamed('satellite'), isNull);
  });

  test('starts with the background chosen last and keeps every new choice', () async {
    await writeMapStyle('aerial');
    mapStyle.value = MapStyle.map;

    await loadMapStyle();
    expect(mapStyle.value, MapStyle.aerial);

    mapStyle.value = MapStyle.map;
    await pumpEventQueue();
    expect(await readMapStyle(), 'map');
  });

  testWidgets('switching the background builds a new tile layer instead of reusing the old one', (
    tester,
  ) async {
    mapStyle.value = MapStyle.map;
    final controller = MapController();
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('de'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: BaseMap(controller: controller)),
      ),
    );
    await tester.pump();
    final before = tester.state(find.byType(TileLayer).first);

    // Reusing the state kept the old tiles until the next zoom.
    mapStyle.value = MapStyle.aerial;
    await tester.pump();
    expect(find.byKey(const ValueKey('aerial')), findsOneWidget);
    expect(find.byKey(const ValueKey('basemap')), findsNothing);
    expect(identical(tester.state(find.byType(TileLayer).first), before), isFalse);

    // The source notice opens for a moment at first.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpWidget(const SizedBox());
    mapStyle.value = MapStyle.map;
  });
}
