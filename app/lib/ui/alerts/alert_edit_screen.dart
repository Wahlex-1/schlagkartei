import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';

import '../../alerts/alert.dart';
import '../../alerts/photo_store.dart';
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
import 'alert_texts.dart';

/// Photos per alert; enough to show the problem, small for private phones.
const maxAlertPhotos = 5;

/// A new alert: tap the spot on the map, say what it is, add photos (ADR-038).
/// Works offline; the position never comes from GPS (rule 6).
class AlertEditScreen extends ConsumerStatefulWidget {
  const AlertEditScreen({this.plotId, super.key});

  /// Preselected, e.g. the plot of the running work.
  final String? plotId;

  @override
  ConsumerState<AlertEditScreen> createState() => _AlertEditScreenState();
}

class _AlertEditScreenState extends ConsumerState<AlertEditScreen> {
  final _controller = MapController();
  final _text = TextEditingController();
  final _incidence = TextEditingController();
  final _description = TextEditingController();
  final _photos = <PreparedPhoto>[];
  LatLng? _point;
  String? _plotId;
  AlertCategory? _category;

  /// A subtype id, [_other] for free text, or null for none.
  String? _subtype;
  int? _severity;
  var _busy = false;
  var _submitted = false;

  static const _other = '';

  @override
  void initState() {
    super.initState();
    _plotId = widget.plotId;
  }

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

  Future<void> _addPhoto(ImageSource source) async {
    final l10n = AppLocalizations.of(context);
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 85,
      );
      if (file == null) return;
      final photo = await preparePhoto(await file.readAsBytes());
      if (_photos.any((p) => p.sha256 == photo.sha256)) return;
      setState(() => _photos.add(photo));
    } on Object catch (e) {
      if (mounted) showSnack(context, alertErrorText(l10n, e));
    }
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
    if (category == null || (_point == null && _plotId == null) || !_incidenceValid) return;
    if (_subtype == _other && _text.text.trim().isEmpty) return;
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
    final error = theme.colorScheme.error;
    final plots = ref.watch(plotsProvider).value ?? const <PlotInfo>[];
    final byId = {for (final p in plots) p.id: p};
    final subtypes = [
      for (final s in ref.watch(alertSubtypesProvider).value ?? const <AlertSubtypeInfo>[])
        if (s.category == _category) s,
    ];
    final preselected = byId[widget.plotId];
    final missingPlace = _submitted && _point == null && _plotId == null;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.alertNew),
        actions: [TextButton(onPressed: _busy ? null : _save, child: Text(l10n.save))],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(l10n.alertTapMap, style: theme.textTheme.bodySmall),
          const SizedBox(height: 8),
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
                          child: Icon(Icons.location_on, size: 40, color: error),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String?>(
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
                DropdownMenuItem(value: p.id, child: Text(p.name)),
            ],
            onChanged: (v) => setState(() => _plotId = v),
          ),
          const SizedBox(height: 16),
          Text(l10n.alertCategory, style: theme.textTheme.titleSmall),
          const SizedBox(height: 4),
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
              child: Text(l10n.alertCategoryMissing, style: TextStyle(color: error)),
            ),
          if (_category != null && _category != AlertCategory.other) ...[
            const SizedBox(height: 8),
            DropdownButtonFormField<String?>(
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
          ],
          if (_subtype == _other)
            TextField(
              controller: _text,
              maxLength: 200,
              decoration: InputDecoration(
                labelText: l10n.alertSubtypeText,
                errorText: _submitted && _text.text.trim().isEmpty
                    ? l10n.alertSubtypeTextMissing
                    : null,
              ),
            ),
          const SizedBox(height: 16),
          Text(l10n.alertSeverity, style: theme.textTheme.titleSmall),
          Text(l10n.alertSeverityHint, style: theme.textTheme.bodySmall),
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            children: [
              for (var i = 0; i <= 5; i++)
                ChoiceChip(
                  label: Text('$i'),
                  selected: _severity == i,
                  onSelected: (selected) => setState(() => _severity = selected ? i : null),
                ),
            ],
          ),
          TextField(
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
          TextField(
            controller: _description,
            minLines: 2,
            maxLines: 6,
            decoration: InputDecoration(labelText: l10n.alertDescription),
          ),
          const SizedBox(height: 16),
          Text(l10n.alertPhotos, style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final p in _photos)
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.memory(p.bytes, width: 96, height: 96, fit: BoxFit.cover),
                    ),
                    Positioned(
                      right: 0,
                      top: 0,
                      child: IconButton.filledTonal(
                        visualDensity: VisualDensity.compact,
                        tooltip: l10n.alertPhotoRemove,
                        icon: const Icon(Icons.close, size: 16),
                        onPressed: () => setState(() => _photos.remove(p)),
                      ),
                    ),
                  ],
                ),
              if (_photos.length < maxAlertPhotos) ...[
                if (!kIsWeb)
                  OutlinedButton.icon(
                    icon: const Icon(Icons.photo_camera),
                    label: Text(l10n.alertPhotoCamera),
                    onPressed: _busy ? null : () => _addPhoto(ImageSource.camera),
                  ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.photo_library_outlined),
                  label: Text(l10n.alertPhotoGallery),
                  onPressed: _busy ? null : () => _addPhoto(ImageSource.gallery),
                ),
              ],
            ],
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            icon: const Icon(Icons.save),
            label: Text(l10n.save),
            onPressed: _busy ? null : _save,
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
