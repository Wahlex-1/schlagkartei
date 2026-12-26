import '../api/api_client.dart';
import '../core/season.dart';
import 'crop_purpose.dart';
import 'plot.dart';

/// Built-in choices of the plot description (ADR-099); any other text is the
/// farm's own wording and shown as written.
const trainingKeys = ['flat_bow', 'half_bow', 'cordon', 'minimal', 'reverse'];

/// Trainings that come with one or two canes.
const caneTrainings = {'flat_bow', 'half_bow'};
const soilKeys = ['all_green', 'alternate_green', 'all_open'];
const tillageKeys = ['plough', 'mulch_till', 'direct_drill'];

/// Answers about the catch crop before the season's crop, stored in the words of the
/// N-Düngeplaner RLP (`ARABLE_CATCH_CROP` on the server), which need the kind and the
/// time of incorporation (ADR-109). Other text is the farm's own.
const noCatchCrop = 'keine';
const catchCropKeys = [
  noCatchCrop,
  'abgefrorene Nichtleguminose',
  'Herbst-eingearb. Nichtlegumin.',
  'Frühjahr-eingearb. Nichtlegumin.',
  'abgefrorene Leguminose',
  'Herbst-eingearb. Leguminose',
  'Frühjahr-eingearb. 50%-Leguminose',
  'Frühjahr-eingearb. Leguminose',
  'Futter-Nichtleguminose',
  'Futterleguminose',
];

/// The wine year asked for: the running season (November to October).
int currentWineYear(DateTime today) => seasonOf(today);

/// Whether the yearly question of [season] is unanswered: a vineyard needs an entry,
/// an arable plot its crop and an answer about the catch crop, also "keine" (ADR-109).
bool plotOpenIn(PlotInfo plot, int season) {
  final entry = plot.seasonIn(season);
  if (plot.kind != PlotKind.arable) return entry == null;
  return plot.cropIn(season) == null || (entry?.catchCrop ?? '').isEmpty;
}

/// Current plots not answered for the running season, asked from 1 November on.
List<PlotInfo> plotsOpenFor(List<PlotInfo> plots, DateTime today) {
  final season = currentWineYear(today);
  return [
    for (final p in plots)
      if (plotOpenIn(p, season)) p,
  ];
}

/// Where the rows of a plot get shorter.
class Taper {
  const Taper({required this.side, required this.shortRows, required this.shortestM});

  factory Taper.fromJson(Map<String, dynamic> j) => Taper(
    side: j['side'] as String,
    shortRows: j['short_rows'] as int,
    shortestM: (j['shortest_m'] as num).toDouble(),
  );

  /// Compass point: n, ne, e, se, s, sw, w, nw.
  final String side;
  final int shortRows;
  final double shortestM;
}

/// Rows estimated from the outline by the server.
class PlotShape {
  const PlotShape({
    required this.azimuthDeg,
    required this.azimuthSource,
    required this.widthM,
    required this.extentM,
    required this.rowsM,
    required this.tapers,
    required this.headlandM,
    this.rowCount,
    this.rowCountSource,
    this.rowMinM,
    this.rowMaxM,
    this.rowMeanM,
    this.rowMetres,
    this.vines,
  });

  factory PlotShape.fromJson(Map<String, dynamic> j) {
    double? n(String key) => (j[key] as num?)?.toDouble();
    return PlotShape(
      azimuthDeg: (j['azimuth_deg'] as num).toDouble(),
      azimuthSource: j['azimuth_source'] as String,
      widthM: (j['width_m'] as num).toDouble(),
      extentM: (j['extent_m'] as num).toDouble(),
      rowCount: j['row_count'] as int?,
      rowCountSource: j['row_count_source'] as String?,
      rowMinM: n('row_min_m'),
      rowMaxM: n('row_max_m'),
      rowMeanM: n('row_mean_m'),
      rowMetres: n('row_metres'),
      vines: j['vines'] as int?,
      rowsM: [for (final r in j['rows_m'] as List<dynamic>) (r as num).toDouble()],
      tapers: [
        for (final t in j['tapers'] as List<dynamic>) Taper.fromJson(t as Map<String, dynamic>),
      ],
      headlandM: (j['headland_m'] as num).toDouble(),
    );
  }

  final double azimuthDeg;

  /// entered, tracks or outline.
  final String azimuthSource;
  final double widthM;
  final double extentM;
  final int? rowCount;

  /// entered or spacing.
  final String? rowCountSource;
  final double? rowMinM;
  final double? rowMaxM;
  final double? rowMeanM;
  final double? rowMetres;
  final int? vines;
  final List<double> rowsM;
  final List<Taper> tapers;
  final double headlandM;
}

/// One plot in the yearly question.
class SurveyPlot {
  const SurveyPlot({
    required this.plotId,
    required this.name,
    required this.kind,
    required this.open,
    this.entry,
    this.previous,
    this.cropName,
    this.crop,
    this.previousCrop,
  });

  factory SurveyPlot.fromJson(Map<String, dynamic> j) {
    PlotSeasonInfo? season(Object? v) =>
        v == null ? null : PlotSeasonInfo.fromJson(v as Map<String, dynamic>);
    PlotCropInfo? crop(Object? v) =>
        v == null ? null : PlotCropInfo.fromJson(v as Map<String, dynamic>);
    return SurveyPlot(
      plotId: j['plot_id'] as String,
      name: j['name'] as String,
      kind: PlotKind.values.byName(j['kind'] as String),
      entry: season(j['entry']),
      previous: season(j['previous']),
      cropName: j['crop_name'] as String?,
      crop: crop(j['crop']),
      previousCrop: crop(j['previous_crop']),
      // Servers before ADR-109 only knew entries.
      open: j['open'] as bool? ?? j['entry'] == null,
    );
  }

  final String plotId;
  final String name;
  final PlotKind kind;
  final PlotSeasonInfo? entry;
  final PlotSeasonInfo? previous;
  final String? cropName;

  /// Arable: the crop of the season.
  final PlotCropInfo? crop;

  /// Arable: the last crop before the season (Vorfrucht), for information.
  final PlotCropInfo? previousCrop;
  final bool open;
}

class Survey {
  const Survey({
    required this.season,
    required this.currentSeason,
    required this.open,
    required this.plots,
    this.takesCrops = true,
    this.ownTraining = const [],
    this.ownSoil = const [],
    this.ownTillage = const [],
  });

  factory Survey.fromJson(Map<String, dynamic> j) {
    List<String> strings(String key) => [for (final s in j[key] as List<dynamic>) s as String];
    return Survey(
      season: j['season'] as int,
      currentSeason: j['current_season'] as int,
      open: j['open'] as int,
      takesCrops: j.containsKey('open_arable'),
      plots: [
        for (final p in j['plots'] as List<dynamic>) SurveyPlot.fromJson(p as Map<String, dynamic>),
      ],
      ownTraining: strings('own_training'),
      ownSoil: strings('own_soil'),
      ownTillage: strings('own_tillage'),
    );
  }

  final int season;
  final int currentSeason;
  final int open;
  final List<SurveyPlot> plots;

  /// False for servers before ADR-109, which would silently drop a crop.
  final bool takesCrops;

  int openOf(PlotKind kind) => plots.where((p) => p.kind == kind && p.open).length;
  final List<String> ownTraining;
  final List<String> ownSoil;
  final List<String> ownTillage;
}

/// The values to store for a season; null fields are cleared on [PlotDescriptionApi.save].
class SeasonValues {
  const SeasonValues({this.training, this.trainingCanes, this.soil, this.catchCrop, this.notes});

  factory SeasonValues.of(PlotSeasonInfo? s) => SeasonValues(
    training: s?.training,
    trainingCanes: s?.trainingCanes,
    soil: s?.soil,
    catchCrop: s?.catchCrop,
    notes: s?.notes,
  );

  final String? training;
  final int? trainingCanes;
  final String? soil;
  final String? catchCrop;
  final String? notes;

  Map<String, Object?> toJson() => {
    'training': training,
    'training_canes': caneTrainings.contains(training) ? trainingCanes : null,
    'soil': soil,
    'catch_crop': catchCrop,
    'notes': notes,
  };
}

/// Admin API of the plot description (online, rule 4).
class PlotDescriptionApi {
  PlotDescriptionApi(this._api);

  final ApiClient _api;

  Future<PlotShape> shape(String plotId) async => PlotShape.fromJson(
    await _api.get('/api/v1/admin/plots/$plotId/shape') as Map<String, dynamic>,
  );

  Future<Survey> survey([int? season]) async => Survey.fromJson(
    await _api.get('/api/v1/admin/plot-seasons${season == null ? '' : '?season=$season'}')
        as Map<String, dynamic>,
  );

  static Map<String, Object?> _crop(CropKey c) => {
    'crop_eppo_code': c.code,
    'crop_name': c.name,
    // Servers before ADR-113 leave it out.
    'purpose': c.purpose,
  };

  /// Creates ([version] null) or changes the values of [season]; with [crop] also the
  /// season's crop, replacing [currentCrop].
  Future<PlotSeasonInfo> save(
    String plotId,
    int season,
    SeasonValues values, {
    int? version,
    PlotCropInfo? currentCrop,
    CropKey? crop,
  }) async => PlotSeasonInfo.fromJson(
    await _api.put(
      '/api/v1/admin/plots/$plotId/seasons/$season',
      body: {
        'version': version,
        ...values.toJson(),
        if (crop != null) ...{'crop': _crop(crop), 'crop_version': currentCrop?.version},
      },
    ) as Map<String, dynamic>,
  );

  /// Last year's values for plots without an entry (of arable plots the tillage only)
  /// and/or [values] and [crop] for all of them.
  Future<Survey> bulk(
    int season,
    List<String> plotIds, {
    bool copyPrevious = false,
    Map<String, Object?> values = const {},
    CropKey? crop,
  }) async => Survey.fromJson(
    await _api.post(
      '/api/v1/admin/plot-seasons/bulk',
      body: {
        'season': season,
        'plot_ids': plotIds,
        'copy_previous': copyPrevious,
        'values': values,
        if (crop != null) 'crop': _crop(crop),
      },
    ) as Map<String, dynamic>,
  );
}
