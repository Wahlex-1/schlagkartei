import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:schlagkartei/auth/auth_controller.dart';
import 'package:schlagkartei/farm/farm_type.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/map/base_map.dart';
import 'package:schlagkartei/plots/crop_purpose.dart';
import 'package:schlagkartei/plots/geometry.dart';
import 'package:schlagkartei/plots/plot.dart';
import 'package:schlagkartei/plots/plot_description.dart';
import 'package:schlagkartei/plots/plot_group.dart';
import 'package:schlagkartei/plots/survey_change.dart';
import 'package:schlagkartei/ui/plots/plot_description_section.dart';
import 'package:schlagkartei/ui/plots/plot_groups_screen.dart';
import 'package:schlagkartei/ui/plots/plot_season_survey_screen.dart';
import 'package:schlagkartei/ui/plots/plots_screen.dart';
import 'package:schlagkartei/ui/theme.dart';
import 'package:schlagkartei/ui/widgets/select_field.dart';

Map<String, Object?> _entry(String plot, int season, Map<String, Object?> values) => {
  'id': '$plot$season',
  'plot_id': plot,
  'season': season,
  'version': 1,
  ...values,
};

Map<String, Object?> _crop(int season, String code, String name) => {
  'id': '$code$season',
  'season': season,
  'crop_eppo_code': code,
  'crop_name': name,
  'version': 1,
};

const _wheat = ('TRZAW', 'Winterweichweizen');
const _beet = ('BEAVA', 'Zuckerrübe');

/// Keeps what is set, as the server does.
class _Api implements PlotDescriptionApi {
  final calls = <String>[];
  final entries = <String, Map<String, Object?>>{
    'v2': {'training': 'cordon'},
    'f2': {'catch_crop': 'keine'},
    'f3': {'catch_crop': 'Senf'},
  };
  final crops = <String, (String, String)>{'f2': _wheat, 'f3': _wheat};

  @override
  Future<Survey> survey([int? season]) async {
    final plots = [
      for (var i = 1; i <= 4; i++)
        {
          'plot_id': 'v$i',
          'name': 'Weinberg $i',
          'kind': 'vineyard',
          'open': entries['v$i'] == null,
          if (entries['v$i'] case final e?) 'entry': _entry('v$i', 2027, e),
          if (i == 1) 'previous': _entry('v1', 2026, {'training': 'flat_bow'}),
        },
      for (var i = 1; i <= 4; i++)
        {
          'plot_id': 'f$i',
          'name': 'Acker $i',
          'kind': 'arable',
          'open': crops['f$i'] == null || entries['f$i']?['catch_crop'] == null,
          if (entries['f$i'] case final e?) 'entry': _entry('f$i', 2027, e),
          if (crops['f$i'] case (final code, final name)) 'crop': _crop(2027, code, name),
          if (i != 2) 'previous_crop': _crop(2026, _beet.$1, _beet.$2),
        },
    ];
    return Survey.fromJson({
      'season': 2027,
      'current_season': 2027,
      'open': 0,
      'open_vineyard': 0,
      'open_arable': 0,
      'own_training': <String>[],
      'own_soil': <String>[],
      'own_tillage': <String>[],
      'plots': plots,
    });
  }

  @override
  Future<Survey> bulk(
    int season,
    List<String> plotIds, {
    bool copyPrevious = false,
    Map<String, Object?> values = const {},
    CropKey? crop,
  }) {
    calls.add('$plotIds copy=$copyPrevious $values ${crop?.code}');
    for (final id in plotIds) {
      if (values.isNotEmpty) entries[id] = {...?entries[id], ...values};
      if (crop != null) crops[id] = (crop.code, crop.name);
    }
    return survey();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Four plots side by side per branch; the last field has no outline.
PlotInfo _plot(String id, PlotKind kind, int column) {
  final west = 8.20 + column * 0.002 + (kind == PlotKind.arable ? 0.05 : 0);
  return PlotInfo(
    id: id,
    name: '${kind == PlotKind.arable ? 'Acker' : 'Weinberg'} $column',
    kind: kind,
    polygons: id == 'f4'
        ? const []
        : [
            PolygonRings([
              LatLng(49.100, west),
              LatLng(49.103, west),
              LatLng(49.103, west + 0.0018),
              LatLng(49.100, west + 0.0018),
            ]),
          ],
    areaM2Calc: 5000,
    varietyId: kind == PlotKind.vineyard && column < 4 ? 'r' : null,
    varietyName: kind == PlotKind.vineyard && column < 4 ? 'Riesling' : null,
    status: PlotStatus.active,
    validFrom: DateTime.utc(2020),
    needsReview: false,
    version: 1,
  );
}

final _plots = [
  for (final kind in PlotKind.values)
    for (var i = 1; i <= 4; i++) _plot('${kind == PlotKind.arable ? 'f' : 'v'}$i', kind, i),
];

const _group = PlotGroupInfo(
  id: 'g',
  name: 'Am Berg',
  color: '#1565C0',
  // A vineyard and two fields; f9 is a closed period.
  plotIds: ['v1', 'f1', 'f2', 'f9'],
  version: 1,
);

Future<void> pumpSurvey(
  WidgetTester tester,
  PlotDescriptionApi api, {
  Size size = const Size(390, 844),
  double text = 1,
  double tabBar = 0,
  Key? key,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.view.padding = FakeViewPadding(bottom: tabBar);
  tester.view.viewPadding = FakeViewPadding(bottom: tabBar);
  tester.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        servicesProvider.overrideWithValue(null),
        plotDescriptionApiProvider.overrideWithValue(api),
        bvlCropSearchProvider.overrideWithValue((_) async => const []),
        farmTypeProvider.overrideWith((ref) => Stream.value(FarmType.all)),
        plotsProvider.overrideWithValue(AsyncData(_plots)),
        plotGroupsProvider.overrideWithValue(const AsyncData([_group])),
      ],
      child: RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const PlotSeasonSurveyScreen(),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> tapText(WidgetTester tester, String text) async {
  final found = find.text(text).last;
  await tester.ensureVisible(found);
  await tester.pumpAndSettle();
  await tester.tap(found);
  await tester.pumpAndSettle();
}

Offset _onMap(WidgetTester tester, int column) {
  // The names sit in the middle of the outlines.
  return tester.getCenter(find.text('Acker $column').first);
}

Future<void> _pickOption(WidgetTester tester, String option) async {
  await tester.tap(find.byType(SelectField<String>));
  await tester.pumpAndSettle();
  await tester.tap(find.text(option).last);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Speichern'));
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => Directory.systemTemp.path,
    );
  });

  testWidgets('list and map share the selection and its actions', (tester) async {
    final api = _Api();
    await pumpSurvey(tester, api);
    await tapText(tester, 'Ackerbau (2)');
    await tapText(tester, 'Acker 1');
    expect(find.text('1 ausgewählt'), findsOneWidget);

    await tapText(tester, 'Karte');
    expect(find.byType(BaseMap), findsOneWidget);
    expect(find.text('1 ausgewählt'), findsOneWidget);
    expect(find.text('Kultur setzen'), findsOneWidget);
    // Open and done, told by a sign; the chosen one has a second sign.
    expect(find.byIcon(Icons.check_box), findsNWidgets(2)); // plot and legend
    expect(find.byIcon(Icons.done_all), findsNWidgets(3)); // two plots and legend

    await tester.tapAt(_onMap(tester, 2));
    await tester.pumpAndSettle();
    expect(find.text('2 ausgewählt'), findsOneWidget);
    await tester.tapAt(_onMap(tester, 1));
    await tester.pumpAndSettle();
    expect(find.text('1 ausgewählt'), findsOneWidget);

    await tapText(tester, 'Liste');
    final checked = tester
        .widgetList<CheckboxListTile>(find.byType(CheckboxListTile))
        .where((t) => t.value!)
        .map((t) => (t.title! as Text).data);
    expect(checked, ['Acker 2']);
  });

  testWidgets('plots without an outline are counted on the map and found in the list', (
    tester,
  ) async {
    await pumpSurvey(tester, _Api());
    await tapText(tester, 'Ackerbau (2)');
    await tapText(tester, 'Acker 1');
    await tapText(tester, 'Karte');
    await tapText(tester, '1 Schlag fehlt auf der Karte. In der Liste zeigen');
    expect(find.text('Acker 4'), findsOneWidget);
    expect(find.text('Acker 1'), findsNothing);
    expect(find.text('1 ausgewählt'), findsOneWidget);
    await tester.tap(find.byTooltip('Löschen'));
    await tester.pumpAndSettle();
    expect(find.text('Acker 1'), findsOneWidget);
  });

  testWidgets('a group chooses its plots of this branch, another tap takes them out', (
    tester,
  ) async {
    final api = _Api();
    await pumpSurvey(tester, api);
    expect(find.text('Am Berg · 0/1 · 1 offen'), findsOneWidget);
    expect(find.text('Riesling · 0/3 · 2 offen'), findsOneWidget);

    await tapText(tester, 'Ackerbau (2)');
    expect(find.text('Riesling · 0/3 · 2 offen'), findsNothing);
    for (final map in [false, true]) {
      await tapText(tester, map ? 'Karte' : 'Liste');
      await tapText(tester, 'Am Berg · 0/2 · 1 offen');
      expect(find.text('2 ausgewählt'), findsOneWidget);
      await tapText(tester, 'Am Berg · 2/2 · 1 offen');
      expect(find.textContaining('ausgewählt'), map ? findsOneWidget : findsNothing); // legend
    }

    // On fields also by crop: this season's and the one before.
    await tapText(tester, 'Winterweichweizen · 0/2');
    await tapText(tester, 'Vorfrucht 2026: Zuckerrübe · 1/3 · 2 offen');
    expect(find.text('4 ausgewählt'), findsOneWidget);
    await tester.tap(find.byTooltip('Auswahl aufheben'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Offene · 0/2');
    expect(find.text('2 ausgewählt'), findsOneWidget);
  });

  testWidgets('what is entered is named and kept unless it is to be overwritten', (tester) async {
    final api = _Api();
    await pumpSurvey(tester, api);
    await tapText(tester, 'Ackerbau (2)');
    await tapText(tester, 'Vorfrucht 2026: Zuckerrübe · 0/3 · 2 offen');
    await tapText(tester, 'Am Berg · 1/2 · 1 offen');

    // f1 and f4 are empty, f2 has "keine", f3 "Senf".
    await tapText(tester, 'Zwischenfrucht setzen');
    await _pickOption(tester, 'Keine Zwischenfrucht');
    expect(find.textContaining('Bei 1 von 4 Schlägen steht schon etwas anderes'), findsOneWidget);
    expect(find.text('Senf (1)'), findsOneWidget);
    await tapText(tester, 'Abbrechen');
    expect(api.calls, isEmpty);

    await tapText(tester, 'Zwischenfrucht setzen');
    await _pickOption(tester, 'Keine Zwischenfrucht');
    await tapText(tester, 'Nur leere füllen (2)');
    expect(api.calls, ['[f1, f4] copy=false {catch_crop: keine} null']);
    expect(api.entries['f3'], {'catch_crop': 'Senf'});

    // The selection stays, so the next value follows.
    await tapText(tester, 'Zwischenfrucht setzen');
    await _pickOption(tester, 'Keine Zwischenfrucht');
    await tapText(tester, 'Überschreiben');
    expect(api.calls.last, '[f3] copy=false {catch_crop: keine} null');
    await tapText(tester, 'Zwischenfrucht setzen');
    await _pickOption(tester, 'Keine Zwischenfrucht');
    expect(find.text('Das steht dort schon überall.'), findsOneWidget);
    expect(api.calls, hasLength(2));
  });

  testWidgets('a change made meanwhile on another device is not overwritten unasked', (
    tester,
  ) async {
    final api = _Api();
    await pumpSurvey(tester, api);
    await tapText(tester, 'Weinberg 3');
    api.entries['v3'] = {'training': 'minimal'};
    await tapText(tester, 'Erziehung setzen');
    await _pickOption(tester, 'Kordon');
    expect(find.text('Minimalschnitt (1)'), findsOneWidget);
    expect(api.calls, isEmpty);
  });

  testWidgets('vineyards of a group one after another, last year for those it knows', (
    tester,
  ) async {
    final api = _Api();
    await pumpSurvey(tester, api);
    await tapText(tester, 'Riesling · 0/3 · 2 offen');
    await tapText(tester, 'Wie im Vorjahr');
    expect(api.calls, ['[v1] copy=true {} null']);
    await tapText(tester, 'Bodenpflege setzen');
    await _pickOption(tester, 'Alle Gassen offen');
    expect(api.calls.last, '[v1, v2, v3] copy=true {soil: all_open} null');
    expect(find.text('3 ausgewählt'), findsOneWidget);
  });

  test('what a change would do to a plot', () {
    SurveyPlot plot({PlotCropInfo? crop, PlotSeasonInfo? entry}) => SurveyPlot(
      plotId: 'p',
      name: 'p',
      kind: PlotKind.arable,
      open: true,
      crop: crop,
      entry: entry,
    );
    PlotCropInfo wheat(String? purpose) => PlotCropInfo(
      id: 'c',
      season: 2027,
      cropEppoCode: _wheat.$1,
      cropName: _wheat.$2,
      purpose: purpose,
      version: 1,
    );
    String of(SurveyChange change, SurveyPlot p) {
      final r = change.sort([p]);
      return r.empty.isNotEmpty ? 'empty' : (r.same.isNotEmpty ? 'same' : 'other');
    }

    const eWheat = SurveyChange.crop((
      code: 'TRZAW',
      name: 'Winterweichweizen',
      purpose: 'quality_e',
    ));
    const noQuality = SurveyChange.crop((code: 'TRZAW', name: 'Winterweichweizen', purpose: null));
    expect(of(eWheat, plot()), 'empty');
    expect(of(eWheat, plot(crop: wheat(null))), 'empty'); // only adds the use
    expect(of(eWheat, plot(crop: wheat('quality_e'))), 'same');
    expect(of(noQuality, plot(crop: wheat('quality_e'))), 'other');

    PlotSeasonInfo bow(int? canes) => PlotSeasonInfo(
      id: 'e',
      plotId: 'p',
      season: 2027,
      version: 1,
      training: 'flat_bow',
      trainingCanes: canes,
    );
    const twoBows = SurveyChange(SurveyField.training, {
      'training': 'flat_bow',
      'training_canes': 2,
    });
    expect(of(twoBows, plot(entry: bow(null))), 'empty');
    expect(of(twoBows, plot(entry: bow(2))), 'same');
    expect(of(twoBows, plot(entry: bow(1))), 'other');
  });

  for (final (name, size, text) in [
    ('phone', const Size(390, 844), 1.0),
    ('phone with large text', const Size(390, 844), 1.6),
    ('phone lying down', const Size(844, 390), 1.0),
    ('browser', const Size(1280, 800), 1.0),
  ]) {
    testWidgets('$name: the bar covers neither the map controls nor the last plot', (tester) async {
      await pumpSurvey(tester, _Api(), size: size, text: text, tabBar: 60);
      await tester.tap(find.textContaining('Ackerbau'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Offene · 0/2');
      final bar = tester.getRect(find.byTooltip('Auswahl aufheben'));
      final list = find.byType(ListView).last;
      await tester.drag(list, const Offset(0, -3000));
      await tester.pumpAndSettle();
      expect(tester.getRect(find.text('Acker 4')).bottom, lessThan(bar.top));

      await tapText(tester, 'Karte');
      await tester.pumpAndSettle();
      final map = tester.getRect(find.byType(BaseMap));
      expect(map.bottom, lessThanOrEqualTo(tester.getRect(find.byTooltip('Auswahl aufheben')).top));
      expect(tester.getRect(find.byTooltip('Luftbild')).bottom, lessThanOrEqualTo(map.bottom));
      expect(tester.takeException(), isNull);
    });
  }
}
