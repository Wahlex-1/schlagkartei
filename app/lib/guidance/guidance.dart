import '../plots/geometry.dart';

/// File formats for steering terminals (ADR-090); the names are the API's.
enum GuidanceFormat { fendt, isoxml, shapefile, trimble, cnh, kml }

class GuidanceParcel {
  const GuidanceParcel({
    required this.label,
    required this.district,
    required this.partial,
    required this.inCadastre,
  });

  factory GuidanceParcel.fromJson(Map<String, dynamic> j) => GuidanceParcel(
    label: j['label'] as String,
    district: j['district'] as String,
    partial: j['partial'] as bool,
    inCadastre: j['in_cadastre'] as bool,
  );

  final String label;
  final String district;

  /// The plot holds only part of this parcel.
  final bool partial;
  final bool inCadastre;
}

/// A plot with its boundary from the cadastral parcels.
class GuidancePlot {
  const GuidancePlot({
    required this.id,
    required this.name,
    required this.parcels,
    required this.problem,
    required this.partial,
    required this.areaM2,
    required this.partAreaM2,
    required this.polygons,
    required this.partPolygons,
    required this.outline,
    this.fieldName,
  });

  factory GuidancePlot.fromJson(Map<String, dynamic> j) => GuidancePlot(
    id: j['plot_id'] as String,
    name: j['name'] as String,
    fieldName: j['field_name'] as String?,
    parcels: [
      for (final p in j['parcels'] as List<dynamic>)
        GuidanceParcel.fromJson(p as Map<String, dynamic>),
    ],
    problem: j['problem'] as String?,
    partial: j['partial'] as bool,
    areaM2: (j['area_m2'] as num).toDouble(),
    partAreaM2: (j['part_area_m2'] as num).toDouble(),
    polygons: parsePolygons(j['geometry']),
    partPolygons: parsePolygons(j['part_geometry']),
    outline: parsePolygons(j['outline']),
  );

  final String id;
  final String name;
  final String? fieldName;
  final List<GuidanceParcel> parcels;

  /// Null when the plot can be exported, else `no_parcels` or `parcel_not_in_cadastre`.
  final String? problem;
  final bool partial;
  final double areaM2;
  final double partAreaM2;

  /// Whole parcels, united.
  final List<PolygonRings> polygons;

  /// Only the parts inside the plot; empty unless [partial].
  final List<PolygonRings> partPolygons;

  /// The drawn outline, only for plots without a boundary from the cadastre.
  final List<PolygonRings> outline;

  bool get exportable => problem == null && polygons.isNotEmpty;

  /// What the map shows: the boundary, or the outline of a plot that has none.
  List<PolygonRings> get shape => polygons.isNotEmpty ? polygons : outline;

  double areaFor({required bool part}) => part && partial ? partAreaM2 : areaM2;
}

/// Query of the export: chosen plots, and those exported with their parts only.
Map<String, Object> guidanceQuery(
  GuidanceFormat format,
  Iterable<String> plotIds, {
  Iterable<String> partPlotIds = const [],
}) => {
  'format': format.name,
  'plot_ids': plotIds.toList(),
  if (partPlotIds.isNotEmpty) 'part_plot_ids': partPlotIds.toList(),
};

String guidanceFileName(GuidanceFormat format, DateTime day) =>
    'lenksystem_${format.name}_'
    '${day.year.toString().padLeft(4, '0')}-'
    '${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}.zip';
