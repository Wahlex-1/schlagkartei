import '../data/database.dart' show RowSyncState;
import '../fertilising/fertilising.dart';
import '../plots/plot.dart';
import '../spray/spray_application.dart';
import 'task.dart';

/// "Like last time" for a new task (ADR-124): what the last record used. Products may
/// have been deactivated since; whoever offers them has to look.
class LastTreatment {
  const LastTreatment({required this.day, required this.materials, this.treatment});

  /// Day of that record in Berlin, as UTC midnight.
  final DateTime day;

  /// Without authorised uses: those depend on crop and stage of the new task.
  final List<TaskMaterial> materials;

  /// Only for plant protection; without stage and crops, which belong to the time.
  final TaskTreatment? treatment;
}

/// What the task is for: [branch] null takes any, [crops] are EPPO codes, empty takes
/// every crop of the branch.
class TreatedCrops {
  const TreatedCrops({this.branch, this.crops = const {}});

  final PlotKind? branch;
  final Set<String> crops;

  bool _fits(PlotKind? kind, String? crop) =>
      (branch == null || kind == branch) && (crops.isEmpty || crops.contains(crop));
}

const _vine = 'VITVI';

/// Materials and treatment of the latest valid application on a plot fitting [target].
/// Water comes from the application, the share from its task or else from the areas,
/// the tank from the latest of [tasks] that has one.
LastTreatment? lastSpray(
  Iterable<SprayApplicationInfo> applications, {
  required TreatedCrops target,
  required Map<String, PlotInfo> plots,
  Iterable<TaskInfo> tasks = const [],
}) {
  SprayApplicationInfo? last;
  for (final a in visibleApplications(applications)) {
    final fits = a.plots.any(
      (p) => target._fits(
        // Plots may be gone from the device; the record keeps the crop.
        plots[p.plotId]?.kind ?? (p.cropEppoCode == _vine ? PlotKind.vineyard : PlotKind.arable),
        p.cropEppoCode,
      ),
    );
    if (!fits || a.items.isEmpty) continue;
    final order = last == null ? 1 : a.startedAt.compareTo(last.startedAt);
    if (order > 0 || (order == 0 && a.id.compareTo(last!.id) > 0)) last = a;
  }
  final a = last;
  if (a == null) return null;
  final own = tasks
      .where((t) => t.id == a.taskId || (a.planId != null && t.sprayPlanId == a.planId))
      .firstOrNull;
  return LastTreatment(
    day: berlinDay(a.startedAt),
    materials: _materials([
      for (final i in a.items) (id: i.productId, amount: i.dosePerHa, name: i.productName),
    ]),
    treatment: TaskTreatment(
      treatedSharePct: own?.treatment?.treatedSharePct ?? _share(a, plots),
      waterLPerHa: a.waterLPerHa,
      tankVolumeL: _lastTank(tasks),
    ),
  );
}

/// Whole per cent of the plots' areas that were treated; 100 where that is not known.
double _share(SprayApplicationInfo a, Map<String, PlotInfo> plots) {
  var treated = 0.0;
  var total = 0.0;
  for (final p in a.plots) {
    final plot = plots[p.plotId];
    if (plot == null) continue;
    treated += p.treatedAreaM2;
    total += plot.areaM2Official ?? plot.areaM2Calc;
  }
  if (treated <= 0 || total <= 0) return 100;
  return (treated / total * 100).roundToDouble().clamp(1, 100);
}

double? _lastTank(Iterable<TaskInfo> tasks) {
  TaskInfo? last;
  for (final t in tasks) {
    if (t.treatment?.tankVolumeL == null) continue;
    if (last == null || _later(t, last)) last = t;
  }
  return last?.treatment?.tankVolumeL;
}

/// By due day, those without one first; ids are made in the order of time.
bool _later(TaskInfo a, TaskInfo b) {
  final da = a.dueDate, db = b.dueDate;
  if (da == db) return a.id.compareTo(b.id) > 0;
  if (da == null || db == null) return db == null;
  return da.isAfter(db);
}

/// Fertilisers of the latest day with a valid record on a plot fitting [target]: all
/// of the same task or plan, without one all that were spread on the same plots.
LastTreatment? lastFertilising(
  Iterable<FertiliserRecordInfo> records, {
  required TreatedCrops target,
  required Map<String, PlotInfo> plots,
}) {
  // Newest first.
  final valid = validFertiliserRecords(records.where((r) => r.syncState != RowSyncState.rejected));
  final last = valid.where((r) {
    final plot = plots[r.plotId];
    final crop = switch (plot?.kind) {
      PlotKind.vineyard => _vine,
      PlotKind.arable => plot!.cropIn(r.season)?.cropEppoCode,
      null => null,
    };
    return target._fits(plot?.kind, crop);
  }).firstOrNull;
  if (last == null) return null;

  final origin = last.taskId ?? last.planId;
  final sameDay = [
    for (final r in valid.reversed)
      if (r.appliedOn == last.appliedOn && (r.taskId ?? r.planId) == origin) r,
  ];
  Set<String> plotsOf(String productId) => {
    for (final r in sameDay)
      if (r.productId == productId) r.plotId,
  };
  final spread = plotsOf(last.productId);
  bool together(FertiliserRecordInfo r) {
    final other = plotsOf(r.productId);
    return other.length == spread.length && other.containsAll(spread);
  }

  return LastTreatment(
    day: last.appliedOn,
    materials: _materials([
      for (final r in sameDay)
        if (origin != null || together(r))
          (id: r.productId, amount: r.amountKgPerHa, name: r.productName),
    ]),
  );
}

/// In the given order, each product once.
List<TaskMaterial> _materials(Iterable<({String id, double amount, String? name})> items) {
  final result = <String, TaskMaterial>{};
  for (final i in items) {
    result[i.id] ??= TaskMaterial(productId: i.id, amountPerHa: i.amount, productName: i.name);
  }
  return [...result.values];
}
