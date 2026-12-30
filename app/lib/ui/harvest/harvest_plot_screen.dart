import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/units.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../messages.dart';
import '../plots/plots_screen.dart';
import '../widgets/app_page.dart';
import '../widgets/inset_group.dart';
import '../widgets/not_found_view.dart';
import 'harvest_parts.dart';

/// What one plot gave: the year with its loads, and the other years (ADR-131).
class HarvestPlotScreen extends ConsumerWidget {
  const HarvestPlotScreen({required this.plotId, this.season, super.key});

  final String plotId;
  final int? season;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final harvest = ref.watch(harvestProvider);
    final plot = ref.watch(knownPlotsProvider)[plotId];
    final chosen = ref.watch(harvestSeasonProvider);
    final int year = season ?? chosen;
    if (plot == null || !harvest.hasValue) {
      return Scaffold(
        appBar: PageBar(title: Text(l10n.harvestTitle)),
        body: switch (harvest) {
          AsyncError(:final error) => Center(child: Text(errorText(l10n, error))),
          AsyncData() when ref.watch(plotsProvider).hasValue => const NotFoundView(
            fallback: '/harvest',
          ),
          _ => const Center(child: CircularProgressIndicator()),
        },
      );
    }
    final data = harvest.requireValue;
    final years = plotYears(data, plot);
    final now = years.where((h) => h.season == year).firstOrNull;
    final loads = [
      for (final l in data.loadsIn(year))
        if (l.parts.any((p) => p.plotId == plotId)) l,
    ];
    return AppPage(
      title: plot.name,
      large: false,
      backTo: '/harvest',
      actions: [
        AddAction(
          tooltip: l10n.harvestAdd,
          onPressed: () => context.push('/harvest/loads/new?plot=$plotId'),
        ),
      ],
      body: ListView(
        padding: EdgeInsets.only(top: 8, bottom: 24 + MediaQuery.paddingOf(context).bottom),
        children: [
          FactGroup(header: l10n.harvestSeasonHeader('$year'), [
            (
              plot.kind == PlotKind.arable ? l10n.fertFieldCrop : l10n.plotVariety,
              harvestCropName(l10n, plot, year),
            ),
            if (now != null) ...[
              (l10n.harvestAmount, kgText(now.kg, locale)),
              (l10n.harvestArea, Units.area(now.harvestedM2, locale)),
              (l10n.harvestYield, plotHarvestText(l10n, locale, now, plot.kind)),
            ],
          ]),
          InsetGroup(
            children: [HarvestFinishedSwitch(plotId: plotId, season: year)],
          ),
          if (loads.isNotEmpty)
            InsetGroup(
              header: l10n.harvestLoadsCount(loads.length),
              footer: now?.estimated ?? false ? l10n.harvestSplitAreaHint : null,
              dividerIndent: 16,
              children: [for (final l in loads) HarvestLoadTile(load: l, plotId: plotId)],
            ),
          if (years.any((h) => h.season != year))
            InsetGroup(
              header: l10n.harvestAllYears,
              dividerIndent: 16,
              children: [for (final h in years) PlotYearTile(harvest: h, kind: plot.kind)],
            ),
        ],
      ),
    );
  }
}
