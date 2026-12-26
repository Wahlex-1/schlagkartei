import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/auth_controller.dart';
import '../../core/units.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../../products/product.dart';
import '../../spray/spray_plan.dart';
import '../home_screen.dart';
import '../messages.dart';
import '../plots/plots_screen.dart';
import '../products/product_texts.dart';
import '../products/products_screen.dart';
import '../widgets/app_page.dart';
import '../widgets/grouped_list.dart';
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
                return GroupedList(
                  itemCount: shown.length,
                  itemBuilder: (context, i) {
                    final plan = shown[i];
                    final area = tankOf(draftOf(plan), plots).totalM2;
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
                          formatDate(plan.plannedDate, locale),
                          l10n.sprayPlotsCount(plan.plotIds.length),
                          Units.area(area, locale),
                          sprayStatusText(l10n, plan.status),
                        ].join(' · '),
                      ),
                      onTap: () => context.push('/spray-plans/${plan.id}'),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
