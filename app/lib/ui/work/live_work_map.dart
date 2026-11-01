import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../auth/auth_controller.dart';
import '../../core/time.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../map/base_map.dart';
import '../../plots/geometry.dart';
import '../../plots/plot.dart';
import '../../tasks/task.dart';
import '../../work/gps_assignment.dart';
import '../../work/gps_live.dart';
import '../../work/live_work.dart';
import '../../work/work_master.dart';
import '../messages.dart';
import '../plots/plot_layers.dart';
import 'live_work_banner.dart';

/// Raw points of the running GPS work (ADR-035).
final liveTrackProvider = StreamProvider.autoDispose.family<List<TrackPoint>, String>((ref, id) {
  final tracks = ref.watch(servicesProvider)?.tracks;
  return tracks?.watch(id) ?? Stream.value(const []);
});

final gpsParamsProvider = FutureProvider.autoDispose<GpsParams>((ref) async {
  final db = ref.watch(servicesProvider)?.db;
  return db == null ? const GpsParams() : loadGpsParams(db);
});

const _current = Color(0xFF1E88E5);
const _taskPlot = Color(0xFFFFB300);

/// The running live work on the map (ADR-036): with GPS the plots are
/// recognised and the position is shown; without, the person taps the plot.
class LiveWorkMap extends ConsumerStatefulWidget {
  const LiveWorkMap({
    required this.work,
    required this.type,
    required this.plots,
    required this.task,
    required this.onSwitch,
    required this.onPause,
    required this.onResume,
    required this.onFinish,
    required this.onList,
    super.key,
  });

  final LiveWork work;
  final WorkTypeInfo? type;
  final List<PlotInfo> plots;
  final TaskInfo? task;

  /// Without GPS: work on [plotId] from now on; null is on the way.
  final ValueChanged<String?> onSwitch;
  final VoidCallback onPause;
  final VoidCallback onResume;
  final VoidCallback onFinish;

  /// Choosing from a list, e.g. when the plot is hard to hit on the map.
  final VoidCallback onList;

  @override
  ConsumerState<LiveWorkMap> createState() => _LiveWorkMapState();
}

class _LiveWorkMapState extends ConsumerState<LiveWorkMap> {
  final _controller = MapController();
  final _hits = LayerHitNotifier<String>(null);
  var _ready = false;

  /// GPS: the map follows the position until the person moves it.
  var _follow = true;

  @override
  void dispose() {
    _controller.dispose();
    _hits.dispose();
    super.dispose();
  }

  void _tapped() {
    final id = _hits.value?.hitValues.firstOrNull;
    if (id == null) return;
    final l10n = AppLocalizations.of(context);
    final name = widget.plots.where((p) => p.id == id).firstOrNull?.name ?? l10n.sprayUnknown;
    if (widget.work.gps) {
      showSnack(context, name);
      return;
    }
    if (widget.work.running && widget.work.current?.plotId == id) return;
    widget.onSwitch(id);
    showSnack(context, l10n.liveNowOn(name));
  }

  void _centerOn(TrackPoint p) {
    if (!_ready) return;
    _controller.move(LatLng(p.lat, p.lon), math.max(_controller.camera.zoom, 16));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);
    final work = widget.work;
    final byId = {for (final p in widget.plots) p.id: p};

    final points = work.gps
        ? ref.watch(liveTrackProvider(work.sessionId)).value ?? const <TrackPoint>[]
        : const <TrackPoint>[];
    final params = ref.watch(gpsParamsProvider).value ?? const GpsParams();
    if (work.gps) {
      ref.listen(liveTrackProvider(work.sessionId), (_, next) {
        final last = next.value?.lastOrNull;
        if (_follow && last != null) _centerOn(last);
      });
    }
    final gps = work.gps
        ? gpsState(
            work: work,
            points: points,
            index: plotIndex(widget.plots, params),
            params: params,
            now: AppTime.nowUtc(),
          )
        : null;

    final current = <String>{
      if (work.running)
        if (gps != null) ...gps.activePlots else ?work.current?.plotId,
    };
    final worked = <String>{
      if (gps != null)
        for (final v in gps.visits) v.plotId
      else
        for (final p in work.parts) ?p.plotId,
    };
    final taskPlots = {...?widget.task?.plotIds};
    final last = gps?.last;
    final weak = last == null || last.accuracyM > params.maxAccuracyM;
    final names = [for (final id in current) byId[id]?.name ?? l10n.sprayUnknown]..sort();
    final countsArea = widget.type?.countsArea ?? true;

    final status = !work.running
        ? l10n.livePaused
        : names.isNotEmpty
        ? names.join(', ')
        : work.gps
        ? l10n.gpsNoPlotNow
        : countsArea
        ? l10n.liveTapPlot
        : l10n.workNoPlot;

    Iterable<Polygon<Object>> outline(String id, {required Color color, required double width}) => [
      for (final rings in byId[id]?.polygons ?? const <PolygonRings>[])
        Polygon<Object>(
          points: rings.outer,
          holePointsList: rings.holes,
          color: current.contains(id) ? _current.withValues(alpha: 0.45) : Colors.transparent,
          borderColor: color,
          borderStrokeWidth: width,
        ),
    ];

    final fit = fitPlots(
      taskPlots.isNotEmpty ? [for (final id in taskPlots) ?byId[id]] : widget.plots,
    );

    return BaseMap(
      controller: _controller,
      initialFit: fit,
      onMapReady: () {
        _ready = true;
        if (last != null) _centerOn(last);
      },
      onPositionChanged: (_, hasGesture) {
        if (hasGesture && _follow) setState(() => _follow = false);
      },
      layers: [
        GestureDetector(
          onTap: _tapped,
          child: Stack(
            children: [
              ...plotLayers(widget.plots, hits: _hits),
              IgnorePointer(
                child: PolygonLayer<Object>(
                  polygons: [
                    for (final id in taskPlots.difference(current).difference(worked))
                      ...outline(id, color: _taskPlot, width: 3),
                    for (final id in worked.difference(current))
                      ...outline(id, color: Colors.white, width: 3),
                    for (final id in current) ...outline(id, color: _current, width: 5),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (last != null) ...[
          CircleLayer(
            circles: [
              CircleMarker(
                point: LatLng(last.lat, last.lon),
                radius: last.accuracyM,
                useRadiusInMeter: true,
                color: _current.withValues(alpha: 0.15),
                borderColor: _current.withValues(alpha: 0.5),
                borderStrokeWidth: 1,
              ),
            ],
          ),
          MarkerLayer(
            markers: [
              Marker(
                point: LatLng(last.lat, last.lon),
                width: 22,
                height: 22,
                child: Container(
                  decoration: BoxDecoration(
                    color: _current,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
      overlays: [
        Align(
          alignment: Alignment.topCenter,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 64, 0),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  children: [
                    Icon(
                      !work.running
                          ? Icons.pause_circle
                          : work.gps
                          ? (weak ? Icons.gps_not_fixed : Icons.gps_fixed)
                          : Icons.touch_app,
                      color: work.gps && weak && work.running
                          ? theme.colorScheme.error
                          : theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(status, style: theme.textTheme.titleMedium),
                          if (work.gps)
                            Text(
                              last == null
                                  ? l10n.gpsWaiting
                                  : l10n.gpsStatus(
                                      points.length,
                                      last.accuracyM.round(),
                                      AppTime.formatTime(last.ts, locale),
                                    ),
                              style: theme.textTheme.bodySmall,
                            ),
                        ],
                      ),
                    ),
                    LiveElapsed(work: work, style: theme.textTheme.titleLarge),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (work.gps && last != null && !_follow)
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: FloatingActionButton.small(
                heroTag: null,
                tooltip: l10n.liveCenterMe,
                onPressed: () {
                  setState(() => _follow = true);
                  _centerOn(last);
                },
                child: const Icon(Icons.my_location),
              ),
            ),
          ),
        Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 36),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (work.running)
                      OutlinedButton.icon(
                        icon: const Icon(Icons.pause),
                        label: Text(l10n.livePause),
                        onPressed: widget.onPause,
                      )
                    else
                      FilledButton.icon(
                        icon: const Icon(Icons.play_arrow),
                        label: Text(l10n.liveResume),
                        onPressed: widget.onResume,
                      ),
                    if (!work.gps) ...[
                      OutlinedButton.icon(
                        icon: const Icon(Icons.list),
                        label: Text(l10n.liveList),
                        onPressed: widget.onList,
                      ),
                      if (work.running && work.current?.plotId != null)
                        OutlinedButton.icon(
                          icon: Icon(countsArea ? Icons.directions_car : Icons.do_not_disturb_on),
                          label: Text(countsArea ? l10n.liveOnTheWay : l10n.workNoPlot),
                          onPressed: () => widget.onSwitch(null),
                        ),
                    ],
                    // Something seen on the way; the plot worked on is preselected (ADR-038).
                    OutlinedButton.icon(
                      icon: const Icon(Icons.add_alert),
                      label: Text(l10n.liveAlert),
                      onPressed: () => context.push(
                        Uri(
                          path: '/alerts/new',
                          queryParameters: {'plot': ?current.firstOrNull},
                        ).toString(),
                      ),
                    ),
                    FilledButton.tonalIcon(
                      icon: const Icon(Icons.stop),
                      label: Text(l10n.liveFinish),
                      onPressed: widget.onFinish,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
