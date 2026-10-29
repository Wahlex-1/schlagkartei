import 'dart:async';

import 'package:flutter/material.dart';

import '../../api/plot_admin_api.dart';
import '../../core/units.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/geometry.dart';
import '../../plots/plot.dart';
import '../messages.dart';

/// A parcel chosen for a plot, with its outline for the map preview.
class PickedParcel {
  PickedParcel({
    required this.districtNumber,
    required this.district,
    required this.parcelNumber,
    required this.shareM2,
    this.cadastralParcelId,
    this.flur = 0,
    this.parcelAreaM2,
    this.siteName,
    this.siteNumber,
    this.owned,
    this.cooperativeDelivery,
    this.polygons = const [],
  });

  factory PickedParcel.fromCadastre(CadastralParcel p, District district) => PickedParcel(
    districtNumber: p.districtNumber,
    district: district.name,
    parcelNumber: p.label,
    cadastralParcelId: p.id,
    flur: p.flur,
    parcelAreaM2: p.areaM2,
    shareM2: p.areaM2,
    polygons: p.polygons,
  );

  factory PickedParcel.fromPlot(PlotParcelInfo p) => PickedParcel(
    districtNumber: p.districtNumber,
    district: p.district,
    parcelNumber: p.parcelNumber,
    cadastralParcelId: p.cadastralParcelId,
    flur: p.flur,
    parcelAreaM2: p.parcelAreaM2,
    shareM2: p.shareM2,
    siteName: p.siteName,
    siteNumber: p.siteNumber,
    owned: p.owned,
    cooperativeDelivery: p.cooperativeDelivery,
    polygons: p.polygons,
  );

  final String districtNumber;
  final String district;
  final String parcelNumber;
  final String? cadastralParcelId;
  final int flur;
  final double? parcelAreaM2;
  double shareM2;
  String? siteName;
  String? siteNumber;
  bool? owned;
  bool? cooperativeDelivery;
  final List<PolygonRings> polygons;

  String get key => cadastralParcelId ?? '$districtNumber:$parcelNumber';

  Map<String, Object?> toInput() => {
    'district_number': districtNumber,
    'parcel_number': parcelNumber,
    'cadastral_parcel_id': cadastralParcelId,
    'flur': flur,
    'district': district,
    'share_m2': shareM2,
    'site_name': siteName,
    'site_number': siteNumber,
    'owned': owned,
    'cooperative_delivery': cooperativeDelivery,
  };
}

/// Choose parcels by district and number, e.g. "447, 448, 1230/2" (ADR-020).
class ParcelPicker extends StatefulWidget {
  const ParcelPicker({
    required this.api,
    required this.parcels,
    required this.onChanged,
    super.key,
  });

  final PlotAdminApi api;
  final List<PickedParcel> parcels;
  final VoidCallback onChanged;

  @override
  State<ParcelPicker> createState() => _ParcelPickerState();
}

class _ParcelPickerState extends State<ParcelPicker> {
  final _numbers = TextEditingController();
  District? _district;
  var _busy = false;

  @override
  void dispose() {
    _numbers.dispose();
    super.dispose();
  }

  Future<void> _lookup() async {
    final district = _district;
    final numbers = _numbers.text
        .split(RegExp('[,;\\s]+'))
        .map((n) => n.trim())
        .where((n) => n.isNotEmpty)
        .toList();
    if (district == null || numbers.isEmpty) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final (found, missing) = await widget.api.lookupParcels(district.number, numbers);
      final known = {for (final p in widget.parcels) p.key};
      for (final p in found) {
        final picked = PickedParcel.fromCadastre(p, district);
        if (known.add(picked.key)) widget.parcels.add(picked);
      }
      widget.onChanged();
      _numbers.clear();
      if (missing.isNotEmpty && mounted) {
        showSnack(context, l10n.parcelNotFound(missing.join(', ')));
      }
    } on Object catch (e) {
      if (mounted) showSnack(context, errorText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
            SizedBox(
              width: 260,
              child: Autocomplete<District>(
                displayStringForOption: (d) => d.name,
                optionsBuilder: (value) async {
                  if (value.text.trim().length < 2) return const [];
                  try {
                    return await widget.api.districts(value.text.trim());
                  } on Object {
                    return const [];
                  }
                },
                onSelected: (d) => setState(() => _district = d),
                fieldViewBuilder: (context, controller, focus, onSubmit) => TextField(
                  controller: controller,
                  focusNode: focus,
                  decoration: InputDecoration(
                    labelText: l10n.parcelDistrictSearch,
                    helperText: _district == null
                        ? null
                        : '${_district!.number} · ${_district!.county}',
                  ),
                ),
              ),
            ),
            SizedBox(
              width: 260,
              child: TextField(
                controller: _numbers,
                decoration: InputDecoration(
                  labelText: l10n.parcelNumbers,
                  hintText: l10n.parcelNumbersHint,
                ),
                onSubmitted: (_) => unawaited(_lookup()),
              ),
            ),
            FilledButton.tonalIcon(
              onPressed: _busy || _district == null ? null : _lookup,
              icon: _busy
                  ? const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.search),
              label: Text(l10n.parcelLookup),
            ),
          ],
        ),
        const SizedBox(height: 8),
        for (final p in widget.parcels)
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Wrap(
                spacing: 16,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 200,
                    child: Text(
                      '${p.district} ${p.parcelNumber}',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                  if (p.parcelAreaM2 != null) Text(Units.squareMetres(p.parcelAreaM2!, locale)),
                  SizedBox(
                    width: 120,
                    child: TextFormField(
                      initialValue: p.shareM2.toStringAsFixed(0),
                      decoration: InputDecoration(labelText: l10n.parcelShare, isDense: true),
                      keyboardType: TextInputType.number,
                      onChanged: (v) {
                        final value = double.tryParse(v.replaceAll(',', '.'));
                        if (value != null && value > 0) {
                          p.shareM2 = value;
                          widget.onChanged();
                        }
                      },
                    ),
                  ),
                  SizedBox(
                    width: 160,
                    child: TextFormField(
                      initialValue: p.siteName,
                      decoration: InputDecoration(labelText: l10n.parcelSite, isDense: true),
                      onChanged: (v) => p.siteName = v.trim().isEmpty ? null : v.trim(),
                    ),
                  ),
                  FilterChip(
                    label: Text(p.owned ?? true ? l10n.parcelOwned : l10n.parcelLeased),
                    selected: p.owned ?? true,
                    onSelected: (v) => setState(() => p.owned = v),
                  ),
                  FilterChip(
                    label: Text(l10n.parcelCooperative),
                    selected: p.cooperativeDelivery ?? false,
                    onSelected: (v) => setState(() => p.cooperativeDelivery = v),
                  ),
                  IconButton(
                    tooltip: l10n.parcelRemove,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () {
                      widget.parcels.remove(p);
                      widget.onChanged();
                    },
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
