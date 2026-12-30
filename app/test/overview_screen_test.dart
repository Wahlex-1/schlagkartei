import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/alerts/alert.dart';
import 'package:schlagkartei/auth/app_services.dart';
import 'package:schlagkartei/auth/auth_controller.dart';
import 'package:schlagkartei/auth/session.dart';
import 'package:schlagkartei/core/time.dart';
import 'package:schlagkartei/data/database.dart';
import 'package:schlagkartei/farm/modules.dart';
import 'package:schlagkartei/plots/plot.dart';
import 'package:schlagkartei/tasks/task.dart';
import 'package:schlagkartei/ui/overview/overview_state.dart';
import 'package:schlagkartei/ui/overview/quick_actions.dart';
import 'package:schlagkartei/ui/overview/setup_checklist.dart';
import 'package:schlagkartei/ui/products/product_texts.dart';
import 'package:schlagkartei/work/live_work.dart';

import 'support/overview_farm.dart';

class _WithDatabase extends Fake implements AppServices {
  @override
  final AppDatabase db = AppDatabase(NativeDatabase.memory());
}

/// The start page: what to record and what needs doing, per role (ADR-117).

const _modules = FarmModules(
  fertilising: true,
  plotDescription: true,
  costs: true,
  research: false,
);
const _nothing = 'Gerade ist nichts fällig';

OverviewFarm _busy({
  Role role = Role.admin,
  bool phone = true,
  FarmModules modules = _modules,
  LiveWork? live,
}) {
  final (oil, oilDone) = upkeep('oil', 'm1', 'Ölwechsel', 40);
  final (tyre, tyreDone) = upkeep('tyre', 'm2', 'Reifendruck', 22);
  return OverviewFarm(
    role: role,
    phone: phone,
    modules: modules,
    live: live,
    plots: [
      plot('p1', 'Kirchberg'),
      plot('p2', 'Sonnenhang'),
      plot('p4', 'Langacker', kind: PlotKind.arable),
    ],
    tasks: [
      task(
        'Später',
        due: 40,
        type: 'plant_protection',
        materials: const [TaskMaterial(productId: 'x', amountPerHa: 10)],
      ),
      task('Bald', due: 3),
      task('Heute', due: 0),
      task('Verspätet', due: -2, plots: ['p1', 'p2', 'p4']),
      task('Ohne Datum'),
      task('Fremd', assigned: ['other']),
      task('Gespritzt', type: 'plant_protection'),
    ],
    events: [
      TaskEventInfo(
        id: 'e',
        taskId: 'Gespritzt',
        kind: TaskEventKind.done,
        ts: DateTime.now().toUtc(),
        createdBy: 'me',
      ),
    ],
    alerts: [
      alert('Zaun', severity: 1),
      alert('Peronospora', severity: 5, plotId: 'p1', age: const Duration(hours: 1)),
      alert('Gesehenes', event: AlertEventKind.seen),
    ],
    machines: [machine('m1', 'Fendt'), machine('m2', 'Deutz')],
    maintenance: [oil, tyre],
    machineEvents: [oilDone, tyreDone, defect('d', 'm1', 'Schlauch undicht')],
    products: [product('x', 'Netzschwefel')],
    stock: {'x': 4},
    report: report(),
  );
}

Future<void> _show(
  WidgetTester tester,
  OverviewFarm farm, {
  Size size = const Size(390, 4000),
  double textScale = 1,
  Locale locale = const Locale('de'),
  ThemeMode theme = ThemeMode.light,
  bool settle = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(farm.app(textScale: textScale, locale: locale, theme: theme));
  if (settle) {
    // Not pumpAndSettle: running work counts the seconds.
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }
}

/// The texts from top to bottom.
void _inOrder(WidgetTester tester, List<String> texts) {
  final tops = [for (final t in texts) tester.getTopLeft(find.text(t)).dy];
  expect(tops, [...tops]..sort(), reason: '$texts at $tops');
}

void main() {
  setUpAll(AppTime.init);

  group('quick actions', () {
    List<QuickAction> of({
      FarmModules modules = _modules,
      bool live = true,
      bool create = true,
      bool done = true,
      bool working = false,
      bool harvest = true,
    }) => quickActionsFor(
      modules: modules,
      live: live,
      create: create,
      done: done,
      working: working,
      harvest: harvest,
    );

    test('fit role, modules and device', () {
      expect(of(), QuickAction.values);
      // An older server takes no finished tasks.
      expect(of(done: false), QuickAction.values.where((a) => a != QuickAction.addDone));
      // Seasonal workers record no harvest (ADR-131).
      expect(of(create: false, harvest: false), [
        QuickAction.startWork,
        QuickAction.addWork,
        QuickAction.reportAlert,
      ]);
      expect(of(live: false), isNot(contains(QuickAction.startWork)));
      expect(of(working: true), isNot(contains(QuickAction.startWork)));
      expect(of(modules: const FarmModules(alerts: false, harvest: false)), [
        QuickAction.startWork,
        QuickAction.addWork,
        QuickAction.addDone,
        QuickAction.addTask,
      ]);
    });

    test('tiles fill their rows', () {
      expect(tileRows(6, 3), [3, 3]);
      expect(tileRows(5, 3), [2, 3]);
      expect(tileRows(4, 3), [2, 2]);
      expect(tileRows(5, 2), [1, 2, 2]);
      expect(tileRows(3, 1), [1, 1, 1]);
      expect(tileRows(0, 3), isEmpty);
    });

    testWidgets('open their form; the browser starts no work', (tester) async {
      await _show(tester, _busy());
      final handle = tester.ensureSemantics();
      expect(
        tester.getSemantics(find.text('Arbeit starten')),
        isSemantics(label: 'Arbeit starten', isButton: true, hasTapAction: true),
      );
      handle.dispose();
      expect(tester.getSize(find.text('Hinweis melden')).height, lessThan(84));
      // Records come from tasks only (ADR-126).
      expect(find.text('Pflanzenschutz aufzeichnen'), findsNothing);
      expect(find.text('Düngung aufzeichnen'), findsNothing);
      await tester.tap(find.text('Erledigte Aufgabe erfassen'));
      await tester.pumpAndSettle();
      expect(find.text('/tasks/new'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await _show(tester, _busy(phone: false));
      expect(find.text('Arbeit starten'), findsNothing);
      expect(find.text('Arbeit nachtragen'), findsOneWidget);
      expect(find.text('Aufgabe anlegen'), findsOneWidget);
    });

    testWidgets('running work takes the place of starting', (tester) async {
      final live = LiveWork.start(
        crewUserIds: ['me'],
        workTypeId: 'pruning',
        plotId: 'p1',
        now: DateTime.now().toUtc().subtract(const Duration(minutes: 90)),
      );
      await _show(tester, _busy(live: live));
      expect(find.text('Rebschnitt · Kirchberg'), findsOneWidget);
      expect(find.textContaining('1:30:'), findsOneWidget);
      expect(find.text('Arbeit starten'), findsNothing);
    });
  });

  group('what needs doing', () {
    test('at most three of a kind, the others counted', () {
      final many = [for (var i = 0; i < 6; i++) task('t$i', due: -1)];
      final rows = groupedAttention(taskAttention(many, const {}, berlinToday()));
      expect(rows, hasLength(4));
      expect(rows.last, isA<MoreItems>().having((m) => m.count, 'count', 3));
      // One more is shown itself.
      expect(
        groupedAttention(taskAttention(many.take(4), const {}, berlinToday())),
        everyElement(isA<TaskDue>()),
      );
    });

    test('begun tasks come first among those without a near date', () {
      const begun = TaskProgressInfo(
        status: TaskStatus.inProgress,
        plots: {},
        doneBy: {},
        manualDone: {},
        workTime: Duration.zero,
      );
      final other = otherTasks(
        [task('later', due: 30), task('begun'), task('today', due: 0), task('week', due: 6)],
        {'begun': begun},
        berlinToday(),
      );
      expect([for (final t in other) t.id], ['begun', 'later']);
    });

    testWidgets('admin: most urgent first with the reason, everything on tap', (tester) async {
      await _show(tester, _busy());
      expect(find.text('Seit 2 Tagen überfällig'), findsOneWidget);
      expect(find.text('Neuer Hinweis · Stufe 5'), findsOneWidget);
      expect(find.text('Heute fällig'), findsOneWidget);
      expect(find.text('Aufzeichnung fehlt'), findsOneWidget);
      expect(find.text('Kirchberg, Sonnenhang +1 · 2,40 ha'), findsOneWidget);
      _inOrder(tester, ['Verspätet', 'Peronospora', 'Heute', 'Zaun', 'Gespritzt']);
      expect(find.text('Fendt'), findsNothing);

      await tester.tap(find.text('Alle anzeigen (10)'));
      await tester.pumpAndSettle();
      _inOrder(tester, [
        'Gespritzt',
        'Fendt',
        'Bestand reicht nicht',
        'Bald',
        'Deutz',
        'Gesehen, nicht erledigt: 1',
      ]);
      // Of an open task: 10 kg/ha on 0.8 ha.
      expect(find.textContaining('Bestand 4 kg, für offene Aufgaben nötig 8 kg'), findsOneWidget);
      expect(find.text('Offene Mängel: 1 · Wartung fällig: 1'), findsOneWidget);
      expect(find.text('Schlauch undicht, Ölwechsel'), findsOneWidget);
      expect(find.text('In 3 Tagen fällig'), findsOneWidget);
      expect(find.text('Wartung bald fällig: 1'), findsOneWidget);
      expect(find.text('Weniger anzeigen'), findsOneWidget);
      expect(find.text(_nothing), findsNothing);
    });

    testWidgets('admin: then the yearly survey, other tasks and the season', (tester) async {
      await _show(tester, _busy());
      _inOrder(tester, [
        'Arbeit starten',
        'DAS STEHT AN',
        'Offen: Weinbau 2, Ackerbau 1',
        'WEITERE AUFGABEN',
        'Später',
        'Ohne Datum',
        'Zu den Auswertungen',
      ]);
      expect(find.textContaining('6.240,00'), findsOneWidget);
      await tester.tap(find.text('Verspätet'));
      await tester.pumpAndSettle();
      expect(find.textContaining('/tasks/'), findsOneWidget);
    });

    testWidgets('drafts stand by themselves and are never due (ADR-124)', (tester) async {
      final draft = task('Noch offen', due: -3, released: false);
      await _show(tester, OverviewFarm(tasks: [draft]));
      expect(find.text('ENTWÜRFE'), findsOneWidget);
      expect(find.text('Noch offen'), findsOneWidget);
      expect(find.textContaining('überfällig'), findsNothing);
      expect(find.text(_nothing), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await _show(tester, OverviewFarm(role: Role.staff, tasks: [draft]));
      expect(find.text('Noch offen'), findsNothing);
    });

    testWidgets('admin sees what staff created within the week (ADR-126)', (tester) async {
      final now = DateTime.now().toUtc();
      final tasks = [
        for (var i = 0; i < 9; i++)
          task('Neu $i', provisionalUntil: now.add(Duration(days: 1, hours: i))),
        task('Steht fest', provisionalUntil: now.subtract(const Duration(days: 1))),
      ];
      const heading = 'UNTER VORBEHALT';
      await _show(tester, OverviewFarm(tasks: tasks));
      expect(find.text(heading), findsOneWidget);
      expect(find.textContaining('löschbar bis'), findsWidgets);
      final before = find.textContaining('löschbar bis').evaluate().length;
      expect(before, lessThan(9));
      await tester.tap(find.text('Noch ${9 - before} weitere').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('löschbar bis'), findsNWidgets(9));
      await tester.pumpWidget(const SizedBox());
      await _show(tester, OverviewFarm(role: Role.staff, tasks: tasks));
      expect(find.text(heading), findsNothing);
    });

    testWidgets('staff: neither figures nor survey, but new tasks (ADR-126)', (tester) async {
      await _show(tester, _busy(role: Role.staff));
      expect(find.text('Verspätet'), findsOneWidget);
      expect(find.text('Alle anzeigen (10)'), findsOneWidget);
      expect(find.text('Aufgabe anlegen'), findsOneWidget);
      expect(find.text('Erledigte Aufgabe erfassen'), findsOneWidget);
      for (final t in ['Zu den Auswertungen', 'Offen: Weinbau 2, Ackerbau 1']) {
        expect(find.text(t), findsNothing, reason: t);
      }
    });

    testWidgets('seasonal workers: their tasks and the alerts only', (tester) async {
      await _show(tester, _busy(role: Role.seasonal));
      // One line above the limit is shown right away.
      expect(find.textContaining('Alle anzeigen'), findsNothing);
      expect(find.text('Verspätet'), findsOneWidget);
      expect(find.text('Peronospora'), findsOneWidget);
      expect(find.text('Ohne Datum'), findsOneWidget);
      for (final t in ['Fremd', 'Fendt', 'Netzschwefel', 'Aufzeichnung fehlt']) {
        expect(find.text(t), findsNothing, reason: t);
      }
      expect(find.text('Pflanzenschutz aufzeichnen'), findsNothing);
      expect(find.text('Zu den Auswertungen'), findsNothing);
    });

    testWidgets('switched-off modules are gone', (tester) async {
      await _show(
        tester,
        _busy(
          modules: const FarmModules(
            spray: false,
            stock: false,
            machines: false,
            alerts: false,
            research: false,
          ),
        ),
      );
      expect(find.text('Verspätet'), findsOneWidget);
      for (final t in ['Peronospora', 'Fendt', 'Netzschwefel', 'Aufzeichnung fehlt', 'Kosten/ha']) {
        expect(find.text(t), findsNothing, reason: t);
      }
      expect(find.text('Hinweis melden'), findsNothing);
      expect(find.text('Arbeitsstunden'), findsOneWidget);
    });
  });

  group('nothing due or not known', () {
    testWidgets('says that nothing is due and what was checked', (tester) async {
      await _show(tester, OverviewFarm(modules: _modules, report: report()));
      expect(find.text(_nothing), findsOneWidget);
      expect(find.text('Geprüft: Aufgaben, Hinweise, Maschinen, Lager'), findsOneWidget);
      expect(find.text('WEITERE AUFGABEN'), findsNothing);
    });

    testWidgets('waits for everything before it shows or claims anything', (tester) async {
      final alerts = StreamController<List<AlertInfo>>();
      addTearDown(alerts.close);
      await _show(
        tester,
        OverviewFarm(
          modules: _modules,
          tasks: [task('Heute', due: 0)],
          report: report(),
          alertStream: () => alerts.stream,
        ),
      );
      final start = tester.getTopLeft(find.text('Arbeit starten'));
      expect(find.text(_nothing), findsNothing);
      expect(find.text('Heute'), findsNothing);
      expect(find.bySemanticsLabel(RegExp('Wird geladen')), findsOneWidget);
      alerts.add(const []);
      await tester.pumpAndSettle();
      expect(find.text('Heute'), findsOneWidget);
      expect(tester.getTopLeft(find.text('Arbeit starten')), start);
    });

    testWidgets('names what could not be loaded and asks again', (tester) async {
      var asked = 0;
      await _show(
        tester,
        OverviewFarm(
          phone: false,
          modules: _modules,
          stockStream: () {
            asked++;
            return asked == 1 ? Stream.error(StateError('offline')) : Stream.value(const {});
          },
        ),
      );
      expect(find.text('Nicht geladen: Lager'), findsOneWidget);
      expect(find.text(_nothing), findsNothing);
      await tester.tap(find.byTooltip('Erneut versuchen'));
      await tester.pumpAndSettle();
      expect(asked, 2);
      expect(find.text(_nothing), findsOneWidget);
    });

    testWidgets('a failure does not hide what is known', (tester) async {
      await _show(
        tester,
        OverviewFarm(
          tasks: [task('Heute', due: 0)],
          alertStream: () => Stream.error(StateError('offline')),
        ),
      );
      expect(find.text('Heute'), findsOneWidget);
      expect(find.text('Nicht geladen: Hinweise'), findsOneWidget);
    });

    testWidgets('a device before its first sync does not say all is done', (tester) async {
      await _show(tester, OverviewFarm(synced: false));
      expect(find.text('Noch keine Daten vom Server'), findsOneWidget);
      expect(find.text(_nothing), findsNothing);
    });

    test('the first complete sync of a device is told from the stored features', () async {
      final services = _WithDatabase();
      final db = services.db;
      final container = ProviderContainer(
        overrides: [servicesProvider.overrideWithValue(services)],
      );
      addTearDown(db.close);
      addTearDown(container.dispose);
      final seen = <bool?>[];
      container.listen(overviewSyncedProvider, (_, next) => seen.add(next.value));
      expect(await container.read(overviewSyncedProvider.future), isFalse);
      // The cursor moves with every page of the first pull, also with the first of many.
      await db.setPullCursor(7);
      expect(await container.read(overviewSyncedProvider.future), isFalse);
      await db.setKeyValue(AppDatabase.serverFeaturesKey, '');
      await pumpEventQueue();
      expect(seen.last, isTrue);
    });

    testWidgets('in the browser staff is not told about stock it cannot see', (tester) async {
      await _show(tester, OverviewFarm(role: Role.staff, phone: false, modules: _modules));
      expect(find.text('Geprüft: Aufgaben, Hinweise'), findsOneWidget);
      expect(find.text('Pflanzenschutz aufzeichnen'), findsNothing);
    });

    testWidgets('without a connection only the figures are missing', (tester) async {
      await _show(tester, OverviewFarm(tasks: [task('Heute', due: 0)]));
      expect(find.text('Heute'), findsOneWidget);
      expect(find.textContaining('nur mit Verbindung zum Server'), findsOneWidget);
    });
  });

  group('setup of a new farm', () {
    testWidgets('shows progress and the next step, the others on tap', (tester) async {
      final farm = OverviewFarm(phone: false, checklist: checklist(2));
      await _show(tester, farm);
      expect(find.text('Einrichtung: 2 von 7 erledigt'), findsOneWidget);
      expect(find.text('Umrisse prüfen: noch 3 Schläge'), findsOneWidget);
      expect(find.text('Mittel anlegen'), findsNothing);
      await tester.tap(find.text('Alle Schritte anzeigen'));
      await tester.pumpAndSettle();
      expect(find.text('Betrieb und Anschrift eintragen'), findsOneWidget);
      expect(find.text('Mittel anlegen'), findsOneWidget);
      await tester.tap(find.text('Ausblenden'));
      await tester.pumpAndSettle();
      final (path, body) = farm.sent.single;
      expect(path, checklistPath);
      expect(body, {'hidden': true});
    });

    testWidgets('gone when hidden', (tester) async {
      await _show(tester, OverviewFarm(phone: false, checklist: checklist(2, hidden: true)));
      expect(find.textContaining('Einrichtung:'), findsNothing);
      expect(find.text(_nothing), findsOneWidget);
    });
  });

  group('layout', () {
    testWidgets('two columns beside the sidebar, one on tablets and phones', (tester) async {
      Future<(Offset, Offset)> places(Size size) async {
        await tester.pumpWidget(const SizedBox());
        await _show(tester, _busy(phone: false), size: size);
        return (
          tester.getTopLeft(find.text('Verspätet')),
          tester.getTopLeft(find.text('Zu den Auswertungen')),
        );
      }

      final (left, right) = await places(const Size(1366, 3000));
      expect(right.dx, greaterThan(left.dx + 400));
      for (final size in const [Size(1024, 3000), Size(390, 4000)]) {
        final (tasks, season) = await places(size);
        expect((season.dx - tasks.dx).abs(), lessThan(80), reason: '$size');
        expect(season.dy, greaterThan(tasks.dy));
      }
    });

    testWidgets('large text on a narrow phone and in all languages', (tester) async {
      for (final language in ['de', 'en', 'pl', 'ro']) {
        for (final theme in [ThemeMode.light, ThemeMode.dark]) {
          await _show(
            tester,
            _busy(),
            size: const Size(360, 5000),
            textScale: 1.6,
            locale: Locale(language),
            theme: theme,
          );
          // Overflows are reported as exceptions.
          expect(tester.takeException(), isNull, reason: language);
          expect(find.text('Verspätet'), findsOneWidget);
          await tester.pumpWidget(const SizedBox());
        }
      }
    });

    testWidgets('the last block ends above the tab bar', (tester) async {
      await _show(tester, _busy(), size: const Size(390, 844));
      await tester.drag(find.byType(ListView).last, const Offset(0, -6000));
      await tester.pumpAndSettle();
      expect(tester.getBottomLeft(find.text('Zu den Auswertungen')).dy, lessThan(844 - 62 - 8));
    });
  });
}
