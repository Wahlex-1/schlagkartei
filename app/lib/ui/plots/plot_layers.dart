import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../map/label_placement.dart';
import '../../map/place_names.dart';
import '../../plots/geometry.dart';
import '../../plots/plot.dart';

const whiteVarietyColor = Color(0xFFC6D63F);
const redVarietyColor = Color(0xFF9B3D74);
const _vineyard = Color(0xFF6E9E2E);
const _arable = Color(0xFFD9A441);
const _review = Color(0xFFFF6D00);
const _fallow = Color(0xFF8D6E63);

Color plotColor(PlotInfo plot) => switch (plot.kind) {
  _ when plot.status == PlotStatus.cleared => _fallow,
  PlotKind.arable => _arable,
  PlotKind.vineyard when plot.varietyIsRed == true => redVarietyColor,
  PlotKind.vineyard when plot.varietyName != null => whiteVarietyColor,
  PlotKind.vineyard => _vineyard,
};

Polygon<T> _polygon<T extends Object>(
  PolygonRings rings, {
  required Color color,
  required Color border,
  required double width,
  T? hitValue,
  bool dashed = false,
  double fillOpacity = 0.35,
}) => Polygon<T>(
  points: rings.outer,
  holePointsList: rings.holes,
  color: color.withValues(alpha: fillOpacity),
  borderColor: border,
  borderStrokeWidth: width,
  pattern: dashed ? StrokePattern.dashed(segments: const [8, 5]) : const StrokePattern.solid(),
  hitValue: hitValue,
);

/// Plots as coloured areas; tapping one reports its id via [hits].
/// [colorOf] replaces the colour of the variety, e.g. by progress.
List<Widget> plotLayers(
  List<PlotInfo> plots, {
  LayerHitNotifier<String>? hits,
  String? selectedId,
  bool showParcels = false,
  bool showLabels = true,
  Color Function(PlotInfo plot)? colorOf,
}) {
  final color = colorOf ?? plotColor;
  final polygons = <Polygon<String>>[
    for (final plot in plots)
      for (final rings in plot.polygons)
        _polygon(
          rings,
          color: color(plot),
          border: plot.id == selectedId
              ? Colors.white
              : plot.needsReview && colorOf == null
              ? _review
              : color(plot),
          width: plot.id == selectedId ? 4 : 2,
          // Fallow plots keep a dashed edge in every view, also when picking (ADR-054).
          dashed: plot.needsReview && colorOf == null || plot.status == PlotStatus.cleared,
          hitValue: plot.id,
        ),
  ];
  final parcels = <Polygon<String>>[
    if (showParcels)
      for (final plot in plots)
        for (final parcel in plot.parcels)
          for (final rings in parcel.polygons)
            _polygon(
              rings,
              color: Colors.transparent,
              border: Colors.white70,
              width: 1,
              fillOpacity: 0,
            ),
  ];
  return [
    PolygonLayer<String>(polygons: polygons, hitNotifier: hits, simplificationTolerance: 0.3),
    if (parcels.isNotEmpty) IgnorePointer(child: PolygonLayer<String>(polygons: parcels)),
    if (showLabels) _PlotLabels(plots, showParcels: showParcels),
  ];
}

/// Parcels of one plot at Flurstücksebene, each with its number.
List<Widget> parcelLayers(PlotInfo plot) => [
  PolygonLayer(
    polygons: [
      for (final rings in plot.polygons)
        _polygon<Object>(rings, color: plotColor(plot), border: plotColor(plot), width: 3),
      for (final parcel in plot.parcels)
        for (final rings in parcel.polygons)
          _polygon<Object>(
            rings,
            color: Colors.transparent,
            border: Colors.white,
            width: 1.5,
            fillOpacity: 0,
          ),
    ],
  ),
  MarkerLayer(
    markers: [
      for (final parcel in plot.parcels)
        if (labelPoint(parcel.polygons) case final LatLng point)
          Marker(
            point: point,
            width: 120,
            height: 24,
            child: Center(child: OutlinedLabel(parcel.parcelNumber, fontSize: 13)),
          ),
    ],
  ),
];

const _labelsFromZoom = 15.0;
const _parcelLabelsFromZoom = 17.0;

class _PlotLabels extends StatelessWidget {
  const _PlotLabels(this.plots, {required this.showParcels});

  final List<PlotInfo> plots;
  final bool showParcels;

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    if (camera.zoom < _labelsFromZoom) return const SizedBox.shrink();
    final visible = camera.visibleBounds;
    // Zoomed in far with parcels shown, parcel numbers replace the plot names.
    final parcelLabels = showParcels && camera.zoom >= _parcelLabelsFromZoom;
    // Larger plots first: where names would overlap, the larger one keeps its
    // name and the smaller one shows it again when zoomed in.
    final candidates = <LabelCandidate<int>>[];
    final labels = <(LatLng, String, double, double)>[];
    final base = DefaultTextStyle.of(context).style;
    void candidate(LatLng point, String text, double fontSize, double maxWidth) {
      final width = labelWidth(text, fontSize, base: base, max: maxWidth);
      final height = fontSize + 10;
      candidates.add(
        LabelCandidate(labels.length, camera.latLngToScreenOffset(point), Size(width, height)),
      );
      labels.add((point, text, fontSize, width));
    }

    final byArea = [...plots]..sort((a, b) => b.areaM2Calc.compareTo(a.areaM2Calc));
    for (final plot in byArea) {
      final point = labelPoint(plot.polygons);
      if (point == null || !visible.contains(point)) continue;
      if (!parcelLabels) {
        candidate(point, plot.name, 13, 180);
        continue;
      }
      for (final parcel in plot.parcels) {
        final parcelPoint = labelPoint(parcel.polygons);
        if (parcelPoint == null) continue;
        candidate(parcelPoint, parcel.parcelNumber, 12, 120);
      }
    }
    final shown = placeLabels(candidates);
    final markers = [
      for (final (i, (point, text, fontSize, width)) in labels.indexed)
        if (shown.contains(i))
          Marker(
            point: point,
            width: width,
            height: fontSize + 11,
            child: Center(child: OutlinedLabel(text, fontSize: fontSize)),
          ),
    ];
    return IgnorePointer(child: MarkerLayer(markers: markers));
  }
}

/// Camera fit for [plots], or null if they have no geometry.
CameraFit? fitPlots(Iterable<PlotInfo> plots, {double padding = 40}) {
  final bounds = boundsOf(plots.expand((p) => p.polygons));
  if (bounds == null) return null;
  return CameraFit.bounds(
    bounds: LatLngBounds(bounds.$1, bounds.$2),
    padding: EdgeInsets.all(padding),
    maxZoom: 18,
  );
}
