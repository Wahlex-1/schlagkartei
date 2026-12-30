import 'package:flutter/material.dart';

import '../../farm/modules.dart';
import '../../l10n/gen/app_localizations.dart';

/// The switchable modules with a sentence each (ADR-093); on the first sign-in and
/// under Settings → Modules.
class ModuleSwitches extends StatelessWidget {
  const ModuleSwitches({
    required this.modules,
    required this.onChanged,
    this.showWeingut = false,
    super.key,
  });

  final FarmModules modules;
  final ValueChanged<FarmModules> onChanged;

  /// Only for the farm that reconciles a Weingut.db; others never see it.
  final bool showWeingut;

  @override
  Widget build(BuildContext context) => Column(
    children: moduleSwitches(
      AppLocalizations.of(context),
      modules: modules,
      onChanged: onChanged,
      showWeingut: showWeingut,
    ),
  );
}

/// One switch per module, for a column or for the rows of a block.
List<Widget> moduleSwitches(
  AppLocalizations l10n, {
  required FarmModules modules,
  required ValueChanged<FarmModules> onChanged,
  bool showWeingut = false,
  EdgeInsets padding = EdgeInsets.zero,
}) {
  final rows = <(String, IconData, String, String, bool)>[
    ('spray', Icons.water_drop_outlined, l10n.moduleSpray, l10n.moduleSprayHint, modules.spray),
    ('stock', Icons.inventory_2_outlined, l10n.moduleStock, l10n.moduleStockHint, modules.stock),
    (
      'machines',
      Icons.agriculture_outlined,
      l10n.moduleMachines,
      l10n.moduleMachinesHint,
      modules.machines,
    ),
    ('alerts', Icons.report_outlined, l10n.moduleAlerts, l10n.moduleAlertsHint, modules.alerts),
    ('gps', Icons.satellite_alt_outlined, l10n.moduleGps, l10n.moduleGpsHint, modules.gps),
    (
      'fertilising',
      Icons.grass_outlined,
      l10n.fertModule,
      l10n.fertModuleHint,
      modules.fertilising,
    ),
    (
      'harvest',
      Icons.local_shipping_outlined,
      l10n.harvestTitle,
      l10n.harvestModuleHint,
      modules.harvest,
    ),
    (
      'plot_description',
      Icons.straighten_outlined,
      l10n.moduleDescription,
      l10n.moduleDescriptionHint,
      modules.plotDescription,
    ),
    ('leases', Icons.handshake_outlined, l10n.landModule, l10n.landModuleHint, modules.leases),
    ('costs', Icons.euro_outlined, l10n.moduleCosts, l10n.moduleCostsHint, modules.costs),
    (
      'research',
      Icons.volunteer_activism_outlined,
      l10n.moduleResearch,
      l10n.moduleResearchHint,
      modules.research,
    ),
    (
      'assistant',
      Icons.auto_awesome_outlined,
      l10n.moduleAssistant,
      l10n.moduleAssistantHint,
      modules.assistant,
    ),
    if (showWeingut)
      ('weingut', Icons.sync_alt, l10n.moduleWeingut, l10n.moduleWeingutHint, modules.weingut),
  ];
  return [
    for (final (key, icon, title, hint, value) in rows)
      SwitchListTile(
        contentPadding: padding,
        secondary: Icon(icon),
        title: Text(title),
        subtitle: Text(hint),
        value: value,
        onChanged: (v) => onChanged(modules.copyWith({key: v})),
      ),
  ];
}
