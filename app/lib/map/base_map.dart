import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../l10n/gen/app_localizations.dart';
import 'place_names.dart';
import 'tile_cache.dart';

/// Start view: Landau / Südliche Weinstraße.
const initialCenter = LatLng(49.13, 8.06);
const initialZoom = 12.0;
const minZoom = 7.0;
const maxZoom = 20.0;

/// Zoom level in the tile URL as flutter_map computes it; with retina mode x/y are
/// one level finer and the level is in the layer's zoomOffset.
int _urlZoom(TileCoordinates c, TileLayer options) =>
    (options.zoomOffset + (options.zoomReverse ? options.maxZoom - c.z : c.z.toDouble())).round();

/// basemap.de tiles (BKG) in the AdV tiling scheme DE_EPSG_3857_ADV. Its level 00 is
/// web mercator level 5, so the URL level is reduced by 5.
class _BasemapTileProvider extends NetworkTileProvider {
  _BasemapTileProvider(this.template)
    : super(silenceExceptions: true, httpClient: tileHttpClient());

  final String template;

  @override
  String getTileUrl(TileCoordinates coordinates, TileLayer options) =>
      '$template/default/DE_EPSG_3857_ADV/${_urlZoom(coordinates, options) - 5}/'
      '${coordinates.y}/${coordinates.x}.png';
}

/// Aerial image DOP20 (20 cm) of LVermGeo RLP as WMS, requested tile by tile. The tile
/// coordinate goes into the ignored parameter `tile`, so the cache can file it.
class _AerialTileProvider extends NetworkTileProvider {
  _AerialTileProvider() : super(silenceExceptions: true, httpClient: tileHttpClient());

  @override
  String getTileUrl(TileCoordinates coordinates, TileLayer options) =>
      aerialTileUrl(_urlZoom(coordinates, options), coordinates.x, coordinates.y).toString();
}

const _dop = 'https://geo4.service24.rlp.de/wms/rp_dop20.fcgi';
const _halfEarth = 20037508.342789244; // web mercator, metres

Uri aerialTileUrl(int z, int x, int y) {
  final size = 2 * _halfEarth / math.pow(2, z);
  final minX = -_halfEarth + x * size;
  final maxY = _halfEarth - y * size;
  String m(double v) => v.toStringAsFixed(3);
  return Uri.parse(
    '$_dop?SERVICE=WMS&VERSION=1.3.0&REQUEST=GetMap&LAYERS=rp_dop20&STYLES=&CRS=EPSG:3857'
    '&BBOX=${m(minX)},${m(maxY - size)},${m(minX + size)},${m(maxY)}'
    '&WIDTH=256&HEIGHT=256&FORMAT=image/jpeg&tile=$z/$x/$y',
  );
}

const _bkg = 'https://sgx.geodatenzentrum.de';
const _basemapColor = '$_bkg/wmts_basemapde/tile/1.0.0/de_basemapde_web_raster_farbe';
const _hillshade = '$_bkg/wmts_basemapde_schummerung/tile/1.0.0/de_basemapde_web_raster_hillshade';
const _package = 'de.wahlgbr.schlagkartei';

enum MapStyle { map, aerial }

/// Chosen background, shared by all maps of the app.
final mapStyle = ValueNotifier(MapStyle.map);

List<Widget> _backgroundLayers(MapStyle style, {required bool retina}) => switch (style) {
  MapStyle.map => [
    TileLayer(
      tileProvider: _BasemapTileProvider(_basemapColor),
      userAgentPackageName: _package,
      panBuffer: 0,
      minNativeZoom: 5,
      maxNativeZoom: 18,
    ),
    Opacity(
      opacity: 0.35,
      child: TileLayer(
        tileProvider: _BasemapTileProvider(_hillshade),
        userAgentPackageName: _package,
        panBuffer: 0,
        minNativeZoom: 5,
        maxNativeZoom: 14,
        maxZoom: 14.99, // barely visible in detail, so not loaded beyond
      ),
    ),
  ],
  MapStyle.aerial => [
    TileLayer(
      tileProvider: _AerialTileProvider(),
      userAgentPackageName: _package,
      panBuffer: 0,
      minNativeZoom: 8,
      maxNativeZoom: 20,
      retinaMode: retina,
    ),
  ],
};

/// Required source notices (BKG CC BY 4.0, LVermGeo RLP dl-de/by-2-0).
Widget _attribution() {
  final year = DateTime.now().year;
  return RichAttributionWidget(
    alignment: AttributionAlignment.bottomLeft,
    popupInitialDisplayDuration: const Duration(seconds: 3),
    attributions: [
      TextSourceAttribution('basemap.de © GeoBasis-DE / BKG $year, CC BY 4.0'),
      TextSourceAttribution('DOP20, Flurstücke © GeoBasis-DE / LVermGeoRP $year, dl-de/by-2-0'),
      TextSourceAttribution('GN250 © GeoBasis-DE / BKG $year, dl-de/by-2-0'),
    ],
  );
}

/// Base map (map or aerial image) with source notice; [layers] are drawn on top.
class BaseMap extends StatelessWidget {
  const BaseMap({
    super.key,
    required this.controller,
    this.layers = const [],
    this.overlays = const [],
    this.initialFit,
    this.onTap,
    this.onPositionChanged,
    this.onMapReady,
  });

  final MapController controller;

  /// Map content (polygons, markers), between background and controls.
  final List<Widget> layers;

  /// Controls on top, e.g. buttons aligned in a corner.
  final List<Widget> overlays;
  final CameraFit? initialFit;
  final TapCallback? onTap;
  final PositionCallback? onPositionChanged;
  final VoidCallback? onMapReady;

  @override
  Widget build(BuildContext context) {
    final retina = RetinaMode.isHighDensity(context);
    return ValueListenableBuilder(
      valueListenable: mapStyle,
      builder: (context, style, _) => FlutterMap(
        mapController: controller,
        options: MapOptions(
          initialCenter: initialCenter,
          initialZoom: initialZoom,
          initialCameraFit: initialFit,
          minZoom: minZoom,
          maxZoom: maxZoom,
          onTap: onTap,
          onPositionChanged: onPositionChanged,
          onMapReady: onMapReady,
          interactionOptions: const InteractionOptions(
            flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
          ),
        ),
        children: [
          ..._backgroundLayers(style, retina: retina),
          ...layers,
          if (style == MapStyle.aerial) const PlaceNamesLayer(),
          _StyleSwitch(style),
          ...overlays,
          _attribution(),
        ],
      ),
    );
  }
}

class _StyleSwitch extends StatelessWidget {
  const _StyleSwitch(this.style);

  final MapStyle style;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return Align(
      alignment: Alignment.topRight,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Material(
          elevation: 3,
          borderRadius: BorderRadius.circular(24),
          child: SegmentedButton<MapStyle>(
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(
              backgroundColor: colors.surface,
              selectedBackgroundColor: colors.primary,
              selectedForegroundColor: colors.onPrimary,
            ),
            segments: [
              ButtonSegment(
                value: MapStyle.map,
                icon: const Icon(Icons.map_outlined),
                label: Text(l10n.mapStyleMap),
              ),
              ButtonSegment(
                value: MapStyle.aerial,
                icon: const Icon(Icons.satellite_alt_outlined),
                label: Text(l10n.mapStyleAerial),
              ),
            ],
            selected: {style},
            onSelectionChanged: (s) => mapStyle.value = s.first,
          ),
        ),
      ),
    );
  }
}
