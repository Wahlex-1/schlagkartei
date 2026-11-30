// Store screenshots against the demo server (ADR-062). Prints "SHOT <name>" and holds
// the screen still; tool/store_screenshots.sh takes the simulator screenshot.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:schlagkartei/main.dart' as app;

const _link = String.fromEnvironment('ENROLL_LINK');

Future<void> _wait(WidgetTester tester, Duration d) async {
  final end = DateTime.now().add(d);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _until(WidgetTester tester, Finder f, {int seconds = 60}) async {
  final end = DateTime.now().add(Duration(seconds: seconds));
  while (f.evaluate().isEmpty) {
    if (DateTime.now().isAfter(end)) fail('not found: $f');
    await tester.pump(const Duration(milliseconds: 200));
  }
}

Future<void> _shot(WidgetTester tester, String name, {int settle = 4}) async {
  await _wait(tester, Duration(seconds: settle));
  // ignore: avoid_print
  print('SHOT $name');
  await _wait(tester, const Duration(seconds: 4));
}

Future<void> _tab(WidgetTester tester, String label) async {
  await tester.tap(find.text(label).last);
  await _wait(tester, const Duration(seconds: 1));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('store screenshots', (tester) async {
    expect(_link, isNotEmpty, reason: '--dart-define=ENROLL_LINK=...');
    await app.main();
    await _until(tester, find.text('Link einfügen'));
    await tester.tap(find.text('Link einfügen'));
    await _wait(tester, const Duration(seconds: 1));
    await tester.enterText(find.byType(TextField), _link);
    await tester.tap(find.text('Gerät anmelden').last);
    await _until(tester, find.text('Verbinden'));
    await tester.tap(find.text('Verbinden'));
    await _until(tester, find.text('Übersicht'));
    // The first sync fills the overview (ADR-067).
    await _shot(tester, '00_uebersicht', settle: 15);

    // Aerial imagery with the plots in the middle of the map.
    await _tab(tester, 'Schläge');
    await tester.tap(find.byIcon(Icons.satellite_alt_outlined).first);
    await _wait(tester, const Duration(seconds: 1));
    await tester.dragFrom(const Offset(200, 700), const Offset(0, -120));
    // The aerial tiles come from a slow public WMS.
    await _shot(tester, '01_karte', settle: 30);

    await tester.tap(find.byIcon(Icons.list).first);
    await _shot(tester, '02_liste');

    await _tab(tester, 'Arbeit');
    await tester.tap(find.text('Arbeitsgänge'));
    await _shot(tester, '03_arbeitsgaenge');

    await tester.tap(find.text('Aufgaben'));
    await _shot(tester, '04_aufgaben');

    // Alerts sit under "More" where plant protection has a tab.
    await _tab(tester, 'Mehr');
    await tester.tap(find.text('Hinweise').last);
    await _wait(tester, const Duration(seconds: 1));
    await tester.tap(find.text('Pfahl gebrochen'));
    await _shot(tester, '05_hinweis', settle: 20);
  });
}
