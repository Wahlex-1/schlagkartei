// Pictures of single features for the website, against the demo server (ADR-062).
// Same mechanics as store_screenshots_test.dart: prints "SHOT <name>", the script
// takes the simulator screenshot. Live work is started only for the picture and
// discarded again, so nothing is booked on the demo server.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:schlagkartei/main.dart' as app;
import 'package:schlagkartei/ui/tasks/task_screen.dart';
import 'package:schlagkartei/ui/tasks/task_track_map.dart';
import 'package:schlagkartei/ui/work/live_work_banner.dart';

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

/// Opens a task of the list under Arbeit → Aufgaben, scrolling to it if needed.
Future<void> _openTask(WidgetTester tester, String title) async {
  // Not the live work banner above the list, which names the task as well.
  final f = find.byElementPredicate(
    (e) =>
        e.widget is Text &&
        (e.widget as Text).data == title &&
        e.findAncestorWidgetOfExactType<LiveWorkBanner>() == null,
  );
  await _wait(tester, const Duration(seconds: 2));
  for (var i = 0; i < 12 && f.hitTestable().evaluate().isEmpty; i++) {
    await tester.dragFrom(const Offset(200, 650), const Offset(0, -250));
    await _wait(tester, const Duration(milliseconds: 800));
  }
  if (f.hitTestable().evaluate().isEmpty) {
    // Done tasks are hidden behind the switch at the end of the list.
    final done = find.textContaining('Erledigte zeigen').hitTestable();
    if (done.evaluate().isNotEmpty) {
      await tester.tap(done.first);
      await _wait(tester, const Duration(seconds: 2));
      for (var i = 0; i < 12 && f.hitTestable().evaluate().isEmpty; i++) {
        await tester.dragFrom(const Offset(200, 650), const Offset(0, -250));
        await _wait(tester, const Duration(milliseconds: 800));
      }
    }
  }
  await _tap(tester, f.hitTestable());
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await _until(tester, f, seconds: 20);
  await tester.tap(f.last);
  await _wait(tester, const Duration(seconds: 1));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('website screenshots', (tester) async {
    expect(_link, isNotEmpty, reason: '--dart-define=ENROLL_LINK=...');
    await app.main();
    await _tap(tester, find.text('Link einfügen'));
    await tester.enterText(find.byType(TextField), _link);
    await _tap(tester, find.text('Gerät anmelden'));
    await _tap(tester, find.text('Verbinden'));
    await _until(tester, find.text('Übersicht'));
    await _wait(tester, const Duration(seconds: 15));

    // A task with its progress.
    await tester.tap(find.text('Arbeit').last);
    await _wait(tester, const Duration(seconds: 1));
    await tester.tap(find.text('Arbeitsgänge'));
    await _wait(tester, const Duration(seconds: 2));
    await tester.tap(find.text('Aufgaben'));
    await _wait(tester, const Duration(seconds: 2));
    await _until(tester, find.textContaining('Rebschnitt fertigstellen'));
    await _tap(tester, find.textContaining('Rebschnitt fertigstellen'));
    await _shot(tester, '10_aufgabe');

    // Working on the task: its plots stand out, all others are blocked areas.
    await _tap(tester, find.text('Starten'));
    await _tap(tester, find.text('Mit GPS erfassen'));
    await tester.scrollUntilVisible(find.text('Starten').last, 200);
    await _tap(tester, find.text('Starten'));
    await _shot(tester, '11_sperrflaechen', settle: 30);
    await _tap(tester, find.byIcon(Icons.more_horiz));
    await _tap(tester, find.text('Verwerfen'));
    await _tap(tester, find.text('Verwerfen'));
    await _wait(tester, const Duration(seconds: 2));

    // Track lines of a task (ADR-087): in the task view, then on the work map
    // with the others driving right now (demo-tracks --hold on the server).
    await tester.tap(find.text('Arbeit').last);
    await _wait(tester, const Duration(seconds: 1));
    await tester.tap(find.text('Arbeitsgänge'));
    await _wait(tester, const Duration(seconds: 2));
    await tester.tap(find.text('Aufgaben'));
    await _wait(tester, const Duration(seconds: 2));
    await _openTask(tester, 'Gassen mulchen');
    final list = find
        .descendant(of: find.byType(TaskScreen), matching: find.byType(Scrollable))
        .first;
    await tester.scrollUntilVisible(find.byType(TaskTrackMap), 300, scrollable: list);
    await tester.drag(list, const Offset(0, -260));
    await _shot(tester, '16_fahrlinien_aufgabe', settle: 20);
    // Open the task again at the top, where the start button is.
    Navigator.of(tester.element(find.byType(TaskScreen))).pop();
    await _wait(tester, const Duration(seconds: 1));
    await _openTask(tester, 'Gassen mulchen');
    await _wait(tester, const Duration(seconds: 1));
    await _tap(tester, find.text('Starten'));
    // Without GPS in the simulator (no location prompt), on a plot from the list.
    await _tap(tester, find.text('Mit GPS erfassen'));
    await tester.scrollUntilVisible(find.text('Starten').last, 200);
    await _tap(tester, find.text('Starten'));
    await _tap(tester, find.text('Liste'));
    await _tap(tester, find.text('Krummer Weg Riesling'));
    await _shot(tester, '17_fahrlinien_karte', settle: 25);
    await _tap(tester, find.byIcon(Icons.more_horiz));
    await _tap(tester, find.text('Verwerfen'));
    await _tap(tester, find.text('Verwerfen'));
    await _wait(tester, const Duration(seconds: 2));

    // Plant protection: the task with its products, amounts and stock check, then
    // the documented applications and one of them in detail.
    await _tap(tester, find.text('Arbeit'));
    await _tap(tester, find.text('Arbeitsgänge'));
    await _tap(tester, find.text('Aufgaben'));
    await _openTask(tester, 'Pflanzenschutz');
    await _shot(tester, '12_pflanzenschutz_aufgabe');
    Navigator.of(tester.element(find.byType(TaskScreen))).pop();
    await _wait(tester, const Duration(seconds: 1));
    await _tap(tester, find.text('Mehr'));
    await _tap(tester, find.text('Pflanzenschutz'));
    await _shot(tester, '13_anwendungen');
    await _until(tester, find.byIcon(Icons.water_drop_outlined));
    await tester.tap(find.byIcon(Icons.water_drop_outlined).first);
    await _shot(tester, '14_anwendung');
    Navigator.of(tester.element(find.byType(Scaffold).last)).pop();
    await _wait(tester, const Duration(seconds: 1));

    // The machines, and a sprayer with its maintenance items.
    await _tap(tester, find.text('Mehr'));
    await _tap(tester, find.text('Maschinen'));
    await _shot(tester, '18_maschinen');
    await _tap(tester, find.text('Tunnelsprühgerät'));
    await _shot(tester, '15_wartung');
    Navigator.of(tester.element(find.byType(Scaffold).last)).pop();
    await _wait(tester, const Duration(seconds: 1));

    // Fertilising (ADR-091): the records of the season, and the open task with its
    // fertiliser on the phone (demo-extras on the server).
    for (var i = 0; i < 3 && find.text('Mehr').hitTestable().evaluate().isEmpty; i++) {
      Navigator.of(tester.element(find.byType(Scaffold).last)).pop();
      await _wait(tester, const Duration(seconds: 1));
    }
    await _tap(tester, find.text('Mehr'));
    await _tap(tester, find.text('Düngung'));
    await _shot(tester, '19_duengung', settle: 6);
    for (var i = 0; i < 3 && find.text('Arbeit').hitTestable().evaluate().isEmpty; i++) {
      Navigator.of(tester.element(find.byType(Scaffold).last)).pop();
      await _wait(tester, const Duration(seconds: 1));
    }
    await tester.tap(find.text('Arbeit').last);
    await _wait(tester, const Duration(seconds: 1));
    await tester.tap(find.text('Arbeitsgänge'));
    await _wait(tester, const Duration(seconds: 2));
    await tester.tap(find.text('Aufgaben'));
    await _wait(tester, const Duration(seconds: 2));
    await _openTask(tester, 'Düngung');
    await _shot(tester, '20_duengung_aufgabe');
  });
}
