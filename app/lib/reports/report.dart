import 'dart:convert';
import 'dart:typed_data';

import 'package:intl/intl.dart';

import '../core/units.dart';
import 'machine_costs.dart';

export '../core/season.dart' show seasonOf;

(DateTime, DateTime) seasonBounds(int season) =>
    (DateTime.utc(season - 1, 11), DateTime.utc(season, 10, 31));

double _num(Object? v) => (v as num?)?.toDouble() ?? 0;

class LabourLine {
  LabourLine.fromJson(Map<String, dynamic> j)
    : plotId = j['plot_id'] as String?,
      workTypeId = j['work_type_id'] as String,
      fieldHours = _num(j['field_time_s']) / 3600,
      transitHours = _num(j['transit_time_s']) / 3600,
      workedAreaM2 = _num(j['worked_area_m2']),
      cost = _num(j['cost']),
      estimatedCost = _num(j['estimated_cost']),
      hoursWithoutRate = _num(j['hours_without_rate']);

  final String? plotId;
  final String workTypeId;
  final double fieldHours;
  final double transitHours;
  final double workedAreaM2;
  final double cost;

  /// Part of [cost] for work only ticked off, estimated from the task (ADR-080).
  final double estimatedCost;
  final double hoursWithoutRate;
}

class MachineLine {
  MachineLine.fromJson(Map<String, dynamic> j)
    : machineId = j['machine_id'] as String,
      plotId = j['plot_id'] as String?,
      workTypeId = j['work_type_id'] as String,
      hours = _num(j['time_s']) / 3600,
      cost = _num(j['cost']),
      estimatedCost = _num(j['estimated_cost']),
      hoursWithoutRate = _num(j['hours_without_rate']);

  final String machineId;
  final String? plotId;
  final String workTypeId;
  final double hours;
  final double cost;
  final double estimatedCost;
  final double hoursWithoutRate;
}

class MaterialLine {
  MaterialLine.fromJson(Map<String, dynamic> j)
    : plotId = j['plot_id'] as String,
      productId = j['product_id'] as String,
      quantity = _num(j['quantity']),
      cost = _num(j['cost']),
      quantityWithoutPrice = _num(j['quantity_without_price']),
      // Missing on older servers.
      kgNotConverted = _num(j['kg_not_converted'] ?? 0);

  final String plotId;
  final String productId;
  final double quantity;
  final double cost;
  final double quantityWithoutPrice;

  /// kg of fertiliser left out because its density is missing (ADR-110).
  final double kgNotConverted;
}

class ReportPlot {
  ReportPlot.fromJson(Map<String, dynamic> j)
    : id = j['id'] as String,
      name = j['name'] as String,
      varietyId = j['variety_id'] as String?,
      areaM2 = _num(j['area_m2']);

  final String id;
  final String name;
  final String? varietyId;
  final double areaM2;
}

/// Key figures and costs of a period from `GET /admin/reports`.
class ReportData {
  ReportData.fromJson(Map<String, dynamic> j)
    : firstDay = DateTime.parse('${j['first_day']}T00:00:00Z'),
      lastDay = DateTime.parse('${j['last_day']}T00:00:00Z'),
      includeTransit = j['include_transit'] as bool,
      labour = [
        for (final x in j['labour'] as List<dynamic>)
          LabourLine.fromJson(x as Map<String, dynamic>),
      ],
      machines = [
        for (final x in j['machines'] as List<dynamic>)
          MachineLine.fromJson(x as Map<String, dynamic>),
      ],
      machineYears = [
        // Older servers do not send it.
        for (final x in j['machine_years'] as List<dynamic>? ?? const [])
          MachineYear.fromJson(x as Map<String, dynamic>),
      ],
      material = [
        for (final x in j['material'] as List<dynamic>)
          MaterialLine.fromJson(x as Map<String, dynamic>),
      ],
      plots = {
        for (final x in j['plots'] as List<dynamic>)
          (x as Map<String, dynamic>)['id'] as String: ReportPlot.fromJson(x),
      },
      varieties = (j['varieties'] as Map<String, dynamic>).cast<String, String>(),
      workTypes = {
        for (final e in (j['work_types'] as Map<String, dynamic>).entries)
          e.key: (e.value as Map<String, dynamic>).cast<String, String>(),
      },
      machineNames = (j['machine_names'] as Map<String, dynamic>).cast<String, String>(),
      products = {
        for (final e in (j['products'] as Map<String, dynamic>).entries)
          e.key: (
            name: (e.value as Map<String, dynamic>)['name'] as String,
            unit: (e.value as Map<String, dynamic>)['unit'] as String,
          ),
      };

  final DateTime firstDay;
  final DateTime lastDay;
  final bool includeTransit;
  final List<LabourLine> labour;
  final List<MachineLine> machines;

  /// Planned against actual use per machine, with the hours added by hand (ADR-077).
  final List<MachineYear> machineYears;
  final List<MaterialLine> material;
  final Map<String, ReportPlot> plots;
  final Map<String, String> varieties;
  final Map<String, Map<String, String>> workTypes;
  final Map<String, String> machineNames;
  final Map<String, ({String name, String unit})> products;

  String workTypeName(String id, String language) {
    final names = workTypes[id] ?? const {};
    return names[language] ?? names['de'] ?? '';
  }
}

enum ReportView { plots, varieties, workTypes, machines, material }

enum ReportMetric {
  areaHa,
  hours,
  transitHours,
  transitSharePct,
  workedAreaHa,
  akhPerHa,
  machineHours,
  quantity,
  labourCost,
  machineCost,
  materialCost,
  totalCost,
  costPerHa,
}

const reportColumns = {
  ReportView.plots: [
    ReportMetric.areaHa,
    ReportMetric.hours,
    ReportMetric.akhPerHa,
    ReportMetric.labourCost,
    ReportMetric.machineCost,
    ReportMetric.materialCost,
    ReportMetric.totalCost,
    ReportMetric.costPerHa,
  ],
  ReportView.varieties: [
    ReportMetric.areaHa,
    ReportMetric.hours,
    ReportMetric.akhPerHa,
    ReportMetric.labourCost,
    ReportMetric.machineCost,
    ReportMetric.materialCost,
    ReportMetric.totalCost,
    ReportMetric.costPerHa,
  ],
  ReportView.workTypes: [
    ReportMetric.hours,
    ReportMetric.transitHours,
    ReportMetric.transitSharePct,
    ReportMetric.workedAreaHa,
    ReportMetric.akhPerHa,
    ReportMetric.labourCost,
    ReportMetric.machineCost,
  ],
  ReportView.machines: [ReportMetric.machineHours, ReportMetric.machineCost],
  ReportView.material: [ReportMetric.quantity, ReportMetric.materialCost],
};

/// The metric the bar chart of a view shows.
/// The columns of a view; without the costs module no euro columns (ADR-093).
List<ReportMetric> reportColumnsFor(ReportView view, {required bool costs}) => [
  for (final m in reportColumns[view]!)
    if (costs || !isCost(m)) m,
];

/// The views shown: machines only with the machines module (ADR-093).
List<ReportView> reportViewsFor({required bool machines}) => [
  for (final v in ReportView.values)
    if (machines || v != ReportView.machines) v,
];

/// The metric of the bar chart; quantities where costs are switched off.
ReportMetric reportChartMetricFor(ReportView view, {required bool costs}) {
  final m = reportChartMetric[view]!;
  return costs || !isCost(m) ? m : ReportMetric.quantity;
}

const reportChartMetric = {
  ReportView.plots: ReportMetric.akhPerHa,
  ReportView.varieties: ReportMetric.akhPerHa,
  ReportView.workTypes: ReportMetric.hours,
  ReportView.machines: ReportMetric.machineHours,
  ReportView.material: ReportMetric.materialCost,
};

bool isCost(ReportMetric m) => switch (m) {
  ReportMetric.labourCost ||
  ReportMetric.machineCost ||
  ReportMetric.materialCost ||
  ReportMetric.totalCost ||
  ReportMetric.costPerHa => true,
  _ => false,
};

class ReportRow {
  ReportRow(this.label, this.values, {this.unit, this.estimated = false});

  final String label;

  /// Its costs include an estimate for work only ticked off (ADR-080).
  final bool estimated;

  /// Unit of [ReportMetric.quantity] (material).
  final String? unit;

  /// Null where the figure has no meaning, e.g. per ha without area.
  final Map<ReportMetric, double?> values;
}

class _Sum {
  double areaM2 = 0;
  double hours = 0;
  double transit = 0;
  double worked = 0;
  double machineHours = 0;
  double quantity = 0;
  double labour = 0;
  double machine = 0;
  double material = 0;
  double estimated = 0;

  double? perHa(double value, double m2) => m2 > 0 ? value / (m2 / Units.m2PerHa) : null;

  Map<ReportMetric, double?> values({required bool perPlotArea}) {
    final area = perPlotArea ? areaM2 : worked;
    final total = labour + machine + material;
    return {
      ReportMetric.areaHa: areaM2 / Units.m2PerHa,
      ReportMetric.hours: hours,
      ReportMetric.transitHours: transit,
      ReportMetric.transitSharePct: hours + transit > 0 ? 100 * transit / (hours + transit) : null,
      ReportMetric.workedAreaHa: worked / Units.m2PerHa,
      ReportMetric.akhPerHa: perHa(hours, area),
      ReportMetric.machineHours: machineHours,
      ReportMetric.quantity: quantity,
      ReportMetric.labourCost: labour,
      ReportMetric.machineCost: machine,
      ReportMetric.materialCost: material,
      ReportMetric.totalCost: total,
      ReportMetric.costPerHa: perHa(total, area),
    };
  }
}

/// Rows of a view, sorted by name. Per plot and variety, AKh/ha and costs/ha
/// refer to the plot area (per season); per work type to the worked area (per
/// pass). Work without a plot only counts per work type and machine.
List<ReportRow> reportRows(
  ReportData d,
  ReportView view,
  String language, {
  required String noVariety,
  String addedHours = '',
}) {
  final sums = <String, _Sum>{};
  final labels = <String, String>{};
  final units = <String, String>{};
  _Sum at(String key, String label) {
    labels[key] = label;
    return sums.putIfAbsent(key, _Sum.new);
  }

  switch (view) {
    case ReportView.plots || ReportView.varieties:
      String? keyOf(String? plotId) {
        final plot = d.plots[plotId];
        if (plot == null) return null;
        return view == ReportView.plots ? plot.id : (plot.varietyId ?? '');
      }

      String labelOf(String key) => view == ReportView.plots
          ? d.plots[key]!.name
          : (key.isEmpty ? noVariety : d.varieties[key] ?? noVariety);

      final used = <String>{
        for (final x in d.labour) ?x.plotId,
        for (final x in d.machines) ?x.plotId,
        for (final x in d.material) x.plotId,
      };
      for (final p in d.plots.values.where((p) => used.contains(p.id))) {
        final key = keyOf(p.id)!;
        at(key, labelOf(key)).areaM2 += p.areaM2;
      }
      for (final x in d.labour) {
        final key = keyOf(x.plotId);
        if (key == null) continue;
        at(key, labelOf(key))
          ..hours += x.fieldHours
          ..transit += x.transitHours
          ..worked += x.workedAreaM2
          ..labour += x.cost
          ..estimated += x.estimatedCost;
      }
      for (final x in d.machines) {
        final key = keyOf(x.plotId);
        if (key == null) continue;
        at(key, labelOf(key))
          ..machineHours += x.hours
          ..machine += x.cost
          ..estimated += x.estimatedCost;
      }
      for (final x in d.material) {
        final key = keyOf(x.plotId);
        if (key == null) continue;
        at(key, labelOf(key)).material += x.cost;
      }
    case ReportView.workTypes:
      for (final x in d.labour) {
        at(x.workTypeId, d.workTypeName(x.workTypeId, language))
          ..hours += x.fieldHours
          ..transit += x.transitHours
          ..worked += x.workedAreaM2
          ..labour += x.cost
          ..estimated += x.estimatedCost;
      }
      for (final x in d.machines) {
        at(x.workTypeId, d.workTypeName(x.workTypeId, language))
          ..machine += x.cost
          ..estimated += x.estimatedCost;
      }
    case ReportView.machines:
      for (final x in d.machines) {
        final key = '${x.machineId}|${x.workTypeId}';
        at(key, '${d.machineNames[x.machineId] ?? ''} · ${d.workTypeName(x.workTypeId, language)}')
          ..machineHours += x.hours
          ..machine += x.cost
          ..estimated += x.estimatedCost;
      }
      // Hours added by hand have no plot and no work type (ADR-077).
      for (final y in d.machineYears.where((y) => y.addedHours > 0)) {
        at('${y.machineId}|added', '${d.machineNames[y.machineId] ?? ''} · $addedHours')
          ..machineHours += y.addedHours
          ..machine += y.addedCost;
      }
    case ReportView.material:
      for (final x in d.material) {
        final product = d.products[x.productId];
        units[x.productId] = product?.unit ?? '';
        at(x.productId, product?.name ?? '')
          ..quantity += x.quantity
          ..material += x.cost;
      }
  }
  final perPlotArea = view == ReportView.plots || view == ReportView.varieties;
  return [
    for (final e in sums.entries)
      ReportRow(
        labels[e.key]!,
        e.value.values(perPlotArea: perPlotArea),
        unit: units[e.key],
        estimated: e.value.estimated > 0,
      ),
  ]..sort((a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()));
}

class ReportTotals {
  const ReportTotals({
    required this.hours,
    required this.transitHours,
    required this.machineHours,
    required this.labourCost,
    required this.machineCost,
    required this.materialCost,
    required this.hoursWithoutRate,
    required this.machineHoursWithoutRate,
    required this.productsWithoutPrice,
    required this.productsWithoutDensity,
    this.estimatedCost = 0,
  });

  final double hours;
  final double transitHours;
  final double machineHours;
  final double labourCost;
  final double machineCost;
  final double materialCost;
  final double hoursWithoutRate;
  final double machineHoursWithoutRate;
  final int productsWithoutPrice;

  /// Fertilisers whose kg cannot be told in their unit.
  final int productsWithoutDensity;

  /// Part of the costs estimated for work only ticked off (ADR-080).
  final double estimatedCost;

  double get totalCost => labourCost + machineCost + materialCost;
}

ReportTotals reportTotals(ReportData d) {
  double sum<T>(Iterable<T> xs, double Function(T) f) => xs.fold(0, (s, x) => s + f(x));
  return ReportTotals(
    hours: sum(d.labour, (x) => x.fieldHours),
    transitHours: sum(d.labour, (x) => x.transitHours),
    machineHours: sum(d.machines, (x) => x.hours) + sum(d.machineYears, (y) => y.addedHours),
    labourCost: sum(d.labour, (x) => x.cost),
    machineCost: sum(d.machines, (x) => x.cost) + sum(d.machineYears, (y) => y.addedCost),
    materialCost: sum(d.material, (x) => x.cost),
    hoursWithoutRate: sum(d.labour, (x) => x.hoursWithoutRate),
    machineHoursWithoutRate:
        sum(d.machines, (x) => x.hoursWithoutRate) +
        sum(d.machineYears, (y) => y.addedHoursWithoutRate),
    productsWithoutDensity: {
      for (final x in d.material)
        if (x.kgNotConverted > 0) x.productId,
    }.length,
    productsWithoutPrice: {
      for (final x in d.material)
        if (x.quantityWithoutPrice > 0) x.productId,
    }.length,
    estimatedCost: sum(d.labour, (x) => x.estimatedCost) + sum(d.machines, (x) => x.estimatedCost),
  );
}

/// Semicolon, decimal comma and BOM, so German Excel opens it directly (as the
/// plant protection export).
Uint8List reportCsv(
  List<String> header,
  List<ReportRow> rows,
  List<ReportMetric> columns, {
  bool withUnit = false,
}) {
  final number = NumberFormat('0.##', 'de');
  String cell(String v) => v.contains(RegExp('[;"\n]')) ? '"${v.replaceAll('"', '""')}"' : v;
  final lines = [
    header.map(cell).join(';'),
    for (final r in rows)
      [
        cell(r.label),
        if (withUnit) cell(r.unit ?? ''),
        for (final c in columns)
          switch (r.values[c]) {
            final double v => number.format(v),
            null => '',
          },
      ].join(';'),
  ];
  return Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8.encode('${lines.join('\r\n')}\r\n')]);
}
