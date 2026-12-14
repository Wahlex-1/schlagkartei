import '../api/api_client.dart';

/// Other farms' AKh/ha for one work type: only median and middle half (ADR-059).
class BenchmarkOthers {
  BenchmarkOthers.fromJson(Map<String, dynamic> j)
    : farms = j['farms'] as int,
      median = (j['median'] as num).toDouble(),
      p25 = (j['p25'] as num).toDouble(),
      p75 = (j['p75'] as num).toDouble();

  final int farms;
  final double median;
  final double p25;
  final double p75;
}

/// The same values for the plots with one training group in the wine year (ADR-099).
class BenchmarkTraining {
  BenchmarkTraining.fromJson(Map<String, dynamic> j)
    : training = j['training'] as String,
      own = (j['own_akh_ha'] as num?)?.toDouble(),
      ownHours = (j['own_hours'] as num).toDouble(),
      ownAreaHa = (j['own_area_ha'] as num).toDouble(),
      others = j['others'] == null
          ? null
          : BenchmarkOthers.fromJson(j['others'] as Map<String, dynamic>);

  /// bow (flat and half bow), cordon, minimal or reverse.
  final String training;
  final double? own;
  final double ownHours;
  final double ownAreaHa;
  final BenchmarkOthers? others;
}

class BenchmarkRow {
  BenchmarkRow.fromJson(Map<String, dynamic> j)
    : key = j['key'] as String,
      name = {for (final e in (j['name'] as Map<String, dynamic>).entries) e.key: '${e.value}'},
      own = (j['own_akh_ha'] as num?)?.toDouble(),
      ownHours = (j['own_hours'] as num).toDouble(),
      ownAreaHa = (j['own_area_ha'] as num).toDouble(),
      others = j['others'] == null
          ? null
          : BenchmarkOthers.fromJson(j['others'] as Map<String, dynamic>),
      thesis = [for (final v in j['thesis'] as List<dynamic>) (v as num?)?.toDouble()],
      ktblMin = (j['ktbl_min'] as num?)?.toDouble(),
      ktblMax = (j['ktbl_max'] as num?)?.toDouble(),
      ktblNote = j['ktbl_note'] as String?,
      byTraining = [
        for (final t in j['by_training'] as List<dynamic>? ?? const [])
          BenchmarkTraining.fromJson(t as Map<String, dynamic>),
      ];

  final String key;
  final Map<String, String> name;

  /// AKh/ha per pass, field time without travel; null without own work.
  final double? own;
  final double ownHours;
  final double ownAreaHa;
  final BenchmarkOthers? others;

  /// Farm a and farm c of the master's thesis; null where not recorded.
  final List<double?> thesis;
  final double? ktblMin;
  final double? ktblMax;
  final String? ktblNote;

  /// Only training groups the farm has plots of in the wine year.
  final List<BenchmarkTraining> byTraining;

  String label(String language) => name[language] ?? name['de'] ?? key;

  /// Where the own value lies against the KTBL value: -1 below, 0 within, 1 above.
  int? againstKtbl() {
    final v = own;
    if (v == null || ktblMin == null || ktblMax == null) return null;
    if (v < ktblMin!) return -1;
    if (v > ktblMax!) return 1;
    return 0;
  }
}

class Benchmark {
  Benchmark.fromJson(Map<String, dynamic> j)
    : season = j['season'] as int,
      joined = j['joined'] as bool,
      othersReachable = j['others_reachable'] as bool,
      minFarms = j['min_farms'] as int?,
      approved = j['approved'] as bool? ?? false,
      rows = [
        for (final r in j['rows'] as List<dynamic>)
          BenchmarkRow.fromJson(r as Map<String, dynamic>),
      ];

  final int season;
  final bool joined;
  final bool othersReachable;
  final int? minFarms;

  /// False until the researcher has approved the farm (ADR-059).
  final bool approved;
  final List<BenchmarkRow> rows;
}

Future<Benchmark> loadBenchmark(ApiClient api, int season) async => Benchmark.fromJson(
  await api.get('/api/v1/admin/benchmark', query: {'season': '$season'}) as Map<String, dynamic>,
);
