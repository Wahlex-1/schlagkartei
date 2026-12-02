import 'plot.dart';

/// One plot proposed from the FNN or the Weinbaukartei (ADR-057). The server's
/// JSON is kept as it is and sent back unchanged when the plot is created.
class ImportProposal {
  ImportProposal.fromJson(this.json)
    : key = json['key'] as String,
      kind = PlotKind.values.byName(json['kind'] as String),
      name = json['name'] as String,
      variety = json['variety'] as String?,
      varietyIsNew = json['variety_is_new'] as bool? ?? false,
      rootstock = json['rootstock'] as String?,
      plantingYear = json['planting_year'] as int?,
      crops = [
        for (final c in json['crops'] as List<dynamic>)
          (season: (c as Map<String, dynamic>)['season'] as int, name: c['crop_name'] as String),
      ],
      parcels = [
        for (final p in json['parcels'] as List<dynamic>)
          (
            number: (p as Map<String, dynamic>)['parcel_number'] as String,
            district: p['district'] as String?,
            shareM2: double.parse('${p['share_m2']}'),
            takenBy: p['taken_by'] as String?,
          ),
      ],
      warnings = [for (final w in json['warnings'] as List<dynamic>) w as String],
      creatable = json['creatable'] as bool;

  final Map<String, dynamic> json;
  final String key;
  final PlotKind kind;
  final String name;
  final String? variety;
  final bool varietyIsNew;
  final String? rootstock;
  final int? plantingYear;
  final List<({int season, String name})> crops;
  final List<({String number, String? district, double shareM2, String? takenBy})> parcels;
  final List<String> warnings;
  final bool creatable;

  /// Area that would be created: the parcels not yet in another plot.
  double get areaM2 => parcels.fold(0, (s, p) => p.takenBy == null ? s + p.shareM2 : s);
}

class ImportPreview {
  ImportPreview.fromJson(Map<String, dynamic> j)
    : fnnYear = j['fnn_year'] as int?,
      wipYear = j['wip_year'] as int?,
      proposals = [
        for (final p in j['proposals'] as List<dynamic>)
          ImportProposal.fromJson(p as Map<String, dynamic>),
      ],
      skippedUses = [for (final s in j['skipped_uses'] as List<dynamic>) s as String],
      loadedDistricts = [
        for (final s in j['loaded_districts'] as List<dynamic>? ?? const []) s as String,
      ],
      failedDistricts = [
        for (final s in j['failed_districts'] as List<dynamic>? ?? const []) s as String,
      ];

  final int? fnnYear;
  final int? wipYear;
  final List<ImportProposal> proposals;
  final List<String> skippedUses;

  /// Districts the server fetched from the land survey office for this preview (names),
  /// and those it could not fetch (numbers), ADR-071.
  final List<String> loadedDistricts;
  final List<String> failedDistricts;
}
