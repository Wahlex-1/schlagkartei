import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth_controller.dart';
import '../auth/session.dart';
import '../l10n/gen/app_localizations.dart';

enum MainTab { plots, products, sprayPlans, sprayApplications }

/// Switches between the main areas. Seasonal workers only have the plots (docs/SPEC.md §2).
class MainNavigation extends ConsumerWidget {
  const MainNavigation({required this.current, super.key});

  final MainTab current;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final role = ref.watch(servicesProvider)?.session.user.role;
    if (role == null || role == Role.seasonal) return const SizedBox.shrink();
    return NavigationBar(
      selectedIndex: current.index,
      onDestinationSelected: (i) => context.go(switch (MainTab.values[i]) {
        MainTab.plots => '/',
        MainTab.products => '/products',
        MainTab.sprayPlans => '/spray-plans',
        MainTab.sprayApplications => '/spray-applications',
      }),
      destinations: [
        NavigationDestination(
          icon: const Icon(Icons.map_outlined),
          selectedIcon: const Icon(Icons.map),
          label: l10n.navPlots,
        ),
        NavigationDestination(
          icon: const Icon(Icons.science_outlined),
          selectedIcon: const Icon(Icons.science),
          label: l10n.navProducts,
        ),
        NavigationDestination(
          icon: const Icon(Icons.water_drop_outlined),
          selectedIcon: const Icon(Icons.water_drop),
          label: l10n.navSprayPlans,
        ),
        NavigationDestination(
          icon: const Icon(Icons.fact_check_outlined),
          selectedIcon: const Icon(Icons.fact_check),
          label: l10n.navApplications,
        ),
      ],
    );
  }
}
