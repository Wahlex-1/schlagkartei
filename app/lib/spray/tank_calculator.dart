import 'dart:math' as math;

import '../tasks/task.dart';

/// One tank filling: water and the product quantities for it.
class TankFill {
  const TankFill({required this.waterL, required this.products, required this.isRest});

  final double waterL;

  /// Product id -> quantity in the product's unit.
  final Map<String, double> products;

  /// The last, partly filled tank.
  final bool isRest;
}

class TankResult {
  const TankResult({
    required this.treatedM2,
    required this.totalM2,
    required this.waterL,
    required this.products,
    required this.fills,
  });

  /// Plot id -> treated area in m² (plot area × share).
  final Map<String, double> treatedM2;
  final double totalM2;
  final double waterL;

  /// Product id -> total quantity.
  final Map<String, double> products;
  final List<TankFill> fills;
}

/// Tank mix of a treatment (docs/SPEC.md §8): full tanks plus a rest filling.
///
/// [plotAreasM2] is the area per plot (official area, else drawn; chosen by the
/// caller), [sharePct] the treated share of it, [doses] product id -> dose per ha.
TankResult calculateTank({
  required Map<String, double> plotAreasM2,
  required double sharePct,
  required double waterPerHa,
  required double tankVolumeL,
  required Map<String, double> doses,
}) {
  final treated = {for (final e in plotAreasM2.entries) e.key: e.value * sharePct / 100};
  final totalM2 = treated.values.fold<double>(0, (a, b) => a + b);
  final ha = totalM2 / 10000;
  final water = waterPerHa * ha;
  final products = {for (final e in doses.entries) e.key: e.value * ha};

  final fills = <TankFill>[];
  if (water > 0 && tankVolumeL > 0) {
    // Tolerance so 2000.0000001 l in a 1000 l tank does not give a third, empty fill.
    final full = ((water + 1e-6) / tankVolumeL).floor();
    final rest = water - full * tankVolumeL;
    TankFill fill(double w, {required bool isRest}) => TankFill(
      waterL: w,
      products: {for (final e in products.entries) e.key: e.value * w / water},
      isRest: isRest,
    );
    for (var i = 0; i < full; i++) {
      fills.add(fill(tankVolumeL, isRest: false));
    }
    // Less than half a litre is left in the pipes anyway.
    if (rest >= 0.5) fills.add(fill(math.max(rest, 0), isRest: true));
  }
  return TankResult(
    treatedM2: treated,
    totalM2: totalM2,
    waterL: water,
    products: products,
    fills: fills,
  );
}

/// Tank mix of a plant protection task on those of its plots that have an area in
/// [plotAreasM2]. Without water or tank volume there are quantities but no fillings.
TankResult taskTank(TaskInfo task, Map<String, double> plotAreasM2) {
  final treatment = task.treatment ?? const TaskTreatment();
  return calculateTank(
    plotAreasM2: {for (final id in task.plotIds) id: ?plotAreasM2[id]},
    sharePct: treatment.treatedSharePct,
    waterPerHa: treatment.waterLPerHa ?? 0,
    tankVolumeL: treatment.tankVolumeL ?? 0,
    doses: {for (final m in task.materials) m.productId: m.amountPerHa},
  );
}
