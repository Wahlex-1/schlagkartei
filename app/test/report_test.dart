import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/reports/report.dart';

ReportData _data() => ReportData.fromJson({
  'first_day': '2025-11-01',
  'last_day': '2026-10-31',
  'include_transit': true,
  'labour': [
    // Two passes of pruning on A, 1 ha each pass (plot 1 ha).
    {
      'plot_id': 'A',
      'work_type_id': 'prune',
      'field_time_s': 36000,
      'transit_time_s': 3600,
      'worked_area_m2': 20000,
      'cost': 220,
      'hours_without_rate': 0,
    },
    {
      'plot_id': 'B',
      'work_type_id': 'prune',
      'field_time_s': 18000,
      'transit_time_s': 0,
      'worked_area_m2': 5000,
      'cost': 100,
      // Ticked off in a task, estimated from its hours (ADR-080).
      'estimated_cost': 30,
      'hours_without_rate': 2,
    },
    // Workshop: no plot.
    {
      'plot_id': null,
      'work_type_id': 'shop',
      'field_time_s': 7200,
      'transit_time_s': 0,
      'worked_area_m2': 0,
      'cost': 40,
      'hours_without_rate': 0,
    },
  ],
  'machines': [
    {
      'machine_id': 'T',
      'plot_id': 'A',
      'work_type_id': 'prune',
      'time_s': 7200,
      'cost': 60,
      'hours_without_rate': 0,
    },
  ],
  'material': [
    {'plot_id': 'A', 'product_id': 'S', 'quantity': 3.2, 'cost': 48, 'quantity_without_price': 0},
    {'plot_id': 'B', 'product_id': 'C', 'quantity': 0.5, 'cost': 0, 'quantity_without_price': 0.5},
  ],
  'plots': [
    {'id': 'A', 'name': 'Kirchberg', 'variety_id': 'R', 'area_m2': 10000},
    {'id': 'B', 'name': 'Sonnenhang', 'variety_id': 'R', 'area_m2': 5000},
    {'id': 'C', 'name': 'Unbearbeitet', 'variety_id': null, 'area_m2': 3000},
  ],
  'varieties': {'R': 'Riesling'},
  'work_types': {
    'prune': {'de': 'Rebschnitt', 'en': 'Pruning'},
    'shop': {'de': 'Werkstatt'},
  },
  'machine_names': {'T': 'Schlepper'},
  'products': {
    'S': {'name': 'Netzschwefel', 'unit': 'kg'},
    'C': {'name': 'Kupfer', 'unit': 'l'},
  },
});

ReportRow _row(List<ReportRow> rows, String label) => rows.singleWhere((r) => r.label == label);

void main() {
  test('the season runs from November to October and is named after the vintage', () {
    expect(seasonOf(DateTime.utc(2026, 10, 31)), 2026);
    expect(seasonOf(DateTime.utc(2026, 11)), 2027);
    expect(seasonBounds(2027), (DateTime.utc(2026, 11), DateTime.utc(2027, 10, 31)));
  });

  test('per plot: hours and costs per ha of plot area, unworked plots left out', () {
    final rows = reportRows(_data(), ReportView.plots, 'de', noVariety: '–');
    expect(rows.map((r) => r.label), ['Kirchberg', 'Sonnenhang']);
    final a = _row(rows, 'Kirchberg').values;
    expect(a[ReportMetric.areaHa], 1);
    expect(a[ReportMetric.hours], 10);
    expect(a[ReportMetric.akhPerHa], 10);
    expect(a[ReportMetric.totalCost], 220 + 60 + 48);
    expect(a[ReportMetric.costPerHa], 328);
    final b = _row(rows, 'Sonnenhang').values;
    expect(b[ReportMetric.akhPerHa], 10);
  });

  test('per variety the plots add up', () {
    final rows = reportRows(_data(), ReportView.varieties, 'de', noVariety: 'ohne Sorte');
    final r = _row(rows, 'Riesling').values;
    expect(r[ReportMetric.areaHa], 1.5);
    expect(r[ReportMetric.hours], 15);
    expect(r[ReportMetric.akhPerHa], 10);
  });

  test('per work type per worked hectare, with transit share and work without plot', () {
    final rows = reportRows(_data(), ReportView.workTypes, 'en', noVariety: '');
    final prune = _row(rows, 'Pruning').values;
    expect(prune[ReportMetric.hours], 15);
    expect(prune[ReportMetric.workedAreaHa], 2.5);
    expect(prune[ReportMetric.akhPerHa], 6);
    expect(prune[ReportMetric.transitSharePct], closeTo(100 / 16, 1e-9));
    expect(prune[ReportMetric.machineCost], 60);
    final shop = _row(rows, 'Werkstatt').values;
    expect(shop[ReportMetric.hours], 2);
    expect(shop[ReportMetric.akhPerHa], isNull, reason: 'no area');
  });

  test('machines per work type and material per product with unit', () {
    final machines = reportRows(_data(), ReportView.machines, 'de', noVariety: '');
    expect(machines.single.label, 'Schlepper · Rebschnitt');
    expect(machines.single.values[ReportMetric.machineHours], 2);
    final material = reportRows(_data(), ReportView.material, 'de', noVariety: '');
    expect(material.map((r) => (r.label, r.unit)), [('Kupfer', 'l'), ('Netzschwefel', 'kg')]);
  });

  test('totals show what has no rate or price', () {
    final t = reportTotals(_data());
    expect(t.hours, 17);
    expect(t.transitHours, 1);
    expect(t.totalCost, 220 + 100 + 40 + 60 + 48);
    expect(t.hoursWithoutRate, 2);
    expect(t.productsWithoutPrice, 1);
  });

  test('costs with an estimate for work ticked off are marked', () {
    final plots = reportRows(_data(), ReportView.plots, 'de', noVariety: '');
    expect(_row(plots, 'Sonnenhang').estimated, isTrue);
    expect(_row(plots, 'Kirchberg').estimated, isFalse);
    expect(reportTotals(_data()).estimatedCost, 30);
    final types = reportRows(_data(), ReportView.workTypes, 'de', noVariety: '');
    expect(_row(types, 'Rebschnitt').estimated, isTrue);
  });

  test('CSV for German Excel', () {
    final rows = reportRows(_data(), ReportView.material, 'de', noVariety: '');
    final bytes = reportCsv(
      ['Mittel', 'Einheit', 'Menge', 'Kosten'],
      rows,
      const [ReportMetric.quantity, ReportMetric.materialCost],
      withUnit: true,
    );
    expect(bytes.take(3), [0xEF, 0xBB, 0xBF]);
    expect(
      utf8.decode(bytes.skip(3).toList()),
      'Mittel;Einheit;Menge;Kosten\r\nKupfer;l;0,5;0\r\nNetzschwefel;kg;3,2;48\r\n',
    );
  });
}
