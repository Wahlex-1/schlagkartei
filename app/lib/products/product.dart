/// `products.kind` (docs/SPEC.md §4).
enum ProductKind { ppp, fertilizer, other }

/// Stock unit of a product.
enum ProductUnit { l, kg, pcs }

/// Authorisation according to the BVL data (ADR-024); null for own products.
enum ApprovalStatus { authorized, expired, unknown }

/// Active substance with its content, e.g. Tetraconazol 100 g/l.
class ActiveSubstance {
  const ActiveSubstance({required this.name, this.content, this.unit});

  factory ActiveSubstance.fromJson(Map<String, dynamic> j) => ActiveSubstance(
    name: j['name'] as String,
    content: _num(j['content']),
    unit: j['unit'] as String?,
  );

  final String name;
  final double? content;
  final String? unit;
}

/// A dose of one use, e.g. "ES 61: 0,4 l/ha" with 400–1600 l/ha water.
class UseDose {
  const UseDose({
    required this.amount,
    this.condition,
    this.unit,
    this.waterFrom,
    this.waterTo,
    this.waterUnit,
  });

  factory UseDose.fromJson(Map<String, dynamic> j) => UseDose(
    condition: j['condition'] as String?,
    amount: _num(j['amount']),
    unit: j['unit'] as String?,
    waterFrom: _num(j['water_from']),
    waterTo: _num(j['water_to']),
    waterUnit: j['water_unit'] as String?,
  );

  final String? condition;
  final double? amount;
  final String? unit;
  final double? waterFrom;
  final double? waterTo;
  final String? waterUnit;
}

class WaitingPeriod {
  const WaitingPeriod({required this.cropName, this.days, this.note});

  factory WaitingPeriod.fromJson(Map<String, dynamic> j) => WaitingPeriod(
    cropName: (j['crop_name'] ?? j['crop']) as String,
    days: j['days'] as int?,
    note: j['note'] as String?,
  );

  final String cropName;
  final int? days;

  /// Explanation when no days are set, e.g. "covered by the conditions of use".
  final String? note;
}

/// Auflage or Anwendungsbestimmung (`condition`), with distance if the BVL gives one.
class Restriction {
  const Restriction({
    required this.code,
    required this.condition,
    this.text,
    this.distanceM,
    this.reducedDistances,
  });

  factory Restriction.fromJson(Map<String, dynamic> j) => Restriction(
    code: j['code'] as String,
    text: j['text'] as String?,
    condition: j['condition'] as bool? ?? false,
    distanceM: _num(j['distance_m']),
    reducedDistances: j['reduced_distances'] as String?,
  );

  final String code;
  final String? text;
  final bool condition;
  final double? distanceM;
  final String? reducedDistances;
}

/// One authorised use (Anwendung) of a BVL product for the farm's crops.
class ProductUse {
  const ProductUse({
    required this.id,
    required this.crops,
    required this.pests,
    required this.doses,
    required this.waitingPeriods,
    required this.restrictions,
    required this.farmCrops,
    this.purposes,
    this.field,
    this.technique,
    this.bbchFrom,
    this.bbchTo,
    this.applicationsMax,
    this.applicationsPerInfestation,
    this.maxPerYear,
    this.intervalFrom,
    this.intervalTo,
    this.intervalUnit,
  });

  factory ProductUse.fromJson(Map<String, dynamic> j) => ProductUse(
    id: j['id'] as String,
    crops: _names(j['crops']),
    pests: _names(j['pests']),
    doses: [
      for (final d in j['doses'] as List<dynamic>? ?? const [])
        UseDose.fromJson(d as Map<String, dynamic>),
    ],
    waitingPeriods: [
      for (final w in j['waiting_periods'] as List<dynamic>? ?? const [])
        WaitingPeriod.fromJson(w as Map<String, dynamic>),
    ],
    restrictions: _restrictions(j['restrictions']),
    farmCrops: [for (final c in j['farm_crops'] as List<dynamic>? ?? const []) c as String],
    purposes: switch (j['purposes']) {
      final List<dynamic> l => [
        for (final p in l.cast<Map<String, dynamic>>())
          (code: p['code'] as String, name: (p['name'] ?? p['code']) as String),
      ],
      _ => null,
    },
    field: j['field'] as String?,
    technique: j['technique'] as String?,
    bbchFrom: j['bbch_from'] as String?,
    bbchTo: j['bbch_to'] as String?,
    applicationsMax: j['applications_max'] as int?,
    applicationsPerInfestation: j['applications_per_infestation'] as int?,
    maxPerYear: switch (j['max_per_year']) {
      final Map<String, dynamic> m => (amount: _num(m['amount']), unit: m['unit'] as String?),
      _ => null,
    },
    intervalFrom: j['interval_from'] as int?,
    intervalTo: j['interval_to'] as int?,
    intervalUnit: j['interval_unit'] as String?,
  );

  final String id;

  /// Crop names; excluded crops are prefixed with "ohne" by the UI.
  final List<(String, bool)> crops;
  final List<(String, bool)> pests;
  final List<UseDose> doses;
  final List<WaitingPeriod> waitingPeriods;
  final List<Restriction> restrictions;

  /// EPPO codes of the farm's crops this use covers, e.g. VITVI.
  final List<String> farmCrops;

  /// What the use is limited to or excluded for (BVL code list 31, ADR-113). Empty: no
  /// restriction. Null: the data are from before the server read it, so not known.
  final List<({String code, String name})>? purposes;
  final String? field;
  final String? technique;
  final String? bbchFrom;
  final String? bbchTo;

  /// In the crop, for perennial crops in the calendar year, against all pests together.
  final int? applicationsMax;
  final int? applicationsPerInfestation;

  /// Highest amount of the product in the crop or calendar year.
  final ({double? amount, String? unit})? maxPerYear;
  final int? intervalFrom;
  final int? intervalTo;
  final String? intervalUnit;
}

/// Product of the farm's list (Mittelstamm), from sync or the admin API.
class ProductInfo {
  const ProductInfo({
    required this.id,
    required this.kind,
    required this.name,
    required this.unit,
    required this.isFromBvl,
    required this.version,
    required this.active,
    this.registrationNumber,
    this.manufacturer,
    this.approvalStatus,
    this.authorizedUntil,
    this.useBy,
    this.activeSubstances = const [],
    this.restrictions = const [],
    this.uses = const [],
    this.packageSize,
    this.densityKgPerL,
    this.notes,
  });

  factory ProductInfo.fromJson(Map<String, dynamic> j) => ProductInfo(
    id: j['id'] as String,
    kind: ProductKind.values.byName(j['kind'] as String),
    name: j['name'] as String,
    unit: ProductUnit.values.byName(j['unit'] as String),
    isFromBvl: j['source'] == 'bvl',
    registrationNumber: j['registration_number'] as String?,
    manufacturer: j['manufacturer'] as String?,
    approvalStatus: j['approval_status'] == null
        ? null
        : ApprovalStatus.values.byName(j['approval_status'] as String),
    authorizedUntil: parseDate(j['authorized_until']),
    useBy: parseDate(j['use_by']),
    activeSubstances: _substances(j['active_substances']),
    restrictions: _restrictions(j['restrictions']),
    uses: [
      for (final u in j['uses'] as List<dynamic>? ?? const [])
        ProductUse.fromJson(u as Map<String, dynamic>),
    ],
    packageSize: _num(j['package_size']),
    densityKgPerL: _num(j['density_kg_per_l']),
    notes: j['notes'] as String?,
    version: j['version'] as int,
    active: j['active'] as bool,
  );

  final String id;
  final ProductKind kind;
  final String name;
  final ProductUnit unit;
  final bool isFromBvl;
  final String? registrationNumber;
  final String? manufacturer;
  final ApprovalStatus? approvalStatus;
  final DateTime? authorizedUntil;

  /// Aufbrauchfrist after the authorisation ended.
  final DateTime? useBy;

  final List<ActiveSubstance> activeSubstances;
  final List<Restriction> restrictions;
  final List<ProductUse> uses;

  /// Usual package in [unit], e.g. 5 for a 5 l can.
  final double? packageSize;

  /// Fertilisers in litres: kg per litre, to convert amounts given in kg (ADR-110).
  final double? densityKgPerL;
  final String? notes;
  final int version;
  final bool active;

  /// [kg] of a fertiliser in [unit]; null where that would be a guess (litres
  /// without a density, pieces). Same rule as on the server.
  double? fromKg(double kg) => switch (unit) {
    ProductUnit.kg => kg,
    ProductUnit.l => (densityKgPerL ?? 0) > 0 ? kg / densityKgPerL! : null,
    ProductUnit.pcs => null,
  };

  /// Whether a plant protection product may still be applied on [day] (Berlin date).
  /// Own products without BVL data are not checked here.
  bool usableOn(DateTime day) {
    if (!isFromBvl) return true;
    final limit = switch (approvalStatus) {
      ApprovalStatus.authorized => authorizedUntil,
      ApprovalStatus.expired => useBy,
      ApprovalStatus.unknown || null => null,
    };
    return limit != null && !DateTime.utc(day.year, day.month, day.day).isAfter(limit);
  }
}

/// A product from the BVL search, not necessarily in the farm's list yet.
class BvlProduct {
  const BvlProduct({
    required this.registrationNumber,
    required this.name,
    required this.status,
    required this.farmUseCount,
    this.manufacturer,
    this.formulation,
    this.statusNote,
    this.authorizedUntil,
    this.useBy,
    this.activeSubstances = const [],
    this.productId,
    this.uses = const [],
    this.restrictions = const [],
  });

  factory BvlProduct.fromJson(Map<String, dynamic> j) => BvlProduct(
    registrationNumber: j['registration_number'] as String,
    name: j['name'] as String,
    status: ApprovalStatus.values.byName(j['status'] as String),
    farmUseCount: j['farm_use_count'] as int,
    manufacturer: j['manufacturer'] as String?,
    formulation: j['formulation'] as String?,
    statusNote: j['status_note'] as String?,
    authorizedUntil: parseDate(j['authorized_until']),
    useBy: parseDate(j['use_by']),
    activeSubstances: _substances(j['active_substances']),
    productId: j['product_id'] as String?,
    uses: [
      for (final u in j['farm_uses'] as List<dynamic>? ?? const [])
        ProductUse.fromJson(u as Map<String, dynamic>),
    ],
    restrictions: _restrictions(j['restrictions']),
  );

  final String registrationNumber;
  final String name;
  final ApprovalStatus status;
  final int farmUseCount;
  final String? manufacturer;
  final String? formulation;
  final String? statusNote;
  final DateTime? authorizedUntil;
  final DateTime? useBy;
  final List<ActiveSubstance> activeSubstances;

  /// Set when the product is already in the farm's list.
  final String? productId;

  /// Only filled by the detail request.
  final List<ProductUse> uses;
  final List<Restriction> restrictions;
}

/// Calendar dates ("2027-12-31") as UTC midnight, so they never shift a day.
DateTime? parseDate(Object? value) {
  if (value == null) return null;
  final d = DateTime.parse(value as String);
  return DateTime.utc(d.year, d.month, d.day);
}

double? _num(Object? value) => switch (value) {
  final num v => v.toDouble(),
  final String v => double.tryParse(v),
  _ => null,
};

List<(String, bool)> _names(Object? value) => [
  for (final c in value as List<dynamic>? ?? const [])
    (((c as Map<String, dynamic>)['name'] ?? c['code']) as String, c['excluded'] as bool? ?? false),
];

List<Restriction> _restrictions(Object? value) => [
  for (final r in value as List<dynamic>? ?? const [])
    Restriction.fromJson(r as Map<String, dynamic>),
];

List<ActiveSubstance> _substances(Object? value) => [
  for (final s in value as List<dynamic>? ?? const [])
    ActiveSubstance.fromJson(s as Map<String, dynamic>),
];
