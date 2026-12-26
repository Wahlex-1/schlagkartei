import 'dart:async';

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
import '../home_screen.dart';
import '../messages.dart';
import '../plots/plots_screen.dart';
import '../products/products_screen.dart';
import '../widgets/app_page.dart';
import '../widgets/form_parts.dart';
import '../widgets/inset_group.dart';
import 'application_texts.dart';
import 'spray_area_switcher.dart';
import 'spray_texts.dart';

/// Spray plans, newest first (docs/SPEC.md §3 Phase 1, ADR-026).
class SprayPlansScreen extends ConsumerStatefulWidget {
  const SprayPlansScreen({super.key});

  @override
  ConsumerState<SprayPlansScreen> createState() => _SprayPlansScreenState();
}

class _SprayPlansScreenState extends ConsumerState<SprayPlansScreen> {
  SprayPlanStatus? _status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final services = ref.watch(servicesProvider);
    final plans = ref.watch(sprayPlansProvider);
    final plots = {for (final p in ref.watch(plotsProvider).value ?? const <PlotInfo>[]) p.id: p};
    final products = {
      for (final p in ref.watch(productsProvider).value ?? const <ProductInfo>[]) p.id: p,
    };
    final isAdmin = services?.session.isAdmin ?? false;
    final applications = ref.watch(sprayApplicationsProvider).value ?? const [];

    return AppPage(
      title: l10n.sprayAreaTitle,
      bottom: const SprayAreaSwitcher(current: SprayPart.plans),
      actions: [
        if (services?.scheduler != null)
          IconButton(
            tooltip: l10n.syncNow,
            icon: const Icon(Icons.sync),
            onPressed: () => unawaited(services!.scheduler!.runNow()),
          ),
        if (isAdmin)
          AddAction(tooltip: l10n.sprayPlanAdd, onPressed: () => context.push('/spray-plans/new')),
      ],
      body: Column(
        children: [
          if (services?.sync != null) const SyncStatusBar(),
          FilterBar(
            children: [
              ChoiceFilter<SprayPlanStatus?>(
                choices: {
                  null: l10n.sprayAll,
                  for (final s in SprayPlanStatus.values) s: sprayStatusText(l10n, s),
                },
                current: _status,
                onChanged: (s) => setState(() => _status = s),
              ),
            ],
          ),
          Expanded(
            child: plans.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text(errorText(l10n, e))),
              data: (all) {
                final shown = [
                  for (final p in all)
                    if (_status == null || p.status == _status) p,
                ];
                if (all.isEmpty) {
                  return EmptyState(
                    icon: Icons.water_drop_outlined,
                    text: isAdmin ? l10n.sprayPlansIntro : l10n.sprayPlansIntroOthers,
                    actionLabel: isAdmin ? l10n.sprayPlanAdd : null,
                    onAction: () => context.push('/spray-plans/new'),
                  );
                }
                if (shown.isEmpty) {
                  return EmptyState(icon: Icons.filter_alt_outlined, text: l10n.listNoMatch);
                }
                Widget row(SprayPlanInfo plan) {
                  final area = tankOf(draftOf(plan), plots).totalM2;
                  final done = recordedPlots(applications, plan.id);
                  final recorded = plan.plotIds.where(done.contains).length;
                  return ListTile(
                    leading: Icon(switch (plan.status) {
                      SprayPlanStatus.draft => Icons.edit_note,
                      SprayPlanStatus.released => Icons.playlist_add_check,
                      SprayPlanStatus.done => Icons.task_alt,
                    }),
                    title: Text(
                      [
                        for (final item in plan.items)
                          products[item.productId]?.name ?? l10n.sprayUnknown,
                      ].join(' + '),
                    ),
                    subtitle: Text(
                      [
                        [
                          nearDayText(l10n, plan.plannedDate, locale),
                          l10n.sprayPlotsCount(plan.plotIds.length),
                          Units.area(area, locale),
                        ].join(' · '),
                        [
                          sprayStatusText(l10n, plan.status),
                          if (plan.status == SprayPlanStatus.released && recorded > 0)
                            l10n.applProgress(recorded, plan.plotIds.length),
                        ].join(' · '),
                      ].join('\n'),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/spray-plans/${plan.id}'),
                  );
                }

                // The next one to spray first; what is done follows, newest first.
                final open = [
                  for (final p in shown)
                    if (p.status != SprayPlanStatus.done) p,
                ]..sort((a, b) => a.plannedDate.compareTo(b.plannedDate));
                final done = [
                  for (final p in shown)
                    if (p.status == SprayPlanStatus.done) p,
                ];
                return ListView(
                  padding: EdgeInsets.only(bottom: 24 + MediaQuery.paddingOf(context).bottom),
                  children: [
                    if (open.isNotEmpty)
                      InsetGroup(
                        header: l10n.sprayPlansOpen,
                        children: [for (final p in open) row(p)],
                      ),
                    if (done.isNotEmpty)
                      InsetGroup(
                        header: l10n.sprayStatusDone,
                        children: [for (final p in done) row(p)],
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
