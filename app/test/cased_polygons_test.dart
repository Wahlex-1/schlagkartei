import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:schlagkartei/land/land.dart';
import 'package:schlagkartei/map/cased_polygons.dart';
import 'package:schlagkartei/ui/land/land_texts.dart';
import 'package:schlagkartei/ui/plots/plot_layers.dart';

double _contrast(Color a, Color b) {
  final (x, y) = (a.computeLuminance(), b.computeLuminance());
  return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
}

void main() {
  test('every plot colour stands out on the pale map and on the aerial image', () {
    // Ground of basemap.de and typical tones of the aerial image.
    const grounds = [Color(0xFFFEFDEB), Color(0xFFDFF0B5), Color(0xFF4A5240), Color(0xFF8A7B69)];
    for (final color in [
      for (final s in ParcelState.values) stateColor(s),
      whiteVarietyColor,
      redVarietyColor,
      const Color(0xFF6E9E2E),
      const Color(0xFFD9A441),
      const Color(0xFF8D6E63),
      const Color(0xFF5F6368),
      const Color(0xFFFFC400),
      const Color(0xFF34A853),
      Colors.white,
      Colors.grey,
    ]) {
      for (final ground in grounds) {
        final best = math.max(_contrast(color, ground), _contrast(casingFor(color), ground));
        expect(best, greaterThan(2.5), reason: '$color on $ground');
      }
    }
  });

  test('only edges get a counter-edge, wider than the line and without fill', () {
    const points = [LatLng(49, 8), LatLng(49, 8.1), LatLng(49.1, 8.1)];
    final casings = casingsOf([
      Polygon<Object>(
        points: points,
        color: Colors.red,
        borderColor: Colors.white,
        borderStrokeWidth: 2,
        hitValue: 'p',
      ),
      Polygon<Object>(points: points, color: Colors.red),
    ]);
    expect(casings, hasLength(1));
    expect(casings.single.borderStrokeWidth, 5);
    expect((casings.single.color, casings.single.hitValue), (null, null));
  });
}
