import '../alerts/alert.dart';
import '../core/units.dart';
import '../reports/report.dart';
import '../spray/spray_plan.dart';
import '../tasks/task.dart';

/// Figures of the overview page (ADR-067). Everything here is computed from
/// data the device already has; nothing is stored.

/// Alerts that still need someone: open first, the most severe on top.
class AlertSummary {
  const AlertSummary({required this.open, required this.seen, required this.newCount});

  /// Not yet looked at, most severe and newest first.
  final List<AlertInfo> open;

  /// Looked at but not resolved.
  final int seen;

  /// Open or seen and reported within the last 24 hours.
  final int newCount;
}

AlertSummary alertSummary(Iterable<AlertInfo> all, DateTime now) {
  final current = currentAlerts(all);
  final open =
      [
        for (final a in current)
          if (a.status == AlertStatus.open) a,
      ]..sort((a, b) {
        final bySeverity = (b.severity ?? 0).compareTo(a.severity ?? 0);
        return bySeverity != 0 ? bySeverity : b.ts.compareTo(a.ts);
      });
  final since = now.subtract(const Duration(hours: 24));
  return AlertSummary(
    open: open,
    seen: current.where((a) => a.status == AlertStatus.seen).length,
    newCount: current.where((a) => a.status != AlertStatus.resolved && a.ts.isAfter(since)).length,
  );
}

enum TaskUrgency { overdue, today, thisWeek, later, noDate }

/// [today] is the calendar day in Europe/Berlin as UTC midnight.
TaskUrgency taskUrgency(TaskInfo t, DateTime today) {
  final due = t.dueDate;
  if (due == null) return TaskUrgency.noDate;
  if (due.isBefore(today)) return TaskUrgency.overdue;
  if (due == today) return TaskUrgency.today;
  if (due.isBefore(today.add(const Duration(days: 7)))) return TaskUrgency.thisWeek;
  return TaskUrgency.later;
}

bool _pending(TaskInfo t, Map<String, TaskProgressInfo> progress) =>
    switch (progress[t.id]?.status) {
      null || TaskStatus.open || TaskStatus.inProgress => true,
      _ => false,
    };

/// Tasks nobody but `admin` sees yet (ADR-124), by due date. They are not due and
/// never overdue, whatever day they are planned for.
List<TaskInfo> draftTasks(Iterable<TaskInfo> tasks, Map<String, TaskProgressInfo> progress) => [
  for (final t in tasks)
    if (!t.released && _pending(t, progress)) t,
]..sort((a, b) => (a.dueDate ?? DateTime(9999)).compareTo(b.dueDate ?? DateTime(9999)));

/// Released tasks not done or cancelled: the most urgent first, high priority before
/// normal on the same urgency, then by due date.
List<TaskInfo> pendingTasks(
  Iterable<TaskInfo> tasks,
  Map<String, TaskProgressInfo> progress,
  DateTime today,
) {
  final pending = [
    for (final t in tasks)
      if (t.released && _pending(t, progress)) t,
  ];
  return pending..sort((a, b) {
    final u = taskUrgency(a, today).index.compareTo(taskUrgency(b, today).index);
    if (u != 0) return u;
    final p = b.priority.index.compareTo(a.priority.index);
    if (p != 0) return p;
    return (a.dueDate ?? DateTime(9999)).compareTo(b.dueDate ?? DateTime(9999));
  });
}

/// Plans not yet done, the earliest planned day first.
List<SprayPlanInfo> openSprayPlans(Iterable<SprayPlanInfo> plans) => [
  for (final p in plans)
    if (p.status != SprayPlanStatus.done) p,
]..sort((a, b) => a.plannedDate.compareTo(b.plannedDate));

/// A product whose stock is negative or does not cover the open plans.
class StockShortage {
  const StockShortage({required this.productId, required this.available, required this.needed});

  final String productId;
  final double available;

  /// Total of all open plans; 0 when none uses the product.
  final double needed;

  bool get negative => available < -1e-9;
}

/// [needs] are the quantities of every open plan by product id, as the tank
/// calculator gives them.
List<StockShortage> stockShortages(Map<String, double> stock, Iterable<Map<String, double>> needs) {
  final needed = <String, double>{};
  for (final plan in needs) {
    for (final e in plan.entries) {
      needed[e.key] = (needed[e.key] ?? 0) + e.value;
    }
  }
  return [
    for (final id in {...stock.keys, ...needed.keys})
      if ((stock[id] ?? 0) < -1e-9 || (needed[id] ?? 0) > (stock[id] ?? 0) + 1e-9)
        StockShortage(productId: id, available: stock[id] ?? 0, needed: needed[id] ?? 0),
  ]..sort((a, b) => (a.available - a.needed).compareTo(b.available - b.needed));
}

/// Key figures of a season for the overview (docs/SPEC.md §9).
class SeasonFigures {
  const SeasonFigures({
    required this.hours,
    required this.totalCost,
    required this.areaHa,
    required this.transitSharePct,
    required this.incomplete,
  });

  final double hours;
  final double totalCost;

  /// Area of the plots worked in the season.
  final double areaHa;
  final double? transitSharePct;

  /// Hours without a rate or products without a price: the costs are too low.
  final bool incomplete;

  double? get costPerHa => areaHa > 0 ? totalCost / areaHa : null;
}

SeasonFigures seasonFigures(ReportData d) {
  final totals = reportTotals(d);
  final used = <String>{
    for (final x in d.labour) ?x.plotId,
    for (final x in d.machines) ?x.plotId,
    for (final x in d.material) x.plotId,
  };
  final areaM2 = d.plots.values.where((p) => used.contains(p.id)).fold(0.0, (s, p) => s + p.areaM2);
  final all = totals.hours + totals.transitHours;
  return SeasonFigures(
    hours: totals.hours,
    totalCost: totals.totalCost,
    areaHa: areaM2 / Units.m2PerHa,
    transitSharePct: all > 0 ? 100 * totals.transitHours / all : null,
    incomplete:
        totals.hoursWithoutRate > 0 ||
        totals.machineHoursWithoutRate > 0 ||
        totals.productsWithoutPrice > 0 ||
        totals.productsWithoutDensity > 0,
  );
}
