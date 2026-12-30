import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../auth/auth_controller.dart';
import '../../auth/session.dart';
import '../../core/ids.dart';
import '../../core/units.dart';
import '../../data/database.dart' show RowSyncState;
import '../../farm/modules.dart';
import '../../harvest/harvest.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../day_text.dart';
import '../messages.dart';
import '../plots/plots_screen.dart';
import '../plots/purpose_texts.dart';
import '../products/product_texts.dart';
import '../spray/spray_texts.dart';
import '../widgets/inset_group.dart';

/// Everything recorded about the harvest, of all years.
final harvestProvider = StreamProvider.autoDispose<HarvestData>((ref) {
  final repo = ref.watch(servicesProvider)?.harvest;
  return repo?.watch() ?? Stream.value(HarvestData.empty);
});

/// Admin and staff, where the farm uses the module (ADR-131).
final mayRecordHarvestProvider = Provider<bool>((ref) {
  final role = ref.watch(servicesProvider)?.session.user.role ?? Role.seasonal;
  final modules = ref.watch(farmModulesProvider).value ?? FarmModules.defaults;
  return role != Role.seasonal && modules.harvest;
});

/// Harvest year shown in the area; starts with the current one.
class HarvestSeason extends Notifier<int> {
  @override
  int build() => harvestSeasonOf(berlinToday());

  void set(int season) => state = season;
}

final harvestSeasonProvider = NotifierProvider<HarvestSeason, int>(HarvestSeason.new);

/// What the plots gave in one year, by variety or crop.
List<HarvestGroup> watchHarvestGroups(WidgetRef ref, AppLocalizations l10n, int season) {
  final plots = ref.watch(knownPlotsProvider);
  final data = ref.watch(harvestProvider).value ?? HarvestData.empty;
  double? areaOf(String id) => switch (plots[id]) {
    final plot? => plotAreaM2(plot),
    null => null,
  };
  return harvestGroups(
    data.plotsIn(season, areaOf).values,
    plots,
    (plot, season) => harvestCropName(l10n, plot, season),
  );
}

/// What grew there: the variety, or the crop of that year.
String harvestCropName(AppLocalizations l10n, PlotInfo? plot, int season) {
  if (plot?.kind == PlotKind.arable) {
    final crop = plot!.cropIn(season);
    return crop == null ? l10n.harvestNoCrop : cropInfoTitle(l10n, crop);
  }
  return plot?.varietyName ?? l10n.harvestNoVariety;
}

/// "12.340 kg", with a decimal only where there is one.
String kgText(double kg, String locale) => '${NumberFormat('#,##0.#', locale).format(kg)} kg';

/// Totals: from ten tons on in tons.
String totalText(double kg, String locale) =>
    kg >= 10000 ? '${Units.decimal(kg / 1000, locale, digits: 1)} t' : kgText(kg, locale);

/// kg/ha for grapes, dt/ha for arable crops.
String yieldText(double kgPerHa, PlotKind kind, String locale) => kind == PlotKind.arable
    ? '${Units.decimal(kgPerHa / 100, locale, digits: 1)} dt/ha'
    : '${Units.decimal(kgPerHa, locale, digits: 0)} kg/ha';

/// Measured values with their unit; only those there are.
List<String> qualityTexts(
  AppLocalizations l10n,
  String locale, {
  double? oechsle,
  double? moisture,
  double? protein,
  double? sugar,
}) => [
  if (oechsle != null) '${NumberFormat('0.#', locale).format(oechsle)} °Oe',
  for (final (label, value) in [
    (l10n.harvestMoisture, moisture),
    (l10n.harvestProtein, protein),
    (l10n.harvestSugar, sugar),
  ])
    if (value != null) '$label ${NumberFormat('0.0', locale).format(value)}\u00a0%',
];

/// Yield, quality and how sure they are.
String plotHarvestText(AppLocalizations l10n, String locale, PlotHarvest h, PlotKind kind) => [
  if (h.kgPerHa case final y?) yieldText(y, kind, locale),
  ...qualityTexts(
    l10n,
    locale,
    oechsle: h.oechsle,
    moisture: h.moisturePct,
    protein: h.proteinPct,
    sugar: h.sugarPct,
  ),
  if (!h.finished) l10n.harvestProvisional,
  if (h.estimated) l10n.harvestEstimated,
].join(' · ');

/// One load in a list. With [plotId] the weight is that plot's part of it.
class HarvestLoadTile extends ConsumerWidget {
  const HarvestLoadTile({required this.load, this.plotId, super.key});

  final HarvestLoad load;
  final String? plotId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final plots = ref.watch(knownPlotsProvider);
    final part = load.parts.where((p) => p.plotId == plotId).firstOrNull;
    final names = [
      for (final p in load.parts)
        if (p.plotId != plotId) plots[p.plotId]?.name ?? l10n.sprayUnknown,
    ].join(', ');
    final net = kgText(load.netKg, locale);
    final refused = load.syncState == RowSyncState.rejected;
    return ListTile(
      title: Text(
        part == null
            ? '$net · $names'
            : names.isEmpty
            ? net
            : '${kgText(part.kg, locale)} ($net, $names)',
      ),
      subtitle: Text(
        [
          [
            dayWords(l10n, load.harvestedOn, locale),
            ...qualityTexts(
              l10n,
              locale,
              oechsle: load.oechsle,
              moisture: load.moisturePct,
              protein: load.proteinPct,
              sugar: load.sugarPct,
            ),
            ?load.buyer,
            ?load.ticketNumber,
          ].join(' · '),
          ?load.notes,
          if (refused) l10n.fertRejected(load.rejectReason ?? ''),
        ].join('\n'),
      ),
      trailing: switch (load.syncState) {
        RowSyncState.pending => const Icon(Icons.cloud_upload_outlined, size: 18),
        RowSyncState.rejected => Icon(
          Icons.error_outline,
          size: 18,
          color: Theme.of(context).colorScheme.error,
        ),
        _ => const Icon(Icons.chevron_right),
      },
      onTap: () => context.push('/harvest/loads/${load.id}'),
    );
  }
}

/// Marks a plot as harvested completely, or opens it again.
class HarvestFinishedSwitch extends ConsumerStatefulWidget {
  const HarvestFinishedSwitch({required this.plotId, required this.season, super.key});

  final String plotId;
  final int season;

  @override
  ConsumerState<HarvestFinishedSwitch> createState() => _HarvestFinishedSwitchState();
}

class _HarvestFinishedSwitchState extends ConsumerState<HarvestFinishedSwitch> {
  var _busy = false;

  Future<void> _set(bool finished) async {
    final services = ref.read(servicesProvider);
    if (services == null) return;
    setState(() => _busy = true);
    try {
      await services.harvest.save(
        marks: [
          HarvestMark(
            id: newId(),
            plotId: widget.plotId,
            season: widget.season,
            finished: finished,
            createdBy: services.session.user.id,
          ),
        ],
      );
    } on Object catch (e) {
      if (mounted) showSnack(context, errorText(AppLocalizations.of(context), e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final finished = ref.watch(harvestProvider).value?.finishedIn(widget.season) ?? const {};
    return SwitchListTile(
      title: Text(l10n.harvestFinished),
      subtitle: Text(l10n.harvestFinishedHint),
      value: finished.contains(widget.plotId),
      onChanged: _busy ? null : _set,
    );
  }
}

/// The harvests of a plot over the years, newest first.
List<PlotHarvest> plotYears(HarvestData data, PlotInfo plot) => [
  for (final season in data.seasons.toList()..sort((a, b) => b.compareTo(a)))
    ?data.plotsIn(season, (_) => plotAreaM2(plot))[plot.id],
];

/// One year of a plot; leads to its loads.
class PlotYearTile extends StatelessWidget {
  const PlotYearTile({required this.harvest, required this.kind, super.key});

  final PlotHarvest harvest;
  final PlotKind kind;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    return ListTile(
      title: Text('${harvest.season} · ${totalText(harvest.kg, locale)}'),
      subtitle: Text(plotHarvestText(l10n, locale, harvest, kind)),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.push('/harvest/plots/${harvest.plotId}?season=${harvest.season}'),
    );
  }
}

/// The harvest on the page of a plot: the last three years.
class PlotHarvestSection extends ConsumerWidget {
  const PlotHarvestSection({required this.plot, super.key});

  final PlotInfo plot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final years = plotYears(ref.watch(harvestProvider).value ?? HarvestData.empty, plot);
    return InsetGroup(
      header: l10n.harvestTitle,
      dividerIndent: 16,
      children: [
        for (final h in years.take(3)) PlotYearTile(harvest: h, kind: plot.kind),
        ListTile(
          leading: const Icon(Icons.add),
          title: Text(l10n.harvestAdd),
          onTap: () => context.push('/harvest/loads/new?plot=${plot.id}'),
        ),
      ],
    );
  }
}

/// The harvest of the year on the start page, once there is one.
class HarvestBlock extends ConsumerWidget {
  const HarvestBlock({super.key});

  static const _shown = 5;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);
    final season = harvestSeasonOf(berlinToday());
    final groups = watchHarvestGroups(ref, l10n, season);
    if (groups.isEmpty) return const SizedBox.shrink();
    return InsetGroup(
      header: l10n.harvestSeasonHeader('$season'),
      dividerIndent: 16,
      children: [
        for (final g in groups.take(_shown))
          ListTile(
            title: Text(g.name),
            subtitle: Text(
              [
                if (g.kgPerHa case final y?) yieldText(y, g.kind, locale),
                if (!g.finished) l10n.harvestProvisional,
              ].join(' · '),
            ),
            trailing: Text(totalText(g.kg, locale), style: theme.textTheme.titleSmall),
          ),
        ListTile(
          title: Text(
            l10n.harvestOpen,
            style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.w600),
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {
            ref.read(harvestSeasonProvider.notifier).set(season);
            context.go('/harvest');
          },
        ),
      ],
    );
  }
}
