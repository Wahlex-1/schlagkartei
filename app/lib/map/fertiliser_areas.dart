import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;

import 'map_style_store.dart';
import 'tile_cache.dart';

/// Nitrate- and phosphate-polluted areas under the fertiliser ordinance (DüV §13a,
/// LDüVO RLP), the "red" and "yellow" areas, as a WMS of the Landesamt für Umwelt RLP.
/// Only shown on maps for fertilising, and only if the user wants them (ADR-073).
const _wms =
    'https://geoservice.rlp.de/server/services/'
    'MIL_RLP_Belastete_Gebiete_nach_D%C3%BCV/MapServer/WMSServer';

/// Layer names as the service published them in December 2026. The number at the end
/// is made by the server and may change, so they are looked up at start.
const fallbackFertiliserLayers = [
  'Phosphat-belastete_Gebiete18141',
  'Nitrat-belastete_Gebiete22528',
];

/// Phosphate below, nitrate on top, from the service's capabilities; null if neither
/// layer is found (then the known names stay).
@visibleForTesting
List<String>? fertiliserLayersFrom(String capabilities) {
  String? find(String kind) =>
      RegExp('<Name>\\s*($kind-belastete[^<\\s]*)\\s*</Name>').firstMatch(capabilities)?.group(1);
  final phosphate = find('Phosphat');
  final nitrate = find('Nitrat');
  if (phosphate == null && nitrate == null) return null;
  return [?phosphate, ?nitrate];
}

/// The layer names currently used for the tiles.
final fertiliserLayers = ValueNotifier<List<String>>(fallbackFertiliserLayers);

var _lookedUp = false;

/// Looks the layer names up once per start; quietly keeps the known ones offline.
Future<void> lookUpFertiliserLayers({http.Client? client}) async {
  if (_lookedUp) return;
  _lookedUp = true;
  final c = client ?? http.Client();
  try {
    final response = await c
        .get(Uri.parse('$_wms?SERVICE=WMS&REQUEST=GetCapabilities'))
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) return;
    final layers = fertiliserLayersFrom(response.body);
    if (layers != null && !listEquals(layers, fertiliserLayers.value)) {
      fertiliserLayers.value = layers;
    }
  } on Object {
    // Without network the known names stay; the layer then simply loads later.
    _lookedUp = false;
  } finally {
    if (client == null) c.close();
  }
}

@visibleForTesting
void resetFertiliserLookUp() => _lookedUp = false;

const _halfEarth = 20037508.342789244; // web mercator, metres

/// One transparent PNG tile. The parameter `tile` names the file in the tile cache and
/// carries the layer names, so a new version of the areas gets new tiles.
Uri fertiliserTileUrl(int z, int x, int y, List<String> layers) {
  final size = 2 * _halfEarth / math.pow(2, z);
  final minX = -_halfEarth + x * size;
  final maxY = _halfEarth - y * size;
  String m(double v) => v.toStringAsFixed(3);
  final names = layers.join(',');
  return Uri.parse(
    '$_wms?SERVICE=WMS&VERSION=1.3.0&REQUEST=GetMap&LAYERS=${Uri.encodeQueryComponent(names)}'
    '&STYLES=&CRS=EPSG:3857'
    '&BBOX=${m(minX)},${m(maxY - size)},${m(minX + size)},${m(maxY)}'
    '&WIDTH=256&HEIGHT=256&FORMAT=image/png&TRANSPARENT=true'
    '&tile=duev-${names.hashCode.toRadixString(36)}/$z/$x/$y',
  );
}

class _FertiliserTileProvider extends NetworkTileProvider {
  _FertiliserTileProvider(this.layers)
    : super(silenceExceptions: true, httpClient: tileHttpClient());

  final List<String> layers;

  @override
  String getTileUrl(TileCoordinates coordinates, TileLayer options) {
    final z =
        (options.zoomOffset +
                (options.zoomReverse ? options.maxZoom - coordinates.z : coordinates.z.toDouble()))
            .round();
    return fertiliserTileUrl(z, coordinates.x, coordinates.y, layers).toString();
  }
}

/// The areas as a see-through layer between background and plots.
Widget fertiliserAreasLayer() => ValueListenableBuilder(
  valueListenable: fertiliserLayers,
  builder: (context, layers, _) => Opacity(
    key: ValueKey('duev-${layers.join()}'),
    opacity: 0.55,
    child: TileLayer(
      tileProvider: _FertiliserTileProvider(layers),
      userAgentPackageName: 'de.wahlgbr.schlagkartei',
      panBuffer: 0,
      minNativeZoom: 8,
      maxNativeZoom: 17,
    ),
  ),
);

/// Whether fertilising maps show the areas; the user switches it, the app keeps it.
final showFertiliserAreas = ValueNotifier(true);

const _settingKey = 'fertiliser_areas';

Future<void> loadFertiliserAreasSetting() async {
  showFertiliserAreas.value = await readMapSetting(_settingKey) != 'off';
  showFertiliserAreas.addListener(
    () => writeMapSetting(_settingKey, showFertiliserAreas.value ? 'on' : 'off'),
  );
}
