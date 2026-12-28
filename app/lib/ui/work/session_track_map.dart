import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../auth/auth_controller.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../map/base_map.dart';
import '../../map/cased_polygons.dart';
import '../../plots/plot.dart';
import '../../work/gps_assignment.dart';
import '../messages.dart';
import '../plots/plot_layers.dart';

/// Raw points of a GPS entry from the server; admin, online (ADR-035).
final sessionTrackProvider = FutureProvider.autoDispose.family<List<TrackPoint>, String>((
  ref,
  id,
) async {
  final api = ref.watch(servicesProvider)?.api;
  if (api == null) return const [];
  return [
    for (final j in await api.get('/api/v1/admin/work-sessions/$id/track') as List<dynamic>)
      TrackPoint.fromJson(j as Map<String, dynamic>),
  ];
});

const _track = Color(0xFF1E88E5);

/// The GPS track of an entry over the plots, worked plots outlined in white.
class SessionTrackMap extends ConsumerStatefulWidget {
  const SessionTrackMap({
    required this.sessionId,
    required this.plots,
    required this.workedPlotIds,
    super.key,
  });

  final String sessionId;
  final List<PlotInfo> plots;
  final Set<String> workedPlotIds;

  @override
  ConsumerState<SessionTrackMap> createState() => _SessionTrackMapState();
}

class _SessionTrackMapState extends ConsumerState<SessionTrackMap> {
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
    final track = ref.watch(sessionTrackProvider(widget.sessionId));
    final points = track.value;
    if (points == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: track.hasError
            ? Text(errorText(l10n, track.error!))
            : const Center(child: CircularProgressIndicator()),
      );
    }
    if (points.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(l10n.workTrackGone, style: theme.textTheme.bodySmall),
      );
    }
    final line = [for (final p in points) LatLng(p.lat, p.lon)];
    final accuracy = points.map((p) => p.accuracyM).reduce((a, b) => a + b) / points.length;
    final worked = widget.plots.where((p) => widget.workedPlotIds.contains(p.id));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.workTrackPoints(points.length, accuracy.round()),
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 360,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: BaseMap(
              controller: _controller,
              initialFit: CameraFit.coordinates(
                coordinates: line,
                padding: const EdgeInsets.all(32),
                maxZoom: 18,
              ),
              layers: [
                ...plotLayers(widget.plots),
                IgnorePointer(
                  child: CasedPolygonLayer<Object>(
                    polygons: [
                      for (final plot in worked)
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
                PolylineLayer(
                  polylines: [Polyline(points: line, color: _track, strokeWidth: 3)],
                ),
                MarkerLayer(
                  markers: [
                    for (final (point, icon) in [
                      (line.first, Icons.play_circle),
                      (line.last, Icons.stop_circle),
                    ])
                      Marker(
                        point: point,
                        width: 28,
                        height: 28,
                        child: Icon(icon, color: _track, size: 28),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
