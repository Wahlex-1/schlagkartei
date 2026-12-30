import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/auth_controller.dart';
import '../../auth/session.dart';
import '../../core/languages.dart';
import '../../farm/farm_type.dart';
import '../../farm/modules.dart';
import '../../l10n/gen/app_localizations.dart';
import '../admin/farm_setup_screen.dart';
import '../admin/users_screen.dart';
import '../messages.dart';
import '../research/research_consent.dart';
import '../widgets/glass.dart';
import '../widgets/readable.dart';
import 'account_actions.dart';
import 'demo_notice.dart';
import 'destinations.dart';
import 'farm_switcher.dart';

/// Frame around every signed-in page (ADR-042): a floating glass tab bar on
/// phones, a sidebar from tablet width on.
class AppShell extends ConsumerWidget {
  const AppShell({required this.location, required this.child, super.key});

  final String location;
  final Widget child;

  /// From here on the sidebar replaces the tab bar, e.g. tablet across, web.
  static const sidebarWidth = Readable.wideFrom;

  /// Width of the sidebar itself, including its hairline.
  static const sidebarSize = 250.5;

  /// Room left for the page next to the sidebar.
  static double contentWidth(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return width >= sidebarWidth ? width - sidebarSize : width;
  }

  /// Space the floating tab bar takes above the safe area.
  static const barHeight = 62.0;
  static const barGap = 8.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // A farm left the device while another opened (ADR-103): say so once. Set
    // while this shell was rebuilt for the other farm, so read, not listened to.
    if (ref.watch(removedFarmProvider) case final farm?) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted || ref.read(removedFarmProvider) != farm) return;
        showSnack(context, removedFarmText(AppLocalizations.of(context), farm));
        ref.read(removedFarmProvider.notifier).set(null);
      });
    }
    final role = ref.watch(currentUserProvider)?.role;
    if (role == null) return Readable(child: child);
    return DemoFrame(
      child: _Pages(location: location, role: role, child: child),
    );
  }
}

/// The page with its navigation; inside [DemoFrame], so it measures the room left there.
class _Pages extends ConsumerWidget {
  const _Pages({required this.location, required this.role, required this.child});

  final String location;
  final Role role;
  final Widget child;

  static const sidebarWidth = AppShell.sidebarWidth;
  static const barHeight = AppShell.barHeight;
  static const barGap = AppShell.barGap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final readable = Readable(child: this.child);
    final farmState = ref.watch(farmTypeProvider);
    // Wait for the answer, so no question of the shell pops up over the setup.
    if (role == Role.admin && !farmState.hasValue && !farmState.hasError) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final farm = farmState.value ?? FarmType.all;
    // A new installation: the farm manager first chooses what it is used for (ADR-061).
    if (role == Role.admin && !farm.chosen) return const FarmSetupScreen();
    // Asks the farm manager once about the data donation (ADR-058); vineyards only.
    // Asked only where the farm comparison is switched on (ADR-094).
    final comparison = (ref.watch(farmModulesProvider).value ?? FarmModules.defaults).research;
    final child = role == Role.admin && farm.vineyard && comparison
        ? ResearchPrompt(child: readable)
        : readable;
    final media = MediaQuery.of(context);
    if (media.size.width >= sidebarWidth) {
      return Row(
        children: [
          Sidebar(location: location, role: role),
          VerticalDivider(width: 0.5, thickness: 0.5, color: Theme.of(context).dividerColor),
          Expanded(child: child),
        ],
      );
    }
    final keyboard = media.viewInsets.bottom > 0;
    if (!tabRoots.contains(location) || keyboard) return child;
    // The page runs underneath the bar; its lists and buttons keep clear of it.
    final reserved = media.viewPadding.bottom + barHeight + 2 * barGap;
    return Stack(
      children: [
        MediaQuery(
          data: media.copyWith(
            padding: media.padding.copyWith(bottom: reserved),
            viewPadding: media.viewPadding.copyWith(bottom: reserved),
          ),
          child: child,
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: GlassTabBar(
            location: location,
            role: role,
            modules: ref.watch(farmModulesProvider).value ?? FarmModules.defaults,
          ),
        ),
      ],
    );
  }
}

/// Apple's floating tab bar: translucent and blurred over the content.
class GlassTabBar extends StatelessWidget {
  const GlassTabBar({
    required this.location,
    required this.role,
    this.modules = FarmModules.defaults,
    super.key,
  });

  final FarmModules modules;

  final String location;
  final Role role;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tabs = tabsFor(role, modules: modules);
    final current = Area.of(location, modules: modules);
    final selected = tabs.contains(current) ? current : Area.more;
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(12, 0, 12, AppShell.barGap),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Glass(
            radius: AppShell.barHeight / 2,
            child: SizedBox(
              height: AppShell.barHeight,
              child: Row(
                children: [
                  for (final tab in tabs)
                    Expanded(
                      child: _TabButton(
                        area: tab,
                        label: tab.label(l10n),
                        selected: tab == selected,
                        onTap: () => context.go(tab.path),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.area,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final Area area;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = selected ? scheme.primary : scheme.onSurfaceVariant;
    return Semantics(
      selected: selected,
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: 36,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(selected ? area.selectedIcon : area.icon, color: color, size: 24),
            const SizedBox(height: 2),
            // Long labels such as "Pflanzenschutz" get a little smaller on narrow
            // phones instead of being cut off.
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: color,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The daily areas at a glance on tablet and web; what is set up once is behind
/// "Settings" at the bottom (ADR-116).
class Sidebar extends ConsumerWidget {
  const Sidebar({required this.location, required this.role, super.key});

  final String location;
  final Role role;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final user = ref.watch(currentUserProvider);
    final modules = ref.watch(farmModulesProvider).value ?? FarmModules.defaults;
    final current = Area.of(location, modules: modules);
    final groups = groupsFor(role, withTabs: true, modules: modules);

    Widget entry(
      IconData icon,
      String label, {
      String? value,
      bool selected = false,
      VoidCallback? onTap,
    }) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: ListTile(
        dense: true,
        selected: selected,
        selectedTileColor: scheme.primary,
        selectedColor: scheme.onPrimary,
        leading: Icon(icon, size: 22),
        // With large text a long name shrinks instead of breaking apart.
        title: _OneLine(
          Text(
            label,
            style: TextStyle(
              fontSize: 15,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
        // The value gives way first when the text is large.
        trailing: value == null || MediaQuery.textScalerOf(context).scale(10) > 13
            ? null
            : Text(value, style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant)),
        onTap: onTap,
      ),
    );

    final header = Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _OneLine(
            Text(
              l10n.appTitle,
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          if (user != null)
            Text(
              '${user.displayName} · ${roleLabel(l10n, user.role.name)}',
              style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
        ],
      ),
    );
    const divider = Divider(height: 17, indent: 12, endIndent: 12);
    final daily = [
      for (final (i, group) in groups.indexed) ...[
        if (i > 0) divider,
        for (final area in group)
          entry(
            area == current ? area.selectedIcon : area.icon,
            area.title(l10n),
            selected: area == current,
            onTap: () => context.go(area.path),
          ),
      ],
    ];
    final own = [
      divider,
      entry(
        current == Area.settings ? Area.settings.selectedIcon : Area.settings.icon,
        l10n.settingsTitle,
        selected: current == Area.settings,
        onTap: () => context.go(Area.settings.path),
      ),
      if (farmsSwitchable)
        entry(
          Icons.agriculture_outlined,
          ref.watch(openFarmLabelProvider) ?? l10n.farmSwitchTitle,
          onTap: () => showFarmSwitcher(context, ref),
        ),
      entry(
        Icons.translate,
        l10n.menuLanguage,
        value: uiLanguages[user?.language],
        onTap: () => chooseLanguage(context, ref),
      ),
      entry(Icons.logout, l10n.menuLogout, onTap: () => confirmLogout(context, ref)),
    ];

    return Material(
      color: scheme.surfaceContainerLowest,
      child: SafeArea(
        right: false,
        child: SizedBox(
          width: 250,
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Settings, language and logout stay in sight at the bottom; a
              // very low window (phone across, large text) scrolls all of it.
              final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
              if (constraints.maxHeight < 560 * scale) {
                return ListView(
                  padding: const EdgeInsets.fromLTRB(10, 16, 10, 12),
                  children: [header, ...daily, ...own],
                );
              }
              return Padding(
                padding: const EdgeInsets.fromLTRB(10, 16, 10, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    header,
                    Expanded(
                      child: ListView(padding: EdgeInsets.zero, children: daily),
                    ),
                    ...own,
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Text of the sidebar on one line, scaled down when it does not fit.
class _OneLine extends StatelessWidget {
  const _OneLine(this.text);

  final Text text;

  @override
  Widget build(BuildContext context) =>
      FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: text);
}
