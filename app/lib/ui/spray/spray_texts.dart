import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/auth_controller.dart';
import '../../core/units.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/crop_purpose.dart';
import '../../plots/plot.dart';
import '../../products/product.dart';
import '../../spray/plan_checks.dart';
import '../../spray/use_rules.dart';
import '../products/product_texts.dart';
import '../products/products_screen.dart';
import '../stock/stock_texts.dart';
import 'application_texts.dart';
import 'use_rules_view.dart';

/// Upper bound for tank volume, water and dose in the forms: far above any
/// real value, low enough to catch extra digits.
const sprayValueMax = 100000;

/// The farm's valid applications to count against (ADR-111); null where this device
/// does not have them: in the browser the server gives them to `admin` only.
final sprayHistoryProvider = Provider<SprayHistory?>((ref) {
  final services = ref.watch(servicesProvider);
  if (services == null || (services.db == null && !services.session.isAdmin)) return null;
  final applications = ref.watch(sprayApplicationsProvider).value;
  if (applications == null) return null;
  final products = ref.watch(productsProvider).value ?? const <ProductInfo>[];
  return SprayHistory(applications, {for (final p in products) p.id: p});
});

/// Area the tank calculator uses: official area (parcel shares), else the drawn one.
double plotAreaM2(PlotInfo plot) => plot.areaM2Official ?? plot.areaM2Calc;

/// Areas of [plotIds] as far as [plots] knows them, by id.
Map<String, double> plotAreasM2(Iterable<String> plotIds, Map<String, PlotInfo> plots) => {
  for (final id in plotIds)
    if (plots[id] case final plot?) id: plotAreaM2(plot),
};

String litres(double value, String locale) => '${Units.decimal(value, locale, digits: 0)} l';

String _per(ProductInfo p, double value, AppLocalizations l10n, String locale) =>
    quantityText(value, p.unit, l10n, locale);

String warningText(AppLocalizations l10n, PlanWarning w, String locale) {
  final p = w.product;
  return switch (w) {
    NotUsableWarning() => l10n.sprayWarnNotUsable(p.name),
    DoseTooHighWarning(:final dose, :final maxDose) => l10n.sprayWarnDose(
      p.name,
      '${_per(p, dose, l10n, locale)}/ha',
      '${_per(p, maxDose, l10n, locale)}/ha',
    ),
    NoUseForCropWarning(:final plots) => l10n.sprayWarnCrop(
      p.name,
      plots.map((pl) => pl.name).join(', '),
    ),
    NoUseForPurposeWarning(:final plots, :final limits) => l10n.warnPurpose(
      p.name,
      plots.map((pl) => pl.name).join(', '),
      limits.join(', '),
    ),
    StockShortWarning(:final needed, :final available) => l10n.sprayWarnStock(
      p.name,
      _per(p, needed, l10n, locale),
      _per(p, available, l10n, locale),
    ),
    BbchOutsideWarning(:final stage, :final ranges) => l10n.applWarnBbch(
      p.name,
      stage,
      ranges.join(', '),
    ),
    TooManyApplicationsWarning(:final plots, :final count, :final max) => l10n.warnCount(
      p.name,
      count,
      max,
      plots.map((pl) => pl.name).join(', '),
    ),
    IntervalWarning(:final plots, :final use) => l10n.warnInterval(
      p.name,
      rangeText(use.intervalFrom, null, use.intervalUnit, locale),
      plots.map((pl) => pl.name).join(', '),
    ),
    ClosedSeasonWarning(:final restriction) => l10n.warnClosed(
      p.name,
      restriction.code,
      restriction.text ?? '',
    ),
    ConditionalSeasonHint(:final restriction) => l10n.warnConditional(
      p.name,
      restriction.code,
      restriction.text ?? '',
    ),
    UseDependsWarning(:final aspects) => l10n.warnDepends(
      p.name,
      [for (final a in aspects) aspectText(l10n, a)].join(', '),
    ),
  };
}

class WarningsView extends StatelessWidget {
  const WarningsView({required this.warnings, super.key});

  final List<PlanWarning> warnings;

  @override
  Widget build(BuildContext context) {
    if (warnings.isEmpty) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.warning_amber),
                const SizedBox(width: 8),
                Text(l10n.sprayWarnings, style: theme.textTheme.titleSmall),
              ],
            ),
            const SizedBox(height: 4),
            for (final w in warnings)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text('• ${warningText(l10n, w, locale)}'),
              ),
          ],
        ),
      ),
    );
  }
}

/// What the checks cannot do, once per form (ADR-111).
class RulesFooter extends StatelessWidget {
  const RulesFooter({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Text(
      AppLocalizations.of(context).rulesFooter,
      style: Theme.of(context).textTheme.bodySmall,
    ),
  );
}

/// "3,2 kg/ha" chip texts for the authorised doses of [product] on [crops].
List<double> doseSuggestions(
  ProductInfo product,
  Set<CropUse> crops, {
  Iterable<String> useIds = const [],
  String? stage,
}) {
  final doses = authorisedDoses(product, crops, useIds: useIds, stage: stage).toSet().toList()
    ..sort();
  return doses;
}

String formatDose(ProductInfo p, double dose, AppLocalizations l10n, String locale) =>
    '${quantityText(dose, p.unit, l10n, locale)}/ha';

String productUnitShort(AppLocalizations l10n, ProductInfo p) => productUnitText(l10n, p.unit);
