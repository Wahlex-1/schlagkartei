import 'dart:convert';

import 'package:latlong2/latlong.dart';

/// One polygon of a GeoJSON MultiPolygon: outer ring plus holes, in EPSG:4326.
class PolygonRings {
  const PolygonRings(this.outer, [this.holes = const []]);

  final List<LatLng> outer;
  final List<List<LatLng>> holes;
}

List<LatLng> _ring(List<dynamic> coordinates) => [
  for (final c in coordinates)
    LatLng(((c as List<dynamic>)[1] as num).toDouble(), (c[0] as num).toDouble()),
];

/// Polygons of a GeoJSON Polygon or MultiPolygon (as map or JSON text).
List<PolygonRings> parsePolygons(Object? geojson) {
  final map = geojson is String ? jsonDecode(geojson) : geojson;
  if (map is! Map<String, dynamic>) return const [];
  final coordinates = map['coordinates'] as List<dynamic>;
  final polygons = switch (map['type']) {
    'Polygon' => [coordinates],
    'MultiPolygon' => coordinates,
    _ => const <dynamic>[],
  };
  return [
    for (final p in polygons)
      PolygonRings(_ring((p as List<dynamic>).first as List<dynamic>), [
        for (final hole in p.skip(1)) _ring(hole as List<dynamic>),
      ]),
  ];
}

/// GeoJSON MultiPolygon of [polygons], rings closed.
Map<String, Object> toGeoJson(List<PolygonRings> polygons) {
  List<List<double>> ring(List<LatLng> points) => [
    for (final p in [...points, if (points.first != points.last) points.first])
      [p.longitude, p.latitude],
  ];
  return {
    'type': 'MultiPolygon',
    'coordinates': [
      for (final p in polygons) [ring(p.outer), for (final h in p.holes) ring(h)],
    ],
  };
}

/// Bounding box as (south-west, north-east), or null without points.
(LatLng, LatLng)? boundsOf(Iterable<PolygonRings> polygons) {
  double? south, west, north, east;
  for (final p in polygons) {
    for (final point in p.outer) {
      south = south == null || point.latitude < south ? point.latitude : south;
      north = north == null || point.latitude > north ? point.latitude : north;
      west = west == null || point.longitude < west ? point.longitude : west;
      east = east == null || point.longitude > east ? point.longitude : east;
    }
  }
  if (south == null) return null;
  return (LatLng(south, west!), LatLng(north!, east!));
}

/// Centre of the largest polygon's bounding box, for labels.
LatLng? labelPoint(List<PolygonRings> polygons) {
  if (polygons.isEmpty) return null;
  final largest = polygons.reduce((a, b) => a.outer.length >= b.outer.length ? a : b);
  final bounds = boundsOf([largest])!;
  return LatLng(
    (bounds.$1.latitude + bounds.$2.latitude) / 2,
    (bounds.$1.longitude + bounds.$2.longitude) / 2,
  );
}
