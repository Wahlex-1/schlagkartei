import 'dart:ui';

/// Named set of plots, e.g. a site or a spraying round (ADR-027).
class PlotGroupInfo {
  const PlotGroupInfo({
    required this.id,
    required this.name,
    required this.color,
    required this.plotIds,
    required this.version,
  });

  factory PlotGroupInfo.fromJson(Map<String, dynamic> j) => PlotGroupInfo(
    id: j['id'] as String,
    name: j['name'] as String,
    color: j['color'] as String,
    plotIds: [for (final p in j['plot_ids'] as List<dynamic>) p as String],
    version: j['version'] as int,
  );

  final String id;
  final String name;

  /// "#RRGGBB"
  final String color;

  /// Plot periods; may contain closed ones, callers match against current plots.
  final List<String> plotIds;
  final int version;

  Color get displayColor => Color(int.parse(color.substring(1), radix: 16) | 0xFF000000);
}

/// Colours offered for new groups.
const plotGroupColors = [
  '#2E7D32',
  '#1565C0',
  '#7B1FA2',
  '#C62828',
  '#EF6C00',
  '#00838F',
  '#6D4C41',
  '#546E7A',
];
