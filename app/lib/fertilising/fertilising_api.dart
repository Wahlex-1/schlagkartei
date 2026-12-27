import 'dart:typed_data';

import '../api/api_client.dart';
import '../products/product.dart';
import '../tasks/task.dart' show TaskMaterial, dayText;

/// Online part of fertilising for `admin` (ADR-091): fertilisers, need, areas,
/// rules, plans, record corrections, evaluation and export.
class FertilisingApi {
  FertilisingApi(this.api);

  final ApiClient api;
  static const _base = '/api/v1/admin/fertilising';

  Future<NeedCatalog> catalog() async =>
      NeedCatalog.fromJson(await api.get('$_base/catalog') as Map<String, dynamic>);

  // fertilisers

  Future<List<Fertiliser>> fertilisers() async => [
    for (final f in await api.get('$_base/fertilisers') as List<dynamic>)
      Fertiliser.fromJson(f as Map<String, dynamic>),
  ];

  Future<Fertiliser> createFertiliser(Map<String, Object?> body) async =>
      Fertiliser.fromJson(await api.post('$_base/fertilisers', body: body) as Map<String, dynamic>);

  Future<Fertiliser> updateFertiliser(String id, Map<String, Object?> body) async =>
      Fertiliser.fromJson(
        await api.patch('$_base/fertilisers/$id', body: body) as Map<String, dynamic>,
      );

  Future<List<Fertiliser>> addFromCatalog(List<String> names) async => [
    for (final f in await api.post(
      '$_base/fertilisers/from-catalog',
      body: {'names': names},
    ) as List<dynamic>)
      Fertiliser.fromJson(f as Map<String, dynamic>),
  ];

  // areas

  Future<List<Zone>> zones() async => [
    for (final z in await api.get('$_base/zones') as List<dynamic>)
      Zone.fromJson(z as Map<String, dynamic>),
  ];

  Future<void> refreshZones() => api.post('$_base/zones/refresh');

  Future<void> overrideZone(String plotId, {bool? nitrate, bool? phosphate}) => api.put(
    '$_base/zones/$plotId',
    body: {'nitrate_override': nitrate, 'phosphate_override': phosphate},
  );

  // need

  Future<List<Need>> needs(int season) async => [
    for (final n in await api.get('$_base/needs?season=$season') as List<dynamic>)
      Need.fromJson(n as Map<String, dynamic>),
  ];

  Future<NeedPreview> previewNeed(int season, String kind, Map<String, Object?> inputs) async =>
      NeedPreview.fromJson(
        await api.post(
          '$_base/needs/preview',
          body: {'season': season, 'kind': kind, 'inputs': inputs},
        ) as Map<String, dynamic>,
      );

  /// What the plots' crops and yearly values say about a new need (ADR-109).
  Future<NeedSuggestion> suggestNeed(int season, List<String> plotIds) async =>
      NeedSuggestion.fromJson(
        await api.post('$_base/needs/suggest', body: {'season': season, 'plot_ids': plotIds})
            as Map<String, dynamic>,
      );

  Future<void> saveNeed(String? id, Map<String, Object?> body) =>
      id == null ? api.post('$_base/needs', body: body) : api.put('$_base/needs/$id', body: body);

  Future<void> deleteNeed(String id) => api.delete('$_base/needs/$id');

  /// Returns the units that were not taken over and must be entered anew. With
  /// [choices] (field -> option by [SkippedNeed.needId]) only these units are copied.
  Future<List<SkippedNeed>> copyNeeds(
    int from,
    int to, {
    Map<String, Map<String, String>>? choices,
  }) async {
    final result = await api.post(
      '$_base/needs/copy',
      body: {'from_season': from, 'to_season': to, 'report': true, 'choices': ?choices},
    );
    // A server before ADR-109 answers with the plain list and copies everything.
    if (result is! Map<String, dynamic>) return const [];
    return [
      for (final s in result['skipped'] as List<dynamic>)
        SkippedNeed.fromJson(s as Map<String, dynamic>),
    ];
  }

  // rules

  Future<RulesState> rules(int season) async =>
      RulesState.fromJson(await api.get('$_base/rules?season=$season') as Map<String, dynamic>);

  Future<void> saveRules(int season, int? version, Map<String, Object?> overrides) =>
      api.put('$_base/rules?season=$season', body: {'version': version, 'overrides': overrides});

  // plans

  Future<List<PlanDetail>> plans() async => [
    for (final p in await api.get('$_base/plans') as List<dynamic>)
      PlanDetail.fromJson(p as Map<String, dynamic>),
  ];

  Future<List<PlanPlot>> previewPlan(Map<String, Object?> body) async => [
    for (final p in await api.post('$_base/plans/preview', body: body) as List<dynamic>)
      PlanPlot.fromJson(p as Map<String, dynamic>),
  ];

  /// Limits of every plot for the fertilisers of a task (ADR-124); records of [taskId]
  /// itself are not counted as spread before.
  Future<List<PlanPlot>> previewTask({
    required DateTime day,
    required List<String> plotIds,
    required List<TaskMaterial> materials,
    String? taskId,
  }) async => [
    for (final p in await api.post(
      '$_base/preview',
      body: {
        'planned_date': dayText(day),
        'plot_ids': plotIds,
        'materials': [
          for (final m in materials) {'product_id': m.productId, 'amount_per_ha': m.amountPerHa},
        ],
        'task_id': ?taskId,
      },
    ) as List<dynamic>)
      PlanPlot.fromJson(p as Map<String, dynamic>),
  ];

  Future<PlanDetail> savePlan(String? id, Map<String, Object?> body) async => PlanDetail.fromJson(
    await (id == null
            ? api.post('$_base/plans', body: body)
            : api.put('$_base/plans/$id', body: body))
        as Map<String, dynamic>,
  );

  Future<PlanDetail> patchPlan(String id, int version, {String? status, bool? active}) async =>
      PlanDetail.fromJson(
        await api.patch(
          '$_base/plans/$id',
          body: {'version': version, 'status': ?status, 'active': ?active},
        ) as Map<String, dynamic>,
      );

  // records (writes of `admin` online; devices use the repository)

  Future<void> correctRecord(String id, String reversalId, Map<String, Object?> body) =>
      api.post('$_base/records/$id/correct?reversal_id=$reversalId', body: body);

  Future<void> reverseRecord(String id, String reversalId) =>
      api.post('$_base/records/$id/reverse', body: {'id': reversalId});

  // evaluation and export

  Future<Map<String, dynamic>> evaluation(int season) async =>
      await api.get('$_base/evaluation?season=$season') as Map<String, dynamic>;

  Future<Uint8List> export(int season, String format) =>
      api.getBytes('$_base/export?season=$season&format=$format');
}

double? _num(Object? v) => switch (v) {
  final num n => n.toDouble(),
  final String s => double.tryParse(s),
  _ => null,
};

DateTime? _day(Object? v) {
  if (v == null) return null;
  final d = DateTime.parse(v as String);
  return DateTime.utc(d.year, d.month, d.day);
}

/// One input of a need sheet.
class NeedField {
  const NeedField({
    required this.key,
    required this.type,
    this.options = const [],
    this.unit,
    this.defaultValue,
  });

  factory NeedField.fromJson(Map<String, dynamic> j) => NeedField(
    key: j['key'] as String,
    type: j['type'] as String,
    unit: j['unit'] as String?,
    defaultValue: j['default'],
    options: [
      for (final o in j['options'] as List<dynamic>? ?? const [])
        NeedOption.fromJson(o as Map<String, dynamic>),
    ],
  );

  final String key;

  /// choice, number or bool
  final String type;
  final List<NeedOption> options;
  final String? unit;
  final Object? defaultValue;
}

class NeedOption {
  const NeedOption({required this.label, this.value, this.baseYield, this.nminDepthCm});

  factory NeedOption.fromJson(Map<String, dynamic> j) => NeedOption(
    label: j['label'] as String,
    value: _num(j['value']),
    baseYield: _num(j['base_yield']),
    nminDepthCm: j['nmin_depth_cm'] as int?,
  );

  /// The German label of the RLP sheet; it is also the stored value.
  final String label;
  final double? value;
  final double? baseYield;
  final int? nminDepthCm;
}

class CatalogFertiliser {
  const CatalogFertiliser({
    required this.name,
    required this.n,
    required this.effect,
    required this.p2o5,
    required this.k2o,
  });

  factory CatalogFertiliser.fromJson(Map<String, dynamic> j) => CatalogFertiliser(
    name: j['name'] as String,
    n: _num(j['n_per_dt']) ?? 0,
    effect: _num(j['n_effect_pct']) ?? 100,
    p2o5: _num(j['p2o5_per_dt']) ?? 0,
    k2o: _num(j['k2o_per_dt']) ?? 0,
  );

  final String name;
  final double n;
  final double effect;
  final double p2o5;
  final double k2o;
}

/// value, choose, different, incomplete or missing, see `from_plots.py`.
enum SuggestionStatus { value, choose, different, incomplete, missing }

class FieldSuggestion {
  const FieldSuggestion({
    required this.status,
    this.value,
    this.candidates = const [],
    this.found = const [],
  });

  factory FieldSuggestion.fromJson(Map<String, dynamic> j) => FieldSuggestion(
    status: SuggestionStatus.values.byName(j['status'] as String),
    value: j['value'] as String?,
    candidates: [for (final c in j['candidates'] as List<dynamic>) c as String],
    found: [for (final f in j['found'] as List<dynamic>) f as String],
  );

  final SuggestionStatus status;
  final String? value;

  /// Options of the sheet that fit what is entered for the plots.
  final List<String> candidates;

  /// What is entered for the plots.
  final List<String> found;

  /// The farm has to choose: the plots say something, but not one option.
  bool get mustChoose => status != SuggestionStatus.value && status != SuggestionStatus.missing;
}

class NeedSuggestion {
  const NeedSuggestion({required this.kind, required this.fields});

  factory NeedSuggestion.fromJson(Map<String, dynamic> j) => NeedSuggestion(
    kind: j['kind'] as String?,
    fields: {
      for (final e in (j['fields'] as Map<String, dynamic>).entries)
        e.key: FieldSuggestion.fromJson(e.value as Map<String, dynamic>),
    },
  );

  /// Null when the plots belong to different sheets.
  final String? kind;
  final Map<String, FieldSuggestion> fields;
}

/// A unit of last year whose crops are not clear for the new one (ADR-109).
class SkippedNeed {
  const SkippedNeed({
    required this.name,
    required this.reasons,
    this.needId,
    this.fields = const {},
  });

  factory SkippedNeed.fromJson(Map<String, dynamic> j) => SkippedNeed(
    name: j['name'] as String,
    reasons: [for (final r in j['reasons'] as List<dynamic>) r as String],
    needId: j['need_id'] as String?,
    fields: {
      for (final e in (j['fields'] as Map<String, dynamic>? ?? const {}).entries)
        e.key: (
          candidates: [
            for (final c in (e.value as Map<String, dynamic>)['candidates'] as List<dynamic>)
              c as String,
          ],
          previous: (e.value as Map<String, dynamic>)['previous'] as String?,
        ),
    },
  );

  final String name;

  /// Such as "crop_missing", "previous_crop_choose" or "kind_changed".
  final List<String> reasons;

  /// The need of last year; null from a server before ADR-111.
  final String? needId;

  /// The options to choose from, where nothing else is missing: with an answer for
  /// each the unit can be copied.
  final Map<String, ({List<String> candidates, String? previous})> fields;

  bool get canChoose => needId != null && fields.isNotEmpty;
}

class NeedCatalog {
  const NeedCatalog({required this.fields, required this.fertilisers});

  factory NeedCatalog.fromJson(Map<String, dynamic> j) => NeedCatalog(
    fields: {
      for (final e in (j['needs'] as Map<String, dynamic>).entries)
        e.key: [
          for (final f in e.value as List<dynamic>) NeedField.fromJson(f as Map<String, dynamic>),
        ],
    },
    fertilisers: [
      for (final f in j['fertilisers'] as List<dynamic>)
        CatalogFertiliser.fromJson(f as Map<String, dynamic>),
    ],
  );

  /// Kind (vineyard, arable, grassland, field_forage, catch_crop) -> inputs.
  final Map<String, List<NeedField>> fields;
  final List<CatalogFertiliser> fertilisers;
}

class Fertiliser {
  const Fertiliser({
    required this.id,
    required this.name,
    required this.solidOrganic,
    required this.active,
    required this.version,
    this.n,
    this.effect,
    this.p2o5,
    this.k2o,
    this.manufacturer,
    this.notes,
    this.unit = ProductUnit.kg,
    this.packageSize,
    this.densityKgPerL,
    this.corrected = 0,
  });

  factory Fertiliser.fromJson(Map<String, dynamic> j) => Fertiliser(
    id: j['id'] as String,
    name: j['name'] as String,
    manufacturer: j['manufacturer'] as String?,
    n: _num(j['n_per_dt']),
    effect: _num(j['n_effect_pct']),
    p2o5: _num(j['p2o5_per_dt']),
    k2o: _num(j['k2o_per_dt']),
    solidOrganic: j['solid_organic'] as bool? ?? false,
    notes: j['notes'] as String?,
    // Older servers do not tell how it is stocked.
    unit: ProductUnit.values.asNameMap()[j['unit']] ?? ProductUnit.kg,
    packageSize: _num(j['package_size']),
    densityKgPerL: _num(j['density_kg_per_l']),
    active: j['active'] as bool? ?? true,
    version: j['version'] as int,
    corrected: j['corrected'] as int? ?? 0,
  );

  final String id;
  final String name;
  final String? manufacturer;

  /// kg per dt (= %); null while not entered.
  final double? n;
  final double? effect;
  final double? p2o5;
  final double? k2o;
  final bool solidOrganic;
  final String? notes;
  final bool active;
  final int version;

  /// Records rewritten by the last change.
  final int corrected;

  /// How it is stocked (ADR-110).
  final ProductUnit unit;
  final double? packageSize;
  final double? densityKgPerL;

  bool get hasContent => n != null;

  /// As in the product list, before that has caught up with a new fertiliser.
  ProductInfo toProduct() => ProductInfo(
    id: id,
    kind: ProductKind.fertilizer,
    name: name,
    unit: unit,
    isFromBvl: false,
    manufacturer: manufacturer,
    packageSize: packageSize,
    densityKgPerL: densityKgPerL,
    notes: notes,
    version: version,
    active: active,
  );
}

class Zone {
  const Zone({
    required this.plotId,
    required this.plotName,
    required this.nitrate,
    required this.phosphate,
    this.nitrateShare,
    this.phosphateShare,
    this.nitrateOverride,
    this.phosphateOverride,
    this.checkedAt,
  });

  factory Zone.fromJson(Map<String, dynamic> j) => Zone(
    plotId: j['plot_id'] as String,
    plotName: j['plot_name'] as String,
    nitrate: j['nitrate'] as bool,
    phosphate: j['phosphate'] as bool,
    nitrateShare: _num(j['nitrate_share']),
    phosphateShare: _num(j['phosphate_share']),
    nitrateOverride: j['nitrate_override'] as bool?,
    phosphateOverride: j['phosphate_override'] as bool?,
    checkedAt: j['checked_at'] == null ? null : DateTime.parse(j['checked_at'] as String),
  );

  final String plotId;
  final String plotName;
  final bool nitrate;
  final bool phosphate;
  final double? nitrateShare;
  final double? phosphateShare;
  final bool? nitrateOverride;
  final bool? phosphateOverride;
  final DateTime? checkedAt;
}

class Need {
  const Need({
    required this.id,
    required this.season,
    required this.name,
    required this.kind,
    required this.plotIds,
    required this.inputs,
    required this.version,
    required this.areaM2,
    required this.steps,
    this.nLimitOverride,
    this.p2o5Override,
    this.nLimitComputed,
    this.p2o5Computed,
    this.nLimit,
    this.p2o5,
    this.nminDepthCm,
    this.determinedOn,
    this.notes,
  });

  factory Need.fromJson(Map<String, dynamic> j) => Need(
    id: j['id'] as String,
    season: j['season'] as int,
    name: j['name'] as String,
    kind: j['kind'] as String,
    plotIds: [for (final p in j['plot_ids'] as List<dynamic>) p as String],
    inputs: Map<String, Object?>.from(j['inputs'] as Map<String, dynamic>),
    nLimitOverride: _num(j['n_limit_override']),
    p2o5Override: _num(j['p2o5_override']),
    nLimitComputed: _num(j['n_limit_computed']),
    p2o5Computed: _num(j['p2o5_computed']),
    nLimit: _num(j['n_limit']),
    p2o5: _num(j['p2o5']),
    steps: _steps(j['steps']),
    nminDepthCm: j['nmin_depth_cm'] as int?,
    determinedOn: _day(j['determined_on']),
    notes: j['notes'] as String?,
    version: j['version'] as int,
    areaM2: _num(j['area_m2']) ?? 0,
  );

  final String id;
  final int season;
  final String name;
  final String kind;
  final List<String> plotIds;
  final Map<String, Object?> inputs;
  final double? nLimitOverride;
  final double? p2o5Override;
  final double? nLimitComputed;
  final double? p2o5Computed;
  final double? nLimit;
  final double? p2o5;
  final List<(String, double)> steps;
  final int? nminDepthCm;
  final DateTime? determinedOn;
  final String? notes;
  final int version;
  final double areaM2;
}

List<(String, double)> _steps(Object? v) => [
  for (final s in v as List<dynamic>? ?? const [])
    ((s as List<dynamic>)[0] as String, _num(s[1]) ?? 0),
];

class NeedPreview {
  const NeedPreview({required this.nLimit, required this.p2o5, required this.steps, this.depth});

  factory NeedPreview.fromJson(Map<String, dynamic> j) => NeedPreview(
    nLimit: _num(j['n_limit']) ?? 0,
    p2o5: _num(j['p2o5']) ?? 0,
    steps: _steps(j['steps']),
    depth: j['nmin_depth_cm'] as int?,
  );

  final double nLimit;
  final double p2o5;
  final List<(String, double)> steps;
  final int? depth;
}

class RulesState {
  const RulesState({
    required this.rules,
    required this.defaults,
    required this.overrides,
    this.version,
  });

  factory RulesState.fromJson(Map<String, dynamic> j) => RulesState(
    rules: j['rules'] as Map<String, dynamic>,
    defaults: j['defaults'] as Map<String, dynamic>,
    overrides: j['overrides'] as Map<String, dynamic>,
    version: j['version'] as int?,
  );

  final Map<String, dynamic> rules;
  final Map<String, dynamic> defaults;
  final Map<String, dynamic> overrides;
  final int? version;
}

/// Nutrients per ha: n_total, n_available, n_mineral, n_organic, p2o5, k2o.
typedef Nutrients = Map<String, double>;

Nutrients _nutrients(Object? v) => {
  for (final e in (v as Map<String, dynamic>? ?? const {}).entries) e.key: _num(e.value) ?? 0,
};

class Warning {
  const Warning(this.code, this.params);

  factory Warning.fromJson(Map<String, dynamic> j) =>
      Warning(j['code'] as String, j['params'] as Map<String, dynamic>? ?? const {});

  final String code;
  final Map<String, dynamic> params;
}

class PlanPlot {
  const PlanPlot({
    required this.plotId,
    required this.plotName,
    required this.areaM2,
    required this.amountKg,
    required this.applied,
    required this.planned,
    required this.recorded,
    required this.warnings,
    this.needName,
    this.nLimit,
    this.p2o5Limit,
    this.remainingN,
    this.remainingP2o5,
  });

  factory PlanPlot.fromJson(Map<String, dynamic> j) => PlanPlot(
    plotId: j['plot_id'] as String,
    plotName: j['plot_name'] as String,
    areaM2: _num(j['area_m2']) ?? 0,
    amountKg: _num(j['amount_kg']) ?? 0,
    needName: j['need_name'] as String?,
    nLimit: _num(j['n_limit']),
    p2o5Limit: _num(j['p2o5_limit']),
    applied: _nutrients(j['applied']),
    planned: _nutrients(j['planned']),
    remainingN: _num(j['remaining_n']),
    remainingP2o5: _num(j['remaining_p2o5']),
    recorded: j['recorded'] as bool? ?? false,
    warnings: [
      for (final w in j['warnings'] as List<dynamic>? ?? const [])
        Warning.fromJson(w as Map<String, dynamic>),
    ],
  );

  final String plotId;
  final String plotName;
  final double areaM2;
  final double amountKg;
  final String? needName;
  final double? nLimit;
  final double? p2o5Limit;
  final Nutrients applied;
  final Nutrients planned;
  final double? remainingN;
  final double? remainingP2o5;
  final bool recorded;
  final List<Warning> warnings;
}

class PlanDetail {
  const PlanDetail({
    required this.id,
    required this.plannedDate,
    required this.plotIds,
    required this.productId,
    required this.productName,
    required this.amountKgPerHa,
    required this.status,
    required this.version,
    required this.totalKg,
    required this.plots,
    this.notes,
  });

  factory PlanDetail.fromJson(Map<String, dynamic> j) => PlanDetail(
    id: j['id'] as String,
    plannedDate: _day(j['planned_date'])!,
    plotIds: [for (final p in j['plot_ids'] as List<dynamic>) p as String],
    productId: j['product_id'] as String,
    productName: j['product_name'] as String,
    amountKgPerHa: _num(j['amount_kg_per_ha']) ?? 0,
    notes: j['notes'] as String?,
    status: j['status'] as String,
    version: j['version'] as int,
    totalKg: _num(j['total_kg']) ?? 0,
    plots: [
      for (final p in j['plots'] as List<dynamic>) PlanPlot.fromJson(p as Map<String, dynamic>),
    ],
  );

  final String id;
  final DateTime plannedDate;
  final List<String> plotIds;
  final String productId;
  final String productName;
  final double amountKgPerHa;
  final String? notes;
  final String status;
  final int version;
  final double totalKg;
  final List<PlanPlot> plots;
}
