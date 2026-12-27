import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/api_exception.dart';
import '../../auth/auth_controller.dart';
import '../../core/units.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/crop_purpose.dart';
import '../../plots/plot.dart';
import '../../products/product.dart';
import '../../spray/plan_checks.dart';
import '../../spray/spray_application.dart';
import '../../spray/spray_plan.dart';
import '../../spray/tank_calculator.dart';
import '../../spray/use_rules.dart';
import '../messages.dart';
import '../products/product_texts.dart';
import '../products/products_screen.dart';
import '../stock/material_need_view.dart';
import '../stock/stock_texts.dart';
import 'application_texts.dart';
import 'treatment_choice_view.dart';
import 'use_rules_view.dart';

/// Upper bound for tank volume, water and dose in the forms: far above any
/// real value, low enough to catch extra digits.
const sprayValueMax = 100000;

final sprayPlansProvider = StreamProvider<List<SprayPlanInfo>>((ref) {
  final plans = ref.watch(servicesProvider)?.sprayPlans;
  return plans?.watchAll() ?? Stream.value(const []);
});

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

String sprayErrorText(AppLocalizations l10n, Object error) => switch (error) {
  ApiException(code: 'version_conflict') => l10n.sprayVersionConflict,
  _ => errorText(l10n, error),
};

String sprayStatusText(AppLocalizations l10n, SprayPlanStatus status) => switch (status) {
  SprayPlanStatus.draft => l10n.sprayStatusDraft,
  SprayPlanStatus.released => l10n.sprayStatusReleased,
  SprayPlanStatus.done => l10n.sprayStatusDone,
};

/// Area the tank calculator uses: official area (parcel shares), else the drawn one.
double plotAreaM2(PlotInfo plot) => plot.areaM2Official ?? plot.areaM2Calc;

/// Areas of [plotIds] as far as [plots] knows them, by id.
Map<String, double> plotAreasM2(Iterable<String> plotIds, Map<String, PlotInfo> plots) => {
  for (final id in plotIds)
    if (plots[id] case final plot?) id: plotAreaM2(plot),
};

/// Tank mix of a plan with the plots and products known on this device; for a task see
/// `taskTank`.
TankResult tankOf(SprayPlanDraft plan, Map<String, PlotInfo> plots) => calculateTank(
  plotAreasM2: plotAreasM2(plan.plotIds, plots),
  sharePct: plan.treatedSharePct,
  waterPerHa: plan.waterLPerHa,
  tankVolumeL: plan.tankVolumeL,
  doses: {for (final i in plan.items) i.productId: i.dosePerHa},
);

SprayPlanDraft draftOf(SprayPlanInfo p) => SprayPlanDraft(
  plannedDate: p.plannedDate,
  plotIds: p.plotIds,
  treatedSharePct: p.treatedSharePct,
  waterLPerHa: p.waterLPerHa,
  tankVolumeL: p.tankVolumeL,
  items: p.items,
  plotCrops: p.plotCrops,
  bbchStage: p.bbchStage,
  notes: p.notes,
);

String litres(double value, String locale) => '${Units.decimal(value, locale, digits: 0)} l';

String _per(ProductInfo p, double value, AppLocalizations l10n, String locale) =>
    quantityText(value, p.unit, l10n, locale);

/// Products, plots and fillings of a tank mix.
class TankView extends StatelessWidget {
  const TankView({
    required this.plan,
    required this.result,
    required this.plots,
    required this.products,
    super.key,
  });

  final SprayPlanDraft plan;
  final TankResult result;
  final Map<String, PlotInfo> plots;
  final Map<String, ProductInfo> products;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);
    String productLine(Map<String, double> amounts) => [
      for (final item in plan.items)
        if (products[item.productId] case final p?)
          '${p.name} ${_per(p, amounts[p.id] ?? 0, l10n, locale)}',
    ].join(' · ');

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.sprayTankTitle, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              [
                l10n.sprayTotalArea(Units.area(result.totalM2, locale)),
                if (plan.treatedSharePct != 100)
                  l10n.sprayShareText(Units.decimal(plan.treatedSharePct, locale, digits: 0)),
                l10n.sprayWaterTotal(litres(result.waterL, locale)),
              ].join(' · '),
            ),
            const SizedBox(height: 8),
            for (final item in plan.items)
              if (products[item.productId] case final p?)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(p.name),
                  subtitle: Text(
                    l10n.sprayProductTotal(
                      _per(p, item.dosePerHa, l10n, locale),
                      _per(p, result.products[p.id] ?? 0, l10n, locale),
                    ),
                  ),
                ),
            const Divider(),
            Text(l10n.sprayFills(result.fills.length), style: theme.textTheme.titleSmall),
            for (final (i, fill) in result.fills.indexed)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      fill.isRest
                          ? l10n.sprayFillRest(litres(fill.waterL, locale))
                          : l10n.sprayFill(i + 1, litres(fill.waterL, locale)),
                      style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    Text(productLine(fill.products)),
                  ],
                ),
              ),
            const Divider(),
            Text(l10n.sprayPlots, style: theme.textTheme.titleSmall),
            for (final id in plan.plotIds)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    Expanded(child: Text(plots[id]?.name ?? l10n.sprayUnknown)),
                    Text(Units.area(result.treatedM2[id] ?? 0, locale)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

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

/// What the checks say about [plan], with the plots they looked at: only what is
/// still to come, the records themselves stay as they are.
({List<PlotInfo> plots, List<PlanWarning> warnings}) checkedPlan(
  SprayPlanDraft plan,
  Map<String, PlotInfo> plots,
  Map<String, ProductInfo> products,
  List<SprayApplicationInfo> applications,
  SprayHistory? history, {
  SprayPlanInfo? saved,
}) {
  final planPlots = [for (final id in plan.plotIds) ?plots[id]];
  final recorded = saved == null ? const <String>{} : recordedPlots(applications, saved.id);
  final open = [
    for (final p in planPlots)
      if (!recorded.contains(p.id)) p,
  ];
  final checked = open.isEmpty ? planPlots : open;
  return (
    plots: checked,
    warnings: checkPlan(
      day: plan.plannedDate,
      plots: checked,
      cropSeasons: plan.cropSeasons,
      bbchStage: plan.bbchStage,
      useIds: {for (final i in plan.items) i.productId: i.useIds},
      history: history,
      exceptPlanId: saved?.id,
      items: [
        for (final i in plan.items)
          if (products[i.productId] case final p?) (p, i.dosePerHa),
      ],
      totals: tankOf(plan, plots).products,
      // The table of the material need shows what is missing.
      stock: null,
    ),
  );
}

/// Tank mix, warnings and material need of [plan], from the data on this device.
class PlanEvaluation extends ConsumerWidget {
  const PlanEvaluation({
    required this.plan,
    required this.plots,
    required this.products,
    this.saved,
    this.showRules = false,
    this.showWarnings = true,
    super.key,
  });

  final SprayPlanDraft plan;

  /// The plan as it is stored; null while it is new.
  final SprayPlanInfo? saved;

  /// Lists the rules of every product; the form shows them at the product.
  final bool showRules;

  /// False in the form, which shows them at the amount of each product.
  final bool showWarnings;
  final Map<String, PlotInfo> plots;
  final Map<String, ProductInfo> products;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final applications = ref.watch(sprayApplicationsProvider).value ?? const [];
    // The tank mix lists the quantities already: without the stock the table adds nothing.
    final showNeed = ref.watch(stockVisibleProvider) && saved?.status != SprayPlanStatus.done;
    final result = tankOf(plan, plots);
    final planPlots = [for (final id in plan.plotIds) ?plots[id]];
    final history = ref.watch(sprayHistoryProvider);
    final crops = cropsOfPlots(l10n, planPlots, plan.plannedDate, plan.cropSeasons);
    final recorded = saved == null ? const <String>{} : recordedPlots(applications, saved!.id);
    final (plots: checked, :warnings) = checkedPlan(
      plan,
      plots,
      products,
      applications,
      history,
      saved: saved,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showWarnings) WarningsView(warnings: warnings),
        if (showRules)
          for (final i in plan.items)
            if (products[i.productId] case final p? when p.kind == ProductKind.ppp)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.name, style: Theme.of(context).textTheme.titleSmall),
                      UseRulesView(
                        product: p,
                        crops: crops,
                        useIds: i.useIds,
                        unchecked: checkUses(
                          day: plan.plannedDate,
                          plots: checked,
                          product: p,
                          dose: i.dosePerHa,
                          cropSeasons: plan.cropSeasons,
                          bbchStage: plan.bbchStage,
                          useIds: i.useIds,
                          history: history,
                          exceptPlanId: saved?.id,
                        ).unchecked,
                      ),
                    ],
                  ),
                ),
              ),
        if (showWarnings && plan.items.any((i) => products[i.productId]?.kind == ProductKind.ppp))
          const RulesFooter(),
        if (showNeed)
          MaterialNeedCard(
            need: sprayPlanNeed(plan, plots, planId: saved?.id, recorded: recorded),
            products: products,
          ),
        TankView(plan: plan, result: result, plots: plots, products: products),
      ],
    );
  }
}

/// What the checks cannot do, once per form or plan (ADR-111).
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
