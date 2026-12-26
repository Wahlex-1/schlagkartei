import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../../l10n/gen/app_localizations.dart';
import '../../map/base_map.dart';
import '../../plots/plot.dart';
import 'plot_layers.dart';

/// Parts for choosing plots on the map or in a list, shared by the plot picker
/// (ADR-053) and the yearly question (ADR-115).

/// "Karte | Liste"; the map is only offered when a plot has an outline.
class PlotViewSwitch extends StatelessWidget {
  const PlotViewSwitch({
    required this.onMap,
    required this.mapAvailable,
    required this.onChanged,
    super.key,
  });

  final bool onMap;
  final bool mapAvailable;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SegmentedButton<bool>(
      showSelectedIcon: false,
      segments: [
        ButtonSegment(
          value: true,
          icon: const Icon(Icons.map_outlined),
          label: Text(l10n.plotPickMap),
          enabled: mapAvailable,
        ),
        ButtonSegment(value: false, icon: const Icon(Icons.list), label: Text(l10n.plotPickList)),
      ],
      selected: {onMap},
      onSelectionChanged: (v) => onChanged(v.single),
    );
  }
}

/// A row to swipe through, in the browser also with the mouse, so that its height
/// never depends on how much is in it.
class SwipeRow extends StatelessWidget {
  const SwipeRow({
    required this.children,
    this.padding = const EdgeInsets.fromLTRB(16, 0, 16, 8),
    this.spacing = 6,
    super.key,
  });

  final List<Widget> children;
  final EdgeInsets padding;
  final double spacing;

  @override
  Widget build(BuildContext context) => ScrollConfiguration(
    behavior: ScrollConfiguration.of(context)
        .copyWith(dragDevices: PointerDeviceKind.values.toSet()),
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: padding,
      child: Row(spacing: spacing, children: children),
    ),
  );
}

/// Plots chosen together with one tap; [plotIds] holds only plots on offer.
class PlotShortcut {
  const PlotShortcut({
    required this.label,
    required this.plotIds,
    this.color,
    this.icon,
    this.tooltip,
  });

  final String label;
  final Set<String> plotIds;
  final Color? color;
  final IconData? icon;
  final String? tooltip;
}

/// Tapping a group chooses all its plots, tapping it again takes them out.
class PlotShortcuts extends StatelessWidget {
  const PlotShortcuts({
    required this.shortcuts,
    required this.chosen,
    required this.onChanged,
    this.leading = const [],
    super.key,
  });

  /// Other controls at the start of the row.
  final List<Widget> leading;
  final List<PlotShortcut> shortcuts;
  final Set<String> chosen;
  final void Function(Set<String> plotIds, {required bool on}) onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SwipeRow(
      children: [
        ...leading,
        for (final s in shortcuts)
          FilterChip(
            avatar: s.icon != null
                ? Icon(s.icon, size: 18)
                : CircleAvatar(backgroundColor: s.color, radius: 6),
            label: Text(s.label),
            tooltip: s.tooltip ?? l10n.plotGroupsHint,
            selected: chosen.containsAll(s.plotIds),
            onSelected: (on) => onChanged(s.plotIds, on: on),
          ),
      ],
    );
  }
}

/// The plots on the map; tapping one reports it. Starts with [fit] in view, or where
/// [camera] was when the map was left for the list.
class PlotChoiceMap extends StatefulWidget {
  const PlotChoiceMap({
    required this.plots,
    required this.layers,
    required this.onToggle,
    this.fit,
    this.camera,
    this.onCamera,
    this.overlays = const [],
    this.fertiliserAreas = false,
    super.key,
  });

  final List<PlotInfo> plots;
  final List<Widget> Function(LayerHitNotifier<String> hits) layers;
  final ValueChanged<String> onToggle;

  /// Plots to begin with; all of [plots] if null or empty.
  final List<PlotInfo>? fit;
  final MapCamera? camera;
  final ValueChanged<MapCamera>? onCamera;
  final List<Widget> overlays;
  final bool fertiliserAreas;

  @override
  State<PlotChoiceMap> createState() => _PlotChoiceMapState();
}

class _PlotChoiceMapState extends State<PlotChoiceMap> {
  final _controller = MapController();
  final _hits = LayerHitNotifier<String>(null);

  @override
  void dispose() {
    _hits.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fit = widget.fit ?? const <PlotInfo>[];
    return BaseMap(
      controller: _controller,
      fertiliserAreas: widget.fertiliserAreas,
      initialFit: fitPlots(fit.isEmpty ? widget.plots : fit),
      onMapReady: () {
        final camera = widget.camera;
        if (camera != null) _controller.move(camera.center, camera.zoom);
      },
      onPositionChanged: (camera, _) => widget.onCamera?.call(camera),
      overlays: widget.overlays,
      layers: [
        GestureDetector(
          onTap: () {
            final id = _hits.value?.hitValues.firstOrNull;
            if (id != null) widget.onToggle(id);
          },
          child: Stack(children: widget.layers(_hits)),
        ),
      ],
    );
  }
}
