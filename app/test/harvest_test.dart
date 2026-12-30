import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:schlagkartei/auth/app_services.dart';
import 'package:schlagkartei/auth/auth_controller.dart';
import 'package:schlagkartei/auth/session.dart';
import 'package:schlagkartei/data/database.dart';
import 'package:schlagkartei/farm/modules.dart';
import 'package:schlagkartei/harvest/harvest.dart';
import 'package:schlagkartei/harvest/harvest_repository.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/plots/plot.dart';
import 'package:schlagkartei/sync/sync_api.dart';
import 'package:schlagkartei/sync/sync_service.dart';
import 'package:schlagkartei/ui/harvest/harvest_load_screen.dart';
import 'package:schlagkartei/ui/harvest/harvest_screen.dart';
import 'package:schlagkartei/ui/plots/plot_groups_screen.dart';
import 'package:schlagkartei/ui/plots/plots_screen.dart';
import 'package:schlagkartei/ui/products/product_texts.dart';

import 'support/overview_farm.dart' show plot;

/// Harvest: loads, their split between plots and the yield per plot (ADR-131).

HarvestPart _part(String plot, double kg, {double share = 1, double area = 8000}) =>
    HarvestPart(plotId: plot, share: share, areaM2: area * share, kg: kg);

HarvestLoad _load(
  String id,
  List<HarvestPart> parts, {
  int season = 2026,
  double? oechsle,
  HarvestSplit split = HarvestSplit.area,
  String? corrects,
  RowSyncState state = RowSyncState.synced,
}) => HarvestLoad(
  id: id,
  harvestedOn: DateTime.utc(season, 9, 14),
  season: season,
  netKg: parts.fold(0, (s, p) => s + p.kg),
  parts: parts,
  split: split,
  oechsle: oechsle,
  correctsId: corrects,
  createdBy: 'me',
  syncState: state,
);

HarvestMark _mark(String id, {bool finished = true, String plot = 'p1'}) =>
    HarvestMark(id: id, plotId: plot, season: 2026, finished: finished, createdBy: 'me');

class _Memory implements HarvestRepository {
  _Memory([List<HarvestLoad>? loads]) : loads = loads ?? [];

  final List<HarvestLoad> loads;
  final marks = <HarvestMark>[];

  @override
  Stream<HarvestData> watch() => Stream.value(HarvestData(loads: loads, marks: marks));

  @override
  Future<void> save({
    List<HarvestLoad> loads = const [],
    List<HarvestMark> marks = const [],
  }) async {
    this.loads.addAll(loads);
    this.marks.addAll(marks);
  }

  @override
  void dispose() {}
}

class _Services extends Fake implements AppServices {
  _Services(this.harvest);

  @override
  final HarvestRepository harvest;

  @override
  final session = Session(
    server: Uri.parse('https://hof.invalid'),
    deviceId: 'd',
    user: const SessionUser(id: 'me', displayName: 'Erika', role: Role.staff, language: 'de'),
  );
}

class _Server implements SyncApi {
  final pushed = <PushItem>[];
  var changes = <PulledChange>[];

  @override
  Future<List<PushResult>> push(List<PushItem> items) async {
    pushed.addAll(items);
    return [for (final i in items) PushResult(id: i.id, status: PushStatus.accepted)];
  }

  @override
  Future<PullPage> pull(int cursor) async => cursor > 0
      ? PullPage(changes: const [], cursor: cursor, hasMore: false)
      : PullPage(changes: changes, cursor: changes.length, hasMore: false);
}

Future<_Memory> _show(
  WidgetTester tester,
  Widget screen, {
  _Memory? memory,
  double width = 420,
}) async {
  tester.view.physicalSize = Size(width, 3200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repo = memory ?? _Memory();
  final plots = [
    plot('p1', 'Kirchberg'),
    plot('p2', 'Sonnenhang', m2: 4000),
    plot('p3', 'Langacker', kind: PlotKind.arable),
  ];
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        servicesProvider.overrideWithValue(_Services(repo)),
        farmModulesProvider.overrideWith((ref) => Stream.value(FarmModules.defaults)),
        plotsProvider.overrideWithValue(AsyncData(plots)),
        knownPlotsProvider.overrideWithValue({for (final p in plots) p.id: p}),
        allPlotGroupsProvider.overrideWithValue(const []),
      ],
      child: MaterialApp.router(
        locale: const Locale('de'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: GoRouter(
          initialLocation: '/start/form',
          routes: [
            GoRoute(
              path: '/start',
              builder: (_, _) => const Scaffold(body: Text('Start')),
              routes: [GoRoute(path: 'form', builder: (_, _) => screen)],
            ),
          ],
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return repo;
}

Finder _in(String label) => find.widgetWithText(TextFormField, label);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  test('beets in November and ice wine in January belong to the year they grew in', () {
    expect(harvestSeasonOf(DateTime.utc(2026, 9, 14)), 2026);
    expect(harvestSeasonOf(DateTime.utc(2026, 11, 20)), 2026);
    expect(harvestSeasonOf(DateTime.utc(2027, 1, 8)), 2026);
    expect(harvestSeasonOf(DateTime.utc(2027, 6, 28)), 2027);
  });

  test('a weight with a thousands separator is read as such', () {
    expect(parseKg('12.340'), 12340);
    expect(parseKg('1.012.340,5'), 1012340.5);
    expect(parseKg('12 340'), 12340);
    expect(parseKg('850,5'), 850.5);
    expect(parseKg('850.5'), 850.5);
    expect(parseKg(''), isNull);
    expect(parseKg('viel'), isNull);
  });

  test('the parts of a weight always add up exactly', () {
    expect(splitWeight(1000, [1, 1, 1]), [334, 333, 333]);
    expect(splitWeight(6000, [8000, 4000]), [4000, 2000]);
    for (final (net, weights) in <(double, List<double>)>[
      (12340.5, [0.31, 0.77, 1.94, 0.02]),
      (7.0, [1.0, 1, 1, 1, 1, 1, 1, 1, 1]),
      (0.1, [3.0, 5.0]),
    ]) {
      final parts = splitWeight(net, weights);
      expect(parts.fold(0, (s, p) => s + (p * 10).round()), (net * 10).round());
    }
  });

  test('several loads from the same rows share them, a whole plot stays whole', () {
    final loads = partsOfLoads(
      const [
        HarvestChoice(plotId: 'p1', plotAreaM2: 8000, share: 0.3, rows: 12, rowsTotal: 40),
        HarvestChoice(plotId: 'p2', plotAreaM2: 4000),
      ],
      [3000, 1000],
    );
    expect(loads.map((l) => l.first.rows), [9, 3]);
    expect(loads.fold(0.0, (s, l) => s + l.first.areaM2), closeTo(2400, 0.01));
    expect(loads.map((l) => l.last.whole), [true, true]);
    for (final (i, net) in [3000, 1000].indexed) {
      expect(loads[i].fold(0.0, (s, p) => s + p.kg), net);
    }
  });

  group('yield of a plot', () {
    Map<String, PlotHarvest> plots(List<HarvestLoad> loads, [List<HarvestMark>? marks]) =>
        HarvestData(loads: loads, marks: marks ?? const []).plotsIn(2026, (_) => 8000);

    test('counts the harvested part until the plot is finished', () {
      final loads = [
        _load('a', [_part('p1', 2000, share: 0.25)], oechsle: 80),
        _load('b', [_part('p1', 1000, share: 0.25)], oechsle: 95),
      ];
      final open = plots(loads)['p1']!;
      expect(open.finished, isFalse);
      expect(open.harvestedM2, 4000);
      expect(open.kgPerHa, 7500);
      expect(open.oechsle, 85);
      expect(open.estimated, isFalse);
      expect(plots(loads, [_mark('1')])['p1']!.kgPerHa, 3750);
      // The latest mark counts.
      expect(plots(loads, [_mark('2', finished: false), _mark('1')])['p1']!.finished, isFalse);
    });

    test('several loads from the whole plot count its area once', () {
      final h = plots([
        _load('a', [_part('p1', 4000)]),
        _load('b', [_part('p1', 4000)]),
      ])['p1']!;
      expect(h.harvestedM2, 8000);
      expect(h.kgPerHa, 10000);
      expect(h.loads, 2);
    });

    test('is an estimate where a load was shared out by area', () {
      final parts = [_part('p1', 4000), _part('p2', 4000)];
      expect(plots([_load('a', parts)])['p1']!.estimated, isTrue);
      expect(plots([_load('a', parts, split: HarvestSplit.manual)])['p1']!.estimated, isFalse);
    });

    test('leaves out what was corrected, deleted or refused', () {
      final old = _load('a', [_part('p1', 4000)]);
      final refused = _load('d', [_part('p1', 9000)], state: RowSyncState.rejected);
      final data = HarvestData(
        loads: [
          old,
          old.reversal(id: 'b', createdBy: 'me'),
          _load('c', [_part('p1', 4200)], corrects: 'a'),
          refused,
        ],
        marks: const [],
      );
      expect(data.plotsIn(2026, (_) => 8000)['p1']!.kg, 4200);
      // A refused load stays visible until the person deletes it.
      expect(data.loads.map((l) => l.id), ['d', 'c']);
      final cleared = HarvestData(
        loads: [
          refused,
          HarvestLoad(
            id: 'e',
            harvestedOn: refused.harvestedOn,
            season: 2026,
            netKg: 9000,
            parts: refused.parts,
            split: refused.split,
            isReversal: true,
            correctsId: 'd',
            createdBy: 'me',
            syncState: RowSyncState.rejected,
          ),
        ],
        marks: const [],
      );
      expect(cleared.loads, isEmpty);
    });
  });

  test('is recorded offline, sent and read back', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final server = _Server();
    final sync = SyncService(db: db, api: server);
    addTearDown(() async {
      await sync.dispose();
      await db.close();
    });
    final repo = LocalHarvestRepository(db: db, onWritten: () {});
    final load = _load('l1', [_part('p1', 4000.5, share: 0.3)], oechsle: 85.5);
    await repo.save(loads: [load], marks: [_mark('m1')]);
    var data = await repo.watch().first;
    expect(data.loads.single.syncState, RowSyncState.pending);
    expect(data.loads.single.harvestedOn, load.harvestedOn);
    expect(data.finishedIn(2026), {'p1'});

    await sync.run();
    expect(server.pushed.map((p) => p.table), ['harvest_loads', 'harvest_marks']);
    final payload = server.pushed.first.payload;
    expect(payload['harvested_on'], '2026-09-14');
    expect(payload['net_kg'], '4000.5');
    expect((payload['parts']! as List).single, {
      'plot_id': 'p1',
      'share': '0.300000',
      'rows': null,
      'rows_total': null,
      'area_m2': '2400.0',
      'kg': '4000.5',
    });

    server.changes = [
      PulledChange(
        table: 'harvest_loads',
        id: 'l2',
        serverSeq: 1,
        data: {
          ...payload,
          'net_kg': '100.0',
          'created_at': '2026-09-14T10:00:00Z',
          'created_by': 'u2',
          'device_id': null,
        },
      ),
    ];
    await db.setPullCursor(0);
    await sync.run();
    data = await repo.watch().first;
    expect(
      {for (final l in data.loads) l.id: l.syncState},
      {'l1': RowSyncState.synced, 'l2': RowSyncState.synced},
    );
  });

  group('form', () {
    testWidgets('a load from rows of one plot', (tester) async {
      final repo = await _show(tester, const HarvestLoadScreen(plotId: 'p1'));
      await _tap(tester, find.widgetWithText(ChoiceChip, 'Zeilen'));
      await tester.enterText(_in('Zeilen geerntet'), '10');
      await tester.enterText(_in('Zeilen insgesamt'), '40');
      await tester.enterText(_in('Gewicht netto'), '3.250');
      await tester.enterText(_in('Oechsle'), '84');
      await tester.pumpAndSettle();
      expect(find.text('Geerntet: 20,0 a'), findsOneWidget);
      await _tap(tester, find.text('Speichern').last);

      final load = repo.loads.single;
      expect(load.netKg, 3250);
      expect(load.oechsle, 84);
      expect((load.parts.single.rows, load.parts.single.rowsTotal), (10, 40));
      expect(load.parts.single.areaM2, 2000);
      expect(repo.marks, isEmpty);
      expect(find.text('Start'), findsOneWidget);
    });

    testWidgets('knows the rows of a plot from an earlier load', (tester) async {
      const part = HarvestPart(
        plotId: 'p1',
        share: 0.5,
        areaM2: 4000,
        kg: 100,
        rows: 20,
        rowsTotal: 40,
      );
      await _show(
        tester,
        const HarvestLoadScreen(plotId: 'p1'),
        memory: _Memory([
          _load('a', [part], season: 2020),
        ]),
      );
      await _tap(tester, find.widgetWithText(ChoiceChip, 'Zeilen'));
      expect(find.widgetWithText(TextFormField, '40'), findsOneWidget);
    });

    testWidgets('nothing is saved while something is missing', (tester) async {
      final repo = await _show(tester, const HarvestLoadScreen(plotId: 'p1'));
      await _tap(tester, find.widgetWithText(ChoiceChip, 'Prozent'));
      await tester.enterText(_in('Anteil vom Schlag'), '120');
      await _tap(tester, find.text('Speichern').last);
      expect(repo.loads, isEmpty);
      expect(find.text('Mehr als 0 bis 100'), findsOneWidget);
      expect(find.text('Gewicht in kg eintragen'), findsOneWidget);
    });

    testWidgets('full and empty weight, moisture for grain, finished at once', (tester) async {
      final repo = await _show(tester, const HarvestLoadScreen(plotId: 'p3'));
      await _tap(tester, find.widgetWithText(ChoiceChip, 'Voll und leer'));
      await tester.enterText(_in('Voll gewogen'), '18.400');
      await tester.enterText(_in('Leer gewogen'), '6.200');
      await tester.enterText(_in('Feuchte'), '14,2');
      await tester.pumpAndSettle();
      expect(_in('Oechsle'), findsNothing);
      expect(find.text('Netto: 12.200 kg'), findsOneWidget);
      await _tap(tester, find.text('Fertig abgeerntet'));
      await _tap(tester, find.text('Speichern').last);
      final load = repo.loads.single;
      expect((load.netKg, load.grossKg, load.tareKg), (12200, 18400, 6200));
      expect(load.moisturePct, 14.2);
      expect(repo.marks.single.finished, isTrue);
    });

    testWidgets('several loads at once from two plots, then the next', (tester) async {
      final today = berlinToday();
      final last = HarvestLoad(
        id: 'a',
        harvestedOn: today,
        season: harvestSeasonOf(today),
        netKg: 6000,
        parts: [_part('p1', 4000), _part('p2', 2000, area: 4000)],
        split: HarvestSplit.area,
        createdBy: 'me',
      );
      final repo = await _show(tester, const HarvestLoadScreen(), memory: _Memory([last]));
      await _tap(tester, find.text('Wie bei der letzten Fuhre: Kirchberg, Sonnenhang'));
      await _tap(tester, find.text('Weitere Fuhre von denselben Schlägen'));
      await tester.enterText(_in('Gewicht netto').first, '3000');
      await tester.enterText(_in('Gewicht netto').last, '1500');
      await tester.pumpAndSettle();
      expect(find.text('Zusammen: 4.500 kg'), findsOneWidget);
      // By area: two thirds and one third.
      expect(find.text('3.000 kg'), findsOneWidget);
      expect(find.text('1.500 kg'), findsOneWidget);
      await _tap(tester, find.text('Speichern und nächste Fuhre'));
      expect(repo.loads.skip(1).map((l) => l.netKg), [3000, 1500]);
      expect(repo.loads.last.parts.map((p) => p.kg), [1000, 500]);
      expect(_in('Gewicht netto'), findsOneWidget);
      expect(find.text('Kirchberg'), findsWidgets);
    });

    testWidgets('own split has to add up', (tester) async {
      final repo = await _show(
        tester,
        const HarvestLoadScreen(loadId: 'a'),
        memory: _Memory([
          _load('a', [_part('p1', 4000), _part('p2', 2000, area: 4000)]),
        ]),
      );
      await _tap(tester, find.text('Selbst eintragen'));
      await tester.enterText(_in('Kirchberg'), '4500');
      await _tap(tester, find.text('Speichern').last);
      expect(find.text('Zu viel verteilt: 500 kg'), findsOneWidget);
      expect(repo.loads, hasLength(1));
      await tester.enterText(_in('Sonnenhang'), '1500');
      await _tap(tester, find.text('Speichern').last);
      // Changed as a reversal plus the new load (rule 2).
      final [_, reversal, load] = repo.loads;
      expect((reversal.isReversal, reversal.correctsId), (true, 'a'));
      expect((load.isReversal, load.correctsId), (false, 'a'));
      expect(load.parts.map((p) => p.kg), [4500, 1500]);
    });
  });

  for (final width in [360.0, 1100.0]) {
    testWidgets('the year by plots and loads at $width', (tester) async {
      final today = berlinToday();
      final season = harvestSeasonOf(today);
      final repo = _Memory([
        _load('a', [_part('p1', 8000)], season: season, oechsle: 85),
        _load('b', [_part('p3', 60000)], season: season),
      ]);
      await _show(tester, const HarvestScreen(), memory: repo, width: width);
      expect(find.text('8.000 kg · 10.000 kg/ha'), findsOneWidget);
      expect(find.text('10.000 kg/ha · 85 °Oe · vorläufig'), findsOneWidget);
      expect(find.text('750,0 dt/ha · vorläufig'), findsOneWidget);
      await _tap(tester, find.text('Fuhren'));
      expect(find.text('8.000 kg · Kirchberg'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
