import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../assistant/assistant.dart';
import '../../auth/auth_controller.dart';
import '../../core/languages.dart';
import '../../farm/farm_type.dart';
import '../../farm/modules.dart';
import '../../l10n/gen/app_localizations.dart';
import '../admin/users_screen.dart';
import '../theme.dart';
import '../widgets/inset_group.dart';
import 'account_actions.dart';
import 'destinations.dart';
import 'farm_switcher.dart';

/// Everything that is not a tab, grouped like iOS settings (ADR-042).
class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final user = ref.watch(currentUserProvider);
    if (user == null) return const SizedBox.shrink();
    final groups = groupsFor(
      user.role,
      withTabs: false,
      farm: ref.watch(farmTypeProvider).value ?? FarmType.all,
      modules: ref.watch(farmModulesProvider).value ?? FarmModules.defaults,
    );
    final connector = ref.watch(assistantStatusProvider).value?.connector ?? false;
    final headers = {
      Area.reports: l10n.navSectionReports,
      Area.users: l10n.menuAdmin,
      Area.probes: l10n.navSectionOther,
    };
    return Scaffold(
      backgroundColor: AppTheme.groupedBackground(context),
      appBar: AppBar(
        backgroundColor: AppTheme.groupedBackground(context),
        title: Text(l10n.navMore),
      ),
      body: ListView(
        children: [
          InsetGroup(
            children: [
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: theme.colorScheme.onPrimary,
                  child: Text(user.displayName.isEmpty ? '?' : user.displayName[0].toUpperCase()),
                ),
                title: Text(user.displayName, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(roleLabel(l10n, user.role.name)),
              ),
              // Several farms in one app (ADR-103).
              if (farmsSwitchable)
                InsetRow(
                  icon: Icons.agriculture_outlined,
                  iconColor: Colors.green.shade800,
                  title: l10n.farmSwitchTitle,
                  value: ref.watch(farmProfilesProvider).active?.label,
                  onTap: () => showFarmSwitcher(context, ref),
                ),
            ],
          ),
          for (final group in groups)
            InsetGroup(
              header: headers[group.first],
              children: [
                for (final area in group)
                  InsetRow(
                    icon: area.selectedIcon,
                    iconColor: _color(area, theme),
                    title: area.title(l10n),
                    onTap: () => context.push(area.path),
                  ),
              ],
            ),
          InsetGroup(
            children: [
              // Claude or ChatGPT with the own subscription (ADR-098).
              if (connector)
                InsetRow(
                  icon: Icons.hub_outlined,
                  iconColor: Colors.deepPurple,
                  title: l10n.connectorTitle,
                  onTap: () => context.push('/assistant/connections'),
                ),
              InsetRow(
                icon: Icons.translate,
                iconColor: Colors.indigo,
                title: l10n.menuLanguage,
                value: uiLanguages[user.language],
                onTap: () => chooseLanguage(context, ref),
              ),
              // The web has no own tile cache (ADR-013, ADR-068).
              if (!kIsWeb)
                InsetRow(
                  icon: Icons.download_for_offline_outlined,
                  iconColor: Colors.green.shade700,
                  title: l10n.mapDownloadTitle,
                  onTap: () => context.push('/more/maps'),
                ),
              InsetRow(
                icon: Icons.info_outline,
                iconColor: Colors.blueGrey,
                title: l10n.sourcesTitle,
                onTap: () => context.push('/more/sources'),
              ),
              SwitchListTile(
                secondary: const Icon(Icons.signpost_outlined, color: Colors.brown),
                title: Text(l10n.menuPlotNaming),
                subtitle: Text(l10n.menuPlotNamingHint),
                value: user.plotsByField,
                onChanged: (v) => choosePlotNaming(context, ref, byField: v),
              ),
              InsetRow(
                title: l10n.menuLogout,
                destructive: true,
                chevron: false,
                onTap: () => confirmLogout(context, ref),
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  /// Like iOS settings: each kind of entry has its own colour.
  static Color _color(Area area, ThemeData theme) => switch (area) {
    Area.machines => Colors.orange.shade700,
    Area.land => Colors.brown.shade400,
    Area.fertilising => Colors.green.shade600,
    Area.reports || Area.costRates => Colors.blue.shade600,
    Area.users => Colors.teal.shade600,
    Area.research => Colors.pink.shade400,
    Area.probes => Colors.grey.shade600,
    _ => theme.colorScheme.primary,
  };
}
