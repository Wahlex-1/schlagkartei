import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../harvest/harvest.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../messages.dart';
import '../plots/plots_screen.dart';
import '../products/product_texts.dart';
import '../widgets/app_page.dart';
import '../widgets/form_parts.dart';
import '../widgets/inset_group.dart';
import '../widgets/readable.dart';
import '../widgets/select_field.dart';
import 'harvest_parts.dart';

enum _Tab { plots, loads }

/// The harvest of a year: what each plot gave, and the loads (ADR-131).
class HarvestScreen extends ConsumerStatefulWidget {
  const HarvestScreen({super.key});

  @override
  ConsumerState<HarvestScreen> createState() => _HarvestScreenState();
}

class _HarvestScreenState extends ConsumerState<HarvestScreen> {
  var _tab = _Tab.plots;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final data = ref.watch(harvestProvider);
    final season = ref.watch(harvestSeasonProvider);
    final now = harvestSeasonOf(berlinToday());
    final years = {for (var y = now; y >= now - 4; y--) y, season, ...?data.value?.seasons}.toList()
      ..sort((a, b) => b.compareTo(a));
    void add() => context.push('/harvest/loads/new');

    return AppPage(
      title: l10n.harvestTitle,
      actions: [AddAction(tooltip: l10n.harvestAdd, onPressed: add)],
      bottom: PageTabs<_Tab>(
        tabs: {_Tab.plots: l10n.sprayPlots, _Tab.loads: l10n.harvestLoads},
        current: _tab,
        onChanged: (t) => setState(() => _tab = t),
      ),
      body: Column(
        children: [
          FilterBar(
            children: [
              SelectButton<int>(
                label: l10n.fertSeasonLabel,
                value: season,
                options: [for (final y in years) SelectOption(y, l10n.fertSeasonShort(y))],
                onChanged: (v) => ref.read(harvestSeasonProvider.notifier).set(v ?? season),
              ),
            ],
          ),
          Expanded(
            child: switch (data) {
              AsyncValue(:final value?) when value.loadsIn(season).isEmpty => EmptyState(
                icon: Icons.local_shipping_outlined,
                text: l10n.harvestEmpty,
                actionLabel: l10n.harvestAdd,
                onAction: add,
              ),
              AsyncValue(:final value?) => switch (_tab) {
                _Tab.plots => _PlotsView(season: season),
                _Tab.loads => _LoadsView(loads: value.loadsIn(season)),
              },
              AsyncError(:final error) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(errorText(l10n, error)),
                ),
              ),
              _ => const Center(child: CircularProgressIndicator()),
            },
          ),
        ],
      ),
    );
  }
}

EdgeInsets _listPadding(BuildContext context) =>
    EdgeInsets.only(top: 8, bottom: 24 + MediaQuery.paddingOf(context).bottom);

class _PlotsView extends ConsumerWidget {
  const _PlotsView({required this.season});

  final int season;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);
    final plots = ref.watch(knownPlotsProvider);
    final groups = watchHarvestGroups(ref, l10n, season);
    final facts = <(String, String)>[];
    for (final (kind, label) in [
      (PlotKind.vineyard, l10n.harvestVineyards),
      (PlotKind.arable, l10n.harvestFields),
    ]) {
      final all = HarvestGroup(label, kind);
      for (final g in groups) {
        if (g.kind == kind) all.plots.addAll(g.plots);
      }
      if (all.plots.isEmpty) continue;
      // Beets and wheat together have no yield worth showing.
      final perHa = kind == PlotKind.vineyard ? all.kgPerHa : null;
      facts.add((
        label,
        [totalText(all.kg, locale), if (perHa != null) yieldText(perHa, kind, locale)].join(' · '),
      ));
    }
    final unsure = groups.any((g) => g.plots.any((h) => h.estimated || !h.finished));
    return ListView(
      padding: _listPadding(context),
      children: [
        if (facts.isNotEmpty) FactGroup(facts),
        for (final g in groups)
          InsetGroup(
            header: g.name,
            dividerIndent: 16,
            children: [
              for (final h in g.plots)
                ListTile(
                  title: Text(plots[h.plotId]?.name ?? l10n.sprayUnknown),
                  subtitle: Text(plotHarvestText(l10n, locale, h, g.kind)),
                  trailing: Text(totalText(h.kg, locale), style: theme.textTheme.titleSmall),
                  onTap: () => context.push('/harvest/plots/${h.plotId}?season=$season'),
                ),
              if (g.plots.length > 1)
                ListTile(
                  title: Text(
                    l10n.harvestTotal(
                      [
                        totalText(g.kg, locale),
                        if (g.kgPerHa case final y?) yieldText(y, g.kind, locale),
                      ].join(' · '),
                    ),
                    style: theme.textTheme.titleSmall,
                  ),
                ),
            ],
          ),
        if (unsure)
          Padding(
            padding: Readable.padding(context, const EdgeInsets.fromLTRB(32, 4, 32, 8)),
            child: FieldNote(l10n.harvestLegend),
          ),
      ],
    );
  }
}

class _LoadsView extends StatelessWidget {
  const _LoadsView({required this.loads});

  final List<HarvestLoad> loads;

  @override
  Widget build(BuildContext context) => ListView(
    padding: _listPadding(context),
    children: [
      InsetGroup(
        header: AppLocalizations.of(context).harvestLoadsCount(loads.length),
        dividerIndent: 16,
        children: [for (final l in loads) HarvestLoadTile(load: l)],
      ),
    ],
  );
}
