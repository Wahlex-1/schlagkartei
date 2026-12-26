import '../products/product.dart';

/// `spray_plans.status` (docs/SPEC.md §4).
enum SprayPlanStatus { draft, released, done }

/// The crop an arable plot of a plan is treated for (ADR-111).
class PlanPlotCrop {
  const PlanPlotCrop({required this.plotId, required this.season, required this.cropEppoCode});

  factory PlanPlotCrop.fromJson(Map<String, dynamic> j) => PlanPlotCrop(
    plotId: j['plot_id'] as String,
    season: j['season'] as int,
    cropEppoCode: j['crop_eppo_code'] as String,
  );

  final String plotId;
  final int season;
  final String cropEppoCode;

  Map<String, Object?> toJson() => {
    'plot_id': plotId,
    'season': season,
    'crop_eppo_code': cropEppoCode,
  };
}

class SprayPlanItemInfo {
  const SprayPlanItemInfo({
    required this.productId,
    required this.dosePerHa,
    this.useIds = const [],
    this.id,
    this.position = 0,
  });

  factory SprayPlanItemInfo.fromJson(Map<String, dynamic> j) => SprayPlanItemInfo(
    id: j['id'] as String?,
    productId: j['product_id'] as String,
    dosePerHa: _num(j['dose_per_ha']),
    useIds: [for (final u in j['use_ids'] as List<dynamic>? ?? const []) u as String],
    position: j['position'] as int? ?? 0,
  );

  final String? id;
  final String productId;

  /// In the product's unit per hectare (l/ha, kg/ha).
  final double dosePerHa;

  /// Authorised uses the product is applied for, at most one per crop (ADR-111).
  final List<String> useIds;
  final int position;

  Map<String, Object?> toJson() => {
    'product_id': productId,
    'dose_per_ha': dosePerHa,
    'use_ids': useIds,
  };
}

/// A spray plan with its products (ADR-026).
class SprayPlanInfo {
  const SprayPlanInfo({
    required this.id,
    required this.plannedDate,
    required this.plotIds,
    required this.treatedSharePct,
    required this.waterLPerHa,
    required this.tankVolumeL,
    required this.status,
    required this.items,
    required this.version,
    this.plotCrops = const [],
    this.bbchStage,
    this.notes,
  });

  factory SprayPlanInfo.fromJson(Map<String, dynamic> j) => SprayPlanInfo(
    id: j['id'] as String,
    plannedDate: parseDate(j['planned_date'])!,
    plotIds: [for (final p in j['plot_ids'] as List<dynamic>) p as String],
    treatedSharePct: _num(j['treated_share_pct']),
    waterLPerHa: _num(j['water_l_per_ha']),
    tankVolumeL: _num(j['tank_volume_l']),
    status: SprayPlanStatus.values.byName(j['status'] as String),
    plotCrops: [
      for (final c in j['plot_crops'] as List<dynamic>? ?? const [])
        PlanPlotCrop.fromJson(c as Map<String, dynamic>),
    ],
    bbchStage: j['bbch_stage'] as String?,
    notes: j['notes'] as String?,
    items: [
      for (final i in j['items'] as List<dynamic>)
        SprayPlanItemInfo.fromJson(i as Map<String, dynamic>),
    ]..sort((a, b) => a.position.compareTo(b.position)),
    version: j['version'] as int,
  );

  final String id;

  /// Calendar day, UTC midnight.
  final DateTime plannedDate;
  final List<String> plotIds;
  final double treatedSharePct;
  final double waterLPerHa;
  final double tankVolumeL;
  final SprayPlanStatus status;

  /// Empty for plans from before ADR-111 or from an older server.
  final List<PlanPlotCrop> plotCrops;

  /// Expected stage for the checks; the record needs its own.
  final String? bbchStage;
  final String? notes;
  final List<SprayPlanItemInfo> items;
  final int version;
}

/// Editable content of a plan, as sent to the API.
class SprayPlanDraft {
  const SprayPlanDraft({
    required this.plannedDate,
    required this.plotIds,
    required this.treatedSharePct,
    required this.waterLPerHa,
    required this.tankVolumeL,
    required this.items,
    this.plotCrops = const [],
    this.bbchStage,
    this.notes,
  });

  final DateTime plannedDate;
  final List<String> plotIds;
  final double treatedSharePct;
  final double waterLPerHa;
  final double tankVolumeL;
  final List<SprayPlanItemInfo> items;
  final List<PlanPlotCrop> plotCrops;
  final String? bbchStage;
  final String? notes;

  /// Season of the crop per plot id, as the checks take it.
  Map<String, int> get cropSeasons => {for (final c in plotCrops) c.plotId: c.season};

  Map<String, Object?> toJson() => {
    'planned_date':
        '${plannedDate.year.toString().padLeft(4, '0')}-'
        '${plannedDate.month.toString().padLeft(2, '0')}-'
        '${plannedDate.day.toString().padLeft(2, '0')}',
    'plot_ids': plotIds,
    'treated_share_pct': treatedSharePct,
    'water_l_per_ha': waterLPerHa,
    'tank_volume_l': tankVolumeL,
    'plot_crops': [for (final c in plotCrops) c.toJson()],
    'bbch_stage': bbchStage,
    'notes': notes,
    'items': [for (final i in items) i.toJson()],
  };
}

/// Accepts numbers and numeric strings (decimals may arrive as "400.0").
double _num(Object? value) => switch (value) {
  final num v => v.toDouble(),
  final String v => double.parse(v),
  _ => throw FormatException('not a number: $value'),
};
