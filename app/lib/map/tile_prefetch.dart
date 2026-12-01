import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import 'base_map.dart';

/// Loading the map around the farm's plots ahead of time (ADR-068): aerial image
/// and map in every zoom level the maps show, into the tile cache of the device.

typedef Box = (LatLng southWest, LatLng northEast);

/// Web mercator tile column and row of a point.
int tileX(double lon, int z) => ((lon + 180) / 360 * (1 << z)).floor().clamp(0, (1 << z) - 1);

int tileY(double lat, int z) {
  final r = lat * math.pi / 180;
  final y = (1 - math.log(math.tan(r) + 1 / math.cos(r)) / math.pi) / 2 * (1 << z);
  return y.floor().clamp(0, (1 << z) - 1);
}

/// [box] grown by [metres] on every side.
Box grow(Box box, double metres) {
  final (sw, ne) = box;
  final dLat = metres / 111320;
  final dLon = metres / (111320 * math.cos((sw.latitude + ne.latitude) / 2 * math.pi / 180));
  return (
    LatLng(sw.latitude - dLat, sw.longitude - dLon),
    LatLng(ne.latitude + dLat, ne.longitude + dLon),
  );
}

/// Every tile (z, x, y) touching one of the boxes, once.
Set<(int, int, int)> tilesCovering(Iterable<Box> boxes, int minZoom, int maxZoom) => {
  for (final (sw, ne) in boxes)
    for (var z = minZoom; z <= maxZoom; z++)
      for (var x = tileX(sw.longitude, z); x <= tileX(ne.longitude, z); x++)
        for (var y = tileY(ne.latitude, z); y <= tileY(sw.latitude, z); y++) (z, x, y),
};

/// One layer to load: its zoom levels, URLs and a guess of the tile size.
class PrefetchLayer {
  const PrefetchLayer(this.minZoom, this.maxZoom, this.url, this.typicalBytes);

  final int minZoom;
  final int maxZoom;
  final Uri Function(int z, int x, int y) url;
  final int typicalBytes;
}

/// What the maps show (base_map.dart). The aerial image goes one level finer than
/// the screen on sharp displays, so up to its finest level 20.
final prefetchLayers = [
  PrefetchLayer(10, 20, aerialTileUrl, 20000),
  PrefetchLayer(10, 18, basemapTileUrl, 12000),
  PrefetchLayer(10, 14, hillshadeTileUrl, 8000),
];

/// Space around each plot that is loaded as well.
const prefetchMarginM = 50.0;

/// The tile URLs for the plots, with a guess of the bytes per URL.
List<(Uri, int)> prefetchUrls(Iterable<Box> plots, {List<PrefetchLayer>? layers}) {
  final boxes = [for (final b in plots) grow(b, prefetchMarginM)];
  return [
    for (final layer in layers ?? prefetchLayers)
      for (final (z, x, y) in tilesCovering(boxes, layer.minZoom, layer.maxZoom))
        (layer.url(z, x, y), layer.typicalBytes),
  ];
}

class PrefetchProgress {
  const PrefetchProgress({this.total = 0, this.done = 0, this.failed = 0, this.running = false});

  final int total;
  final int done;
  final int failed;
  final bool running;

  bool get finished => !running && total > 0 && done + failed >= total;
}

/// Loads URLs through the tile cache, a few at a time, so the public map services
/// are not flooded. Keeps running while the app is open, also off the page.
class TilePrefetch {
  TilePrefetch(this._client, {this.parallel = 4});

  final http.Client _client;
  final int parallel;
  final progress = ValueNotifier(const PrefetchProgress());
  var _cancelled = false;

  bool get running => progress.value.running;

  Future<void> run(List<Uri> urls) async {
    if (running) return;
    _cancelled = false;
    var done = 0;
    var failed = 0;
    progress.value = PrefetchProgress(total: urls.length, running: true);
    var next = 0;
    Future<void> worker() async {
      while (!_cancelled && next < urls.length) {
        final url = urls[next++];
        try {
          final r = await _client.get(url);
          if (r.statusCode == 200 && r.bodyBytes.isNotEmpty) {
            done++;
          } else {
            failed++;
          }
        } on Object {
          failed++;
        }
        progress.value = PrefetchProgress(
          total: urls.length,
          done: done,
          failed: failed,
          running: true,
        );
      }
    }

    await Future.wait([for (var i = 0; i < parallel; i++) worker()]);
    progress.value = PrefetchProgress(total: urls.length, done: done, failed: failed);
  }

  void cancel() => _cancelled = true;
}
