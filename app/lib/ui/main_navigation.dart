import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth_controller.dart';
import '../auth/session.dart';
import '../l10n/gen/app_localizations.dart';

enum MainTab { plots, products, sprayPlans, sprayApplications, work, alerts }

/// Switches between the main areas. Seasonal workers only have plots, work and
/// alerts (docs/SPEC.md §2).
class MainNavigation extends ConsumerWidget {
  const MainNavigation({required this.current, super.key});

  final MainTab current;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final role = ref.watch(servicesProvider)?.session.user.role;
    if (role == null) return const SizedBox.shrink();
    final tabs = role == Role.seasonal
        ? const [MainTab.plots, MainTab.work, MainTab.alerts]
        : MainTab.values;
    return NavigationBar(
      selectedIndex: tabs.indexOf(current).clamp(0, tabs.length - 1),
      onDestinationSelected: (i) => context.go(switch (tabs[i]) {
        MainTab.plots => '/',
        MainTab.products => '/products',
        MainTab.sprayPlans => '/spray-plans',
        MainTab.sprayApplications => '/spray-applications',
        MainTab.work => '/tasks',
        MainTab.alerts => '/alerts',
      }),
      destinations: [
        for (final tab in tabs)
          switch (tab) {
            MainTab.plots => NavigationDestination(
              icon: const Icon(Icons.map_outlined),
              selectedIcon: const Icon(Icons.map),
              label: l10n.navPlots,
            ),
            MainTab.products => NavigationDestination(
              icon: const Icon(Icons.science_outlined),
              selectedIcon: const Icon(Icons.science),
              label: l10n.navProducts,
            ),
            MainTab.sprayPlans => NavigationDestination(
              icon: const Icon(Icons.water_drop_outlined),
              selectedIcon: const Icon(Icons.water_drop),
              label: l10n.navSprayPlans,
            ),
            MainTab.sprayApplications => NavigationDestination(
              icon: const Icon(Icons.fact_check_outlined),
              selectedIcon: const Icon(Icons.fact_check),
              label: l10n.navApplications,
            ),
            MainTab.work => NavigationDestination(
              icon: const Icon(Icons.work_outline),
              selectedIcon: const Icon(Icons.work),
              label: l10n.navWork,
            ),
            MainTab.alerts => NavigationDestination(
              icon: const Icon(Icons.campaign_outlined),
              selectedIcon: const Icon(Icons.campaign),
              label: l10n.navAlerts,
            ),
          },
      ],
    );
  }
}
