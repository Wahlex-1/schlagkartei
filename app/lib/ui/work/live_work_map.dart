import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../auth/auth_controller.dart';
import '../../core/time.dart';
import '../../core/units.dart';
import '../../farm/modules.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../map/base_map.dart';
import '../../map/cased_polygons.dart';
import '../../map/position_layer.dart';
import '../../plots/geometry.dart';
import '../../plots/plot.dart';
import '../../tasks/task.dart';
import '../../work/gps_assignment.dart';
import '../../work/gps_live.dart';
import '../../work/live_work.dart';
import '../../work/task_tracks.dart';
import '../../work/work_master.dart';
import '../messages.dart';
import '../plots/plot_layers.dart';
import '../products/products_screen.dart';
import '../spray/materials_view.dart';
import '../spray/spray_texts.dart';
import '../tasks/material_task.dart';
import '../tasks/task_materials_card.dart';
import '../tasks/task_texts.dart';
import '../widgets/glass.dart';
import 'live_work_banner.dart';
import 'task_track_layers.dart';

/// Raw points of the running GPS work (ADR-035).
final liveTrackProvider = StreamProvider.autoDispose.family<List<TrackPoint>, String>((ref, id) {
  final tracks = ref.watch(servicesProvider)?.tracks;
  return tracks?.watch(id) ?? Stream.value(const []);
});

final gpsParamsProvider = FutureProvider.autoDispose<GpsParams>((ref) async {
  final db = ref.watch(servicesProvider)?.db;
  return db == null ? const GpsParams() : loadGpsParams(db);
});

/// Progress of the plots while working, instead of the variety colours:
/// not started grey, in progress yellow, done green. The grey is dark enough to
/// stand out on the aerial photo.
const _open = Color(0xFF5F6368);
const _started = Color(0xFFFFC400);
const _done = Color(0xFF34A853);

/// Plots outside the task: blocked, not to be worked in it (ADR-086).
const _blocked = Color(0xFFD92D20);

/// A full red in light and dark alike, so "Finish" stands out with white text.
const _stop = Color(0xFFD92D20);

/// The running live work on the map (ADR-036): with GPS the plots are
/// recognised and the position is shown; without, the person taps the plot.
/// Ticking off only (ADR-047): a tap ticks the plot off or takes it back.
class LiveWorkMap extends ConsumerStatefulWidget {
  const LiveWorkMap({
    required this.work,
    required this.title,
    required this.type,
    required this.plots,
    required this.task,
    required this.onSwitch,
    required this.onPause,
    required this.onResume,
    required this.onFinish,
    required this.onList,
    required this.onBack,
    required this.onDiscard,
    this.onCrew,
    this.onToggle,
    super.key,
  });

  final LiveWork work;

  /// Name of the work type, shown under the status.
  final String title;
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

  /// Leaves the map; the work keeps running.
  final VoidCallback onBack;
  final VoidCallback onDiscard;

  /// Add or remove people while the work runs; null when this person leads no crew.
  final VoidCallback? onCrew;

  /// Ticking off only: ticks [plotId] off or takes it back.
  final ValueChanged<String>? onToggle;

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
    if (widget.work.check) {
      final ticked = widget.work.checked.containsKey(id);
      widget.onToggle?.call(id);
      showSnack(context, ticked ? l10n.checkOff(name) : l10n.checkOn(name));
      return;
    }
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
      if (work.running && !work.check)
        if (gps != null) ...gps.activePlots else ?work.current?.plotId,
    };
    final worked = <String>{
      if (work.check)
        ...work.checked.keys
      else if (gps != null)
        for (final v in gps.visits) v.plotId
      else
        for (final p in work.parts) ?p.plotId,
    };
    final taskPlots = {...?widget.task?.plotIds};
    final progress = widget.task == null
        ? null
        : ref.watch(taskProgressProvider)[widget.task!.id]?.plots;
    // Every plot outside the task is a blocked area, unless worked anyway.
    final blocked = taskPlots.isEmpty
        ? const <String>{}
        : {
            for (final p in widget.plots)
              if (!taskPlots.contains(p.id) && !current.contains(p.id) && !worked.contains(p.id))
                p.id,
          };
    Color colorOf(PlotInfo plot) {
      if (current.contains(plot.id)) return _started;
      if (worked.contains(plot.id)) return _done;
      if (blocked.contains(plot.id)) return _blocked;
      return switch (progress?[plot.id]) {
        PlotProgress.done => _done,
        PlotProgress.started => _started,
        _ => _open,
      };
    }

    // Hectares by colour: of the task's plots, or of all plots on the map.
    final hectares = {_done: 0.0, _started: 0.0, _open: 0.0};
    for (final plot in widget.plots) {
      final color = colorOf(plot);
      if (color == _blocked) continue;
      if (taskPlots.isEmpty || taskPlots.contains(plot.id) || color != _open) {
        hectares[color] = hectares[color]! + plotAreaM2(plot);
      }
    }

    final last = gps?.last;
    // Lines of the task: the own one while recording, the others' and the
    // saved ones from the server (ADR-087).
    final showTracks = ref.watch(showTracksProvider);
    final taskLines = widget.task == null || !showTracks
        ? const <TaskTrackLine>[]
        : ref.watch(taskTracksProvider(widget.task!.id)).value ?? const <TaskTrackLine>[];
    final me = ref.watch(currentUserProvider)?.id;
    final weak = last == null || last.accuracyM > params.maxAccuracyM;
    final names = [for (final id in current) byId[id]?.name ?? l10n.sprayUnknown]..sort();
    // What to spray or spread, by the plots worked on now (ADR-091, ADR-124).
    final task = widget.task == null
        ? null
        : ref.watch(materialTaskProvider(widget.task!.id)) ?? widget.task;
    final materials = task == null
        ? const <MaterialAmount>[]
        : taskAmounts(
            task,
            products: ref.watch(productsProvider).value ?? const [],
            fertilising: widget.type?.fertilising ?? false,
            l10n: l10n,
          );
    final share = (task?.treatment?.treatedSharePct ?? 100) / 100;
    String materialText(MaterialAmount m) {
      final perHa = '${materialAmountText(m.perHa, m.unit, l10n, locale)}/ha';
      final m2 = [for (final id in current) ?byId[id]].fold(0.0, (s, p) => s + plotAreaM2(p));
      final here = m.perHa * m2 * share / Units.m2PerHa;
      final amount = m2 == 0
          ? perHa
          : l10n.fertLiveLine(perHa, materialAmountText(here, m.unit, l10n, locale));
      return '${m.name} $amount';
    }

    final countsArea = widget.type?.countsArea ?? true;

    final status = work.check
        ? (work.checked.isEmpty ? l10n.checkTapPlot : l10n.checkCount(work.checked.length))
        : !work.running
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
      fertiliserAreas: widget.type?.fertilising ?? false,
      // The source notice sits above the buttons.
      attributionLift: 12 + 76 + (work.gps || work.check ? 0 : 48 + 10),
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
              ...plotLayers(widget.plots, hits: _hits, colorOf: colorOf),
              IgnorePointer(
                child: CasedPolygonLayer<Object>(
                  polygons: [
                    // Blocked areas get a dashed red edge, like a barrier tape.
                    for (final id in blocked)
                      for (final rings in byId[id]?.polygons ?? const <PolygonRings>[])
                        Polygon<Object>(
                          points: rings.outer,
                          holePointsList: rings.holes,
                          color: _blocked.withValues(alpha: 0.25),
                          borderColor: _blocked,
                          borderStrokeWidth: 3,
                          pattern: StrokePattern.dashed(segments: const [10, 6]),
                        ),
                    // The plots of the task stand out from the others.
                    for (final id in taskPlots.difference(current))
                      ...outline(id, color: Colors.white, width: 3),
                    for (final id in current) ...outline(id, color: _started, width: 5),
                  ],
                ),
              ),
            ],
          ),
        ),
        ...taskTrackLayers(
          lines: taskLines,
          own: work.gps && showTracks
              ? splitAtPauses(points, work.pauses(AppTime.nowUtc()))
              : const [],
          me: me,
          ownSessionId: work.sessionId,
        ),
        if (last != null) ...positionLayers(last),
      ],
      controls: [
        if (work.gps && last != null && !_follow)
          GlassButton(
            icon: Icons.my_location,
            tooltip: l10n.liveCenterMe,
            onPressed: () {
              setState(() => _follow = true);
              _centerOn(last);
            },
          ),
        MenuAnchor(
          menuChildren: [
            if (widget.onCrew case final onCrew?)
              MenuItemButton(
                leadingIcon: const Icon(Icons.group_add_outlined),
                onPressed: onCrew,
                child: Text(l10n.liveCrewChange),
              ),
            CheckboxMenuButton(
              value: showTracks,
              onChanged: (v) => ref.read(showTracksProvider.notifier).set(show: v ?? true),
              child: Text(l10n.liveShowTracks),
            ),
            MenuItemButton(
              leadingIcon: Icon(Icons.delete_outline, color: theme.colorScheme.error),
              onPressed: widget.onDiscard,
              child: Text(l10n.liveDiscard, style: TextStyle(color: theme.colorScheme.error)),
            ),
          ],
          builder: (context, controller, _) => GlassButton(
            icon: Icons.more_horiz,
            tooltip: MaterialLocalizations.of(context).showMenuTooltip,
            onPressed: () => controller.isOpen ? controller.close() : controller.open(),
          ),
        ),
      ],
      overlays: [
        Align(
          alignment: Alignment.topLeft,
          child: Padding(
            // Room on the right for the map's own buttons.
            padding: const EdgeInsets.fromLTRB(12, 12, 12 + GlassButton.size + 10, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GlassButton(
                  icon: Icons.arrow_back,
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  onPressed: widget.onBack,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Glass(
                    radius: 22,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Icon(
                                work.check
                                    ? Icons.checklist
                                    : !work.running
                                    ? Icons.pause_circle
                                    : work.gps
                                    ? (weak ? Icons.gps_not_fixed : Icons.gps_fixed)
                                    : Icons.touch_app,
                                color: work.gps && weak && work.running
                                    ? theme.colorScheme.error
                                    : theme.colorScheme.primary,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      status,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      [
                                        widget.title,
                                        if (work.gps)
                                          last == null
                                              ? l10n.gpsWaiting
                                              : l10n.gpsStatus(
                                                  points.length,
                                                  last.accuracyM.round(),
                                                  AppTime.formatTime(last.ts, locale),
                                                ),
                                        // People see that the study keeps their points (ADR-108).
                                        if (work.gps && params.study) l10n.gpsStudyRunning,
                                      ].join(' · '),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              // Ticking off has no times, so no clock either.
                              if (!work.check) ...[
                                const SizedBox(width: 8),
                                LiveElapsed(
                                  work: work,
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    fontFeatures: const [FontFeature.tabularFigures()],
                                  ),
                                ),
                              ],
                            ],
                          ),
                          if (task != null && materials.isNotEmpty)
                            _Materials(
                              lines: [for (final m in materials) materialText(m)],
                              onTap: () => showTaskMaterials(context, task),
                            ),
                          if (countsArea && hectares.values.any((m2) => m2 > 0))
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: _AreaProgress(
                                done: hectares[_done]!,
                                started: hectares[_started]!,
                                open: hectares[_open]!,
                              ),
                            ),
                          if (blocked.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Row(
                                children: [
                                  const Icon(Icons.block, size: 16, color: _blocked),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      l10n.liveBlockedLegend,
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!work.gps && !work.check) ...[
                    Row(
                      children: [
                        Expanded(
                          child: GlassAction(
                            compact: true,
                            icon: Icons.list,
                            label: l10n.liveList,
                            onPressed: widget.onList,
                          ),
                        ),
                        if (work.running && work.current?.plotId != null) ...[
                          const SizedBox(width: 10),
                          Expanded(
                            child: GlassAction(
                              compact: true,
                              icon: countsArea ? Icons.directions_car : Icons.do_not_disturb_on,
                              label: countsArea ? l10n.liveOnTheWay : l10n.workNoPlot,
                              onPressed: () => widget.onSwitch(null),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 10),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: work.check
                            ? GlassAction(
                                icon: Icons.list,
                                label: l10n.liveList,
                                onPressed: widget.onList,
                              )
                            : work.running
                            ? GlassAction(
                                icon: Icons.pause,
                                label: l10n.livePause,
                                onPressed: widget.onPause,
                              )
                            : GlassAction(
                                icon: Icons.play_arrow,
                                label: l10n.liveResume,
                                color: theme.colorScheme.primary,
                                onPressed: widget.onResume,
                              ),
                      ),
                      const SizedBox(width: 10),
                      // Something seen on the way; the plot worked on is preselected (ADR-038).
                      if ((ref.watch(farmModulesProvider).value ?? FarmModules.defaults)
                          .alerts) ...[
                        Expanded(
                          child: GlassAction(
                            icon: Icons.add_alert,
                            label: l10n.liveAlert,
                            onPressed: () => context.push(
                              Uri(
                                path: '/alerts/new',
                                queryParameters: {'plot': ?current.firstOrNull},
                              ).toString(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: work.check
                            ? GlassAction(
                                icon: Icons.check,
                                label: l10n.checkFinish,
                                color: _done,
                                onPressed: widget.onFinish,
                              )
                            : GlassAction(
                                icon: Icons.stop,
                                label: l10n.liveFinish,
                                color: _stop,
                                onPressed: widget.onFinish,
                              ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The first products under the status; all of them, with plots and fillings, after a
/// tap. The map must stay visible, so no more than two lines stand here.
class _Materials extends StatelessWidget {
  const _Materials({required this.lines, required this.onTap});

  static const _shown = 2;

  final List<String> lines;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final more = lines.length - _shown;
    return Semantics(
      button: true,
      hint: AppLocalizations.of(context).materialsTitle,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final line in lines.take(_shown))
                      Text(
                        line,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                      ),
                  ],
                ),
              ),
              if (more > 0) Text('+$more', style: theme.textTheme.bodyMedium),
              const Icon(Icons.expand_more),
            ],
          ),
        ),
      ),
    );
  }
}

/// Hectares done of all, as a bar in the colours of the plots.
class _AreaProgress extends StatelessWidget {
  const _AreaProgress({required this.done, required this.started, required this.open});

  final double done;
  final double started;
  final double open;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final total = done + started + open;
    // Whole square metres as flex, so small plots still get their share.
    Widget part(double m2, Color color) => Expanded(
      flex: math.max(1, m2.round()),
      child: ColoredBox(color: color),
    );
    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 8,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (done > 0) part(done, _done),
                  if (started > 0) part(started, _started),
                  if (open > 0) part(open, _open),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          l10n.liveProgress(
            Units.decimal(done / Units.m2PerHa, locale),
            Units.hectares(total, locale),
          ),
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            // Next to the bar, which should keep its length.
            fontSize: 12,
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
