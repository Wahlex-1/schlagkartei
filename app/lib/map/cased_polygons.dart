import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

/// How far the counter-edge shows on each side of the coloured line.
const _casing = 1.5;

/// The counter-edge for a line of [color]: dark around light colours, white around
/// dark ones. A light line then stands out on the pale map and a dark one on the
/// aerial image, so nothing has to know which background is shown (ADR-127).
Color casingFor(Color color) =>
    (color.computeLuminance() > 0.3 ? const Color(0xE6202124) : const Color(0xE6FFFFFF)).withValues(
      alpha: 0.9 * color.a,
    );

/// The counter-edges of [polygons]; all of them belong below all coloured lines, so
/// that neighbours do not cover each other.
List<Polygon<Object>> casingsOf(Iterable<Polygon<Object>> polygons) => [
  for (final p in polygons)
    if (p.borderStrokeWidth > 0 && p.borderColor.a > 0)
      Polygon<Object>(
        points: p.points,
        holePointsList: p.holePointsList,
        borderColor: casingFor(p.borderColor),
        borderStrokeWidth: p.borderStrokeWidth + 2 * _casing,
      ),
];

/// Areas on the map whose edge is visible on every background. Every map that draws
/// plots or parcels uses this instead of a bare [PolygonLayer].
class CasedPolygonLayer<T extends Object> extends StatelessWidget {
  const CasedPolygonLayer({
    required this.polygons,
    this.hitNotifier,
    this.simplificationTolerance = 0.3,
    super.key,
  });

  final List<Polygon<T>> polygons;
  final LayerHitNotifier<T>? hitNotifier;
  final double simplificationTolerance;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      IgnorePointer(
        child: PolygonLayer<Object>(
          polygons: casingsOf(polygons),
          simplificationTolerance: simplificationTolerance,
        ),
      ),
      PolygonLayer<T>(
        polygons: polygons,
        hitNotifier: hitNotifier,
        simplificationTolerance: simplificationTolerance,
      ),
    ],
  );
}
