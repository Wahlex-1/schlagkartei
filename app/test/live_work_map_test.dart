import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/auth/auth_controller.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/plots/plot.dart';
import 'package:schlagkartei/products/product.dart';
import 'package:schlagkartei/tasks/task.dart';
import 'package:schlagkartei/ui/theme.dart';
import 'package:schlagkartei/ui/work/live_work_banner.dart';
import 'package:schlagkartei/ui/work/live_work_map.dart';
import 'package:schlagkartei/ui/work/task_track_layers.dart';
import 'package:schlagkartei/work/live_work.dart';
import 'package:schlagkartei/work/work_master.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() {
    // The tile cache asks for its folder.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => Directory.systemTemp.path,
    );
  });

  Future<List<String>> pumpMap(
    WidgetTester tester, {
    required bool running,
    LiveWork? started,
    List<PlotInfo> plots = const [],
    TaskInfo? task,
    WorkTypeInfo? type,
  }) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final calls = <String>[];
    var work =
        started ??
        LiveWork.start(
          crewUserIds: ['u'],
          workTypeId: 't',
          plotId: 'p',
          now: DateTime.now().toUtc().subtract(const Duration(minutes: 5)),
        );
    if (!running) work = work.pause(DateTime.now().toUtc());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [servicesProvider.overrideWithValue(null)],
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: LiveWorkMap(
              work: work,
              title: 'Laubarbeit',
              type: type,
              plots: plots,
              task: task,
              onSwitch: (id) => calls.add('switch:$id'),
              onPause: () => calls.add('pause'),
              onResume: () => calls.add('resume'),
              onFinish: () => calls.add('finish'),
              onList: () => calls.add('list'),
              onBack: () => calls.add('back'),
              onDiscard: () => calls.add('discard'),
            ),
          ),
        ),
      ),
    );
    // The source notice opens for a moment at first.
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(seconds: 1));
    return calls;
  }

  Future<void> done(WidgetTester tester) => tester.pumpWidget(const SizedBox());

  testWidgets('running work: large buttons pause, finish and go on the way', (tester) async {
    final calls = await pumpMap(tester, running: true);
    expect(find.text('Laubarbeit'), findsOneWidget);
    await tester.tap(find.text('Pause'));
    await tester.tap(find.text('Beenden'));
    await tester.tap(find.text('Unterwegs'));
    await tester.tap(find.text('Liste'));
    await tester.tap(find.byTooltip('Zurück'));
    expect(calls, ['pause', 'finish', 'switch:null', 'list', 'back']);
    await done(tester);
  });

  testWidgets('paused work offers to go on; discarding sits in the menu', (tester) async {
    final calls = await pumpMap(tester, running: false);
    expect(find.text('Pause'), findsOneWidget); // the status
    expect(find.text('Unterwegs'), findsNothing);
    await tester.tap(find.text('Weiter'));
    await tester.tap(find.byIcon(Icons.more_horiz));
    // Not pumpAndSettle: the elapsed time ticks every second.
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Verwerfen'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(calls, ['resume', 'discard']);
    await done(tester);
  });

  testWidgets('track lines are on by default and switch off in the menu', (tester) async {
    await pumpMap(tester, running: true);
    final element = tester.element(find.byType(LiveWorkMap));
    final container = ProviderScope.containerOf(element);
    expect(container.read(showTracksProvider), isTrue);
    await tester.tap(find.byIcon(Icons.more_horiz));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Fahrlinien anzeigen'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(container.read(showTracksProvider), isFalse);
    await done(tester);
  });

  testWidgets('the products stand on the map, all of it after a tap (ADR-124)', (tester) async {
    const task = TaskInfo(
      id: 't1',
      workTypeId: 't',
      plotIds: ['p', 'q'],
      active: true,
      version: 1,
      materials: [
        TaskMaterial(productId: 'x', amountPerHa: 2, productName: 'Öl', unit: ProductUnit.l),
        TaskMaterial(productId: 'y', amountPerHa: 1, productName: 'Kupfer', unit: ProductUnit.kg),
        TaskMaterial(productId: 'z', amountPerHa: 3, productName: 'Schwefel', unit: ProductUnit.kg),
      ],
      treatment: TaskTreatment(treatedSharePct: 50, waterLPerHa: 400, tankVolumeL: 1000),
    );
    PlotInfo plot(String id, String name) => PlotInfo(
      id: id,
      name: name,
      kind: PlotKind.vineyard,
      polygons: const [],
      areaM2Calc: 10000,
      status: PlotStatus.active,
      validFrom: DateTime.utc(2020),
      needsReview: false,
      version: 1,
    );
    await pumpMap(
      tester,
      running: true,
      task: task,
      plots: [plot('p', 'Kirchberg'), plot('q', 'Süd')],
    );
    // Half of the hectare worked on now.
    expect(find.text('Öl 2 l/ha · hier 1 l'), findsOneWidget);
    expect(find.text('Kupfer 1 kg/ha · hier 0,5 kg'), findsOneWidget);
    expect(find.text('+1'), findsOneWidget);
    await tester.tap(find.text('Öl 2 l/ha · hier 1 l'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Schwefel'), findsOneWidget);
    await tester.tap(find.text('Abbrechen'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Schwefel'), findsNothing);
    expect(tester.takeException(), isNull);
    await done(tester);
  });

  testWidgets('a bar shows the hectares done of all', (tester) async {
    PlotInfo plot(String id, double m2) => PlotInfo(
      id: id,
      name: 'Schlag $id',
      kind: PlotKind.vineyard,
      polygons: const [],
      areaM2Calc: m2,
      status: PlotStatus.active,
      validFrom: DateTime.utc(2020),
      needsReview: false,
      version: 1,
    );
    final now = DateTime.now().toUtc();
    // Done on a, now on p, c not yet.
    final work = LiveWork.start(
      crewUserIds: ['u'],
      workTypeId: 't',
      plotId: 'a',
      now: now.subtract(const Duration(minutes: 10)),
    ).switchTo('p', now.subtract(const Duration(minutes: 5)));
    await pumpMap(
      tester,
      running: true,
      started: work,
      plots: [plot('a', 5000), plot('p', 5000), plot('c', 10000)],
    );
    expect(find.text('0,50 von 2,00 ha'), findsOneWidget);
    await done(tester);
  });

  testWidgets('ticking off: a tap ticks the plot, no clock, done instead of stop', (tester) async {
    final work = LiveWork.start(
      crewUserIds: ['u'],
      workTypeId: 't',
      check: true,
      now: DateTime.now().toUtc(),
    ).toggle('a', DateTime.now().toUtc());
    final calls = await pumpMap(tester, running: true, started: work);
    expect(find.text('1 Schlag abgehakt'), findsOneWidget);
    expect(find.byType(LiveElapsed), findsNothing);
    expect(find.text('Pause'), findsNothing);
    await tester.tap(find.text('Fertig'));
    await tester.tap(find.text('Liste'));
    expect(calls, ['finish', 'list']);
    await done(tester);
  });

  testWidgets('the total time ticks on by itself', (tester) async {
    // Five minutes on one plot; nothing else rebuilds the screen.
    final work = LiveWork.start(
      crewUserIds: ['u'],
      workTypeId: 't',
      plotId: 'p',
      now: DateTime.now().toUtc().subtract(const Duration(minutes: 5)),
    );
    await tester.runAsync(() async {
      await tester.pumpWidget(MaterialApp(home: LiveElapsed(work: work)));
      final before = tester.widget<Text>(find.byType(Text)).data;
      await Future<void>.delayed(const Duration(milliseconds: 1100));
      await tester.pump();
      expect(tester.widget<Text>(find.byType(Text)).data, isNot(before));
    });
    await done(tester);
  });
}
