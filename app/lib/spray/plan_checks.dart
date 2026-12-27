import '../core/season.dart';
import '../core/time.dart';
import '../plots/crop_purpose.dart';
import '../plots/plot.dart';
import '../products/product.dart';
import 'use_rules.dart';

/// Plausibility warnings of a planned or recorded application (docs/SPEC.md §8). Warnings, never blocks.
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

/// Authorised for the crop of these plots, but only for another intended use (ADR-113).
class NoUseForPurposeWarning extends PlanWarning {
  const NoUseForPurposeWarning(super.product, {required this.plots, required this.limits});

  final List<PlotInfo> plots;

  /// What the authorised uses are limited to, in the BVL's words.
  final List<String> limits;
}

/// The stock does not cover the planned quantity.
class StockShortWarning extends PlanWarning {
  const StockShortWarning(super.product, {required this.needed, required this.available});

  final double needed;
  final double available;
}

/// BBCH stage outside every authorised range for the crops (ADR-028).
class BbchOutsideWarning extends PlanWarning {
  const BbchOutsideWarning(super.product, {required this.stage, required this.ranges});

  final String stage;

  /// Authorised ranges such as "61–79".
  final List<String> ranges;
}

/// With this one more applications than authorised on [plots], as far as the farm's
/// records tell (ADR-111).
class TooManyApplicationsWarning extends PlanWarning {
  const TooManyApplicationsWarning(
    super.product, {
    required this.plots,
    required this.count,
    required this.max,
  });

  final List<PlotInfo> plots;

  /// The highest number reached on one of the plots, this application included.
  final int count;
  final int max;
}

/// Too close to another application of the product on [plots].
class IntervalWarning extends PlanWarning {
  const IntervalWarning(super.product, {required this.plots, required this.use});

  final List<PlotInfo> plots;

  /// The use with the minimum interval.
  final ProductUse use;
}

/// The day lies in a period in which the condition forbids the use.
class ClosedSeasonWarning extends PlanWarning {
  const ClosedSeasonWarning(super.product, this.restriction);

  final Restriction restriction;
}

/// Like [ClosedSeasonWarning], but only on land the app cannot tell, e.g. drained.
class ConditionalSeasonHint extends PlanWarning {
  const ConditionalSeasonHint(super.product, this.restriction);

  final Restriction restriction;
}

/// Allowed for some of the authorised uses (pests) and not for others.
class UseDependsWarning extends PlanWarning {
  const UseDependsWarning(super.product, {required this.aspects});

  final Set<UseAspect> aspects;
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
String? cropOf(PlotInfo plot, DateTime day, {int? season}) => plot.kind != PlotKind.arable
    ? plot.cropEppoCode ?? 'VITVI'
    : cropInfoOf(plot, day, season: season)?.cropEppoCode;

/// The crop entry behind [cropOf]; null for vineyards.
PlotCropInfo? cropInfoOf(PlotInfo plot, DateTime day, {int? season}) {
  final choices = cropChoices(plot, day);
  return choices.where((c) => c.season == season).firstOrNull ?? choices.firstOrNull;
}

/// The crop of [cropOf] with what it is grown for. Vineyards count as wine grapes: the
/// app knows no table grapes (ADR-113).
CropUse? cropUseOf(PlotInfo plot, DateTime day, {int? season}) {
  if (plot.kind != PlotKind.arable) {
    final code = plot.cropEppoCode ?? 'VITVI';
    return (code: code, purpose: code == 'VITVI' ? CropPurpose.wine : null);
  }
  final info = cropInfoOf(plot, day, season: season);
  return info == null ? null : (code: info.cropEppoCode, purpose: info.grownFor);
}

/// Dose of a BVL use converted to the product's unit per ha; null if not comparable.
double? doseInUnit(UseDose dose, ProductUnit unit) {
  final amount = dose.amount;
  final u = dose.unit?.replaceAll(' ', '').toLowerCase();
  if (amount == null || u == null) return null;
  return switch ((unit, u)) {
    (ProductUnit.l, 'l/ha') || (ProductUnit.kg, 'kg/ha') => amount,
    (ProductUnit.pcs, 'dispenserjeha') => amount,
    (ProductUnit.l, 'ml/ha') || (ProductUnit.kg, 'g/ha') => amount / 1000,
    _ => null,
  };
}

/// Authorised doses (in the product's unit per ha) of the uses covering [crops], of the
/// chosen [useIds] and for [stage] where given.
List<double> authorisedDoses(
  ProductInfo product,
  Set<CropUse> crops, {
  Iterable<String> useIds = const [],
  String? stage,
}) => [
  for (final use in {
    for (final crop in crops) ...fittingUses(product, crop.code, crop.purpose, useIds),
  })
    ...dosesOf(use, product.unit, stage: int.tryParse(stage ?? '')),
];

/// [cropSeasons] holds the season chosen per plot id where [cropChoices] has several,
/// [useIds] the authorised uses chosen per product id. Without [history] the number of
/// applications and their interval stay unchecked. [stock] is null where it is not
/// shown, or shown in a table of its own (ADR-110).
List<PlanWarning> checkPlan({
  required DateTime day,
  required List<PlotInfo> plots,
  required List<(ProductInfo, double)> items,
  required Map<String, double> totals,
  required Map<String, double>? stock,
  Map<String, int> cropSeasons = const {},
  String? bbchStage,
  Map<String, List<String>> useIds = const {},
  SprayHistory? history,
  String? exceptPlanId,
}) {
  final warnings = <PlanWarning>[];
  for (final (product, dose) in items) {
    warnings.addAll(
      checkUses(
        day: day,
        plots: plots,
        product: product,
        dose: dose,
        cropSeasons: cropSeasons,
        bbchStage: bbchStage,
        useIds: useIds[product.id] ?? const [],
        history: history,
        exceptPlanId: exceptPlanId,
      ).warnings,
    );
    if (stock == null) continue;
    final needed = totals[product.id] ?? 0;
    final available = stock[product.id] ?? 0;
    if (needed > available + 1e-9) {
      warnings.add(StockShortWarning(product, needed: needed, available: available));
    }
  }
  return warnings;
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
