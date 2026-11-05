import 'package:flutter/material.dart';

import '../../core/units.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../../plots/plot_group.dart';
import '../spray/spray_texts.dart';
import '../widgets/sheet.dart';
import 'plot_groups_screen.dart';

/// Multi-selection of plots; [groups] are offered as shortcuts (ADR-027).
/// Returns the chosen plot ids in list order, or null if cancelled.
Future<List<String>?> showPlotPicker(
  BuildContext context, {
  required List<PlotInfo> plots,
  required List<String> selected,
  List<PlotGroupInfo> groups = const [],
  String? title,
}) => showAppSheet<List<String>>(
  context,
  builder: (context) => _PlotPicker(plots: plots, selected: selected, groups: groups, title: title),
);

class _PlotPicker extends StatefulWidget {
  const _PlotPicker({
    required this.plots,
    required this.selected,
    required this.groups,
    this.title,
  });

  final List<PlotInfo> plots;
  final List<String> selected;
  final List<PlotGroupInfo> groups;
  final String? title;

  @override
  State<_PlotPicker> createState() => _PlotPickerState();
}

class _PlotPickerState extends State<_PlotPicker> {
  late final _chosen = <String>{...widget.selected};
  var _query = '';

  /// Current plots of [group]; closed periods in the group are ignored.
  Set<String> _members(PlotGroupInfo group) {
    final current = {for (final p in widget.plots) p.id};
    return {
      for (final id in group.plotIds)
        if (current.contains(id)) id,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final groups = [
      for (final g in widget.groups)
        if (_members(g).isNotEmpty) g,
    ];
    final shown = [
      for (final p in widget.plots)
        if (_query.isEmpty || p.name.toLowerCase().contains(_query)) p,
    ];
    return SheetForm(
      title: Text(widget.title ?? l10n.sprayPlotsChoose),
      content: SizedBox(
        width: 520,
        // Below the sheet's bar on a small phone too.
        height: (MediaQuery.sizeOf(context).height * 0.7).clamp(320, 560),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (groups.isNotEmpty) ...[
              Text(l10n.plotGroupsHint, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 6),
              // One row to swipe through, so many groups leave the list its room.
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  spacing: 6,
                  children: [
                    for (final g in groups)
                      FilterChip(
                        avatar: CircleAvatar(backgroundColor: g.displayColor, radius: 6),
                        label: Text('${groupName(l10n, g)} (${_members(g).length})'),
                        selected: _chosen.containsAll(_members(g)),
                        onSelected: (on) => setState(
                          () => on ? _chosen.addAll(_members(g)) : _chosen.removeAll(_members(g)),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
            TextField(
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: l10n.sprayPlotsSearch,
                isDense: true,
              ),
              onChanged: (q) => setState(() => _query = q.trim().toLowerCase()),
            ),
            Expanded(
              child: ListView(
                children: [
                  for (final p in shown)
                    CheckboxListTile(
                      value: _chosen.contains(p.id),
                      title: Text(p.name),
                      subtitle: Text(
                        [?p.varietyName, Units.area(plotAreaM2(p), locale)].join(' · '),
                      ),
                      onChanged: (on) =>
                          setState(() => (on ?? false) ? _chosen.add(p.id) : _chosen.remove(p.id)),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(
          // Keep the plots' list order, so plans and groups read like the plot list.
          onPressed: () => Navigator.pop(context, [
            for (final p in widget.plots)
              if (_chosen.contains(p.id)) p.id,
          ]),
          child: Text('${l10n.sprayDone} (${_chosen.length})'),
        ),
      ],
    );
  }
}
