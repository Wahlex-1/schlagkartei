import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../work/gps_assignment.dart';

const positionColor = Color(0xFF1E88E5);

/// The own position as on Apple's maps: a blue dot in a circle as large as
/// the position is uncertain.
List<Widget> positionLayers(TrackPoint p) => [
  CircleLayer(
    circles: [
      CircleMarker(
        point: LatLng(p.lat, p.lon),
        radius: p.accuracyM,
        useRadiusInMeter: true,
        color: positionColor.withValues(alpha: 0.15),
        borderColor: positionColor.withValues(alpha: 0.5),
        borderStrokeWidth: 1,
      ),
    ],
  ),
  MarkerLayer(
    markers: [
      Marker(
        point: LatLng(p.lat, p.lon),
        width: 22,
        height: 22,
        child: Container(
          decoration: BoxDecoration(
            color: positionColor,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
          ),
        ),
      ),
    ],
  ),
];
