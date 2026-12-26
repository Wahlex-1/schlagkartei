import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../alerts/alert.dart';
import '../../alerts/photo_store.dart';
import '../../assistant/prefill.dart';
import '../../auth/auth_controller.dart';
import '../../core/units.dart';
import '../../core/utm.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../map/base_map.dart';
import '../../plots/plot.dart';
import '../../work/gps_assignment.dart';
import '../messages.dart';
import '../plots/plot_layers.dart';
import '../plots/plots_screen.dart';
import '../widgets/app_page.dart';
import '../widgets/discard_guard.dart';
import '../widgets/form_blocks.dart';
import '../widgets/readable.dart';
import 'alert_texts.dart';
import 'photo_picker.dart';

/// A new alert: tap the spot on the map, say what it is, add photos (ADR-038).
/// Works offline; the position never comes from GPS (rule 6).
class AlertEditScreen extends ConsumerStatefulWidget {
  const AlertEditScreen({this.plotId, this.prefill, super.key});

  /// Preselected, e.g. the plot of the running work.
  final String? plotId;

  /// A suggestion of the assistant (ADR-095); the spot and photos come from the person.
  final AlertPrefill? prefill;

  @override
  ConsumerState<AlertEditScreen> createState() => _AlertEditScreenState();
}

class _AlertEditScreenState extends ConsumerState<AlertEditScreen> {
  final _controller = MapController();
  final _text = TextEditingController();
  final _incidence = TextEditingController();
  final _description = TextEditingController();
  var _photos = <PreparedPhoto>[];
  LatLng? _point;
  String? _plotId;
  AlertCategory? _category;

  /// A subtype id, [_other] for free text, or null for none.
  String? _subtype;
  int? _severity;
  var _busy = false;
  var _submitted = false;
  var _done = false;

  static const _other = '';

  // Where saving goes when one of them is missing or wrong.
  final _categoryField = GlobalKey();
  final _subtypeField = GlobalKey();
  final _placeField = GlobalKey();
  final _incidenceField = GlobalKey();

  @override
  void initState() {
    super.initState();
    final prefill = widget.prefill;
    _plotId = widget.plotId ?? prefill?.plotId;
    _category = prefill?.category;
    _severity = prefill?.severity;
    _description.text = prefill?.description ?? '';
    for (final c in [_text, _incidence, _description]) {
      c.addListener(_changed);
    }
  }

  void _changed() => setState(() {});

  /// Anything the person entered that leaving the page would throw away.
  bool get _dirty =>
      !_done &&
      (_category != null ||
          _point != null ||
          _severity != null ||
          _photos.isNotEmpty ||
          _text.text.trim().isNotEmpty ||
          _incidence.text.trim().isNotEmpty ||
          _description.text.trim().isNotEmpty);

  @override
  void dispose() {
    _controller.dispose();
    _text.dispose();
    _incidence.dispose();
    _description.dispose();
    super.dispose();
  }

  void _tapped(LatLng point, List<PlotInfo> plots) {
    final index = PlotIndex([
      for (final p in plots)
        if (p.polygons.isNotEmpty) PlotShape(p.id, p.polygons),
    ], bufferM: 0);
    final hit = index.plotsAt(Utm32.forward(point.latitude, point.longitude), 0);
    setState(() {
      _point = point;
      if (hit.isNotEmpty) _plotId = hit.first;
    });
  }

  double? get _incidenceValue => Units.parse(_incidence.text);

  bool get _incidenceValid {
    if (_incidence.text.trim().isEmpty) return true;
    final v = _incidenceValue;
    return v != null && v >= 0 && v <= 100;
  }

  Future<void> _save() async {
    setState(() => _submitted = true);
    final category = _category;
    if (showFirstError({
          _categoryField: category == null,
          _subtypeField: _subtype == _other && _text.text.trim().isEmpty,
          _placeField: _point == null && _plotId == null,
          _incidenceField: !_incidenceValid,
        }) ||
        category == null) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    final services = ref.read(servicesProvider);
    if (services == null) return;
    final text = _description.text.trim();
    final alert = AlertBookings(userId: services.session.user.id).create(
      category: category,
      lat: _point?.latitude,
      lon: _point?.longitude,
      plotId: _plotId,
      subtypeId: _subtype == _other ? null : _subtype,
      subtypeText: _subtype == _other ? _text.text.trim() : null,
      severity: _severity,
      incidencePct: _incidence.text.trim().isEmpty ? null : _incidenceValue,
      description: text.isEmpty ? null : text,
    );
    setState(() => _busy = true);
    try {
      await services.alerts.record(alert, photos: _photos);
      if (!mounted) return;
      showSnack(context, l10n.alertSaved);
      setState(() => _done = true);
      context.pop();
    } on Object catch (e) {
      if (mounted) showSnack(context, alertErrorText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final plots = ref.watch(plotsProvider).value ?? const <PlotInfo>[];
    final byId = {for (final p in plots) p.id: p};
    final subtypes = [
      for (final s in ref.watch(alertSubtypesProvider).value ?? const <AlertSubtypeInfo>[])
        if (s.category == _category) s,
    ];
    final preselected = byId[widget.plotId];
    final missingPlace = _submitted && _point == null && _plotId == null;

    return DiscardGuard(
      dirty: _dirty,
      child: Scaffold(
        appBar: PageBar(
          title: Text(l10n.alertNew),
          // On a phone the button is at the bottom, in reach of the thumb.
          actions: [
            if (Readable.isWide(context))
              SaveAction(label: l10n.save, onPressed: _busy ? null : _save),
          ],
        ),
        body: FormBody(
          bottom: Readable.isWide(context)
              ? null
              : FilledButton.icon(
                  icon: const Icon(Icons.save),
                  label: Text(l10n.save),
                  onPressed: _busy ? null : _save,
                ),
          children: [
            FormSection(
              title: l10n.formWhat,
              children: [
                Column(
                  key: _categoryField,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        for (final c in AlertCategory.values)
                          ChoiceChip(
                            avatar: Icon(categoryIcon(c), size: 18),
                            label: Text(categoryLabel(l10n, c)),
                            selected: _category == c,
                            onSelected: (_) => setState(() {
                              _category = c;
                              _subtype = c == AlertCategory.other ? _other : null;
                            }),
                          ),
                      ],
                    ),
                    if (_submitted && _category == null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: FieldNote(l10n.alertCategoryMissing, error: true),
                      ),
                  ],
                ),
                if (_category != null && _category != AlertCategory.other)
                  DropdownButtonFormField<String?>(
                    isExpanded: true,
                    key: ValueKey(_category),
                    initialValue: _subtype,
                    decoration: InputDecoration(labelText: l10n.alertSubtype),
                    items: [
                      DropdownMenuItem(value: null, child: Text(l10n.alertSubtypeNone)),
                      for (final s in subtypes)
                        DropdownMenuItem(value: s.id, child: Text(s.nameIn(language))),
                      DropdownMenuItem(value: _other, child: Text(l10n.alertSubtypeOther)),
                    ],
                    onChanged: (v) => setState(() => _subtype = v),
                  ),
                if (_subtype == _other)
                  TextField(
                    key: _subtypeField,
                    controller: _text,
                    maxLength: 200,
                    buildCounter: counterNearLimit,
                    decoration: InputDecoration(
                      labelText: l10n.alertSubtypeText,
                      errorText: _submitted && _text.text.trim().isEmpty
                          ? l10n.alertSubtypeTextMissing
                          : null,
                    ),
                  ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(l10n.alertSeverity, style: theme.textTheme.titleSmall),
                    FieldNote(l10n.alertSeverityHint),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      children: [
                        for (var i = 0; i <= 5; i++)
                          ChoiceChip(
                            label: Text('$i'),
                            selected: _severity == i,
                            onSelected: (selected) =>
                                setState(() => _severity = selected ? i : null),
                          ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
            FormSection(
              title: l10n.formWhere,
              hint: l10n.alertTapMap,
              children: [
                SizedBox(
                  height: 280,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: BaseMap(
                      controller: _controller,
                      initialFit: fitPlots(preselected != null ? [preselected] : plots),
                      onTap: (_, point) => _tapped(point, plots),
                      layers: [
                        ...plotLayers(plots, selectedId: _plotId),
                        if (_point case final point?)
                          MarkerLayer(
                            markers: [
                              Marker(
                                point: point,
                                width: 40,
                                height: 40,
                                alignment: Alignment.topCenter,
                                child: Icon(
                                  Icons.location_on,
                                  size: 40,
                                  color: theme.colorScheme.error,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
                KeyedSubtree(
                  key: _placeField,
                  child: DropdownButtonFormField<String?>(
                    isExpanded: true,
                    // Follows a tap on the map.
                    key: ValueKey(('plot', _plotId)),
                    initialValue: _plotId,
                    decoration: InputDecoration(
                      labelText: l10n.alertPlot,
                      errorText: missingPlace ? l10n.alertPlaceMissing : null,
                    ),
                    items: [
                      DropdownMenuItem(value: null, child: Text(l10n.alertNoPlot)),
                      for (final p in [...plots]..sort((a, b) => a.name.compareTo(b.name)))
                        DropdownMenuItem(
                          value: p.id,
                          child: Text(p.name, overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: (v) => setState(() => _plotId = v),
                  ),
                ),
              ],
            ),
            FormSection(
              title: l10n.alertDetailsPhotos,
              children: [
                TextField(
                  controller: _description,
                  minLines: 2,
                  maxLines: 6,
                  decoration: InputDecoration(labelText: l10n.alertDescription),
                ),
                PhotoPicker(
                  photos: _photos,
                  enabled: !_busy,
                  onChanged: (photos) => setState(() => _photos = photos),
                ),
              ],
            ),
            MoreFields(
              contents: l10n.alertIncidence,
              children: [
                TextField(
                  key: _incidenceField,
                  controller: _incidence,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: l10n.alertIncidence,
                    helperText: l10n.alertIncidenceHint,
                    suffixText: '%',
                    errorText: _incidenceValid ? null : l10n.alertIncidenceInvalid,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
