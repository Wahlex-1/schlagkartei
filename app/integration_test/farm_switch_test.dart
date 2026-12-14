// Two farms in one app (ADR-103), run by hand on a simulator with sign-in links
// of two different servers, e.g. a local server and the demo:
//
//   flutter test integration_test/farm_switch_test.dart -d <simulator> \
//     --dart-define=LINK_A=schlagkartei://enroll?... --dart-define=LINK_B=...
//
// Lines "SHOT <name>" mark moments for screenshots (tool/store_screenshots.sh).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:schlagkartei/main.dart' as app;

const _linkA = String.fromEnvironment('LINK_A');
const _linkB = String.fromEnvironment('LINK_B');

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

Future<void> _tap(WidgetTester tester, Finder f) async {
  await _until(tester, f, seconds: 30);
  await tester.tap(f.last);
  await _wait(tester, const Duration(seconds: 1));
}

Future<void> _shot(WidgetTester tester, String name) async {
  await _wait(tester, const Duration(seconds: 3));
  // ignore: avoid_print
  print('SHOT $name');
  await _wait(tester, const Duration(seconds: 3));
}

Future<void> _enroll(WidgetTester tester, String link) async {
  await _tap(tester, find.text('Link einfügen'));
  await tester.enterText(find.byType(TextField), link);
  await _tap(tester, find.text('Gerät anmelden'));
  await _tap(tester, find.text('Verbinden'));
}

Future<void> _openSwitcher(WidgetTester tester) async {
  await _tap(tester, find.text('Mehr'));
  await _tap(tester, find.text('Betrieb'));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('two farms: add, switch, sign out of one', (tester) async {
    expect(_linkA, isNotEmpty, reason: '--dart-define=LINK_A=...');
    expect(_linkB, isNotEmpty, reason: '--dart-define=LINK_B=...');
    final hostA = Uri.parse(Uri.parse(_linkA).queryParameters['server']!).host;
    final hostB = Uri.parse(Uri.parse(_linkB).queryParameters['server']!).host;
    await app.main();

    // The first farm, as before.
    await _enroll(tester, _linkA);
    await _until(tester, find.text('Übersicht'));
    await _wait(tester, const Duration(seconds: 5));

    // The second farm next to it.
    await _openSwitcher(tester);
    await _shot(tester, '01_ein_betrieb');
    await _tap(tester, find.text('Weiteren Betrieb hinzufügen'));
    await _until(tester, find.textContaining('bleibt auf diesem Gerät angemeldet'));
    await _enroll(tester, _linkB);
    await _wait(tester, const Duration(seconds: 10));
    expect(find.text('Weiteren Betrieb hinzufügen'), findsNothing);
    await _shot(tester, '02_zweiter_betrieb');

    // Both listed; the first farm opens again.
    await _openSwitcher(tester);
    await _until(tester, find.textContaining(hostA));
    await _until(tester, find.textContaining(hostB));
    await _shot(tester, '03_auswahl');
    await _tap(tester, find.textContaining(hostA));
    await _wait(tester, const Duration(seconds: 8));
    await _shot(tester, '04_gewechselt');

    // Signing out of the open farm keeps the other one.
    await _tap(tester, find.text('Mehr'));
    await tester.scrollUntilVisible(find.text('Abmelden'), 200);
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -400));
    await _wait(tester, const Duration(seconds: 1));
    await _tap(tester, find.text('Abmelden'));
    await _until(tester, find.textContaining('Die anderen Betriebe bleiben angemeldet'));
    await _shot(tester, '05_abmelden_frage');
    await _tap(tester, find.text('Abmelden'));
    await _until(tester, find.textContaining('abgemeldet'), seconds: 30);
    await _shot(tester, '06_abgemeldet');
    // One farm left: the overview has its usual title again.
    await _until(tester, find.text('Übersicht'), seconds: 30);
    await _openSwitcher(tester);
    await _until(tester, find.textContaining(hostB));
    expect(find.textContaining(hostA), findsNothing);
    await _shot(tester, '07_ein_betrieb_uebrig');
  });
}
