import 'package:flutter/material.dart';

import '../../core/units.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../../plots/plot_group.dart';
import '../spray/spray_texts.dart';
import 'plot_choice.dart';
import 'plot_groups_screen.dart';
import 'plot_layers.dart';

const _chosenColor = Color(0xFF34A853);
const _openColor = Color(0xFF5F6368);

/// Plots chosen on the map, or in a list as the other view (ADR-050, ADR-053);
/// [groups] are offered as shortcuts above both. Returns the chosen ids in
/// list order, or null if cancelled.
Future<List<String>?> showPlotMapPicker(
  BuildContext context, {
  required List<PlotInfo> plots,
  required List<String> selected,
  List<PlotGroupInfo> groups = const [],
  String? title,
  bool fertiliserAreas = false,
}) => Navigator.of(context, rootNavigator: true).push(
  MaterialPageRoute(
    fullscreenDialog: true,
    builder: (_) => PlotMapPicker(
      plots: plots,
      selected: selected,
      groups: groups,
      title: title,
      fertiliserAreas: fertiliserAreas,
    ),
  ),
);

class PlotMapPicker extends StatefulWidget {
  const PlotMapPicker({
    required this.plots,
    required this.selected,
    this.groups = const [],
    this.title,
    this.fertiliserAreas = false,
    super.key,
  });

  final List<PlotInfo> plots;
  final List<String> selected;
  final List<PlotGroupInfo> groups;
  final String? title;

  /// Red and yellow areas on offer, when the plots are for fertilising (ADR-073).
  final bool fertiliserAreas;

  @override
  State<PlotMapPicker> createState() => _PlotMapPickerState();
}

class _PlotMapPickerState extends State<PlotMapPicker> {
  late final _chosen = <String>{...widget.selected};
  var _onMap = true;
  var _query = '';

  late final _mapped = [
    for (final p in widget.plots)
      if (p.polygons.isNotEmpty) p,
  ];

  @override
  void initState() {
    super.initState();
    // Plots without an outline can only be found in the list.
    if (_mapped.isEmpty) _onMap = false;
  }

  /// Current plots of [group]; closed periods in the group are ignored.
  Set<String> _members(PlotGroupInfo group) {
    final current = {for (final p in widget.plots) p.id};
    return {
      for (final id in group.plotIds)
        if (current.contains(id)) id,
    };
  }

  void _toggle(String id) =>
      setState(() => _chosen.contains(id) ? _chosen.remove(id) : _chosen.add(id));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);
    final groups = [
      for (final g in widget.groups)
        if (_members(g).isNotEmpty) g,
    ];
    final area = widget.plots
        .where((p) => _chosen.contains(p.id))
        .fold<double>(0, (s, p) => s + plotAreaM2(p));
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: l10n.cancel,
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(widget.title ?? l10n.sprayPlotsChoose),
        actions: [
          TextButton(
            // Keep the plots' list order, like the other plot choices.
            onPressed: () => Navigator.pop(context, [
              for (final p in widget.plots)
                if (_chosen.contains(p.id)) p.id,
            ]),
            child: Text('${l10n.sprayDone} (${_chosen.length})'),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: PlotViewSwitch(
              onMap: _onMap,
              mapAvailable: _mapped.isNotEmpty,
              onChanged: (v) => setState(() => _onMap = v),
            ),
          ),
          if (groups.isNotEmpty)
            PlotShortcuts(
              shortcuts: [
                for (final g in groups)
                  PlotShortcut(
                    label: '${groupName(l10n, g)} (${_members(g).length})',
                    plotIds: _members(g),
                    color: g.displayColor,
                  ),
              ],
              chosen: _chosen,
              onChanged: (ids, {required on}) =>
                  setState(() => on ? _chosen.addAll(ids) : _chosen.removeAll(ids)),
            ),
          Expanded(child: _onMap ? _map() : _list(l10n, locale)),
          Material(
            color: theme.colorScheme.surfaceContainer,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Text(
                  _chosen.isEmpty
                      ? (_onMap ? l10n.plotPickTapHint : l10n.plotPickNone)
                      : l10n.plotPickSummary(_chosen.length, Units.hectares(area, locale)),
                  style: theme.textTheme.titleSmall,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _map() => PlotChoiceMap(
    plots: _mapped,
    fertiliserAreas: widget.fertiliserAreas,
    fit: [
      for (final p in _mapped)
        if (_chosen.contains(p.id)) p,
    ],
    onToggle: _toggle,
    layers: (hits) => plotLayers(
      _mapped,
      hits: hits,
      colorOf: (p) => _chosen.contains(p.id) ? _chosenColor : _openColor,
    ),
  );

  Widget _list(AppLocalizations l10n, String locale) {
    final shown = [
      for (final p in widget.plots)
        if (_query.isEmpty || p.name.toLowerCase().contains(_query)) p,
    ];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: l10n.sprayPlotsSearch,
              isDense: true,
            ),
            onChanged: (q) => setState(() => _query = q.trim().toLowerCase()),
          ),
        ),
        Expanded(
          child: ListView(
            children: [
              for (final p in shown)
                CheckboxListTile(
                  value: _chosen.contains(p.id),
                  title: Text(p.name),
                  subtitle: Text(
                    [
                      ?p.varietyName,
                      Units.area(plotAreaM2(p), locale),
                      if (p.status == PlotStatus.cleared) l10n.plotStatusCleared,
                    ].join(' · '),
                  ),
                  onChanged: (_) => _toggle(p.id),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
