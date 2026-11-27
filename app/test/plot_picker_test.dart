import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/plots/plot.dart';
import 'package:schlagkartei/plots/plot_group.dart';
import 'package:schlagkartei/ui/plots/plot_map_picker.dart';
import 'package:schlagkartei/ui/plots/plot_picker_dialog.dart';

PlotInfo _plot(int i) => PlotInfo(
  id: 'p$i',
  name: 'Schlag $i',
  kind: PlotKind.vineyard,
  polygons: const [],
  areaM2Calc: 5000,
  status: PlotStatus.active,
  validFrom: DateTime.utc(2020),
  needsReview: false,
  version: 1,
);

Widget _app(Widget Function(BuildContext) open) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('de'),
  home: Builder(builder: (c) => Scaffold(body: open(c))),
);

void main() {
  testWidgets('on a phone the plot list scrolls, however many groups there are', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final plots = [for (var i = 0; i < 60; i++) _plot(i)];
    final groups = [
      for (var g = 0; g < 14; g++)
        PlotGroupInfo(id: 'g$g', name: 'Gruppe $g', color: '#00ff00', plotIds: ['p$g'], version: 1),
    ];
    await tester.pumpWidget(
      _app(
        (c) => TextButton(
          onPressed: () => showPlotPicker(c, plots: plots, selected: const [], groups: groups),
          child: const Text('öffnen'),
        ),
      ),
    );
    await tester.tap(find.text('öffnen'));
    await tester.pumpAndSettle();

    final list = find.byType(ListView).last;
    expect(tester.getSize(list).height, greaterThan(200));
    await tester.drag(list, const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(find.text('Schlag 30'), findsOneWidget);
  });

  testWidgets('entering work: plots from the list, the chosen ones kept', (tester) async {
    List<String>? result;
    await tester.pumpWidget(
      _app(
        (c) => TextButton(
          onPressed: () async =>
              result = await showPlotMapPicker(c, plots: [_plot(1), _plot(2)], selected: ['p1']),
          child: const Text('öffnen'),
        ),
      ),
    );
    await tester.tap(find.text('öffnen'));
    await tester.pumpAndSettle();

    // Without outlines there is only the list.
    expect(find.text('Schlag 2'), findsOneWidget);
    expect(find.text('1 Schlag · 0,50 ha'), findsOneWidget);
    await tester.tap(find.text('Schlag 2'));
    await tester.pumpAndSettle();
    expect(find.text('2 Schläge · 1,00 ha'), findsOneWidget);

    await tester.tap(find.text('Fertig (2)'));
    await tester.pumpAndSettle();
    expect(result, ['p1', 'p2']);
  });

  testWidgets('every plot choice opens map and list, with the groups as shortcuts', (tester) async {
    List<String>? result;
    final group = PlotGroupInfo(
      id: 'g',
      name: 'Riesling',
      color: '#00ff00',
      plotIds: const ['p2', 'p3'],
      version: 1,
    );
    await tester.pumpWidget(
      _app(
        (c) => TextButton(
          onPressed: () async => result = await showPlotPicker(
            c,
            plots: [_plot(1), _plot(2), _plot(3)],
            selected: const ['p1'],
            groups: [group],
          ),
          child: const Text('öffnen'),
        ),
      ),
    );
    await tester.tap(find.text('öffnen'));
    await tester.pumpAndSettle();

    expect(find.byType(PlotMapPicker), findsOneWidget);
    expect(find.text('Karte'), findsOneWidget);
    expect(find.text('Liste'), findsOneWidget);
    await tester.tap(find.text('Riesling (2)'));
    await tester.pumpAndSettle();
    expect(find.text('3 Schläge · 1,50 ha'), findsOneWidget);

    await tester.tap(find.text('Fertig (3)'));
    await tester.pumpAndSettle();
    expect(result, ['p1', 'p2', 'p3']);
  });
}
