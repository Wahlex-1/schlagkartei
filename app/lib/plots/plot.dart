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
    this.notes,
  });

  factory PlotCropInfo.fromJson(Map<String, dynamic> j) => PlotCropInfo(
    id: j['id'] as String,
    season: j['season'] as int,
    cropEppoCode: j['crop_eppo_code'] as String,
    cropName: j['crop_name'] as String,
    notes: j['notes'] as String?,
    version: j['version'] as int,
  );

  final String id;
  final int season;
  final String cropEppoCode;
  final String cropName;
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
  });

  /// From the admin API; variety names come from [varieties] (id -> (name, isRed)).
  factory PlotInfo.fromJson(Map<String, dynamic> j, Map<String, (String, bool)> varieties) {
    final varietyId = j['variety_id'] as String?;
    final variety = varieties[varietyId];
    return PlotInfo(
      id: j['id'] as String,
      name: j['name'] as String,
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
    );
  }

  final String id;
  final String name;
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

  /// Crop of an arable plot in [season] (harvest year).
  PlotCropInfo? cropIn(int season) => crops.where((c) => c.season == season).firstOrNull;
}

/// Accepts numbers and numeric strings (decimals may arrive as "1.20").
double? _num(Object? value) => switch (value) {
  final num v => v.toDouble(),
  final String v => double.tryParse(v),
  _ => null,
};
