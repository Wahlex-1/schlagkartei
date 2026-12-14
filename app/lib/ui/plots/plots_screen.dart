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
import '../widgets/glass.dart';
import '../widgets/grouped_list.dart';
import '../widgets/readable.dart';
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
      grouped: listOnly,
      actions: [
        if (services?.scheduler != null)
          IconButton(
            tooltip: l10n.syncNow,
            icon: const Icon(Icons.sync),
            onPressed: () => unawaited(services!.scheduler!.runNow()),
          ),
        if (isAdmin)
          IconButton(
            tooltip: l10n.plotGroupsTitle,
            icon: const Icon(Icons.workspaces_outline),
            onPressed: () => context.push('/plots/groups'),
          ),
        if (isAdmin)
          IconButton(
            tooltip: l10n.plotImportAction,
            icon: const Icon(Icons.upload_file_outlined),
            onPressed: () => context.push('/plots/import'),
          ),
        if (isAdmin) AddAction(tooltip: l10n.plotAdd, onPressed: () => context.push('/plots/new')),
        if (isAdmin)
          PopupMenuButton<String>(
            onSelected: (action) =>
                action == 'seasons' ? unawaited(context.push('/plots/seasons')) : _fillFieldNames(),
            itemBuilder: (_) => [
              if (ref.read(farmModulesProvider).value?.plotDescription ?? false)
                PopupMenuItem(value: 'seasons', child: Text(l10n.surveyMenu)),
              PopupMenuItem(value: 'fill', child: Text(l10n.plotFillFieldNames)),
            ],
          ),
      ],
      body: Column(
        children: [
          if (services?.sync != null) const SyncStatusBar(),
          _FilterBar(
            kind: kind,
            groups: groups,
            group: group,
            showMap: _showMap,
            onShowMap: (v) => setState(() => _showMap = v),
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
                final list = _PlotList(plots: shown);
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

class _FilterBar extends ConsumerWidget {
  const _FilterBar({
    required this.kind,
    required this.groups,
    required this.group,
    required this.showMap,
    required this.onShowMap,
    required this.onQuery,
  });

  final PlotKind? kind;
  final List<PlotGroupInfo> groups;
  final PlotGroupInfo? group;
  final bool showMap;
  final ValueChanged<bool> onShowMap;
  final ValueChanged<String> onQuery;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final wide = isWide(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if ((ref.watch(farmTypeProvider).value ?? FarmType.all).both)
            SegmentedButton<PlotKind?>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(value: null, label: Text(l10n.plotsFilterAll)),
                ButtonSegment(value: PlotKind.vineyard, label: Text(l10n.plotKindVineyard)),
                ButtonSegment(value: PlotKind.arable, label: Text(l10n.plotKindArable)),
              ],
              selected: {kind},
              onSelectionChanged: (s) => ref.read(plotKindFilterProvider.notifier).set(s.first),
            ),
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
          if (!wide)
            SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: true,
                  icon: const Icon(Icons.map_outlined),
                  label: Text(l10n.plotsViewMap),
                ),
                ButtonSegment(
                  value: false,
                  icon: const Icon(Icons.list),
                  label: Text(l10n.plotsViewList),
                ),
              ],
              selected: {showMap},
              onSelectionChanged: (s) => onShowMap(s.first),
            ),
          SizedBox(
            width: 220,
            child: TextField(
              decoration: InputDecoration(
                isDense: true,
                prefixIcon: const Icon(Icons.search),
                hintText: l10n.plotsSearch,
              ),
              onChanged: onQuery,
            ),
          ),
        ],
      ),
    );
  }
}

class _PlotList extends StatelessWidget {
  const _PlotList({required this.plots});

  final List<PlotInfo> plots;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    if (plots.isEmpty) return Center(child: Text(l10n.plotsEmpty));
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
            subtitle: Text(plotSubtitle(l10n, plot, locale)),
            trailing: plot.needsReview
                ? Tooltip(
                    message: l10n.plotNeedsReview,
                    child: const Icon(Icons.edit_location_alt_outlined, color: Colors.orange),
                  )
                : null,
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
