import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/gen/app_localizations.dart';
import '../../plots/crop_catalog.dart';
import '../../plots/crop_purpose.dart';
import '../../plots/plot.dart';
import '../../spray/spray_application.dart';
import '../../sync/server_features.dart';
import '../widgets/sheet.dart';

/// A [purpose] of the crop [code] in words; a key of a newer server as it is.
String purposeText(AppLocalizations l10n, String code, String purpose) => switch ((code, purpose)) {
  ('ZEAMX', CropPurpose.grain) => l10n.purposeMaizeGrain,
  ('ZEAMX', CropPurpose.silage) => l10n.purposeMaizeSilage,
  ('ZEAMX', CropPurpose.feed) => l10n.purposeMaizeFeed,
  ('SOLTU', CropPurpose.seed) => l10n.purposeSeedPotato,
  (_, CropPurpose.grain) => l10n.purposeGrain,
  (_, CropPurpose.silage) => l10n.purposeSilage,
  (_, CropPurpose.ccm) => l10n.purposeCcm,
  (_, CropPurpose.feed) || (_, CropPurpose.forage) => l10n.purposeForage,
  (_, CropPurpose.biofuel) => l10n.purposeBiofuel,
  (_, CropPurpose.seed) => l10n.purposeSeed,
  (_, CropPurpose.ware) => l10n.purposeWare,
  (_, CropPurpose.processing) => l10n.purposeProcessing,
  (_, CropPurpose.starch) => l10n.purposeStarch,
  (_, CropPurpose.qualityAb) => l10n.purposeQualityAb,
  (_, CropPurpose.qualityC) => l10n.purposeQualityC,
  (_, CropPurpose.qualityE) => l10n.purposeQualityE,
  (_, CropPurpose.brewing) => l10n.purposeBrewing,
  (_, CropPurpose.wholecrop) => l10n.purposeWholecrop,
  (_, CropPurpose.oil) => l10n.purposeOil,
  (_, CropPurpose.fibre) => l10n.purposeFibre,
  (_, CropPurpose.wine) => l10n.purposeWine,
  _ => purpose,
};

/// Crop with its purpose, "Winterweichweizen, E-Weizen"; the name alone where it says
/// it already ("Körnermais").
String cropTitle(AppLocalizations l10n, CropKey c) => [
  c.name,
  if (c.purpose case final p? when p != purposeOfName(c.code, c.name)) purposeText(l10n, c.code, p),
].join(', ');

String cropInfoTitle(AppLocalizations l10n, PlotCropInfo c) =>
    cropTitle(l10n, (code: c.cropEppoCode, name: c.cropName, purpose: c.purpose));

/// Crop of a record with the purpose kept with it: "Mais, Körnermais (ZEAMX)".
String recordedCropText(AppLocalizations l10n, ApplicationPlot p) {
  final code = p.cropEppoCode;
  final name = arableCrops.where((c) => c.code == code).firstOrNull?.bvlName;
  if (name == null) return code;
  return '${cropTitle(l10n, (code: code, name: name, purpose: p.cropPurpose))} ($code)';
}

/// Whether the server keeps the purpose of a crop; older ones would drop it.
bool takesPurpose(WidgetRef ref) =>
    ref.watch(serverFeaturesProvider).value?.contains(ServerFeature.cropPurpose) ?? false;

/// Chooses the purpose of [crop]. What the name says is preselected and not stored.
class PurposeField extends StatelessWidget {
  const PurposeField({required this.crop, required this.onChanged, super.key});

  final CropKey crop;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final named = purposeOfName(crop.code, crop.name);
    final current = crop.purpose ?? named;
    final offered = purposesOf(crop.code, crop.name);
    return DropdownButtonFormField<String?>(
      key: ValueKey((crop, 'purpose')),
      initialValue: current,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: l10n.purposeTitle,
        helperText: current == null ? l10n.purposeHint : null,
        helperMaxLines: 3,
      ),
      items: [
        if (named == null) DropdownMenuItem(child: Text(l10n.purposeNone)),
        for (final p in {...offered, ?current})
          DropdownMenuItem(value: p, child: Text(purposeText(l10n, crop.code, p))),
      ],
      onChanged: (p) => onChanged(p == named ? null : p),
    );
  }
}

/// Asks for the purpose of [crop]; null when cancelled.
Future<({String? purpose})?> pickPurpose(BuildContext context, CropKey crop) =>
    showAppSheet<({String? purpose})>(context, builder: (_) => _PurposeSheet(crop: crop));

class _PurposeSheet extends StatefulWidget {
  const _PurposeSheet({required this.crop});

  final CropKey crop;

  @override
  State<_PurposeSheet> createState() => _PurposeSheetState();
}

class _PurposeSheetState extends State<_PurposeSheet> {
  late String? _purpose = widget.crop.purpose;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (:code, :name, purpose: _) = widget.crop;
    return SheetForm(
      title: Text(name),
      content: PurposeField(
        crop: (code: code, name: name, purpose: _purpose),
        onChanged: (p) => setState(() => _purpose = p),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(
          onPressed: () => Navigator.pop(context, (purpose: _purpose)),
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
