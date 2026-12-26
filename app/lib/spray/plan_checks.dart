import '../core/season.dart';
import '../core/time.dart';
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

/// Crops of an arable [plot] a treatment on [day] may belong to, the default first
/// (ADR-109). From November it is the crop of the new season only. Before, the date
/// alone cannot tell the standing crop from the next one, e.g. a pre-emergence
/// treatment of winter wheat in October, so the next season's crop is offered too.
List<PlotCropInfo> cropChoices(PlotInfo plot, DateTime day) {
  if (plot.kind != PlotKind.arable) return const [];
  final date = AppTime.toBerlin(day);
  final season = seasonOf(date);
  return [?plot.cropIn(season), if (date.month < 11) ?plot.cropIn(season + 1)];
}

/// EPPO code of the crop on [plot] for a treatment on [day]; [season] is the choice
/// among [cropChoices]. Null for an arable plot without a crop for the season: the
/// fixed code of an arable plot is only what the last import found on it, so it could
/// be last year's crop and never stands in.
String? cropOf(PlotInfo plot, DateTime day, {int? season}) {
  if (plot.kind != PlotKind.arable) return plot.cropEppoCode ?? 'VITVI';
  final choices = cropChoices(plot, day);
  return (choices.where((c) => c.season == season).firstOrNull ?? choices.firstOrNull)
      ?.cropEppoCode;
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

/// [cropSeasons] holds the season chosen per plot id where [cropChoices] has several.
/// [stock] is null where it is not shown, or shown in a table of its own (ADR-110).
List<PlanWarning> checkPlan({
  required DateTime day,
  required List<PlotInfo> plots,
  required List<(ProductInfo, double)> items,
  required Map<String, double> totals,
  required Map<String, double>? stock,
  Map<String, int> cropSeasons = const {},
}) {
  final warnings = <PlanWarning>[];
  for (final (product, dose) in items) {
    if (product.kind == ProductKind.ppp && product.isFromBvl) {
      if (!product.usableOn(day)) warnings.add(NotUsableWarning(product));
      final uncovered = [
        for (final plot in plots)
          if (cropOf(plot, day, season: cropSeasons[plot.id]) case final crop?)
            if (!product.uses.any((u) => u.farmCrops.contains(crop))) plot,
      ];
      if (uncovered.isNotEmpty) warnings.add(NoUseForCropWarning(product, plots: uncovered));
      final crops = {for (final p in plots) ?cropOf(p, day, season: cropSeasons[p.id])};
      final doses = authorisedDoses(product, crops);
      if (doses.isNotEmpty) {
        final max = doses.reduce((a, b) => a > b ? a : b);
        if (dose > max + 1e-9) {
          warnings.add(DoseTooHighWarning(product, dose: dose, maxDose: max));
        }
      }
    }
    if (stock == null) continue;
    final needed = totals[product.id] ?? 0;
    final available = stock[product.id] ?? 0;
    if (needed > available + 1e-9) {
      warnings.add(StockShortWarning(product, needed: needed, available: available));
    }
  }
  return warnings;
}

/// BBCH stage outside every authorised range for the crops (ADR-028).
class BbchOutsideWarning extends PlanWarning {
  const BbchOutsideWarning(super.product, {required this.stage, required this.ranges});

  final String stage;

  /// Authorised ranges such as "61–79".
  final List<String> ranges;
}

/// Checks an application like a plan, plus the BBCH stage of the authorised uses.
List<PlanWarning> checkApplication({
  required DateTime day,
  required String bbchStage,
  required List<PlotInfo> plots,
  required List<(ProductInfo, double)> items,
  required Map<String, double> totals,
  required Map<String, double>? stock,
  Map<String, int> cropSeasons = const {},
}) {
  final warnings = checkPlan(
    day: day,
    plots: plots,
    items: items,
    totals: totals,
    stock: stock,
    cropSeasons: cropSeasons,
  );
  final stage = int.tryParse(bbchStage);
  if (stage == null) return warnings;
  final crops = {for (final p in plots) ?cropOf(p, day, season: cropSeasons[p.id])};
  for (final (product, _) in items) {
    if (product.kind != ProductKind.ppp || !product.isFromBvl) continue;
    final uses = [
      for (final u in product.uses)
        if (u.farmCrops.any(crops.contains)) u,
    ];
    // A use without a stage range allows every stage.
    if (uses.isEmpty || uses.any((u) => _bbchAllows(u, stage))) continue;
    warnings.add(
      BbchOutsideWarning(
        product,
        stage: bbchStage,
        ranges: {for (final u in uses) '${u.bbchFrom ?? ''}–${u.bbchTo ?? ''}'}.toList(),
      ),
    );
  }
  return warnings;
}

bool _bbchAllows(ProductUse use, int stage) {
  final from = int.tryParse(use.bbchFrom ?? '');
  final to = int.tryParse(use.bbchTo ?? '');
  return (from == null || stage >= from) && (to == null || stage <= to);
}

/// Reasons an application cannot be recorded (mandatory fields, §8 and rule 8).
sealed class ApplicationBlocker {
  const ApplicationBlocker();
}

/// An arable plot without a crop for the season.
class NoCropBlocker extends ApplicationBlocker {
  const NoCropBlocker(this.plot);

  final PlotInfo plot;
}

/// A plant protection product without registration number.
class NoRegistrationBlocker extends ApplicationBlocker {
  const NoRegistrationBlocker(this.product);

  final ProductInfo product;
}

List<ApplicationBlocker> applicationBlockers({
  required DateTime day,
  required List<PlotInfo> plots,
  required List<ProductInfo> products,
  Map<String, int> cropSeasons = const {},
}) => [
  for (final p in plots)
    if (cropOf(p, day, season: cropSeasons[p.id]) == null) NoCropBlocker(p),
  for (final p in products)
    if (p.kind == ProductKind.ppp && (p.registrationNumber ?? '').isEmpty) NoRegistrationBlocker(p),
];
