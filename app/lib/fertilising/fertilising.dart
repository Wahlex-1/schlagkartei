import '../data/database.dart';

export '../core/season.dart' show seasonOf;

/// Fertilising after the DüV (ADR-091): what devices know of it. Needs, rules and
/// the evaluation are kept on the server and edited online by `admin`.

DateTime _day(String value) {
  final d = DateTime.parse(value);
  return DateTime.utc(d.year, d.month, d.day);
}

String _wireDay(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

double _num(Object? v) => switch (v) {
  final num n => n.toDouble(),
  final String s => double.parse(s),
  _ => 0,
};

enum FertiliserPlanStatus {
  draft,
  released,
  done;

  static FertiliserPlanStatus fromWire(String v) =>
      values.where((s) => s.name == v).firstOrNull ?? draft;
}

/// A fertiliser plan as devices receive it; its task carries the same id.
class FertiliserPlanInfo {
  const FertiliserPlanInfo({
    required this.id,
    required this.plannedDate,
    required this.plotIds,
    required this.productId,
    required this.amountKgPerHa,
    required this.status,
    required this.active,
    required this.version,
    this.notes,
  });

  factory FertiliserPlanInfo.fromJson(Map<String, dynamic> j) => FertiliserPlanInfo(
    id: j['id'] as String,
    plannedDate: _day(j['planned_date'] as String),
    plotIds: [for (final p in j['plot_ids'] as List<dynamic>) p as String],
    productId: j['product_id'] as String,
    amountKgPerHa: _num(j['amount_kg_per_ha']),
    notes: j['notes'] as String?,
    status: FertiliserPlanStatus.fromWire(j['status'] as String? ?? 'draft'),
    active: j['active'] as bool? ?? true,
    version: j['version'] as int? ?? 1,
  );

  final String id;

  /// Calendar day as UTC midnight.
  final DateTime plannedDate;
  final List<String> plotIds;
  final String productId;
  final double amountKgPerHa;
  final String? notes;
  final FertiliserPlanStatus status;
  final bool active;
  final int version;

  /// kg to spread on [areaM2].
  double kgFor(double areaM2) => amountKgPerHa * areaM2 / 10000;
}

/// One fertiliser on one plot on one day (Düngeaufzeichnung). Movement data:
/// changed by a reversal plus a new row (CLAUDE.md rule 2).
class FertiliserRecordInfo {
  const FertiliserRecordInfo({
    required this.id,
    required this.plotId,
    required this.productId,
    required this.appliedOn,
    required this.season,
    required this.amountKgPerHa,
    required this.areaM2,
    required this.applicatorUserId,
    required this.createdBy,
    this.planId,
    this.taskId,
    this.notes,
    this.productName,
    this.isReversal = false,
    this.correctsId,
    this.syncState = RowSyncState.synced,
    this.rejectReason,
    this.warnings = const [],
  });

  /// From the admin API (web).
  factory FertiliserRecordInfo.fromJson(Map<String, dynamic> j) => FertiliserRecordInfo(
    id: j['id'] as String,
    plotId: j['plot_id'] as String,
    productId: j['product_id'] as String,
    appliedOn: _day(j['applied_on'] as String),
    season: j['season'] as int,
    amountKgPerHa: _num(j['amount_kg_per_ha']),
    areaM2: _num(j['area_m2']),
    planId: j['plan_id'] as String?,
    taskId: j['task_id'] as String?,
    applicatorUserId: j['applicator_user_id'] as String,
    notes: j['notes'] as String?,
    productName: j['product_name'] as String?,
    correctsId: j['corrects_id'] as String?,
    createdBy: j['created_by'] as String? ?? j['applicator_user_id'] as String,
    warnings: [for (final w in j['warning_texts'] as List<dynamic>? ?? const []) w as String],
  );

  final String id;
  final String plotId;
  final String productId;

  /// Calendar day as UTC midnight.
  final DateTime appliedOn;

  /// Harvest year the fertiliser counts for.
  final int season;
  final double amountKgPerHa;
  final double areaM2;
  final String? planId;
  final String? taskId;
  final String applicatorUserId;
  final String? notes;

  /// Name the server copied with the record; null until it was synced.
  final String? productName;
  final bool isReversal;
  final String? correctsId;
  final String createdBy;
  final RowSyncState syncState;
  final String? rejectReason;

  /// Hints of the evaluation, in German as for the authority (web only).
  final List<String> warnings;

  double get amountKg => amountKgPerHa * areaM2 / 10000;

  /// Push payload; the server adds the fertiliser's content.
  Map<String, Object?> toPayload() => {
    'plot_id': plotId,
    'product_id': productId,
    'applied_on': _wireDay(appliedOn),
    'season': season,
    'amount_kg_per_ha': amountKgPerHa.toStringAsFixed(2),
    'area_m2': areaM2.toStringAsFixed(1),
    'plan_id': planId,
    'task_id': taskId,
    'applicator_user_id': applicatorUserId,
    'notes': notes,
    'corrects_id': correctsId,
    'is_reversal': isReversal,
  };

  /// The row that cancels this one; the same fields, as the server checks.
  FertiliserRecordInfo reversal({required String id, required String createdBy}) =>
      FertiliserRecordInfo(
        id: id,
        plotId: plotId,
        productId: productId,
        appliedOn: appliedOn,
        season: season,
        amountKgPerHa: amountKgPerHa,
        areaM2: areaM2,
        planId: planId,
        taskId: taskId,
        applicatorUserId: applicatorUserId,
        notes: notes,
        productName: productName,
        isReversal: true,
        correctsId: this.id,
        createdBy: createdBy,
        syncState: RowSyncState.pending,
      );
}

/// Records that count: neither a reversal nor reversed, newest first.
List<FertiliserRecordInfo> validFertiliserRecords(Iterable<FertiliserRecordInfo> all) {
  final reversed = {
    for (final r in all)
      if (r.isReversal && r.correctsId != null) r.correctsId!,
  };
  return [
    for (final r in all)
      if (!r.isReversal && !reversed.contains(r.id)) r,
  ]..sort((a, b) {
    final byDay = b.appliedOn.compareTo(a.appliedOn);
    return byDay != 0 ? byDay : b.id.compareTo(a.id);
  });
}

/// Plots of every plan that have a valid record; rejected ones do not count.
Map<String, Set<String>> recordedFertiliserPlots(Iterable<FertiliserRecordInfo> all) {
  final result = <String, Set<String>>{};
  final counted = all.where((r) => r.syncState != RowSyncState.rejected);
  for (final r in validFertiliserRecords(counted)) {
    if (r.planId case final planId?) (result[planId] ??= {}).add(r.plotId);
  }
  return result;
}
