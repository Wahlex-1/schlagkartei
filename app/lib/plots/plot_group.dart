import 'dart:ui';

import '../core/season.dart';

import 'plot.dart';

/// Groups the app derives from the plot data; they cannot be edited (ADR-027).
enum AutoGroup { variety, newPlanting, lastPlanting }

/// The planting season [day] belongs to: from 1 November on, the coming year,
/// so this year's plantings then count as last year's (ADR-054).
int plantingSeason(DateTime day) => seasonOf(day);

/// Named set of plots, e.g. a site or a spraying round (ADR-027).
class PlotGroupInfo {
  const PlotGroupInfo({
    required this.id,
    required this.name,
    required this.color,
    required this.plotIds,
    required this.version,
    this.auto,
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

  /// Set for derived groups; [name] is then the variety or the planting year.
  final AutoGroup? auto;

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

/// One group per variety of the current vineyards, plus the vineyards planted
/// in this and last planting season, counted from [today] (local date).
/// Fallow plots belong to none of them (ADR-054).
List<PlotGroupInfo> autoPlotGroups(List<PlotInfo> plots, DateTime today) {
  final season = plantingSeason(today);
  final vineyards = [
    for (final p in plots)
      if (p.kind == PlotKind.vineyard && p.status != PlotStatus.cleared) p,
  ];
  final byVariety = <String, List<PlotInfo>>{};
  for (final p in vineyards) {
    if (p.varietyId != null && p.varietyName != null) (byVariety[p.varietyId!] ??= []).add(p);
  }
  List<String> plantedIn(int year) => [
    for (final p in vineyards)
      if (p.plantingYear == year) p.id,
  ];
  final planted = plantedIn(season);
  final plantedBefore = plantedIn(season - 1);
  final varieties = byVariety.values.toList()
    ..sort(
      (a, b) => a.first.varietyName!.toLowerCase().compareTo(b.first.varietyName!.toLowerCase()),
    );
  return [
    if (planted.isNotEmpty)
      PlotGroupInfo(
        id: 'auto:planted:$season',
        name: '$season',
        color: '#43A047',
        plotIds: planted,
        version: 0,
        auto: AutoGroup.newPlanting,
      ),
    if (plantedBefore.isNotEmpty)
      PlotGroupInfo(
        id: 'auto:planted:${season - 1}',
        name: '${season - 1}',
        color: '#9E9D24',
        plotIds: plantedBefore,
        version: 0,
        auto: AutoGroup.lastPlanting,
      ),
    for (final members in varieties)
      PlotGroupInfo(
        id: 'auto:variety:${members.first.varietyId}',
        name: members.first.varietyName!,
        color: (members.first.varietyIsRed ?? false) ? '#8E244D' : '#C0A000',
        plotIds: [for (final p in members) p.id],
        version: 0,
        auto: AutoGroup.variety,
      ),
  ];
}
