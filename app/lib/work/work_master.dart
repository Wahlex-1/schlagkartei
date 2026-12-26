import 'dart:convert';

/// `work_types.category` (docs/SPEC.md §4).
enum WorkCategory { manual, machine, spray, harvest, other }

/// `machines.kind`; null on a machine means "not set yet".
enum MachineKind { tractor, implement, sprayer, harvester, vehicle, other }

/// `work_types.work_group` (ADR-097): topic in the pickers, e.g. soil for mulching,
/// rotary tillage and rotary harrowing; null for own types not sorted in yet.
enum WorkGroup {
  pruning,
  canopy,
  vintage,
  soil,
  sowing,
  protection,
  fertilising,
  establishment,
  harvest,
  general,
}

/// `work_types.branch` (ADR-097); null on a work type means both branches.
enum WorkBranch { vineyard, arable }

T? _enumOrNull<T extends Enum>(List<T> values, Object? name) =>
    values.where((v) => v.name == name).firstOrNull;

/// A work type with its names per language (ADR-030).
/// Work that leads to a record of its own (ADR-112, ADR-114); the server has the same
/// lists in models/work.py. Liming and nets are ordinary work, and so are the farm's
/// own types, which have no key.
const _applicationKeys = {'plant_protection', 'herbicide', 'mating_disruption'};
const _fertiliserKeys = {'fertilising', 'slurry_spreading', 'manure_spreading'};

class WorkTypeInfo {
  const WorkTypeInfo({
    required this.id,
    required this.names,
    required this.category,
    required this.countsArea,
    required this.active,
    required this.version,
    this.key,
    this.group,
    this.branch,
  });

  factory WorkTypeInfo.fromJson(Map<String, dynamic> j) => WorkTypeInfo(
    id: j['id'] as String,
    key: j['key'] as String?,
    names: _names(j['name_l10n']),
    category: WorkCategory.values.byName(j['category'] as String),
    countsArea: j['counts_area'] as bool,
    active: j['active'] as bool,
    version: j['version'] as int,
    group: _enumOrNull(WorkGroup.values, j['work_group']),
    branch: _enumOrNull(WorkBranch.values, j['branch']),
  );

  final String id;

  /// Fixed name the code refers to, e.g. `plant_protection`; null for own types.
  final String? key;
  final Map<String, String> names;
  final WorkCategory category;
  final bool countsArea;
  final bool active;
  final int version;

  /// Group in the pickers; null for own types ("Eigene").
  final WorkGroup? group;

  /// Null for both branches, and for every type from a server before ADR-097.
  final WorkBranch? branch;

  /// Plant protection: recorded as an application (docs/SPEC.md §8).
  bool get plantProtection => _applicationKeys.contains(key);

  /// Fertilising: recorded as fertiliser records, its maps offer the red and yellow
  /// areas (ADR-073).
  bool get fertilising => _fertiliserKeys.contains(key);

  /// Name in [language], German otherwise (CLAUDE.md rule 5).
  String nameIn(String language) => names[language] ?? names['de'] ?? '';
}

Map<String, String> _names(Object? value) => {
  for (final e in ((value is String ? jsonDecode(value) : value) as Map<String, dynamic>).entries)
    e.key: e.value as String,
};

class MachineInfo {
  const MachineInfo({
    required this.id,
    required this.name,
    required this.active,
    required this.version,
    this.kind,
    this.hourMeterStart,
    this.notes,
    this.purchaseDate,
    this.purchasePrice,
    this.serviceLifeYears,
    this.annualHours,
    this.residualValue,
    this.fuelLPerH,
    this.repairPerH,
    this.housingPerYear,
    this.insurancePerYear,
  });

  factory MachineInfo.fromJson(Map<String, dynamic> j) => MachineInfo(
    id: j['id'] as String,
    name: j['name'] as String,
    kind: switch (j['kind']) {
      final String k => MachineKind.values.byName(k),
      _ => null,
    },
    hourMeterStart: _num(j['hour_meter_start']),
    notes: j['notes'] as String?,
    purchaseDate: j['purchase_date'] == null
        ? null
        : DateTime.parse('${j['purchase_date']}T00:00:00Z'),
    purchasePrice: _num(j['purchase_price']),
    serviceLifeYears: j['service_life_years'] as int?,
    annualHours: j['annual_hours'] as int?,
    residualValue: _num(j['residual_value']),
    fuelLPerH: _num(j['fuel_l_per_h']),
    repairPerH: _num(j['repair_per_h']),
    housingPerYear: _num(j['housing_per_year']),
    insurancePerYear: _num(j['insurance_per_year']),
    active: j['active'] as bool,
    version: j['version'] as int,
  );

  final String id;
  final String name;
  final MachineKind? kind;
  final double? hourMeterStart;
  final String? notes;

  /// Only from the admin API; the devices do not get prices.
  final DateTime? purchaseDate;
  final double? purchasePrice;
  final int? serviceLifeYears;

  /// Estimated hours per year, for a cost rate from the purchase price (ADR-034).
  final int? annualHours;

  /// For the machine rate (ADR-077); empty means the farm's defaults.
  final double? residualValue;
  final double? fuelLPerH;
  final double? repairPerH;
  final double? housingPerYear;
  final double? insurancePerYear;
  final bool active;
  final int version;
}

/// Accepts numbers and numeric strings (decimals may arrive as "98000.00").
double? _num(Object? value) => switch (value) {
  final num v => v.toDouble(),
  final String v => double.tryParse(v),
  _ => null,
};
