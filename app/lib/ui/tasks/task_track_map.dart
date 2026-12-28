import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/auth_controller.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../map/base_map.dart';
import '../../map/cased_polygons.dart';
import '../../plots/plot.dart';
import '../../work/task_tracks.dart';
import '../plots/plot_layers.dart';
import '../work/task_track_layers.dart';

/// All track lines of an open task and who is working on it right now, also
/// outside running work and in the web (ADR-087). Updated every 10 s.
class TaskTrackMap extends ConsumerStatefulWidget {
  const TaskTrackMap({
    required this.taskId,
    required this.plots,
    required this.taskPlotIds,
    super.key,
  });

  final String taskId;
  final List<PlotInfo> plots;
  final List<String> taskPlotIds;

  @override
  ConsumerState<TaskTrackMap> createState() => _TaskTrackMapState();
}

class _TaskTrackMapState extends ConsumerState<TaskTrackMap> {
  final _controller = MapController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final lines = ref.watch(taskTracksProvider(widget.taskId)).value ?? const <TaskTrackLine>[];
    final me = ref.watch(currentUserProvider)?.id;
    final byId = {for (final p in widget.plots) p.id: p};
    final taskPlots = [for (final id in widget.taskPlotIds) ?byId[id]];
    final now = {
      for (final l in lines)
        if (l.live && l.name.isNotEmpty) l.name,
    }.toList()..sort();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
          child: Text(
            lines.isEmpty
                ? l10n.taskTracksNone
                : now.isEmpty
                ? l10n.taskTracksCount(lines.length)
                : l10n.taskTracksNow(now.join(', ')),
            style: theme.textTheme.bodySmall,
          ),
        ),
        SizedBox(
          height: 380,
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12)),
            child: BaseMap(
              controller: _controller,
              initialFit: fitPlots(taskPlots.isNotEmpty ? taskPlots : widget.plots, padding: 32),
              layers: [
                ...plotLayers(widget.plots),
                IgnorePointer(
                  child: CasedPolygonLayer<Object>(
                    polygons: [
                      for (final plot in taskPlots)
                        for (final rings in plot.polygons)
                          Polygon<Object>(
                            points: rings.outer,
                            holePointsList: rings.holes,
                            borderColor: Colors.white,
                            borderStrokeWidth: 3,
                          ),
                    ],
                  ),
                ),
                ...taskTrackLayers(lines: lines, own: const [], me: me, ownSessionId: null),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
