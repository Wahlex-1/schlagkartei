import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/reports/machine_costs.dart';
import 'package:schlagkartei/reports/report.dart';

/// Tractor of the course example A1 (35.29 EUR/h at 400 h), used only 120 h, of
/// which 20 h were added by hand; the meter moved 130 h.
Map<String, dynamic> _year() => {
  'machine_id': 'T',
  'recorded_hours': 100,
  'added_hours': 20,
  'added_cost': 705.85,
  'added_hours_without_rate': 0,
  'meter_hours': 130,
  'planned_hours': 400,
  'rate': 35.29,
  'rate_entered': false,
  'fixed_cost': 9325,
  'running_per_h': 11.98,
  'charged': 4234.8,
  'actual_cost': 9325 + 120 * 11.98,
};

ReportData _report({List<Map<String, dynamic>> years = const []}) => ReportData.fromJson({
  'first_day': '2025-11-01',
  'last_day': '2026-10-31',
  'include_transit': true,
  'labour': const <Object>[],
  'machines': [
    {
      'machine_id': 'T',
      'plot_id': 'A',
      'work_type_id': 'prune',
      'time_s': 360000,
      'cost': 3528.95,
      'hours_without_rate': 0,
    },
  ],
  'machine_years': years,
  'material': const <Object>[],
  'plots': [
    {'id': 'A', 'name': 'Kirchberg', 'variety_id': null, 'area_m2': 10000},
  ],
  'varieties': const <String, String>{},
  'work_types': {
    'prune': {'de': 'Rebschnitt'},
  },
  'machine_names': {'T': 'Schlepper'},
  'products': const <String, dynamic>{},
});

void main() {
  test('a machine run less than planned costs more per hour', () {
    final y = MachineYear.fromJson(_year());
    expect(y.hours, 120);
    // (9325 + 120 * 11.98) / 120 = 89.69 EUR/h instead of 35.29.
    expect(y.actualRate, closeTo(89.69, 0.01));
    // The work carried 4234.80 of 10762.60: an under-recovery.
    expect(y.balance, closeTo(-6527.8, 0.01));
    // The meter shows 10 h more than known.
    expect(y.meterGap, 10);
  });

  test('without a split of the costs or a meter there is nothing to compare', () {
    final y = MachineYear.fromJson({
      ..._year(),
      'actual_cost': null,
      'rate_entered': true,
      'meter_hours': 115,
    });
    expect(y.actualRate, isNull);
    expect(y.balance, isNull);
    // The meter shows fewer hours than known: nothing to add.
    expect(y.meterGap, isNull);
  });

  test('added hours count for machine totals and get their own row, not a plot', () {
    final d = _report(years: [_year()]);
    final totals = reportTotals(d);
    expect(totals.machineHours, 120);
    expect(totals.machineCost, closeTo(3528.95 + 705.85, 0.001));

    final machines = reportRows(
      d,
      ReportView.machines,
      'de',
      noVariety: '',
      addedHours: 'nachgetragen',
    );
    expect(machines.map((r) => r.label), ['Schlepper · nachgetragen', 'Schlepper · Rebschnitt']);
    final plots = reportRows(d, ReportView.plots, 'de', noVariety: '');
    expect(plots.single.values[ReportMetric.machineHours], 100);
  });

  test('older servers without machine years still load', () {
    final json = _report().machineYears;
    expect(json, isEmpty);
  });

  test('the defaults valid on a day are the last set starting before it', () {
    CostDefaultsInfo set(String from, double diesel) => CostDefaultsInfo.fromJson({
      'id': from,
      'valid_from': from,
      'version': 1,
      for (final k in costDefaultKeys) k: 1,
      'diesel_price': diesel,
    });
    final all = [set('2027-01-01', 1.6), set('2000-01-01', 1.8)];
    expect(defaultsOn(all, DateTime.utc(2026, 6))!.values['diesel_price'], 1.8);
    expect(defaultsOn(all, DateTime.utc(2027))!.values['diesel_price'], 1.6);
    expect(defaultsOn(const [], DateTime.utc(2027)), isNull);
  });
}
