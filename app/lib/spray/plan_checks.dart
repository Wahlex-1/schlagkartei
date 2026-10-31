import '../plots/plot.dart';
import '../products/product.dart';

/// Plausibility warnings of a spray plan (docs/SPEC.md §8). Warnings, never blocks.
sealed class PlanWarning {
  const PlanWarning(this.product);

  final ProductInfo product;
}

/// Not authorised (any more) on the planned day.
class NotUsableWarning extends PlanWarning {
  const NotUsableWarning(super.product);
}

/// Dose above the highest authorised dose for the plots' crops.
class DoseTooHighWarning extends PlanWarning {
  const DoseTooHighWarning(super.product, {required this.dose, required this.maxDose});

  final double dose;
  final double maxDose;
}

/// No authorised use for the crop of these plots.
class NoUseForCropWarning extends PlanWarning {
  const NoUseForCropWarning(super.product, {required this.plots});

  final List<PlotInfo> plots;
}

/// The stock does not cover the planned quantity.
class StockShortWarning extends PlanWarning {
  const StockShortWarning(super.product, {required this.needed, required this.available});

  final double needed;
  final double available;
}

/// EPPO code of the crop on [plot] for a treatment on [day].
String? cropOf(PlotInfo plot, DateTime day) {
  if (plot.kind != PlotKind.arable) return plot.cropEppoCode ?? 'VITVI';
  // Autumn treatments of winter crops belong to the next harvest year.
  return (plot.cropIn(day.year) ?? plot.cropIn(day.year + 1))?.cropEppoCode ?? plot.cropEppoCode;
}

/// Dose of a BVL use converted to the product's unit per ha; null if not comparable.
double? doseInUnit(UseDose dose, ProductUnit unit) {
  final amount = dose.amount;
  final u = dose.unit?.replaceAll(' ', '').toLowerCase();
  if (amount == null || u == null) return null;
  return switch ((unit, u)) {
    (ProductUnit.l, 'l/ha') || (ProductUnit.kg, 'kg/ha') => amount,
    (ProductUnit.l, 'ml/ha') || (ProductUnit.kg, 'g/ha') => amount / 1000,
    _ => null,
  };
}

/// Authorised doses (in the product's unit per ha) of the uses covering [crops].
List<double> authorisedDoses(ProductInfo product, Set<String> crops) => [
  for (final use in product.uses)
    if (use.farmCrops.any(crops.contains))
      for (final d in use.doses) ?doseInUnit(d, product.unit),
];

List<PlanWarning> checkPlan({
  required DateTime day,
  required List<PlotInfo> plots,
  required List<(ProductInfo, double)> items,
  required Map<String, double> totals,
  required Map<String, double> stock,
}) {
  final warnings = <PlanWarning>[];
  for (final (product, dose) in items) {
    if (product.kind == ProductKind.ppp && product.isFromBvl) {
      if (!product.usableOn(day)) warnings.add(NotUsableWarning(product));
      final uncovered = [
        for (final plot in plots)
          if (cropOf(plot, day) case final crop?)
            if (!product.uses.any((u) => u.farmCrops.contains(crop))) plot,
      ];
      if (uncovered.isNotEmpty) warnings.add(NoUseForCropWarning(product, plots: uncovered));
      final crops = {for (final p in plots) ?cropOf(p, day)};
      final doses = authorisedDoses(product, crops);
      if (doses.isNotEmpty) {
        final max = doses.reduce((a, b) => a > b ? a : b);
        if (dose > max + 1e-9) {
          warnings.add(DoseTooHighWarning(product, dose: dose, maxDose: max));
        }
      }
    }
    final needed = totals[product.id] ?? 0;
    final available = stock[product.id] ?? 0;
    if (needed > available + 1e-9) {
      warnings.add(StockShortWarning(product, needed: needed, available: available));
    }
  }
  return warnings;
}
