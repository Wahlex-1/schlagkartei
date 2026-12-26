import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../assistant/assistant.dart';
import '../../auth/auth_controller.dart';
import '../../auth/session.dart';
import '../../core/languages.dart';
import '../../farm/farm_type.dart';
import '../../farm/modules.dart';
import '../../l10n/gen/app_localizations.dart';
import '../admin/users_screen.dart';
import '../messages.dart';
import '../overview/setup_checklist.dart';
import '../widgets/app_page.dart';
import '../widgets/inset_group.dart';
import 'account_actions.dart';
import 'destinations.dart';

/// Everything set up once, in one place (ADR-116): the own account for
/// everybody, the farm's settings for admin, "Advanced" last.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  /// Shows the setup checklist on the overview again (ADR-092).
  Future<void> _showChecklist(BuildContext context, WidgetRef ref) async {
    final api = ref.read(servicesProvider)?.api;
    if (api == null) return;
    try {
      await api.put(checklistPath, body: {'hidden': false});
      ref.invalidate(setupChecklistProvider);
      if (context.mounted) context.go('/overview');
    } on Object catch (e) {
      if (context.mounted) showSnack(context, errorText(AppLocalizations.of(context), e));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final user = ref.watch(currentUserProvider);
    if (user == null) return const SizedBox.shrink();
    final groups = settingsFor(
      user.role,
      farm: ref.watch(farmTypeProvider).value ?? FarmType.all,
      modules: ref.watch(farmModulesProvider).value ?? FarmModules.defaults,
    );
    final connector = ref.watch(assistantStatusProvider).value?.connector ?? false;
    return AppPage(
      title: l10n.settingsTitle,
      backTo: '/more',
      body: ListView(
        padding: EdgeInsets.only(bottom: 24 + MediaQuery.paddingOf(context).bottom),
        children: [
          InsetGroup(
            header: l10n.settingsSectionAccount,
            children: [
              PersonTile(user: user),
              InsetRow(
                icon: Icons.translate,
                title: l10n.menuLanguage,
                value: uiLanguages[user.language],
                onTap: () => chooseLanguage(context, ref),
              ),
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                secondary: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 5),
                  child: Icon(Icons.signpost_outlined),
                ),
                title: Text(l10n.menuPlotNaming),
                subtitle: Text(l10n.menuPlotNamingHint),
                value: user.plotsByField,
                onChanged: (v) => choosePlotNaming(context, ref, byField: v),
              ),
              // The web has no own tile cache (ADR-013, ADR-068).
              if (!kIsWeb)
                InsetRow(
                  icon: Icons.download_for_offline_outlined,
                  title: l10n.mapDownloadTitle,
                  subtitle: l10n.settingsMapsHint,
                  onTap: () => context.push('/more/maps'),
                ),
              // Claude or ChatGPT with the own subscription (ADR-098).
              if (connector)
                InsetRow(
                  icon: Icons.hub_outlined,
                  title: l10n.connectorTitle,
                  subtitle: l10n.settingsConnectorHint,
                  onTap: () => context.push('/assistant/connections'),
                ),
              InsetRow(
                icon: Icons.info_outline,
                title: l10n.sourcesTitle,
                subtitle: l10n.settingsSourcesHint,
                onTap: () => context.push('/more/sources'),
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
          for (final MapEntry(key: group, value: areas) in groups.entries)
            InsetGroup(
              header: group.header(l10n),
              children: [
                for (final area in areas) AreaRow(area),
                if (group == SettingsGroup.connections && kIsWeb)
                  InsetRow(
                    icon: Icons.checklist,
                    title: l10n.setupChecklistShow,
                    subtitle: l10n.settingsChecklistHint,
                    onTap: () => _showChecklist(context, ref),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// What a normal user never needs, with a word of warning (ADR-116).
class AdvancedSettingsScreen extends StatelessWidget {
  const AdvancedSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AppPage(
      title: l10n.settingsAdvanced,
      backTo: '/settings',
      body: ListView(
        children: [
          StatusBanner(text: l10n.settingsAdvancedNote),
          const InsetGroup(children: [AreaRow(Area.gps)]),
        ],
      ),
    );
  }
}

/// An area as a row of the settings, with what is behind it.
class AreaRow extends StatelessWidget {
  const AreaRow(this.area, {super.key});

  final Area area;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return InsetRow(
      icon: area.icon,
      title: area.title(l10n),
      subtitle: area.hint(l10n),
      onTap: () => context.push(area.path),
    );
  }
}

/// Who is signed in, with the role.
class PersonTile extends StatelessWidget {
  const PersonTile({required this.user, super.key});

  final SessionUser user;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      leading: CircleAvatar(
        radius: 17,
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        child: Text(user.displayName.isEmpty ? '?' : user.displayName[0].toUpperCase()),
      ),
      title: Text(user.displayName, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(roleLabel(AppLocalizations.of(context), user.role.name)),
    );
  }
}
