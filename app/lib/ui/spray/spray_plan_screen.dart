import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/auth_controller.dart';
import '../../core/units.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../../products/product.dart';
import '../../spray/spray_application.dart';
import '../../spray/spray_plan.dart';
import '../messages.dart';
import '../plots/plots_screen.dart';
import '../products/product_texts.dart';
import '../products/products_screen.dart';
import '../widgets/app_page.dart';
import '../widgets/form_parts.dart';
import '../widgets/inset_group.dart';
import '../widgets/readable.dart';
import '../widgets/sheet.dart';
import 'application_texts.dart';
import 'spray_texts.dart';
import 'treatment_choice_view.dart';

/// One spray plan with tank calculator and warnings.
class SprayPlanScreen extends ConsumerWidget {
  const SprayPlanScreen({required this.planId, super.key});

  final String planId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final plans = ref.watch(sprayPlansProvider);
    final plan = plans.value?.where((p) => p.id == planId).firstOrNull;
    final plots = {for (final p in ref.watch(plotsProvider).value ?? const <PlotInfo>[]) p.id: p};
    final products = {
      for (final p in ref.watch(productsProvider).value ?? const <ProductInfo>[]) p.id: p,
    };
    final isAdmin = ref.watch(servicesProvider)?.session.isAdmin ?? false;
    final applications = ref.watch(sprayApplicationsProvider).value ?? const [];

    if (plan == null) {
      return Scaffold(
        appBar: PageBar(title: Text(l10n.sprayPlansTitle)),
        body: Center(
          child: switch (plans) {
            AsyncError(:final error) => Text(errorText(l10n, error)),
            AsyncData() => Text(l10n.sprayPlansEmpty),
            _ => const CircularProgressIndicator(),
          },
        ),
      );
    }

    final planPlots = [for (final id in plan.plotIds) ?plots[id]];
    final facts = <(String, String)>[
      (
        l10n.sprayProducts,
        [for (final i in plan.items) products[i.productId]?.name ?? l10n.sprayUnknown].join(' + '),
      ),
      (
        l10n.sprayPlots,
        planPlots.length < 4
            ? planPlots.map((p) => p.name).join(', ')
            : l10n.sprayPlotsCount(plan.plotIds.length),
      ),
      (l10n.sprayDate, fullDayText(l10n, plan.plannedDate, locale)),
      (l10n.sprayShare, Units.decimal(plan.treatedSharePct, locale, digits: 0)),
      (l10n.sprayWater, Units.decimal(plan.waterLPerHa, locale, digits: 0)),
      (l10n.sprayTank, Units.decimal(plan.tankVolumeL, locale, digits: 0)),
      if (cropsOfPlots(l10n, planPlots, plan.plannedDate, {
            for (final c in plan.plotCrops) c.plotId: c.season,
          })
          case final crops when crops.isNotEmpty)
        (l10n.applCrop, crops.map((c) => c.name).join(', ')),
      if (plan.bbchStage case final stage?) (l10n.applBbch, stage),
      if (plan.notes != null) (l10n.sprayNotes, plan.notes!),
    ];
    return AppPage(
      title: l10n.sprayPlanTitle(formatDate(plan.plannedDate, locale)),
      large: false,
      actions: [
        if (isAdmin)
          PageAction(
            label: l10n.sprayEdit,
            icon: Icons.edit_outlined,
            onPressed: () => context.push('/spray-plans/${plan.id}/edit'),
          ),
        if (isAdmin)
          PopupMenuButton<String>(
            onSelected: (_) => _delete(context, ref, plan),
            itemBuilder: (context) => [
              PopupMenuItem(value: 'delete', child: Text(l10n.sprayDelete)),
            ],
          ),
      ],
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          _NextStep(
            plan: plan,
            recorded: plan.plotIds.where(recordedPlots(applications, plan.id).contains).length,
            isAdmin: isAdmin,
          ),
          FactGroup(facts),
          Padding(
            padding: Readable.padding(context, const EdgeInsets.symmetric(horizontal: 16)),
            child: PlanEvaluation(
              plan: draftOf(plan),
              saved: plan,
              showRules: true,
              plots: plots,
              products: products,
            ),
          ),
          SizedBox(height: 16 + MediaQuery.paddingOf(context).bottom),
        ],
      ),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, SprayPlanInfo plan) async {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AppAlert(
        destructive: true,
        content: Text(l10n.sprayDeleteConfirm(formatDate(plan.plannedDate, locale))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.sprayDelete),
          ),
        ],
      ),
    );
    if (!(confirmed ?? false)) return;
    final services = ref.read(servicesProvider);
    if (services == null) return;
    try {
      await services.sprayPlanAdmin.remove(plan.id, plan.version);
      await services.sprayPlans.refresh();
      await services.scheduler?.runNow();
      if (context.mounted) context.pop();
    } on Object catch (e) {
      if (context.mounted) showSnack(context, sprayErrorText(l10n, e));
    }
  }
}

/// State of the plan, what is recorded, and the next useful step as a button.
class _NextStep extends ConsumerWidget {
  const _NextStep({required this.plan, required this.recorded, required this.isAdmin});

  final SprayPlanInfo plan;

  /// Plots of the plan with an application.
  final int recorded;
  final bool isAdmin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final small = theme.textTheme.bodySmall;
    final total = plan.plotIds.length;
    final draft = plan.status == SprayPlanStatus.draft;
    final toRecord = !draft && recorded < total;
    final changes = !isAdmin
        ? const <(String, SprayPlanStatus)>[]
        : switch (plan.status) {
            SprayPlanStatus.draft => [(l10n.sprayRelease, SprayPlanStatus.released)],
            SprayPlanStatus.released => [
              (l10n.sprayMarkDone, SprayPlanStatus.done),
              (l10n.sprayBackToDraft, SprayPlanStatus.draft),
            ],
            SprayPlanStatus.done => [(l10n.sprayReopen, SprayPlanStatus.released)],
          };
    return InsetGroup(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(sprayStatusText(l10n, plan.status), style: theme.textTheme.titleMedium),
              if (!draft) Text(l10n.applProgress(recorded, total)),
              if (draft && isAdmin) Text(l10n.sprayDraftHint, style: small),
              if (plan.status == SprayPlanStatus.released) Text(l10n.sprayDoneLater, style: small),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (toRecord)
                    FilledButton.icon(
                      icon: const Icon(Icons.add),
                      label: Text(l10n.applAdd),
                      onPressed: () => context.push('/spray-applications/new?plan=${plan.id}'),
                    ),
                  for (final (label, status) in changes)
                    if (draft)
                      FilledButton(onPressed: () => _set(context, ref, status), child: Text(label))
                    else
                      OutlinedButton(
                        onPressed: () => _set(context, ref, status),
                        child: Text(label),
                      ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _set(BuildContext context, WidgetRef ref, SprayPlanStatus status) async {
    final l10n = AppLocalizations.of(context);
    final services = ref.read(servicesProvider);
    if (services == null) return;
    try {
      await services.sprayPlanAdmin.setStatus(plan.id, plan.version, status);
      await services.sprayPlans.refresh();
      await services.scheduler?.runNow();
    } on Object catch (e) {
      if (context.mounted) showSnack(context, sprayErrorText(l10n, e));
    }
  }
}
