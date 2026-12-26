import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/auth_controller.dart';
import '../../core/languages.dart';
import '../../farm/modules.dart';
import '../../l10n/gen/app_localizations.dart';
import '../widgets/app_page.dart';
import '../widgets/inset_group.dart';
import 'account_actions.dart';
import 'destinations.dart';
import 'farm_switcher.dart';
import 'settings_screen.dart';

/// The daily areas that are not a tab, then settings, language and logout
/// (ADR-042, ADR-116).
class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final user = ref.watch(currentUserProvider);
    if (user == null) return const SizedBox.shrink();
    final groups = groupsFor(
      user.role,
      withTabs: false,
      modules: ref.watch(farmModulesProvider).value ?? FarmModules.defaults,
    );
    return AppPage(
      title: l10n.navMore,
      body: ListView(
        children: [
          InsetGroup(
            children: [
              PersonTile(user: user),
              // Several farms in one app (ADR-103).
              if (farmsSwitchable)
                InsetRow(
                  icon: Icons.agriculture_outlined,
                  title: l10n.farmSwitchTitle,
                  value: ref.watch(farmProfilesProvider).active?.label,
                  onTap: () => showFarmSwitcher(context, ref),
                ),
            ],
          ),
          for (final group in groups)
            InsetGroup(
              children: [
                for (final area in group)
                  InsetRow(
                    icon: area.icon,
                    title: area.title(l10n),
                    onTap: () => context.push(area.path),
                  ),
              ],
            ),
          InsetGroup(
            children: [
              InsetRow(
                icon: Area.settings.icon,
                title: l10n.settingsTitle,
                onTap: () => context.push(Area.settings.path),
              ),
              InsetRow(
                icon: Icons.translate,
                title: l10n.menuLanguage,
                value: uiLanguages[user.language],
                onTap: () => chooseLanguage(context, ref),
              ),
              InsetRow(
                icon: Icons.logout,
                title: l10n.menuLogout,
                destructive: true,
                chevron: false,
                onTap: () => confirmLogout(context, ref),
              ),
            ],
          ),
          SizedBox(height: 16 + MediaQuery.paddingOf(context).bottom),
        ],
      ),
    );
  }
}
