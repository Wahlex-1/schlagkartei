import 'crop_purpose.dart';
import 'geometry.dart';

enum PlotKind { vineyard, arable }

enum PlotStatus { active, cleared }

/// Part of a cadastral parcel that belongs to a plot (Flurstücksebene).
class PlotParcelInfo {
  const PlotParcelInfo({
    required this.id,
    required this.districtNumber,
    required this.district,
    required this.flur,
    required this.parcelNumber,
    required this.shareM2,
    this.cadastralParcelId,
    this.parcelAreaM2,
    this.siteName,
    this.siteNumber,
    this.owned,
    this.cooperativeDelivery,
    this.polygons = const [],
  });

  factory PlotParcelInfo.fromJson(Map<String, dynamic> j) => PlotParcelInfo(
    id: j['id'] as String,
    cadastralParcelId: j['cadastral_parcel_id'] as String?,
    districtNumber: j['district_number'] as String,
    district: j['district'] as String,
    flur: j['flur'] as int,
    parcelNumber: j['parcel_number'] as String,
    parcelAreaM2: (j['parcel_area_m2'] as num?)?.toDouble(),
    shareM2: (j['share_m2'] as num).toDouble(),
    siteName: j['site_name'] as String?,
    siteNumber: j['site_number'] as String?,
    owned: j['owned'] as bool?,
    cooperativeDelivery: j['cooperative_delivery'] as bool?,
    polygons: parsePolygons(j['geometry']),
  );

  final String id;
  final String? cadastralParcelId;
  final String districtNumber;
  final String district;
  final int flur;
  final String parcelNumber;
  final double? parcelAreaM2;
  final double shareM2;
  final String? siteName;
  final String? siteNumber;
  final bool? owned;
  final bool? cooperativeDelivery;
  final List<PolygonRings> polygons;

  bool get isPartial => parcelAreaM2 != null && shareM2 < parcelAreaM2! - 1;

  /// Body for the admin API (PUT /plots/{id}/parcels).
  Map<String, Object?> toInput() => {
    'district_number': districtNumber,
    'parcel_number': parcelNumber,
    'cadastral_parcel_id': cadastralParcelId,
    'flur': flur,
    'district': district,
    'share_m2': shareM2,
    'site_name': siteName,
    'site_number': siteNumber,
    'owned': owned,
    'cooperative_delivery': cooperativeDelivery,
  };
}

class PlotCropInfo {
  const PlotCropInfo({
    required this.id,
    required this.season,
    required this.cropEppoCode,
    required this.cropName,
    required this.version,
    this.purpose,
    this.notes,
  });

  factory PlotCropInfo.fromJson(Map<String, dynamic> j) => PlotCropInfo(
    id: j['id'] as String,
    season: j['season'] as int,
    cropEppoCode: j['crop_eppo_code'] as String,
    cropName: j['crop_name'] as String,
    purpose: j['purpose'] as String?,
    notes: j['notes'] as String?,
    version: j['version'] as int,
  );

  final String id;
  final int season;
  final String cropEppoCode;
  final String cropName;

  /// As entered ([CropPurpose]); null where nothing was, see [grownFor].
  final String? purpose;

  /// What the crop is grown for: as entered, else what its name says.
  String? get grownFor => purpose ?? purposeOfName(cropEppoCode, cropName);
  final String? notes;
  final int version;
}

/// What changes yearly on a plot, per wine year (plot description, ADR-099).
/// [training] and [soil] hold a built-in key or the farm's own wording.
class PlotSeasonInfo {
  const PlotSeasonInfo({
    required this.id,
    required this.plotId,
    required this.season,
    required this.version,
    this.training,
    this.trainingCanes,
    this.soil,
    this.catchCrop,
    this.notes,
  });

  factory PlotSeasonInfo.fromJson(Map<String, dynamic> j) => PlotSeasonInfo(
    id: j['id'] as String,
    plotId: j['plot_id'] as String,
    season: j['season'] as int,
    training: j['training'] as String?,
    trainingCanes: j['training_canes'] as int?,
    soil: j['soil'] as String?,
    catchCrop: j['catch_crop'] as String?,
    notes: j['notes'] as String?,
    version: j['version'] as int,
  );

  final String id;
  final String plotId;
  final int season;
  final String? training;
  final int? trainingCanes;
  final String? soil;
  final String? catchCrop;
  final String? notes;
  final int version;
}

/// One validity period of a plot, with its parcels and crops (docs/SPEC.md §4).
class PlotInfo {
  const PlotInfo({
    required this.id,
    required this.name,
    required this.kind,
    required this.polygons,
    required this.areaM2Calc,
    required this.status,
    required this.validFrom,
    required this.needsReview,
    required this.version,
    this.areaM2Official,
    this.varietyId,
    this.varietyName,
    this.varietyIsRed,
    this.rootstock,
    this.plantingYear,
    this.rowSpacingM,
    this.vineSpacingM,
    this.rowCount,
    this.rowAzimuthDeg,
    this.trainingSystem,
    this.cropEppoCode,
    this.validTo,
    this.predecessorId,
    this.notes,
    this.parcels = const [],
    this.crops = const [],
    this.seasons = const [],
    this.fieldName,
    this.fieldLabel,
    String? unitName,
  }) : _unitName = unitName; // ignore: prefer_initializing_formals, named private parameter

  /// From the admin API; variety names come from [varieties] (id -> (name, isRed)).
  factory PlotInfo.fromJson(Map<String, dynamic> j, Map<String, (String, bool)> varieties) {
    final varietyId = j['variety_id'] as String?;
    final variety = varieties[varietyId];
    return PlotInfo(
      id: j['id'] as String,
      name: j['name'] as String,
      fieldName: j['field_name'] as String?,
      fieldLabel: j['field_label'] as String?,
      kind: PlotKind.values.byName(j['kind'] as String),
      polygons: parsePolygons(j['geometry']),
      areaM2Calc: (j['area_m2_calc'] as num).toDouble(),
      areaM2Official: (j['area_m2_official'] as num?)?.toDouble(),
      varietyId: varietyId,
      varietyName: variety?.$1,
      varietyIsRed: variety?.$2,
      rootstock: j['rootstock'] as String?,
      plantingYear: j['planting_year'] as int?,
      rowSpacingM: _num(j['row_spacing_m']),
      vineSpacingM: _num(j['vine_spacing_m']),
      rowCount: j['row_count'] as int?,
      rowAzimuthDeg: _num(j['row_azimuth_deg']),
      trainingSystem: j['training_system'] as String?,
      cropEppoCode: j['crop_eppo_code'] as String?,
      status: PlotStatus.values.byName(j['status'] as String),
      validFrom: DateTime.parse(j['valid_from'] as String),
      validTo: j['valid_to'] == null ? null : DateTime.parse(j['valid_to'] as String),
      predecessorId: j['predecessor_id'] as String?,
      needsReview: j['geometry_needs_review'] as bool,
      notes: j['notes'] as String?,
      version: j['version'] as int,
      parcels: [
        for (final p in j['parcels'] as List<dynamic>)
          PlotParcelInfo.fromJson(p as Map<String, dynamic>),
      ],
      crops: [
        for (final c in j['crops'] as List<dynamic>)
          if ((c as Map<String, dynamic>)['active'] as bool) PlotCropInfo.fromJson(c),
      ],
      seasons: [
        for (final s in j['seasons'] as List<dynamic>? ?? const [])
          if ((s as Map<String, dynamic>)['active'] as bool) PlotSeasonInfo.fromJson(s),
      ],
    );
  }

  final String id;

  /// The name shown to this person: the unit name or, if they chose so, the
  /// name after the Gewanne (ADR-052).
  final String name;

  /// Gewanne as in Weingut.db, e.g. "Beim Bierkeller".
  final String? fieldName;

  /// Name after the Gewanne, worked out by the server; null without a Gewanne.
  final String? fieldLabel;
  final String? _unitName;

  /// The plot's own name as stored (the unit name in Weingut.db).
  String get unitName => _unitName ?? name;
  final PlotKind kind;
  final List<PolygonRings> polygons;
  final double areaM2Calc;
  final double? areaM2Official;
  final String? varietyId;
  final String? varietyName;
  final bool? varietyIsRed;
  final String? rootstock;
  final int? plantingYear;
  final double? rowSpacingM;
  final double? vineSpacingM;
  final int? rowCount;
  final double? rowAzimuthDeg;
  final String? trainingSystem;
  final String? cropEppoCode;
  final PlotStatus status;
  final DateTime validFrom;
  final DateTime? validTo;
  final String? predecessorId;
  final bool needsReview;
  final String? notes;
  final int version;
  final List<PlotParcelInfo> parcels;
  final List<PlotCropInfo> crops;

  /// Yearly values, newest first (ADR-099).
  final List<PlotSeasonInfo> seasons;

  /// This plot as the person sees it; [byField] shows [fieldLabel] where there is one.
  PlotInfo named({required bool byField}) {
    final shown = byField ? fieldLabel ?? unitName : unitName;
    if (shown == name) return this;
    return PlotInfo(
      id: id,
      name: shown,
      unitName: unitName,
      fieldName: fieldName,
      fieldLabel: fieldLabel,
      kind: kind,
      polygons: polygons,
      areaM2Calc: areaM2Calc,
      areaM2Official: areaM2Official,
      varietyId: varietyId,
      varietyName: varietyName,
      varietyIsRed: varietyIsRed,
      rootstock: rootstock,
      plantingYear: plantingYear,
      rowSpacingM: rowSpacingM,
      vineSpacingM: vineSpacingM,
      rowCount: rowCount,
      rowAzimuthDeg: rowAzimuthDeg,
      trainingSystem: trainingSystem,
      cropEppoCode: cropEppoCode,
      status: status,
      validFrom: validFrom,
      validTo: validTo,
      predecessorId: predecessorId,
      needsReview: needsReview,
      notes: notes,
      version: version,
      parcels: parcels,
      crops: crops,
      seasons: seasons,
    );
  }

  /// Crop of an arable plot in [season] (harvest year).
  PlotCropInfo? cropIn(int season) => crops.where((c) => c.season == season).firstOrNull;

  /// Yearly values of [season] (wine year), if entered.
  PlotSeasonInfo? seasonIn(int season) => seasons.where((s) => s.season == season).firstOrNull;

  /// The newest yearly values up to [season].
  PlotSeasonInfo? latestSeason(int season) => seasons.where((s) => s.season <= season).firstOrNull;
}

/// Accepts numbers and numeric strings (decimals may arrive as "1.20").
double? _num(Object? value) => switch (value) {
  final num v => v.toDouble(),
  final String v => double.tryParse(v),
  _ => null,
};
