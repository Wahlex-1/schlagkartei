import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/auth/auth_controller.dart';
import 'package:schlagkartei/core/time.dart';
import 'package:schlagkartei/farm/farm_type.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/plots/crop_purpose.dart';
import 'package:schlagkartei/plots/plot.dart';
import 'package:schlagkartei/plots/plot_description.dart';
import 'package:schlagkartei/ui/overview/plot_season_notice.dart';
import 'package:schlagkartei/ui/plots/plot_description_section.dart';
import 'package:schlagkartei/ui/plots/plot_season_survey_screen.dart';
import 'package:schlagkartei/ui/plots/plots_screen.dart';
import 'package:schlagkartei/ui/widgets/select_field.dart';

Map<String, Object?> _crop(int season, String code, String name) => {
  'id': '$code$season',
  'season': season,
  'crop_eppo_code': code,
  'crop_name': name,
  'version': 3,
};

Map<String, Object?> _entry(String plot, int season, {String? soil, String? catchCrop}) => {
  'id': '$plot$season',
  'plot_id': plot,
  'season': season,
  'soil': soil,
  'catch_crop': catchCrop,
  'version': 1,
};

Map<String, dynamic> _survey({bool old = false}) => {
  'season': 2027,
  'current_season': 2027,
  'open': 2,
  if (!old) ...{'open_vineyard': 1, 'open_arable': 1},
  'own_training': <String>[],
  'own_soil': <String>[],
  'own_tillage': <String>[],
  'plots': [
    {'plot_id': 'v', 'name': 'Bannäcker', 'kind': 'vineyard', if (!old) 'open': true},
    {
      'plot_id': 'f',
      'name': 'Langgewann',
      'kind': 'arable',
      'entry': _entry('f', 2027, catchCrop: 'keine'),
      'previous': _entry('f', 2026, soil: 'plough', catchCrop: 'Senf'),
      if (!old) ...{'previous_crop': _crop(2026, 'BEAVA', 'Zuckerrübe'), 'open': true},
    },
  ],
};

class _Api implements PlotDescriptionApi {
  _Api({this.old = false});

  final bool old;
  final calls = <String>[];

  @override
  Future<Survey> survey([int? season]) async => Survey.fromJson(_survey(old: old));

  @override
  Future<Survey> bulk(
    int season,
    List<String> plotIds, {
    bool copyPrevious = false,
    Map<String, Object?> values = const {},
    CropKey? crop,
  }) async {
    calls.add(
      'bulk $season $plotIds copy=$copyPrevious $values ${crop?.code}${crop?.purpose == null ? '' : '/${crop!.purpose}'}',
    );
    return Survey.fromJson(_survey(old: old));
  }

  @override
  Future<PlotSeasonInfo> save(
    String plotId,
    int season,
    SeasonValues values, {
    int? version,
    PlotCropInfo? currentCrop,
    CropKey? crop,
  }) async {
    calls.add(
      'save $plotId $season v$version ${values.catchCrop} ${values.soil} ${crop?.code}${crop?.purpose == null ? '' : '/${crop!.purpose}'}',
    );
    return PlotSeasonInfo(id: 'x', plotId: plotId, season: season, version: 2);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  _Api? api,
  FarmType farm = FarmType.all,
  List<PlotInfo> plots = const [],
}) async {
  tester.view.physicalSize = const Size(500, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        servicesProvider.overrideWithValue(null),
        plotDescriptionApiProvider.overrideWithValue(api),
        bvlCropSearchProvider.overrideWithValue((_) async => const []),
        farmTypeProvider.overrideWith((ref) => Stream.value(farm)),
        plotsProvider.overrideWithValue(AsyncData(plots)),
      ],
      child: MaterialApp(
        locale: const Locale('de'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Material(child: child),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

PlotInfo _plot(String id, PlotKind kind) => PlotInfo(
  id: id,
  name: id,
  kind: kind,
  polygons: const [],
  areaM2Calc: 1000,
  status: PlotStatus.active,
  validFrom: DateTime.utc(2020),
  needsReview: false,
  version: 1,
);

void main() {
  testWidgets('vineyards and fields are asked apart, each with its open count', (tester) async {
    final api = _Api();
    await _pump(tester, const PlotSeasonSurveyScreen(), api: api);
    expect(find.text('Weinbau (1)'), findsOneWidget);
    expect(find.text('Bannäcker'), findsOneWidget);
    expect(find.text('Langgewann'), findsNothing);

    await tester.tap(find.text('Ackerbau (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Bannäcker'), findsNothing);
    expect(
      find.text('Kultur fehlt · Keine Zwischenfrucht · Vorfrucht 2026: Zuckerrübe'),
      findsOneWidget,
    );

    // The crop for the selection comes from the list; nothing else is filled in.
    await tester.tap(find.text('Langgewann'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kultur setzen'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'winterweizen');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Winterweichweizen'));
    await tester.pumpAndSettle();
    // The quality of wheat is asked for once, it decides on the fertiliser need.
    await tester.tap(find.byType(SelectField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('E-Weizen').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();
    expect(api.calls, ['bulk 2027 [f] copy=false {} TRZAW/quality_e']);

    // Silage maize says it already.
    await tester.tap(find.text('Kultur setzen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Silomais'));
    await tester.pumpAndSettle();
    expect(api.calls.last, 'bulk 2027 [f] copy=false {} ZEAMX');

    await tester.tap(find.text('Zwischenfrucht setzen'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(SelectField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('abgefrorene Leguminose').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();
    // "Keine" is entered already and is only replaced after asking (ADR-115).
    expect(api.calls.last, 'bulk 2027 [f] copy=false {} ZEAMX');
    await tester.tap(find.text('Überschreiben'));
    await tester.pumpAndSettle();
    expect(api.calls.last, 'bulk 2027 [f] copy=false {catch_crop: abgefrorene Leguminose} null');

    await tester.tap(find.text('Bodenbearbeitung wie im Vorjahr').first);
    await tester.pumpAndSettle();
    expect(api.calls.last, 'bulk 2027 [f] copy=true {} null');
  });

  testWidgets('one field: last year only suggests the tillage', (tester) async {
    final api = _Api();
    await _pump(
      tester,
      Consumer(
        builder: (context, ref, _) => TextButton(
          onPressed: () => showSeasonSheet(
            context,
            ref,
            plotId: 'f',
            kind: PlotKind.arable,
            season: 2027,
            suggestion: const PlotSeasonInfo(
              id: 's',
              plotId: 'f',
              season: 2026,
              version: 1,
              soil: 'plough',
              catchCrop: 'Senf',
            ),
          ),
          child: const Text('öffnen'),
        ),
      ),
      api: api,
    );
    await tester.tap(find.text('öffnen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();
    expect(api.calls, ['save f 2027 vnull null plough null']);
  });

  testWidgets('one branch only: no switch; an older server takes no crop here', (tester) async {
    await _pump(
      tester,
      const PlotSeasonSurveyScreen(),
      api: _Api(old: true),
      farm: const FarmType(vineyard: false, arable: true),
    );
    expect(find.byType(SegmentedButton<PlotKind>), findsNothing);
    expect(find.textContaining('nach einem Update des Servers'), findsOneWidget);
    await tester.tap(find.text('Langgewann'));
    await tester.pumpAndSettle();
    expect(find.text('Kultur setzen'), findsNothing);
    expect(find.text('Zwischenfrucht setzen'), findsOneWidget);
  });

  testWidgets('the card on the overview counts from the plots on the device', (tester) async {
    final plots = [
      _plot('a', PlotKind.vineyard),
      _plot('b', PlotKind.arable),
      _plot('c', PlotKind.arable),
    ];
    final year = currentWineYear(AppTime.nowUtc().toLocal());
    await _pump(tester, const PlotSeasonNotice(), plots: plots);
    expect(find.text('Jahr $year: Schläge beschreiben'), findsOneWidget);
    expect(find.text('Offen: Weinbau 1, Ackerbau 2'), findsOneWidget);

    await _pump(
      tester,
      const PlotSeasonNotice(),
      plots: plots,
      farm: const FarmType(vineyard: false, arable: true),
    );
    expect(find.text('Kultur und Zwischenfrucht für 2 Schläge eintragen'), findsOneWidget);
  });
}
