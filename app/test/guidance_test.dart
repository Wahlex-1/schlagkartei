import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/auth/auth_controller.dart';
import 'package:schlagkartei/guidance/guidance.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/ui/admin/guidance_export_screen.dart';

Map<String, Object?> _square(double west, double south, double size) => {
  'type': 'MultiPolygon',
  'coordinates': [
    [
      [
        [west, south],
        [west + size, south],
        [west + size, south + size],
        [west, south + size],
        [west, south],
      ],
    ],
  ],
};

final _json = <Map<String, Object?>>[
  {
    'plot_id': 'halb',
    'name': 'Halb',
    'field_name': 'Am Berg',
    'parcels': [
      {'label': '103', 'district': 'Testdorf', 'partial': true, 'in_cadastre': true},
      {'label': '104', 'district': 'Testdorf', 'partial': false, 'in_cadastre': true},
    ],
    'problem': null,
    'partial': true,
    'area_m2': 20000.0,
    'part_area_m2': 15000.0,
    'geometry': _square(8.08, 49.13, 0.002),
    'part_geometry': _square(8.08, 49.13, 0.0015),
    'outline': null,
  },
  {
    'plot_id': 'gezeichnet',
    'name': 'Nur gezeichnet',
    'field_name': null,
    'parcels': <Object>[],
    'problem': 'no_parcels',
    'partial': false,
    'area_m2': 0,
    'part_area_m2': 0,
    'geometry': null,
    'part_geometry': null,
    'outline': _square(8.083, 49.13, 0.001),
  },
];

List<GuidancePlot> get _plots => [for (final j in _json) GuidancePlot.fromJson(j)];

void main() {
  test('plots are read with their boundary, part and outline', () {
    final [halb, drawn] = _plots;
    expect(halb.exportable, isTrue);
    expect(halb.polygons, hasLength(1));
    expect(halb.partPolygons, hasLength(1));
    expect(halb.areaFor(part: false), 20000);
    expect(halb.areaFor(part: true), 15000);
    expect(halb.parcels.where((p) => p.partial).map((p) => p.label), ['103']);

    expect(drawn.exportable, isFalse);
    expect(drawn.polygons, isEmpty);
    expect(drawn.shape, hasLength(1), reason: 'shown by its drawn outline');
    expect(drawn.areaFor(part: true), 0);
  });

  test('query names the format, the plots and those exported in part', () {
    expect(guidanceQuery(GuidanceFormat.isoxml, ['a', 'b']), {
      'format': 'isoxml',
      'plot_ids': ['a', 'b'],
    });
    expect(guidanceQuery(GuidanceFormat.trimble, ['a'], partPlotIds: ['a']), {
      'format': 'trimble',
      'plot_ids': ['a'],
      'part_plot_ids': ['a'],
    });
    expect(
      guidanceFileName(GuidanceFormat.kml, DateTime(2026, 12, 3)),
      'lenksystem_kml_2026-12-03.zip',
    );
  });

  testWidgets('partly held parcel is reported and its part only taken when chosen', (tester) async {
    tester.view.physicalSize = const Size(1000, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          servicesProvider.overrideWithValue(null),
          guidancePlotsProvider.overrideWith((ref) async => _plots),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('de'),
          home: const GuidanceExportScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Noch kein Schlag ausgewählt'), findsOneWidget);
    expect(
      find.textContaining('FendtONE – Feld je Schlag'),
      findsOneWidget,
      reason: 'Fendt by default',
    );
    final export = find.widgetWithText(FilledButton, 'Exportieren');
    expect(tester.widget<FilledButton>(export).onPressed, isNull);

    await tester.tap(find.byType(PopupMenuButton<bool>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alle auswählen'));
    await tester.pumpAndSettle();

    // the plot without parcels is left out
    expect(find.textContaining('1 Schlag · 2,00 ha'), findsOneWidget);
    expect(
      find.text('Halb hat nur einen Teil von Flurstück 103. Exportiert wird das ganze Flurstück.'),
      findsOneWidget,
    );
    expect(tester.widget<FilledButton>(export).onPressed, isNotNull);

    await tester.tap(find.text('Nur den Teil des Schlags exportieren'));
    await tester.pumpAndSettle();
    expect(find.textContaining('1 Schlag · 1,50 ha'), findsOneWidget);
  });

  testWidgets('problem texts name the plot', (tester) async {
    late AppLocalizations l10n;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('de'),
        home: Builder(
          builder: (context) {
            l10n = AppLocalizations.of(context);
            return const SizedBox();
          },
        ),
      ),
    );
    final [halb, drawn] = _plots;
    expect(guidanceProblemText(l10n, halb), isNull);
    expect(
      guidanceProblemText(l10n, drawn),
      startsWith('Nur gezeichnet: Kein Flurstück hinterlegt'),
    );
  });
}
