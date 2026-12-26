import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../api/api_exception.dart';
import '../../auth/auth_controller.dart';
import '../../core/units.dart';
import '../../export/file_saver.dart';
import '../../guidance/guidance.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../map/base_map.dart';
import '../../map/place_names.dart';
import '../../plots/geometry.dart';
import '../messages.dart';
import '../widgets/app_page.dart';

/// Plots with their boundaries from the cadastre; admin, online (ADR-090).
final guidancePlotsProvider = FutureProvider.autoDispose<List<GuidancePlot>>((ref) async {
  final api = ref.watch(servicesProvider)?.api;
  if (api == null) return const [];
  final rows = await api.get('/api/v1/admin/guidance/plots') as List<dynamic>;
  return [for (final r in rows) GuidancePlot.fromJson(r as Map<String, dynamic>)];
});

String guidanceFormatLabel(AppLocalizations l10n, GuidanceFormat f) => switch (f) {
  GuidanceFormat.fendt => l10n.guidanceFormatFendt,
  GuidanceFormat.isoxml => l10n.guidanceFormatIsoxml,
  GuidanceFormat.shapefile => l10n.guidanceFormatShapefile,
  GuidanceFormat.trimble => l10n.guidanceFormatTrimble,
  GuidanceFormat.cnh => l10n.guidanceFormatCnh,
  GuidanceFormat.kml => l10n.guidanceFormatKml,
};

/// Why a plot cannot be exported, or null.
String? guidanceProblemText(AppLocalizations l10n, GuidancePlot p) => switch (p.problem) {
  null => p.polygons.isEmpty ? l10n.guidanceNoParcels(p.name) : null,
  'parcel_not_in_cadastre' => l10n.guidanceNotInCadastre(p.name),
  _ => l10n.guidanceNoParcels(p.name),
};

/// "Fläche für Lenksysteme exportieren": pick plots on the map, choose the format
/// and download a ZIP for the USB stick.
class GuidanceExportScreen extends ConsumerStatefulWidget {
  const GuidanceExportScreen({super.key});

  @override
  ConsumerState<GuidanceExportScreen> createState() => _GuidanceExportScreenState();
}

class _GuidanceExportScreenState extends ConsumerState<GuidanceExportScreen> {
  final _controller = MapController();
  final _hits = LayerHitNotifier<String>(null);

  /// Fendt is the default on this farm; ISO-XML suits the other ISOBUS terminals.
  var _format = GuidanceFormat.fendt;
  final Set<String> _chosen = {};

  /// Plots exported with only their part of partly held parcels.
  final Set<String> _partOnly = {};
  var _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    _hits.dispose();
    super.dispose();
  }

  void _tap(List<GuidancePlot> plots) {
    final id = _hits.value?.hitValues.firstOrNull;
    if (id == null) return;
    final plot = plots.firstWhere((p) => p.id == id);
    final problem = guidanceProblemText(AppLocalizations.of(context), plot);
    if (problem != null) {
      showSnack(context, problem);
      return;
    }
    setState(() {
      if (!_chosen.remove(id)) _chosen.add(id);
      if (!_chosen.contains(id)) _partOnly.remove(id);
    });
  }

  Future<void> _export(List<GuidancePlot> chosen) async {
    final l10n = AppLocalizations.of(context);
    final services = ref.read(servicesProvider);
    if (services == null) return;
    final box = context.findRenderObject() as RenderBox?;
    final origin = box == null ? null : box.localToGlobal(Offset.zero) & box.size;
    setState(() => _busy = true);
    try {
      final bytes = await services.api.getBytes(
        '/api/v1/admin/guidance/export',
        query: guidanceQuery(
          _format,
          chosen.map((p) => p.id),
          partPlotIds: chosen.where((p) => _partOnly.contains(p.id)).map((p) => p.id),
        ),
      );
      await saveFile(
        bytes,
        guidanceFileName(_format, DateTime.now()),
        'application/zip',
        origin: origin,
      );
    } on ApiException catch (e) {
      if (mounted) {
        showSnack(
          context,
          e.code == 'guidance_no_parcels'
              ? l10n.guidanceBlocked(e.message ?? '')
              : errorText(l10n, e),
        );
      }
    } on Object catch (e) {
      if (mounted) showSnack(context, errorText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  CameraFit? _fit(List<GuidancePlot> plots) {
    final bounds = boundsOf(plots.expand((p) => p.shape));
    if (bounds == null) return null;
    return CameraFit.bounds(
      bounds: LatLngBounds(bounds.$1, bounds.$2),
      padding: const EdgeInsets.all(40),
      maxZoom: 18,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final plots = ref.watch(guidancePlotsProvider);
    return Scaffold(
      appBar: PageBar(
        title: Text(l10n.guidanceTitle),
        backTo: '/settings',
        actions: [
          if (plots.value case final list? when list.isNotEmpty)
            PopupMenuButton<bool>(
              onSelected: (all) => setState(() {
                _chosen.clear();
                _partOnly.clear();
                if (all) _chosen.addAll(list.where((p) => p.exportable).map((p) => p.id));
              }),
              itemBuilder: (_) => [
                PopupMenuItem(value: true, child: Text(l10n.guidanceSelectAll)),
                PopupMenuItem(value: false, child: Text(l10n.guidanceSelectNone)),
              ],
            ),
        ],
      ),
      body: plots.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(errorText(l10n, e))),
        data: (list) => Column(
          children: [
            Expanded(child: _map(list)),
            _panel(context, list),
          ],
        ),
      ),
    );
  }

  Widget _map(List<GuidancePlot> plots) {
    final theme = Theme.of(context);
    final chosenColor = theme.colorScheme.primary;
    const blocked = Colors.grey;
    const idle = Colors.white;
    return BaseMap(
      controller: _controller,
      initialFit: _fit(plots),
      layers: [
        GestureDetector(
          onTap: () => _tap(plots),
          child: PolygonLayer<String>(
            hitNotifier: _hits,
            simplificationTolerance: 0.3,
            polygons: [
              for (final p in plots)
                for (final rings
                    in _chosen.contains(p.id) && _partOnly.contains(p.id)
                        ? p.partPolygons
                        : p.shape)
                  Polygon<String>(
                    points: rings.outer,
                    holePointsList: rings.holes,
                    color: !p.exportable
                        ? blocked.withValues(alpha: 0.35)
                        : _chosen.contains(p.id)
                        ? chosenColor.withValues(alpha: 0.45)
                        : idle.withValues(alpha: 0.12),
                    borderColor: !p.exportable
                        ? blocked
                        : _chosen.contains(p.id)
                        ? chosenColor
                        : idle,
                    borderStrokeWidth: _chosen.contains(p.id) ? 3 : 1.5,
                    pattern: p.exportable
                        ? const StrokePattern.solid()
                        : StrokePattern.dashed(segments: const [6, 4]),
                    hitValue: p.id,
                  ),
            ],
          ),
        ),
        IgnorePointer(
          child: MarkerLayer(
            markers: [
              for (final p in plots)
                if (labelPoint(p.shape) case final LatLng point)
                  Marker(
                    point: point,
                    width: 140,
                    height: 22,
                    child: Center(child: OutlinedLabel(p.name, fontSize: 12)),
                  ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _panel(BuildContext context, List<GuidancePlot> plots) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final chosen = [
      for (final p in plots)
        if (_chosen.contains(p.id) && p.exportable) p,
    ];
    final partial = [
      for (final p in chosen)
        if (p.partial) p,
    ];
    final area = chosen.fold<double>(
      0,
      (sum, p) => sum + p.areaFor(part: _partOnly.contains(p.id)),
    );
    return Material(
      elevation: 4,
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.45),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            children: [
              Text(l10n.guidanceTapHint, style: theme.textTheme.bodySmall),
              const SizedBox(height: 12),
              DropdownButtonFormField<GuidanceFormat>(
                initialValue: _format,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: l10n.guidanceFormat,
                  border: const OutlineInputBorder(),
                ),
                items: [
                  for (final f in GuidanceFormat.values)
                    DropdownMenuItem(
                      value: f,
                      child: Text(guidanceFormatLabel(l10n, f), overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (f) => setState(() => _format = f ?? _format),
              ),
              for (final p in partial) ...[
                const SizedBox(height: 8),
                Text(
                  l10n.guidancePartial(
                    p.name,
                    p.parcels.where((x) => x.partial).map((x) => x.label).join(', '),
                  ),
                  style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.error),
                ),
                SwitchListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.guidancePartOnly),
                  value: _partOnly.contains(p.id),
                  onChanged: (v) =>
                      setState(() => v ? _partOnly.add(p.id) : _partOnly.remove(p.id)),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      chosen.isEmpty
                          ? l10n.guidanceNothingChosen
                          : '${l10n.sprayPlotsCount(chosen.length)} · '
                                '${Units.hectares(area, locale)}',
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                  FilledButton.icon(
                    icon: _busy
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.download),
                    label: Text(l10n.guidanceExport),
                    onPressed: chosen.isEmpty || _busy ? null : () => _export(chosen),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(l10n.guidanceUsbHint, style: theme.textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}
