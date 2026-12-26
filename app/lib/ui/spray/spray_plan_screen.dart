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
import '../widgets/inset_group.dart';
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

    final facts = <(String, String)>[
      (l10n.sprayDate, formatDate(plan.plannedDate, locale)),
      (l10n.sprayShare, Units.decimal(plan.treatedSharePct, locale, digits: 0)),
      (l10n.sprayWater, Units.decimal(plan.waterLPerHa, locale, digits: 0)),
      (l10n.sprayTank, Units.decimal(plan.tankVolumeL, locale, digits: 0)),
      if (cropsOfPlots(
            l10n,
            [for (final id in plan.plotIds) ?plots[id]],
            plan.plannedDate,
            {for (final c in plan.plotCrops) c.plotId: c.season},
          )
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
          IconButton(
            tooltip: l10n.sprayEdit,
            icon: const Icon(Icons.edit_outlined),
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
          InsetGroup(
            children: [
              ListTile(
                title: Text(sprayStatusText(l10n, plan.status)),
                subtitle: plan.status == SprayPlanStatus.released
                    ? Text(l10n.sprayDoneLater)
                    : null,
                trailing: isAdmin ? _StatusButtons(plan: plan) : null,
              ),
            ],
          ),
          if (plan.status != SprayPlanStatus.draft)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _Progress(plan: plan, recorded: recordedPlots(applications, plan.id)),
            ),
          FactGroup(facts),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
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

/// How many plots have an application, with the button to record one.
class _Progress extends StatelessWidget {
  const _Progress({required this.plan, required this.recorded});

  final SprayPlanInfo plan;
  final Set<String> recorded;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final done = plan.plotIds.where(recorded.contains).length;
    return Card(
      child: ListTile(
        leading: const Icon(Icons.fact_check_outlined),
        title: Text(l10n.applProgress(done, plan.plotIds.length)),
        trailing: done < plan.plotIds.length
            ? FilledButton.icon(
                icon: const Icon(Icons.add),
                label: Text(l10n.applAdd),
                onPressed: () => context.push('/spray-applications/new?plan=${plan.id}'),
              )
            : null,
      ),
    );
  }
}

class _StatusButtons extends ConsumerWidget {
  const _StatusButtons({required this.plan});

  final SprayPlanInfo plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final actions = switch (plan.status) {
      SprayPlanStatus.draft => [(l10n.sprayRelease, SprayPlanStatus.released)],
      SprayPlanStatus.released => [
        (l10n.sprayBackToDraft, SprayPlanStatus.draft),
        (l10n.sprayMarkDone, SprayPlanStatus.done),
      ],
      SprayPlanStatus.done => [(l10n.sprayReopen, SprayPlanStatus.released)],
    };
    return Wrap(
      spacing: 8,
      children: [
        for (final (i, (label, status)) in actions.indexed)
          i == actions.length - 1
              ? FilledButton(onPressed: () => _set(context, ref, status), child: Text(label))
              : OutlinedButton(onPressed: () => _set(context, ref, status), child: Text(label)),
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
