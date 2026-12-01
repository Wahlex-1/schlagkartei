import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../l10n/gen/app_localizations.dart';
import '../ui/widgets/glass.dart';
import 'fertiliser_areas.dart';
import 'map_style_store.dart';
import 'place_names.dart';
import 'tile_cache.dart';

/// Start view before the farm's plots are known: Rhineland-Palatinate, the area
/// covered by the aerial image and the cadastre (ADR-020, ADR-023).
const initialCenter = LatLng(49.9, 7.45);
const initialZoom = 8.0;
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
  String getTileUrl(TileCoordinates coordinates, TileLayer options) => _basemapUrl(
    template,
    _urlZoom(coordinates, options),
    coordinates.x,
    coordinates.y,
  ).toString();
}

Uri _basemapUrl(String template, int z, int x, int y) =>
    Uri.parse('$template/default/DE_EPSG_3857_ADV/${z - 5}/$y/$x.png');

/// Tile URLs as the map loads them, for loading ahead (tile_prefetch.dart).
Uri basemapTileUrl(int z, int x, int y) => _basemapUrl(_basemapColor, z, x, y);
Uri hillshadeTileUrl(int z, int x, int y) => _basemapUrl(_hillshade, z, x, y);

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

/// Chosen background, shared by all maps of the app and kept for the next start.
final mapStyle = ValueNotifier(MapStyle.map);

/// The background for a stored name; null for nothing or an unknown name.
MapStyle? mapStyleNamed(String? name) => MapStyle.values.asNameMap()[name];

/// Starts with the background chosen last and stores every later choice.
Future<void> loadMapStyle() async {
  mapStyle.value = mapStyleNamed(await readMapStyle()) ?? MapStyle.map;
  mapStyle.addListener(() => writeMapStyle(mapStyle.value.name));
}

// Each tile layer keeps its own key: without one, switching the background would
// reuse the previous layer's state, which reloads nothing until the next zoom.

List<Widget> _backgroundLayers(MapStyle style, {required bool retina}) => switch (style) {
  MapStyle.map => [
    TileLayer(
      key: const ValueKey('basemap'),
      tileProvider: _BasemapTileProvider(_basemapColor),
      userAgentPackageName: _package,
      panBuffer: 0,
      minNativeZoom: 5,
      maxNativeZoom: 18,
    ),
    Opacity(
      key: const ValueKey('hillshade'),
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
      key: const ValueKey('aerial'),
      tileProvider: _AerialTileProvider(),
      userAgentPackageName: _package,
      panBuffer: 0,
      minNativeZoom: 8,
      maxNativeZoom: 20,
      retinaMode: retina,
    ),
  ],
};

/// Required source notices (BKG CC BY 4.0, LVermGeo RLP dl-de/by-2-0, LfU RLP).
Widget _attribution({required bool fertiliserAreas}) {
  final year = DateTime.now().year;
  return RichAttributionWidget(
    alignment: AttributionAlignment.bottomLeft,
    // No popup on every load; the notices open from the info button.
    popupInitialDisplayDuration: Duration.zero,
    // Leave out the library's own advert in the popup.
    showFlutterMapAttribution: false,
    attributions: [
      TextSourceAttribution('basemap.de © GeoBasis-DE / BKG $year, CC BY 4.0'),
      TextSourceAttribution('DOP20, Flurstücke © GeoBasis-DE / LVermGeoRP $year, dl-de/by-2-0'),
      TextSourceAttribution('GN250 © GeoBasis-DE / BKG $year, dl-de/by-2-0'),
      if (fertiliserAreas)
        TextSourceAttribution('Belastete Gebiete nach DüV © LfU RLP / DLR $year, dl-de/by-2-0'),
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
    this.controls = const [],
    this.attributionLift = 0,
    this.initialFit,
    this.onTap,
    this.onPositionChanged,
    this.onMapReady,
    this.fertiliserAreas = false,
  });

  final MapController controller;

  /// Map content (polygons, markers), between background and controls.
  final List<Widget> layers;

  /// Controls on top, e.g. buttons aligned in a corner. They keep clear of
  /// the floating tab bar and the screen's edges.
  final List<Widget> overlays;

  /// Round glass buttons top right, below the map/aerial switch.
  final List<Widget> controls;

  /// Raises the source notice above buttons along the bottom edge.
  final double attributionLift;
  final CameraFit? initialFit;
  final TapCallback? onTap;
  final PositionCallback? onPositionChanged;
  final VoidCallback? onMapReady;

  /// Offers the nitrate and phosphate areas (red/yellow) with a switch; only on maps
  /// for fertilising (ADR-073).
  final bool fertiliserAreas;

  @override
  Widget build(BuildContext context) {
    final retina = RetinaMode.isHighDensity(context);
    if (fertiliserAreas) unawaited(lookUpFertiliserLayers());
    return ListenableBuilder(
      listenable: Listenable.merge([mapStyle, showFertiliserAreas]),
      builder: (context, _) => _map(context, mapStyle.value, retina: retina),
    );
  }

  Widget _map(BuildContext context, MapStyle style, {required bool retina}) {
    final areas = fertiliserAreas && showFertiliserAreas.value;
    return FlutterMap(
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
        if (areas) fertiliserAreasLayer(),
        ...layers,
        if (style == MapStyle.aerial) const PlaceNamesLayer(),
        // The map runs to the edges; its controls stay in the safe area.
        for (final overlay in [
          Align(
            alignment: Alignment.topRight,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _StyleSwitch(style),
                  if (fertiliserAreas) ...[
                    const SizedBox(height: 10),
                    GlassButton(
                      icon: Icons.layers_outlined,
                      tooltip: AppLocalizations.of(context).fertiliserAreas,
                      selected: areas,
                      onPressed: () => showFertiliserAreas.value = !areas,
                    ),
                    if (areas) ...[const SizedBox(height: 8), const _FertiliserLegend()],
                  ],
                  for (final c in controls) ...[const SizedBox(height: 10), c],
                ],
              ),
            ),
          ),
          ...overlays,
          Padding(
            padding: EdgeInsets.only(bottom: attributionLift),
            child: _attribution(fertiliserAreas: areas),
          ),
        ])
          Padding(padding: MediaQuery.paddingOf(context), child: overlay),
      ],
    );
  }
}

/// Which colour means what; the layer's colours from the LfU service.
class _FertiliserLegend extends StatelessWidget {
  const _FertiliserLegend();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme.labelSmall;
    return Glass(
      radius: 12,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (color, label) in [
              (const Color(0xFFD39A82), l10n.fertiliserAreasNitrate),
              (const Color(0xFFEFE76A), l10n.fertiliserAreasPhosphate),
            ])
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(3),
                        border: Border.all(color: Colors.black26),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(label, style: text),
                  ],
                ),
              ),
          ],
        ),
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
    final scheme = Theme.of(context).colorScheme;
    return Glass(
      radius: GlassButton.size / 2,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (value, icon, label) in [
            (MapStyle.map, Icons.map_outlined, l10n.mapStyleMap),
            (MapStyle.aerial, Icons.satellite_alt_outlined, l10n.mapStyleAerial),
          ])
            Tooltip(
              message: label,
              child: Semantics(
                button: true,
                selected: value == style,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => mapStyle.value = value,
                  child: SizedBox.square(
                    dimension: GlassButton.size,
                    child: Center(
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: value == style ? scheme.primary : null,
                        ),
                        child: Icon(
                          icon,
                          size: 22,
                          color: value == style ? scheme.onPrimary : scheme.primary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
