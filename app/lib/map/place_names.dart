import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

/// Place name from GN250 (© GeoBasis-DE / BKG), bundled in `assets/place_names.json`
/// (created with `tool/fetch_place_names.py`), so it also works offline.
class PlaceName {
  const PlaceName(this.name, this.point, {required this.major});

  final String name;
  final LatLng point;

  /// Town or seat of an administrative unit: larger and shown from a smaller zoom.
  final bool major;
}

List<PlaceName> _places = const [];

/// Load once at start; the map works without names if the asset is missing.
Future<void> loadPlaceNames() async {
  try {
    final list =
        jsonDecode(await rootBundle.loadString('assets/place_names.json')) as List<dynamic>;
    _places = [
      for (final p in list.cast<Map<String, dynamic>>())
        PlaceName(
          p['n'] as String,
          LatLng((p['lat'] as num).toDouble(), (p['lon'] as num).toDouble()),
          major: p['g'] == 1,
        ),
    ];
  } on Object {
    _places = const [];
  }
}

const _majorFromZoom = 10.0;
const _minorFromZoom = 12.5;

/// Place labels over the aerial image (the map style has its own labels).
class PlaceNamesLayer extends StatelessWidget {
  const PlaceNamesLayer({super.key});

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    final zoom = camera.zoom;
    if (zoom < _majorFromZoom) return const SizedBox.shrink();
    final visible = camera.visibleBounds;
    return IgnorePointer(
      child: MarkerLayer(
        rotate: false,
        markers: [
          for (final p in _places)
            if ((p.major || zoom >= _minorFromZoom) && visible.contains(p.point))
              Marker(
                point: p.point,
                width: 260,
                height: 32,
                child: Center(child: OutlinedLabel(p.name, large: p.major)),
              ),
        ],
      ),
    );
  }
}

/// White text with a dark outline, readable on light and dark aerial images.
class OutlinedLabel extends StatelessWidget {
  const OutlinedLabel(this.text, {super.key, this.large = false, this.fontSize});

  final String text;
  final bool large;
  final double? fontSize;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: fontSize ?? (large ? 19 : 15),
      fontWeight: large ? FontWeight.w800 : FontWeight.w700,
    );
    return Stack(
      children: [
        Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: style.copyWith(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3.5
              ..strokeJoin = StrokeJoin.round
              ..color = Colors.black87,
          ),
        ),
        Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: style.copyWith(color: Colors.white),
        ),
      ],
    );
  }
}
