import '../products/product.dart';
import '../spray/tank_calculator.dart';
import '../tasks/task.dart';
import '../tasks/task_record.dart';
import 'stock.dart';

/// What a task still needs, for its plots without an application or record
/// (ADR-110, ADR-124).
class TaskNeed {
  const TaskNeed({this.taskId, this.quantities = const {}, this.unknownKg = const {}});

  /// One fertiliser at [amountKgPerHa] on plots of [areasM2] (plot id to m²);
  /// [recorded] plots need nothing more.
  factory TaskNeed.fertiliser({
    required ProductInfo product,
    required double amountKgPerHa,
    required Map<String, double> areasM2,
    Set<String> recorded = const {},
    String? taskId,
  }) {
    final m2 = areasM2.entries
        .where((e) => !recorded.contains(e.key))
        .fold(0.0, (sum, e) => sum + e.value);
    final kg = amountKgPerHa * m2 / 10000;
    final quantity = product.fromKg(kg);
    return TaskNeed(
      taskId: taskId,
      quantities: quantity == null ? const {} : {product.id: roundQuantity(quantity)},
      unknownKg: quantity == null ? {product.id: kg} : const {},
    );
  }

  /// The task it belongs to; null while a new one has not been saved.
  final String? taskId;

  /// By product id, in the product's unit.
  final Map<String, double> quantities;

  /// kg of fertiliser that cannot be told in the product's unit (no density).
  final Map<String, double> unknownKg;
}

/// One line of the table "needed, in stock, to buy".
class MaterialNeed {
  const MaterialNeed({
    required this.product,
    required this.needed,
    this.neededKg,
    this.stock,
    this.others = 0,
    this.othersIncomplete = false,
  });

  final ProductInfo product;

  /// What the task still needs, in the product's unit; 0 with [neededKg].
  final double needed;

  /// The need in kg when it cannot be converted: nothing is compared then.
  final double? neededKg;

  /// Null where the reader sees no stock.
  final double? stock;

  /// What the other open tasks still need.
  final double others;

  /// Another task needs the product in kg, which cannot be converted.
  final bool othersIncomplete;

  bool get densityMissing => neededKg != null || othersIncomplete;

  /// What is missing for this task and all other open ones; null without a stock
  /// or a need to compare.
  double? get toBuy {
    final stock = this.stock;
    if (stock == null || neededKg != null) return null;
    final missing = roundQuantity(needed + others - stock);
    return missing > 0 ? missing : 0;
  }

  /// [toBuy] in whole packages; null without a package size.
  int? get packages {
    final size = product.packageSize;
    final missing = toBuy;
    if (size == null || size <= 0 || missing == null || missing == 0) return null;
    // 0.3 / 0.1 is a hair above 3: that is not a fourth package.
    return (missing / size - 1e-9).ceil();
  }
}

/// Table of [need] against [stock] (null: not shown) and [open], the needs of all
/// open tasks; the task itself among them is not counted twice.
List<MaterialNeed> materialNeeds({
  required TaskNeed need,
  required Iterable<TaskNeed> open,
  required Map<String, ProductInfo> products,
  Map<String, double>? stock,
}) {
  final others = [
    for (final p in open)
      if (need.taskId == null || p.taskId != need.taskId) p,
  ];
  return [
    for (final id in {...need.quantities.keys, ...need.unknownKg.keys})
      if (products[id] case final product?)
        if ((need.quantities[id] ?? 0) > 0 || (need.unknownKg[id] ?? 0) > 0)
          MaterialNeed(
            product: product,
            needed: need.quantities[id] ?? 0,
            neededKg: need.unknownKg[id],
            stock: stock == null ? null : stock[id] ?? 0,
            others: roundQuantity(others.fold(0, (sum, p) => sum + (p.quantities[id] ?? 0))),
            othersIncomplete: others.any((p) => (p.unknownKg[id] ?? 0) > 0),
          ),
  ];
}

/// What [task] still needs of its materials: plant protection for the treated share, in
/// the product's unit, fertilising in kg converted as in [TaskNeed.fertiliser].
/// Fertilisers missing in [products] are left out, their unit is not known.
TaskNeed taskNeed(
  TaskInfo task, {
  required RecordKind kind,
  required Map<String, double> areasM2,
  required Map<String, ProductInfo> products,
  Set<String> recorded = const {},
}) {
  final rest = {
    for (final id in task.plotIds)
      if (!recorded.contains(id)) id: ?areasM2[id],
  };
  if (kind == RecordKind.spray) {
    return TaskNeed(
      taskId: task.id,
      quantities: {
        for (final e in taskTank(task, rest).products.entries) e.key: roundQuantity(e.value),
      },
    );
  }
  final needs = [
    for (final m in task.materials)
      if (products[m.productId] case final product?)
        TaskNeed.fertiliser(product: product, amountKgPerHa: m.amountPerHa, areasM2: rest),
  ];
  return TaskNeed(
    taskId: task.id,
    quantities: {for (final n in needs) ...n.quantities},
    unknownKg: {for (final n in needs) ...n.unknownKg},
  );
}

/// Needs of all [tasks] with materials that are neither finished nor cancelled, drafts
/// included. [kindOf] is null where the module is off.
List<TaskNeed> openTaskNeeds(
  Iterable<TaskInfo> tasks, {
  required RecordKind? Function(TaskInfo) kindOf,
  required Map<String, TaskProgressInfo> progress,
  required Map<String, TaskRecords> records,
  required Map<String, double> areasM2,
  required Map<String, ProductInfo> products,
}) => [
  for (final t in tasks)
    if (t.materials.isNotEmpty &&
        progress[t.id]?.status != TaskStatus.done &&
        progress[t.id]?.status != TaskStatus.cancelled)
      if (kindOf(t) case final kind?)
        taskNeed(
          t,
          kind: kind,
          areasM2: areasM2,
          products: products,
          recorded: {
            ...?records[t.id]?.recorded,
            // Ticked by a record that this device does not have.
            for (final MapEntry(key: id, value: by)
                in (progress[t.id]?.doneBy ?? const <String, DoneBy>{}).entries)
              if (by == DoneBy.application || by == DoneBy.record) id,
          },
        ),
];
