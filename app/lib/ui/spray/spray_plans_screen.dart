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
import '../app_menu.dart';
import '../home_screen.dart';
import '../main_navigation.dart';
import '../messages.dart';
import '../plots/plots_screen.dart';
import '../products/product_texts.dart';
import '../products/products_screen.dart';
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

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.sprayPlansTitle),
        actions: [
          if (services?.scheduler != null)
            IconButton(
              tooltip: l10n.syncNow,
              icon: const Icon(Icons.sync),
              onPressed: () => unawaited(services!.scheduler!.runNow()),
            ),
          const AppMenu(),
        ],
      ),
      body: Column(
        children: [
          if (services?.sync != null) const SyncStatusBar(),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SegmentedButton<SprayPlanStatus?>(
                  segments: [
                    ButtonSegment(value: null, label: Text(l10n.sprayAll)),
                    for (final s in SprayPlanStatus.values)
                      ButtonSegment(value: s, label: Text(sprayStatusText(l10n, s))),
                  ],
                  selected: {_status},
                  onSelectionChanged: (v) => setState(() => _status = v.single),
                ),
              ),
            ),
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
                if (shown.isEmpty) return Center(child: Text(l10n.sprayPlansEmpty));
                return ListView.separated(
                  padding: const EdgeInsets.only(bottom: 88),
                  itemCount: shown.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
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
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/spray-plans/new'),
              icon: const Icon(Icons.add),
              label: Text(l10n.sprayPlanAdd),
            )
          : null,
      bottomNavigationBar: const MainNavigation(current: MainTab.sprayPlans),
    );
  }
}
