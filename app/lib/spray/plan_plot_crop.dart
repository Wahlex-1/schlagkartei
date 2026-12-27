/// The crop an arable plot of a treatment is chosen for (ADR-111, ADR-124).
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
