import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../api/api_exception.dart';
import '../../api/plot_admin_api.dart';
import '../../auth/auth_controller.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../map/base_map.dart';
import '../../map/cased_polygons.dart';
import '../../plots/geometry.dart';
import '../../plots/plot.dart';
import '../messages.dart';
import '../widgets/app_page.dart';
import 'plot_layers.dart';
import 'plots_screen.dart';

/// Cadastral outlines are loaded from this zoom on (the API limits the box size).
const _parcelsFromZoom = 15.5;

/// Corrects the outline of a plot, e.g. to the part of a parcel it really covers.
/// Online only, for `admin` (CLAUDE.md rule 4).
class OutlineEditorScreen extends ConsumerStatefulWidget {
  const OutlineEditorScreen({required this.plotId, super.key});

  final String plotId;

  @override
  ConsumerState<OutlineEditorScreen> createState() => _OutlineEditorScreenState();
}

class _OutlineEditorScreenState extends ConsumerState<OutlineEditorScreen> {
  final _controller = MapController();
  final _mapKey = GlobalKey();
  PlotInfo? _plot;
  late List<PolygonRings> _polygons;

  /// Points of a newly drawn outline; null while editing the existing one.
  List<LatLng>? _drawing;
  List<CadastralParcel> _cadastre = const [];
  Timer? _cadastreDebounce;
  var _saving = false;

  @override
  void initState() {
    super.initState();
    _plot = ref.read(plotsProvider).value?.where((p) => p.id == widget.plotId).firstOrNull;
    _polygons = [
      for (final p in _plot?.polygons ?? const <PolygonRings>[])
        PolygonRings([...p.outer.take(p.outer.length - 1)], p.holes),
    ];
  }

  @override
  void dispose() {
    _cadastreDebounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  PlotAdminApi? get _api => ref.read(servicesProvider)?.plotAdmin;

  void _loadCadastreSoon(MapCamera camera) {
    _cadastreDebounce?.cancel();
    if (camera.zoom < _parcelsFromZoom) return;
    _cadastreDebounce = Timer(const Duration(milliseconds: 400), () async {
      final b = camera.visibleBounds;
      try {
        final parcels = await _api?.parcelsIn((b.west, b.south, b.east, b.north));
        if (mounted && parcels != null) setState(() => _cadastre = parcels);
      } on Object {
        // Outlines are only a drawing aid; the editor works without them.
      }
    });
  }

  LatLng? _toLatLng(Offset global) {
    final box = _mapKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return null;
    return _controller.camera.screenOffsetToLatLng(box.globalToLocal(global));
  }

  void _move(int polygon, int index, Offset global) {
    final point = _toLatLng(global);
    if (point == null) return;
    setState(() => _polygons[polygon].outer[index] = point);
  }

  void _insert(int polygon, int index, LatLng point) =>
      setState(() => _polygons[polygon].outer.insert(index, point));

  void _remove(int polygon, int index) {
    final ring = _polygons[polygon].outer;
    if (ring.length <= 3) {
      showSnack(context, AppLocalizations.of(context).outlineTooFewPoints);
      return;
    }
    setState(() => ring.removeAt(index));
  }

  Future<void> _save({bool reset = false}) async {
    final l10n = AppLocalizations.of(context);
    final plot = _plot;
    final api = _api;
    if (plot == null || api == null) return;
    final drawing = _drawing;
    if (drawing != null && drawing.length < 3) {
      showSnack(context, l10n.outlineTooFewPoints);
      return;
    }
    final polygons = drawing != null ? [PolygonRings(drawing)] : _polygons;
    setState(() => _saving = true);
    try {
      await api.setGeometry(plot.id, plot.version, reset ? null : toGeoJson(polygons));
      final services = ref.read(servicesProvider);
      await services?.plots.refresh();
      await services?.scheduler?.runNow();
      if (mounted) context.pop(true);
    } on ApiException catch (e) {
      if (mounted) {
        showSnack(
          context,
          e.code == 'version_conflict' ? l10n.versionConflict : errorText(l10n, e),
        );
      }
    } on Object catch (e) {
      if (mounted) showSnack(context, errorText(l10n, e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final plot = _plot;
    if (plot == null) {
      return Scaffold(
        appBar: PageBar(),
        body: Center(child: Text(l10n.plotsEmpty)),
      );
    }
    final drawing = _drawing;
    return Scaffold(
      appBar: PageBar(
        fullWidth: true,
        title: Text('${l10n.outlineTitle}: ${plot.name}'),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => _save(reset: true),
            child: Text(l10n.outlineReset),
          ),
          SaveAction(label: l10n.save, onPressed: _saving ? null : _save),
        ],
      ),
      body: Column(
        children: [
          Material(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: ListTile(
              dense: true,
              leading: Icon(drawing == null ? Icons.open_with : Icons.draw_outlined),
              title: Text(drawing == null ? l10n.outlineHelpEdit : l10n.outlineHelpDraw),
              trailing: Wrap(
                spacing: 8,
                children: [
                  if (drawing != null && drawing.isNotEmpty)
                    IconButton(
                      tooltip: l10n.outlineUndo,
                      icon: const Icon(Icons.undo),
                      onPressed: () => setState(drawing.removeLast),
                    ),
                  FilterChip(
                    label: Text(l10n.outlineDraw),
                    selected: drawing != null,
                    onSelected: (v) => setState(() => _drawing = v ? [] : null),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: KeyedSubtree(
              key: _mapKey,
              child: BaseMap(
                controller: _controller,
                initialFit: fitPlots([plot], padding: 48),
                onTap: drawing == null ? null : (_, point) => setState(() => drawing.add(point)),
                onPositionChanged: (camera, _) => _loadCadastreSoon(camera),
                onMapReady: () => _loadCadastreSoon(_controller.camera),
                layers: [
                  IgnorePointer(
                    child: CasedPolygonLayer<Object>(
                      polygons: [
                        for (final c in _cadastre)
                          for (final rings in c.polygons)
                            Polygon<Object>(
                              points: rings.outer,
                              holePointsList: rings.holes,
                              borderColor: Colors.white70,
                              borderStrokeWidth: 1,
                            ),
                      ],
                    ),
                  ),
                  IgnorePointer(
                    child: CasedPolygonLayer<Object>(
                      polygons: [
                        for (final rings in drawing == null ? _polygons : [PolygonRings(drawing)])
                          if (rings.outer.length >= 2)
                            Polygon<Object>(
                              points: rings.outer,
                              holePointsList: rings.holes,
                              color: plotColor(plot).withValues(alpha: 0.3),
                              borderColor: Colors.orangeAccent,
                              borderStrokeWidth: 3,
                            ),
                      ],
                    ),
                  ),
                  if (drawing == null) ..._vertexLayers() else _drawnPoints(drawing),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _drawnPoints(List<LatLng> points) => MarkerLayer(
    markers: [
      for (final p in points)
        Marker(point: p, width: 14, height: 14, child: const _Handle(small: true)),
    ],
  );

  List<Widget> _vertexLayers() {
    final vertices = <Marker>[];
    final midpoints = <Marker>[];
    for (var pi = 0; pi < _polygons.length; pi++) {
      final ring = _polygons[pi].outer;
      for (var i = 0; i < ring.length; i++) {
        final polygon = pi;
        final index = i;
        vertices.add(
          Marker(
            point: ring[i],
            width: 28,
            height: 28,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanUpdate: (d) => _move(polygon, index, d.globalPosition),
              onLongPress: () => _remove(polygon, index),
              child: const _Handle(),
            ),
          ),
        );
        final next = ring[(i + 1) % ring.length];
        final middle = LatLng(
          (ring[i].latitude + next.latitude) / 2,
          (ring[i].longitude + next.longitude) / 2,
        );
        midpoints.add(
          Marker(
            point: middle,
            width: 22,
            height: 22,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _insert(polygon, index + 1, middle),
              child: const _Handle(small: true),
            ),
          ),
        );
      }
    }
    return [MarkerLayer(markers: midpoints), MarkerLayer(markers: vertices)];
  }
}

class _Handle extends StatelessWidget {
  const _Handle({this.small = false});

  final bool small;

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      width: small ? 10 : 16,
      height: small ? 10 : 16,
      decoration: BoxDecoration(
        color: small ? Colors.white70 : Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.orange.shade800, width: small ? 1.5 : 3),
      ),
    ),
  );
}
