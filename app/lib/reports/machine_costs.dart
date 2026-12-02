/// Machine rate from fixed and running costs, farm defaults and hours added by
/// hand (docs/SPEC.md §9, ADR-077); `admin` only, online.
library;

double? _opt(Object? v) => switch (v) {
  final num n => n.toDouble(),
  final String s => double.tryParse(s),
  _ => null,
};

double _num(Object? v) => _opt(v) ?? 0;

/// Values that are the same for every machine, from a day on.
class CostDefaultsInfo {
  const CostDefaultsInfo({
    required this.id,
    required this.validFrom,
    required this.version,
    required this.values,
  });

  factory CostDefaultsInfo.fromJson(Map<String, dynamic> j) => CostDefaultsInfo(
    id: j['id'] as String,
    validFrom: DateTime.parse('${j['valid_from']}T00:00:00Z'),
    version: j['version'] as int,
    values: {for (final k in costDefaultKeys) k: _num(j[k])},
  );

  final String id;
  final DateTime validFrom;
  final int version;

  /// By the keys of [costDefaultKeys].
  final Map<String, double> values;
}

/// The fields of a set of defaults, in the order of the form.
const costDefaultKeys = [
  'diesel_price',
  'oil_share_pct',
  'oil_price',
  'interest_pct',
  'housing_pct',
  'insurance_pct',
  'tractor_fuel_l_per_h',
  'tractor_repair_per_h',
];

/// The set valid on [day]: the last one starting on or before it.
CostDefaultsInfo? defaultsOn(List<CostDefaultsInfo> all, DateTime day) {
  CostDefaultsInfo? found;
  for (final d in [...all]..sort((a, b) => a.validFrom.compareTo(b.validFrom))) {
    if (!d.validFrom.isAfter(day)) found = d;
  }
  return found ?? (all.isEmpty ? null : all.first);
}

/// How a machine's rate comes about today.
class MachineRateInfo {
  MachineRateInfo.fromJson(Map<String, dynamic> j)
    : machineId = j['machine_id'] as String,
      enteredRate = _opt(j['entered_rate']),
      depreciation = _opt(j['depreciation']),
      interest = _opt(j['interest']),
      housing = _opt(j['housing']),
      insurance = _opt(j['insurance']),
      fixedPerYear = _opt(j['fixed_per_year']),
      annualHours = j['annual_hours'] as int?,
      repairPerH = _opt(j['repair_per_h']),
      fuelLPerH = _opt(j['fuel_l_per_h']),
      fuelPerH = _opt(j['fuel_per_h']),
      runningPerH = _opt(j['running_per_h']),
      rate = _opt(j['rate']);

  final String machineId;

  /// Entered by hand (e.g. KTBL); goes before [rate].
  final double? enteredRate;
  final double? depreciation;
  final double? interest;
  final double? housing;
  final double? insurance;
  final double? fixedPerYear;
  final int? annualHours;
  final double? repairPerH;
  final double? fuelLPerH;
  final double? fuelPerH;
  final double? runningPerH;
  final double? rate;

  /// The rate the reports use.
  double? get effective => enteredRate ?? rate;
}

/// Hours added by hand, e.g. work that was not recorded.
class MachineHoursInfo {
  MachineHoursInfo.fromJson(Map<String, dynamic> j)
    : id = j['id'] as String,
      machineId = j['machine_id'] as String,
      day = DateTime.parse('${j['day']}T00:00:00Z'),
      hours = _num(j['hours']),
      note = j['note'] as String?,
      version = j['version'] as int;

  final String id;
  final String machineId;
  final DateTime day;
  final double hours;
  final String? note;
  final int version;
}

/// Planned against actual use of a machine in a report period.
class MachineYear {
  MachineYear.fromJson(Map<String, dynamic> j)
    : machineId = j['machine_id'] as String,
      recordedHours = _num(j['recorded_hours']),
      addedHours = _num(j['added_hours']),
      addedCost = _num(j['added_cost']),
      addedHoursWithoutRate = _num(j['added_hours_without_rate']),
      meterHours = _opt(j['meter_hours']),
      plannedHours = _opt(j['planned_hours']),
      rate = _opt(j['rate']),
      rateEntered = j['rate_entered'] as bool? ?? false,
      fixedCost = _opt(j['fixed_cost']),
      runningPerH = _opt(j['running_per_h']),
      charged = _num(j['charged']),
      actualCost = _opt(j['actual_cost']);

  final String machineId;
  final double recordedHours;
  final double addedHours;
  final double addedCost;
  final double addedHoursWithoutRate;
  final double? meterHours;
  final double? plannedHours;
  final double? rate;
  final bool rateEntered;
  final double? fixedCost;
  final double? runningPerH;
  final double charged;
  final double? actualCost;

  double get hours => recordedHours + addedHours;

  /// What an hour really cost in the period; null without a split of the costs.
  double? get actualRate => actualCost != null && hours > 0 ? actualCost! / hours : null;

  /// Charged minus real costs: negative means the work carried too little.
  double? get balance => actualCost == null ? null : charged - actualCost!;

  /// Hours the meter shows beyond those known, worth adding (whole tenths).
  double? get meterGap {
    final meter = meterHours;
    if (meter == null) return null;
    final gap = ((meter - hours) * 10).round() / 10;
    return gap > 0 ? gap : null;
  }
}
