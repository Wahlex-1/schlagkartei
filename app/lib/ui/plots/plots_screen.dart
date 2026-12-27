import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../auth/auth_controller.dart';
import '../../core/units.dart';
import '../../farm/farm_type.dart';
import '../../farm/modules.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../map/base_map.dart';
import '../../map/position_layer.dart';
import '../../plots/plot.dart';
import '../../plots/plot_group.dart';
import '../../work/gps_live.dart';
import '../../work/where_am_i.dart';
import '../home_screen.dart';
import '../messages.dart';
import '../shell/app_shell.dart';
import '../theme.dart';
import '../widgets/app_page.dart';
import '../widgets/form_parts.dart';
import '../widgets/glass.dart';
import '../widgets/grouped_list.dart';
import '../widgets/readable.dart';
import '../widgets/sheet.dart';
import 'plot_groups_screen.dart';
import 'plot_layers.dart';
import 'plot_texts.dart';

final _storedPlotsProvider = StreamProvider<List<PlotInfo>>((ref) {
  final plots = ref.watch(servicesProvider)?.plots;
  return plots?.watchCurrent() ?? Stream.value(const []);
});

/// Current plots, named as the person chose: unit name or Gewanne (ADR-052).
final plotsProvider = Provider<AsyncValue<List<PlotInfo>>>((ref) {
  final byField = ref.watch(currentUserProvider.select((u) => u?.plotsByField ?? false));
  return ref.watch(_storedPlotsProvider).whenData((plots) {
    if (!byField) return plots;
    return [for (final p in plots) p.named(byField: true)]
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  });
});

final _formerPlotsProvider = StreamProvider<List<PlotInfo>>(
  (ref) => ref.watch(servicesProvider)?.plots.watchFormer() ?? Stream.value(const []),
);

/// Every plot by its id, former periods included: only to name what older tasks
/// and bookings belong to. For anything to choose from there is [plotsProvider].
final knownPlotsProvider = Provider<Map<String, PlotInfo>>((ref) {
  final byField = ref.watch(currentUserProvider.select((u) => u?.plotsByField ?? false));
  return {
    for (final p in ref.watch(_formerPlotsProvider).value ?? const <PlotInfo>[])
      p.id: byField ? p.named(byField: true) : p,
    for (final p in ref.watch(plotsProvider).value ?? const <PlotInfo>[]) p.id: p,
  };
});

/// Show only the plots of one group; null shows all (ADR-027).
final plotGroupFilterProvider = NotifierProvider<PlotGroupFilter, String?>(PlotGroupFilter.new);

class PlotGroupFilter extends Notifier<String?> {
  /// The groups belong to one farm; another farm starts without a filter (ADR-103).
  @override
  String? build() {
    ref.watch(servicesProvider);
    return null;
  }

  void set(String? groupId) => state = groupId;
}

final plotKindFilterProvider = NotifierProvider<PlotKindFilter, PlotKind?>(PlotKindFilter.new);

/// Vineyard and arable plots can be looked at separately; null shows both.
/// Starts on vineyards, the plots worked most often; a farm with one branch
/// only sees its own kind (ADR-061).
class PlotKindFilter extends Notifier<PlotKind?> {
  @override
  PlotKind? build() =>
      (ref.watch(farmTypeProvider).value ?? FarmType.all).onlyKind ?? PlotKind.vineyard;

  void set(PlotKind? kind) => state = kind;
}

/// Overview of all current plots on the map and as a list (docs/SPEC.md §3 Phase 1).
class PlotsScreen extends ConsumerStatefulWidget {
  const PlotsScreen({super.key});

  @override
  ConsumerState<PlotsScreen> createState() => _PlotsScreenState();
}

class _PlotsScreenState extends ConsumerState<PlotsScreen> {
  var _showMap = true;
  var _query = '';

  /// Gewann names from the land's cadastre for plots without one (ADR-084).
  Future<void> _fillFieldNames() async {
    final l10n = AppLocalizations.of(context);
    final services = ref.read(servicesProvider);
    if (services == null) return;
    showSnack(context, l10n.plotFillFieldNamesRunning);
    try {
      final result = await services.plotAdmin.fillFieldNames();
      if (!mounted) return;
      showSnack(
        context,
        result.failed
            ? l10n.plotFillFieldNamesFailed
            : result.filled == 0
            ? l10n.plotFillFieldNamesNone
            : l10n.plotFillFieldNamesDone(result.filled),
      );
      if (result.filled > 0) {
        // Phones get the names with the next sync, the web reads them anew.
        unawaited(services.scheduler?.runNow());
        ref.invalidate(plotsProvider);
      }
    } on Object catch (e) {
      if (mounted) showSnack(context, errorText(l10n, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final services = ref.watch(servicesProvider);
    final plots = ref.watch(plotsProvider);
    final kind = ref.watch(plotKindFilterProvider);
    final groups = ref.watch(allPlotGroupsProvider);
    final groupId = ref.watch(plotGroupFilterProvider);
    final group = groups.where((g) => g.id == groupId).firstOrNull;
    final isAdmin = services?.session.isAdmin ?? false;
    final wide = isWide(context);
    final listOnly = !wide && !_showMap;

    return AppPage(
      title: l10n.plotsTitle,
      large: listOnly,
      fullWidth: !listOnly,
      actions: [
        // On a phone these wait in the menu, with their names.
        if (isAdmin && wide) ...[
          PageAction(
            label: l10n.plotGroupsTitle,
            icon: Icons.workspaces_outline,
            onPressed: () => context.push('/plots/groups'),
          ),
          PageAction(
            label: l10n.plotImportAction,
            icon: Icons.upload_file_outlined,
            onPressed: () => context.push('/plots/import'),
          ),
        ],
        if (isAdmin || services?.scheduler != null)
          PopupMenuButton<String>(
            onSelected: (action) => switch (action) {
              'sync' => unawaited(services?.scheduler?.runNow()),
              'fill' => unawaited(_fillFieldNames()),
              _ => unawaited(context.push('/plots/$action')),
            },
            itemBuilder: (_) => [
              if (isAdmin) ...[
                if (!wide) ...[
                  PopupMenuItem(value: 'groups', child: Text(l10n.plotGroupsTitle)),
                  PopupMenuItem(value: 'import', child: Text(l10n.plotImportAction)),
                ],
                if (ref.read(farmModulesProvider).value?.plotDescription ?? false)
                  PopupMenuItem(value: 'seasons', child: Text(l10n.surveyMenu)),
                PopupMenuItem(value: 'fill', child: Text(l10n.plotFillFieldNames)),
              ],
              if (services?.scheduler != null)
                PopupMenuItem(value: 'sync', child: Text(l10n.syncNow)),
            ],
          ),
        if (isAdmin) AddAction(tooltip: l10n.plotAdd, onPressed: () => context.push('/plots/new')),
      ],
      bottom: wide
          ? null
          : PageTabs<bool>(
              tabs: {true: l10n.plotsViewMap, false: l10n.plotsViewList},
              current: _showMap,
              onChanged: (v) => setState(() => _showMap = v),
            ),
      body: Column(
        children: [
          if (services?.sync != null) const SyncStatusBar(),
          _FilterBar(
            kind: kind,
            groups: groups,
            group: group,
            onQuery: (q) => setState(() => _query = q.trim().toLowerCase()),
          ),
          Expanded(
            child: plots.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text(errorText(l10n, e))),
              data: (all) {
                final shown = [
                  for (final p in all)
                    if ((kind == null || p.kind == kind) &&
                        (group == null || group.plotIds.contains(p.id)) &&
                        (_query.isEmpty || p.name.toLowerCase().contains(_query)))
                      p,
                ];
                final list = _PlotList(plots: shown, none: all.isEmpty, isAdmin: isAdmin);
                final map = _PlotMap(plots: shown, all: all);
                if (wide) {
                  return Row(
                    children: [
                      SizedBox(width: 380, child: Readable(child: list)),
                      const VerticalDivider(width: 1),
                      Expanded(child: map),
                    ],
                  );
                }
                return _showMap ? map : list;
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// List and map side by side once the page has room for both.
bool isWide(BuildContext context) => AppShell.contentWidth(context) >= 900;

/// Search and what is shown: chips next to the search where there is room, on
/// a phone one button that names the active filter.
class _FilterBar extends ConsumerWidget {
  const _FilterBar({
    required this.kind,
    required this.groups,
    required this.group,
    required this.onQuery,
  });

  final PlotKind? kind;
  final List<PlotGroupInfo> groups;
  final PlotGroupInfo? group;
  final ValueChanged<String> onQuery;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final search = SearchField(hint: l10n.plotsSearch, width: 220, onChanged: onQuery);
    final both = (ref.watch(farmTypeProvider).value ?? FarmType.all).both;
    if (!isWide(context)) {
      final active = [
        if (both && kind != null) plotKindText(l10n, kind!),
        if (group != null) groupName(l10n, group!),
      ].join(' · ');
      return Padding(
        padding: Readable.padding(context, const EdgeInsets.fromLTRB(16, 0, 16, 8)),
        child: Row(
          children: [
            Expanded(child: search),
            if (both || groups.isNotEmpty) ...[
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.42),
                child: FilterChip(
                  avatar: const Icon(Icons.tune, size: 18),
                  label: Text(
                    active.isEmpty ? l10n.plotsFilter : active,
                    overflow: TextOverflow.ellipsis,
                  ),
                  tooltip: l10n.plotsFilter,
                  selected: active.isNotEmpty,
                  showCheckmark: false,
                  onSelected: (_) =>
                      showAppSheet<void>(context, builder: (_) => _FilterSheet(both: both)),
                ),
              ),
            ],
          ],
        ),
      );
    }
    return FilterBar(
      children: [
        if (both) const _KindFilter(),
        if (groups.isNotEmpty)
          MenuAnchor(
            menuChildren: [
              MenuItemButton(
                onPressed: () => ref.read(plotGroupFilterProvider.notifier).set(null),
                child: Text(l10n.plotGroupFilterAll),
              ),
              for (final g in groups)
                MenuItemButton(
                  leadingIcon: CircleAvatar(backgroundColor: g.displayColor, radius: 6),
                  onPressed: () => ref.read(plotGroupFilterProvider.notifier).set(g.id),
                  child: Text(groupName(l10n, g)),
                ),
            ],
            builder: (context, controller, _) => FilterChip(
              avatar: group == null
                  ? const Icon(Icons.workspaces_outline, size: 18)
                  : CircleAvatar(backgroundColor: group!.displayColor, radius: 6),
              label: Text(group == null ? l10n.plotGroupFilterAll : groupName(l10n, group!)),
              selected: group != null,
              showCheckmark: false,
              onSelected: (_) => controller.isOpen ? controller.close() : controller.open(),
            ),
          ),
        search,
      ],
    );
  }
}

class _KindFilter extends ConsumerWidget {
  const _KindFilter();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return ChoiceFilter<PlotKind?>(
      choices: {
        null: l10n.plotsFilterAll,
        PlotKind.vineyard: l10n.plotKindVineyard,
        PlotKind.arable: l10n.plotKindArable,
      },
      current: ref.watch(plotKindFilterProvider),
      onChanged: ref.read(plotKindFilterProvider.notifier).set,
    );
  }
}

/// Use and group on a phone; each choice shows at once behind the sheet.
class _FilterSheet extends ConsumerWidget {
  const _FilterSheet({required this.both});

  final bool both;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final groups = ref.watch(allPlotGroupsProvider);
    final current = ref.watch(plotGroupFilterProvider);
    return SheetForm(
      title: Text(l10n.plotsFilter),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (both) FormSection(title: l10n.plotKind, children: const [_KindFilter()]),
            if (groups.isNotEmpty)
              FormSection(
                title: l10n.plotGroups,
                children: [
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: Text(l10n.plotGroupFilterAll),
                        selected: current == null,
                        onSelected: (_) => ref.read(plotGroupFilterProvider.notifier).set(null),
                      ),
                      for (final g in groups)
                        ChoiceChip(
                          avatar: CircleAvatar(backgroundColor: g.displayColor, radius: 6),
                          label: Text(groupName(l10n, g)),
                          selected: current == g.id,
                          onSelected: (_) => ref.read(plotGroupFilterProvider.notifier).set(g.id),
                        ),
                    ],
                  ),
                ],
              ),
          ],
        ),
      ),
      actions: [
        FilledButton(onPressed: () => Navigator.pop(context), child: Text(l10n.plotsFilterShow)),
      ],
    );
  }
}

class _PlotList extends StatelessWidget {
  const _PlotList({required this.plots, required this.none, required this.isAdmin});

  final List<PlotInfo> plots;

  /// The farm has no plots at all; otherwise only the filter hides them.
  final bool none;
  final bool isAdmin;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    if (none) {
      return EmptyState(
        icon: Icons.map_outlined,
        text: isAdmin ? l10n.plotsIntro : l10n.plotsIntroOthers,
        actionLabel: isAdmin ? l10n.plotAdd : null,
        onAction: () => context.push('/plots/new'),
      );
    }
    if (plots.isEmpty) {
      return EmptyState(icon: Icons.filter_alt_outlined, text: l10n.listNoMatch);
    }
    final total = plots.fold<double>(0, (sum, p) => sum + p.areaM2Calc);
    return ColoredBox(
      color: AppTheme.groupedBackground(context),
      child: GroupedList(
        header: l10n.plotsSummary(plots.length, Units.hectares(total, locale)),
        itemCount: plots.length,
        itemBuilder: (context, i) {
          final plot = plots[i];
          return ListTile(
            leading: CircleAvatar(backgroundColor: plotColor(plot), radius: 10),
            title: Text(plot.name),
            subtitle: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: plotSubtitle(l10n, plot, locale)),
                  if (plot.needsReview)
                    TextSpan(
                      text: '\n${l10n.plotNeedsReview}',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
            ),
            onTap: () => context.push('/plots/${plot.id}'),
          );
        },
      ),
    );
  }
}

class _PlotMap extends ConsumerStatefulWidget {
  const _PlotMap({required this.plots, required this.all});

  final List<PlotInfo> plots;

  /// The initial view covers all plots, independent of the filter.
  final List<PlotInfo> all;

  @override
  ConsumerState<_PlotMap> createState() => _PlotMapState();
}

class _PlotMapState extends ConsumerState<_PlotMap> {
  final _controller = MapController();
  final _hits = LayerHitNotifier<String>(null);
  String? _selected;
  var _showParcels = false;

  /// Shown on request only, off again in the background (ADR-044).
  late final _me = WhereAmI(ref.read(servicesProvider)?.location)
    ..onFirstFix = (p) =>
        _controller.move(LatLng(p.lat, p.lon), math.max(_controller.camera.zoom, 16));
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onHide: _me.stop);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _me.dispose();
    _controller.dispose();
    _hits.dispose();
    super.dispose();
  }

  Future<void> _toggleMe() async {
    if (_me.on) return _me.stop();
    final l10n = AppLocalizations.of(context);
    final access = await _me.start();
    if (!mounted || access == LocationAccess.granted) return;
    showSnack(context, access == LocationAccess.serviceOff ? l10n.gpsServiceOff : l10n.gpsDenied);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final selected = widget.plots.where((p) => p.id == _selected).firstOrNull;
    final canLocate = ref.watch(servicesProvider)?.location != null;
    return ListenableBuilder(
      listenable: _me,
      builder: (context, _) => BaseMap(
        controller: _controller,
        initialFit: fitPlots(widget.all),
        // Above the card of the chosen plot.
        attributionLift: selected == null ? 0 : 12 + 72,
        onTap: (_, _) => setState(() => _selected = null),
        layers: [
          GestureDetector(
            onTap: () {
              final hit = _hits.value?.hitValues.firstOrNull;
              setState(() => _selected = hit);
            },
            child: Stack(
              children: plotLayers(
                widget.plots,
                hits: _hits,
                selectedId: _selected,
                showParcels: _showParcels,
              ),
            ),
          ),
          if (_me.position case final p?) ...positionLayers(p),
        ],
        controls: [
          GlassButton(
            icon: Icons.grid_on,
            tooltip: l10n.plotsShowParcels,
            selected: _showParcels,
            onPressed: () => setState(() => _showParcels = !_showParcels),
          ),
          if (canLocate)
            GlassButton(
              icon: _me.on && _me.position == null ? Icons.location_searching : Icons.near_me,
              tooltip: _me.on ? l10n.plotsHideMe : l10n.plotsWhereAmI,
              selected: _me.on,
              onPressed: _toggleMe,
            ),
        ],
        overlays: [
          if (selected != null)
            Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Glass(
                  radius: 18,
                  child: ListTile(
                    leading: CircleAvatar(backgroundColor: plotColor(selected), radius: 10),
                    title: Text(selected.name),
                    subtitle: Text(plotSubtitle(l10n, selected, locale)),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/plots/${selected.id}'),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
