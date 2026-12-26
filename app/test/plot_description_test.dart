import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/plots/plot.dart';
import 'package:schlagkartei/plots/plot_description.dart';
import 'package:schlagkartei/ui/plots/description_texts.dart';

PlotInfo _plot(
  String id, {
  PlotKind kind = PlotKind.vineyard,
  List<PlotSeasonInfo> seasons = const [],
  List<PlotCropInfo> crops = const [],
}) => PlotInfo(
  id: id,
  name: id,
  kind: kind,
  polygons: const [],
  areaM2Calc: 1000,
  status: PlotStatus.active,
  validFrom: DateTime.utc(2020),
  needsReview: false,
  version: 1,
  seasons: seasons,
  crops: crops,
);

PlotSeasonInfo _season(String plotId, int year, {String? soil, String? catchCrop}) =>
    PlotSeasonInfo(
      id: '$plotId-$year',
      plotId: plotId,
      season: year,
      soil: soil,
      catchCrop: catchCrop,
      version: 1,
    );

PlotCropInfo _wheat(int season) => PlotCropInfo(
  id: 'w$season',
  season: season,
  cropEppoCode: 'TRZAW',
  cropName: 'Winterweichweizen',
  version: 1,
);

void main() {
  test('the wine year is the season November to October, named after October', () {
    expect(currentWineYear(DateTime(2026, 10, 31)), 2026);
    expect(currentWineYear(DateTime(2026, 11, 1)), 2027);
    expect(currentWineYear(DateTime(2027, 2, 28)), 2027);
  });

  test('open plots all through the season, from 1 November on (ADR-109)', () {
    final plots = [
      _plot('a', seasons: [_season('a', 2027)]),
      _plot('b', seasons: [_season('b', 2026)]),
      _plot('c'),
    ];
    List<String> open(DateTime day) => [for (final p in plotsOpenFor(plots, day)) p.id];
    expect(open(DateTime(2026, 10, 31)), ['a', 'c']);
    expect(open(DateTime(2026, 11, 1)), ['b', 'c']);
    expect(open(DateTime(2027, 2, 10)), ['b', 'c']);
    expect(open(DateTime(2027, 10, 31)), ['b', 'c']);
  });

  test('an arable plot is answered with its crop and the catch crop, also "keine"', () {
    PlotInfo field({List<PlotCropInfo> crops = const [], PlotSeasonInfo? season}) =>
        _plot('f', kind: PlotKind.arable, crops: crops, seasons: [?season]);
    final answered = _season('f', 2027, catchCrop: noCatchCrop);

    expect(plotOpenIn(field(crops: [_wheat(2027)], season: answered), 2027), isFalse);
    expect(plotOpenIn(field(season: answered), 2027), isTrue);
    expect(plotOpenIn(field(crops: [_wheat(2026)], season: answered), 2027), isTrue);
    // An entry from before ADR-109 without a word about the catch crop.
    final old = _season('f', 2027, soil: 'plough');
    expect(plotOpenIn(field(crops: [_wheat(2027)], season: old), 2027), isTrue);
  });

  test('canes only go with bows', () {
    expect(
      const SeasonValues(training: 'flat_bow', trainingCanes: 2).toJson()['training_canes'],
      2,
    );
    expect(
      const SeasonValues(training: 'cordon', trainingCanes: 2).toJson()['training_canes'],
      isNull,
    );
  });

  test('shape from the server', () {
    final shape = PlotShape.fromJson({
      'azimuth_deg': 12.5,
      'azimuth_source': 'tracks',
      'width_m': 40.0,
      'extent_m': 100.0,
      'row_count': 20,
      'row_count_source': 'entered',
      'row_min_m': 30.0,
      'row_max_m': 96.0,
      'row_mean_m': 70.0,
      'row_metres': 1400.0,
      'vines': 1166,
      'rows_m': [96.0, 30.0],
      'tapers': [
        {'side': 'e', 'short_rows': 9, 'shortest_m': 30.0},
      ],
      'headland_m': 2.0,
    });
    expect(shape.tapers.single.side, 'e');
    expect(shape.vines, 1166);
  });

  testWidgets('texts for trainings, soil and the estimate', (tester) async {
    late AppLocalizations l10n;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('de'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) {
            l10n = AppLocalizations.of(context);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(trainingText(l10n, 'half_bow', 2), '2 Halbbögen');
    expect(trainingText(l10n, 'flat_bow', 1), '1 Flachbogen');
    expect(trainingText(l10n, 'Pergola', null), 'Pergola');
    expect(soilText(l10n, 'alternate_green'), 'Jede 2. Gasse begrünt');
    final summary = seasonSummary(
      l10n,
      const PlotSeasonInfo(
        id: 's',
        plotId: 'p',
        season: 2027,
        version: 1,
        training: 'minimal',
        soil: 'all_open',
      ),
    );
    expect(summary, 'Minimalschnitt · Alle Gassen offen');
    final facts = shapeFacts(
      l10n,
      const PlotShape(
        azimuthDeg: 0,
        azimuthSource: 'outline',
        widthM: 40,
        extentM: 100,
        rowCount: 20,
        rowCountSource: 'entered',
        rowMinM: 30,
        rowMaxM: 96,
        rowMeanM: 70,
        rowsM: [96, 30],
        tapers: [Taper(side: 'e', shortRows: 9, shortestM: 30)],
        headlandM: 2,
      ),
      'de',
    );
    expect(
      facts.firstWhere((f) => f.$1 == l10n.shapeTaper).$2,
      'nach Osten: 9 kürzere Zeilen, die kürzeste 30 m',
    );
  });
}
