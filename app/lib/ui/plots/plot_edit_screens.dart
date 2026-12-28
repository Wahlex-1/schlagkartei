import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../api/api_exception.dart';
import '../../api/plot_admin_api.dart';
import '../../auth/auth_controller.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../map/base_map.dart';
import '../../map/cased_polygons.dart';
import '../../plots/geometry.dart';
import '../messages.dart';
import '../widgets/app_page.dart';
import '../widgets/form_parts.dart';
import 'parcel_picker.dart';
import 'plot_fields_form.dart';
import 'plots_screen.dart';

List<Widget> _previewLayers(List<PickedParcel> parcels) => [
  CasedPolygonLayer<Object>(
    polygons: [
      for (final p in parcels)
        for (final rings in p.polygons)
          Polygon<Object>(
            points: rings.outer,
            holePointsList: rings.holes,
            color: Colors.amber.withValues(alpha: 0.35),
            borderColor: Colors.amber,
            borderStrokeWidth: 2,
          ),
    ],
  ),
];

/// Map that follows the chosen parcels.
class _PreviewMap extends StatefulWidget {
  const _PreviewMap({required this.parcels});

  final List<PickedParcel> parcels;

  @override
  State<_PreviewMap> createState() => _PreviewMapState();
}

class _PreviewMapState extends State<_PreviewMap> {
  final _controller = MapController();
  var _ready = false;
  var _fittedCount = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _fit() {
    final bounds = boundsOf(widget.parcels.expand((p) => p.polygons));
    if (!_ready || bounds == null || _fittedCount == widget.parcels.length) return;
    _fittedCount = widget.parcels.length;
    _controller.fitCamera(
      CameraFit.bounds(
        bounds: LatLngBounds(bounds.$1, bounds.$2),
        padding: const EdgeInsets.all(32),
        maxZoom: 18,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _fit());
    return BaseMap(
      controller: _controller,
      layers: _previewLayers(widget.parcels),
      onMapReady: () {
        _ready = true;
        _fit();
      },
    );
  }
}

Future<void> _afterSave(WidgetRef ref) async {
  final services = ref.read(servicesProvider);
  await services?.plots.refresh();
  await services?.scheduler?.runNow();
}

String _saveError(AppLocalizations l10n, Object e) =>
    e is ApiException && e.code == 'version_conflict' ? l10n.versionConflict : errorText(l10n, e);

/// New plot from parcels; the outline can be corrected afterwards (ADR-021).
class PlotCreateScreen extends ConsumerStatefulWidget {
  const PlotCreateScreen({super.key});

  @override
  ConsumerState<PlotCreateScreen> createState() => _PlotCreateScreenState();
}

class _PlotCreateScreenState extends ConsumerState<PlotCreateScreen> {
  final _form = GlobalKey<PlotFieldsFormState>();
  final _parcels = <PickedParcel>[];
  List<Variety>? _varieties;
  var _catalogue = const <CatalogueVariety>[];
  final _parcelsField = GlobalKey();
  var _saving = false;
  var _submitted = false;

  @override
  void initState() {
    super.initState();
    final api = ref.read(servicesProvider)?.plotAdmin;
    if (api == null) return;
    (api.varieties(), api.varietyCatalogue()).wait.then((r) {
      if (!mounted) return;
      setState(() {
        _varieties = r.$1;
        _catalogue = r.$2;
      });
    }).ignore();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final state = _form.currentState;
    final api = ref.read(servicesProvider)?.plotAdmin;
    // The button stays active so the person learns what is missing.
    setState(() => _submitted = true);
    if (state == null || api == null || !state.validate()) return;
    if (showFirstError(context, {_parcelsField: _parcels.isEmpty})) return;
    setState(() => _saving = true);
    try {
      await state.saveNewVariety(api);
      final plot = await api.createPlot(state.values(), [for (final p in _parcels) p.toInput()]);
      await _afterSave(ref);
      if (mounted) context.pushReplacement('/plots/${plot.id}');
    } on Object catch (e) {
      if (mounted) showSnack(context, _saveError(l10n, e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final api = ref.watch(servicesProvider)?.plotAdmin;
    final varieties = _varieties;
    return Scaffold(
      appBar: PageBar(
        backTo: '/',
        title: Text(l10n.plotAdd),
        actions: [SaveAction(label: l10n.save, onPressed: _saving ? null : _save)],
      ),
      body: api == null || varieties == null
          ? const Center(child: CircularProgressIndicator())
          : FormBody(
              children: [
                FormSection(
                  title: l10n.formWhat,
                  children: [
                    PlotFieldsForm(key: _form, varieties: varieties, catalogue: _catalogue),
                  ],
                ),
                FormSection(
                  key: _parcelsField,
                  title: l10n.plotParcels,
                  children: [
                    if (_submitted && _parcels.isEmpty)
                      FieldNote(l10n.plotParcelsMissing, error: true),
                    ParcelPicker(api: api, parcels: _parcels, onChanged: () => setState(() {})),
                    SizedBox(height: 360, child: _PreviewMap(parcels: _parcels)),
                  ],
                ),
                SaveAtEnd(label: l10n.save, onPressed: _saving ? null : _save),
              ],
            ),
    );
  }
}

/// Changes which parcels (and shares) belong to the current period of a plot.
class PlotParcelsScreen extends ConsumerStatefulWidget {
  const PlotParcelsScreen({required this.plotId, super.key});

  final String plotId;

  @override
  ConsumerState<PlotParcelsScreen> createState() => _PlotParcelsScreenState();
}

class _PlotParcelsScreenState extends ConsumerState<PlotParcelsScreen> {
  List<PickedParcel>? _parcels;
  int? _version;
  var _saving = false;

  @override
  void initState() {
    super.initState();
    final plot = ref.read(plotsProvider).value?.where((p) => p.id == widget.plotId).firstOrNull;
    if (plot != null) {
      _parcels = [for (final p in plot.parcels) PickedParcel.fromPlot(p)];
      _version = plot.version;
    }
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final api = ref.read(servicesProvider)?.plotAdmin;
    final parcels = _parcels;
    if (api == null || parcels == null || _version == null) return;
    setState(() => _saving = true);
    try {
      await api.setParcels(widget.plotId, _version!, [for (final p in parcels) p.toInput()]);
      await _afterSave(ref);
      if (mounted) context.pop(true);
    } on Object catch (e) {
      if (mounted) showSnack(context, _saveError(l10n, e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final api = ref.watch(servicesProvider)?.plotAdmin;
    final parcels = _parcels;
    return Scaffold(
      appBar: PageBar(
        title: Text(l10n.plotEditParcels),
        actions: [SaveAction(label: l10n.save, onPressed: _saving ? null : _save)],
      ),
      body: api == null || parcels == null
          ? const Center(child: CircularProgressIndicator())
          : FormBody(
              children: spaced([
                ParcelPicker(api: api, parcels: parcels, onChanged: () => setState(() {})),
                SizedBox(height: 360, child: _PreviewMap(parcels: parcels)),
                SaveAtEnd(label: l10n.save, onPressed: _saving ? null : _save),
              ]),
            ),
    );
  }
}
