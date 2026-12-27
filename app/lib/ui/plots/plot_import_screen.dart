import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../api/api_exception.dart';
import '../../auth/auth_controller.dart';
import '../../core/units.dart';
import '../../farm/farm_type.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../../plots/plot_import.dart';
import '../messages.dart';
import '../widgets/app_page.dart';
import '../widgets/inset_group.dart';

String plotImportErrorText(AppLocalizations l10n, Object error) => switch (error) {
  ApiException(code: 'pdf_unreadable') => l10n.plotImportPdfUnreadable,
  ApiException(code: 'pdf_too_large') => l10n.plotImportPdfTooLarge,
  ApiException(code: 'not_fnn') => l10n.plotImportNotFnn,
  ApiException(code: 'not_wip') => l10n.plotImportNotWip,
  ApiException(code: 'parcel_taken') => l10n.plotImportParcelTaken,
  _ => errorText(l10n, error),
};

String plotImportWarningText(AppLocalizations l10n, String code) => switch (code) {
  'parcel_not_in_cadastre' => l10n.plotImportWarnParcelNotInCadastre,
  'partial_parcel' => l10n.plotImportWarnPartialParcel,
  'parcel_taken' => l10n.plotImportWarnParcelTaken,
  'variety_colour_unknown' => l10n.plotImportWarnVarietyColourUnknown,
  'variety_missing' => l10n.plotImportWarnVarietyMissing,
  'crop_unknown' => l10n.plotImportWarnCropUnknown,
  'no_geometry' => l10n.plotImportWarnNoGeometry,
  'vine_cleared' => l10n.plotImportWarnVineCleared,
  _ => code,
};

/// Plots from the FNN and the Weinbaukartei for setting up a farm; admin, online (ADR-057).
class PlotImportScreen extends ConsumerStatefulWidget {
  const PlotImportScreen({super.key});

  @override
  ConsumerState<PlotImportScreen> createState() => _PlotImportScreenState();
}

typedef _Pdf = ({String name, Uint8List bytes});

class _PlotImportScreenState extends ConsumerState<PlotImportScreen> {
  _Pdf? _fnn;
  _Pdf? _wip;
  ImportPreview? _preview;
  final Set<String> _chosen = {};
  bool _busy = false;

  FarmType get _farm => ref.read(farmTypeProvider).value ?? FarmType.all;

  Future<_Pdf?> _pick() async {
    final file = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: ['pdf']);
    if (file == null) return null;
    return (name: file.name, bytes: await file.readAsBytes());
  }

  Future<void> _choose({required bool fnn}) async {
    final l10n = AppLocalizations.of(context);
    try {
      final pdf = await _pick();
      if (pdf == null || !mounted) return;
      setState(() {
        if (fnn) {
          _fnn = pdf;
        } else {
          _wip = pdf;
        }
        _preview = null;
      });
    } on Object catch (e) {
      if (mounted) showSnack(context, errorText(l10n, e));
    }
  }

  Future<void> _read() async {
    final api = ref.read(servicesProvider)?.plotAdmin;
    if (api == null) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final preview = await api.importPreview(fnn: _fnn?.bytes, wip: _wip?.bytes);
      if (!mounted) return;
      setState(() {
        _preview = preview;
        _chosen
          ..clear()
          ..addAll([
            for (final p in preview.proposals)
              if (p.creatable && _farm.allows(p.kind)) p.key,
          ]);
      });
    } on Object catch (e) {
      if (mounted) showSnack(context, plotImportErrorText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _create(List<ImportProposal> chosen) async {
    final services = ref.read(servicesProvider);
    final api = services?.plotAdmin;
    if (api == null || chosen.isEmpty) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final count = await api.importApply(chosen);
      await services?.plots.refresh();
      await services?.scheduler?.runNow();
      if (!mounted) return;
      showSnack(context, l10n.plotImportCreated(count));
      context.pop(true);
    } on Object catch (e) {
      if (mounted) showSnack(context, plotImportErrorText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final preview = _preview;
    final farm = ref.watch(farmTypeProvider).value ?? FarmType.all;
    // Only the plots of the farm's branches are offered (ADR-061).
    final offered = [
      for (final p in preview?.proposals ?? const <ImportProposal>[])
        if (farm.allows(p.kind)) p,
    ];
    final creatable = [
      for (final p in offered)
        if (p.creatable) p,
    ];
    final existing = offered.length - creatable.length;
    final chosen = [
      for (final p in creatable)
        if (_chosen.contains(p.key)) p,
    ];
    final chosenArea = chosen.fold<double>(0, (s, p) => s + p.areaM2);

    Widget pdfTile(String title, _Pdf? pdf, {required bool fnn}) => ListTile(
      leading: const Icon(Icons.picture_as_pdf_outlined),
      title: Text(title),
      subtitle: Text(pdf?.name ?? l10n.plotImportChoose),
      trailing: const Icon(Icons.chevron_right),
      onTap: _busy ? null : () => _choose(fnn: fnn),
    );

    Widget proposalTile(ImportProposal p) => CheckboxListTile(
      value: _chosen.contains(p.key),
      onChanged: _busy
          ? null
          : (on) => setState(() => (on ?? false) ? _chosen.add(p.key) : _chosen.remove(p.key)),
      title: Text(p.name),
      subtitle: Text(
        [
          [
            Units.area(p.areaM2, locale),
            if (p.variety != null)
              p.varietyIsNew ? '${p.variety} (${l10n.plotImportNewVariety})' : p.variety!,
            ?p.rootstock,
            if (p.plantingYear != null) '${p.plantingYear}',
            for (final c in p.crops) '${c.season}: ${c.name}',
          ].join(' · '),
          l10n.plotImportParcels(
            [
              for (final x in p.parcels)
                if (x.takenBy == null) x.number,
            ].join(', '),
          ),
          for (final w in p.warnings)
            if (w != 'variety_new') '⚠ ${plotImportWarningText(l10n, w)}',
        ].join('\n'),
      ),
      isThreeLine: true,
      controlAffinity: ListTileControlAffinity.leading,
    );

    final vineyards = [
      for (final p in creatable)
        if (p.kind == PlotKind.vineyard) p,
    ];
    final arable = [
      for (final p in creatable)
        if (p.kind == PlotKind.arable) p,
    ];

    return AppPage(
      title: l10n.plotImportTitle,
      // The setup on the overview opens it by its address.
      backTo: '/',
      body: ListView(
        padding: EdgeInsets.only(bottom: 24 + MediaQuery.paddingOf(context).bottom),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
            child: Text(l10n.plotImportHint),
          ),
          InsetGroup(
            footer: l10n.plotImportPrivacy,
            children: [
              pdfTile(l10n.plotImportFnn, _fnn, fnn: true),
              if (farm.vineyard) pdfTile(l10n.plotImportWip, _wip, fnn: false),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: FilledButton(
              onPressed: _busy || (_fnn == null && _wip == null) ? null : _read,
              child: Text(_busy && preview == null ? l10n.plotImportReading : l10n.plotImportRead),
            ),
          ),
          if (_busy) const LinearProgressIndicator(),
          if (preview != null) ...[
            if (creatable.isEmpty)
              Padding(padding: const EdgeInsets.all(20), child: Text(l10n.plotImportNothing)),
            if (vineyards.isNotEmpty)
              InsetGroup(
                header: l10n.plotImportVineyards,
                dividerIndent: 72,
                children: [for (final p in vineyards) proposalTile(p)],
              ),
            if (arable.isNotEmpty)
              InsetGroup(
                header: l10n.plotImportArable,
                dividerIndent: 72,
                children: [for (final p in arable) proposalTile(p)],
              ),
            if (preview.loadedDistricts.isNotEmpty || preview.failedDistricts.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                child: Text(
                  [
                    if (preview.loadedDistricts.isNotEmpty)
                      l10n.plotImportDistrictsLoaded(preview.loadedDistricts.join(', ')),
                    if (preview.failedDistricts.isNotEmpty)
                      l10n.plotImportDistrictsFailed(preview.failedDistricts.join(', ')),
                  ].join('\n'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            if (existing > 0 || preview.skippedUses.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                child: Text(
                  [
                    if (existing > 0) l10n.plotImportExisting(existing),
                    if (preview.skippedUses.isNotEmpty)
                      l10n.plotImportSkipped(preview.skippedUses.join(', ')),
                  ].join('\n'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            if (creatable.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.plotImportSelected(chosen.length, Units.area(chosenArea, locale)),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    FilledButton(
                      onPressed: _busy || chosen.isEmpty ? null : () => _create(chosen),
                      child: Text(l10n.plotImportCreate(chosen.length)),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}
