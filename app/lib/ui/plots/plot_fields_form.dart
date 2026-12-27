import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/api_exception.dart';
import '../../api/plot_admin_api.dart';
import '../../farm/farm_type.dart';
import '../../farm/modules.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../widgets/app_page.dart';
import '../widgets/form_parts.dart';
import 'plot_texts.dart';
import 'variety_picker.dart';

/// Editable master data of a plot; [values] returns them as the admin API expects.
class PlotFieldsForm extends ConsumerStatefulWidget {
  const PlotFieldsForm({
    required this.varieties,
    this.catalogue = const [],
    this.initial,
    this.kindEditable = true,
    this.statusEditable = false,
    super.key,
  });

  final List<Variety> varieties;

  /// Known varieties the farm may not have yet; picking one creates it on save.
  final List<CatalogueVariety> catalogue;
  final PlotInfo? initial;

  /// The use of a plot is fixed once created; a change needs a new period.
  final bool kindEditable;

  /// Only an existing plot can lie fallow; a new period always starts planted.
  final bool statusEditable;

  @override
  ConsumerState<PlotFieldsForm> createState() => PlotFieldsFormState();
}

class PlotFieldsFormState extends ConsumerState<PlotFieldsForm> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial?.unitName);
  late final _fieldName = TextEditingController(text: widget.initial?.fieldName);
  late final _rootstock = TextEditingController(text: widget.initial?.rootstock);
  late final _plantingYear = TextEditingController(text: _text(widget.initial?.plantingYear));
  late final _rowCount = TextEditingController(text: _text(widget.initial?.rowCount));
  late final _rowSpacing = TextEditingController(text: _text(widget.initial?.rowSpacingM));
  late final _vineSpacing = TextEditingController(text: _text(widget.initial?.vineSpacingM));
  late final _azimuth = TextEditingController(text: _text(widget.initial?.rowAzimuthDeg));
  late final _training = TextEditingController(text: widget.initial?.trainingSystem);
  late final _notes = TextEditingController(text: widget.initial?.notes);
  // A farm with one branch only creates plots of that kind (ADR-061).
  FarmType get _farm => ref.read(farmTypeProvider).value ?? FarmType.all;
  late var _kind = widget.initial?.kind ?? _farm.onlyKind ?? PlotKind.vineyard;
  late String? _varietyId = widget.initial?.varietyId;
  // Picked but not yet a variety of the farm; created by [saveNewVariety].
  VarietyOption? _newVariety;
  late var _fallow = widget.initial?.status == PlotStatus.cleared;

  static String _text(Object? v) => v == null ? '' : '$v'.replaceAll('.', ',');

  @override
  void dispose() {
    for (final c in [
      _name,
      _fieldName,
      _rootstock,
      _plantingYear,
      _rowCount,
      _rowSpacing,
      _vineSpacing,
      _azimuth,
      _training,
      _notes,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  PlotKind get kind => _kind;

  /// Checks the fields and goes to the first wrong one.
  bool validate() => checkForm(context, _form);

  /// Creates a variety picked from the list of known ones; call before [values].
  Future<void> saveNewVariety(PlotAdminApi api) async {
    final pending = _newVariety;
    if (pending == null || _kind != PlotKind.vineyard) return;
    String id;
    try {
      id = (await api.createVariety(pending.name, isRed: pending.isRed)).id;
    } on ApiException catch (e) {
      if (e.code != 'variety_name_taken') rethrow;
      // Created meanwhile, e.g. by a second try after a failed save.
      final name = pending.name.toLowerCase();
      id = (await api.varieties()).firstWhere((v) => v.name.toLowerCase() == name).id;
    }
    if (!mounted) return;
    setState(() {
      _varietyId = id;
      _newVariety = null;
    });
  }

  Future<void> _pickVariety(List<VarietyOption> options) async {
    final choice = await pickVariety(context, options);
    if (choice == null || !mounted) return;
    setState(() {
      switch (choice) {
        case NoVariety():
          _varietyId = null;
          _newVariety = null;
        case PickedVariety(:final option) when option.own:
          _varietyId = option.id;
          _newVariety = null;
        case PickedVariety(:final option):
          _varietyId = null;
          _newVariety = option;
      }
    });
  }

  static double? _decimal(String text) => double.tryParse(text.trim().replaceAll(',', '.'));

  static String? _orNull(String text) => text.trim().isEmpty ? null : text.trim();

  Map<String, Object?> values() {
    final vineyard = _kind == PlotKind.vineyard;
    return {
      'name': _name.text.trim(),
      'field_name': _orNull(_fieldName.text),
      'kind': _kind.name,
      'variety_id': vineyard ? _varietyId : null,
      'rootstock': vineyard ? _orNull(_rootstock.text) : null,
      'planting_year': vineyard ? int.tryParse(_plantingYear.text.trim()) : null,
      'row_count': vineyard ? int.tryParse(_rowCount.text.trim()) : null,
      'row_spacing_m': vineyard ? _decimal(_rowSpacing.text) : null,
      'vine_spacing_m': vineyard ? _decimal(_vineSpacing.text) : null,
      'row_azimuth_deg': vineyard ? _decimal(_azimuth.text) : null,
      'training_system': vineyard ? _orNull(_training.text) : null,
      'notes': _orNull(_notes.text),
      if (widget.statusEditable) 'status': (_fallow ? PlotStatus.cleared : PlotStatus.active).name,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    Widget field(TextEditingController c, String label, {PlotNumber? number}) => TextFormField(
      controller: c,
      decoration: InputDecoration(labelText: label),
      keyboardType: switch (number) {
        null => null,
        PlotNumber.year || PlotNumber.rows => TextInputType.number,
        _ => const TextInputType.numberWithOptions(decimal: true),
      },
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: number == null
          ? null
          : (v) => plotNumberValid(number, v ?? '') ? null : plotNumberHint(l10n, number),
    );
    final vineyard = _kind == PlotKind.vineyard;
    // Beyond variety and size only with the plot description (ADR-099); hidden
    // values are kept and sent back unchanged. The training is yearly there.
    final described = ref.watch(farmModulesProvider).value?.plotDescription ?? false;
    final varietyChoices = varietyOptions(
      widget.varieties,
      widget.catalogue,
      current: widget.initial?.varietyId,
    );
    final varietyName =
        _newVariety?.name ??
        varietyChoices.where((o) => o.own && o.id == _varietyId).firstOrNull?.name;

    return Form(
      key: _form,
      autovalidateMode: AutovalidateMode.onUserInteractionIfError,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: spaced([
          TextFormField(
            controller: _name,
            decoration: InputDecoration(labelText: l10n.plotName),
            validator: (v) => v == null || v.trim().isEmpty ? l10n.workNameRequired : null,
          ),
          field(_fieldName, l10n.plotFieldNameOptional),
          if (widget.kindEditable && _farm.both)
            SegmentedButton<PlotKind>(
              segments: [
                for (final k in PlotKind.values)
                  ButtonSegment(value: k, label: Text(plotKindText(l10n, k))),
              ],
              selected: {_kind},
              onSelectionChanged: (s) => setState(() => _kind = s.first),
            ),
          if (vineyard) ...[
            PickField(
              label: l10n.plotVariety,
              value: varietyName ?? l10n.plotVarietyNone,
              icon: Icons.search,
              onTap: () => _pickVariety(varietyChoices),
            ),
            if (described) ...[
              field(_plantingYear, l10n.plotPlantingYear, number: PlotNumber.year),
              MoreFields(
                contents: l10n.plotMoreContents,
                hasValue: [
                  _rootstock,
                  _rowCount,
                  _rowSpacing,
                  _vineSpacing,
                  _azimuth,
                ].any((c) => c.text.isNotEmpty),
                children: [
                  field(_rootstock, l10n.plotRootstock),
                  FieldRow(
                    children: [
                      field(_rowCount, l10n.plotRowCount, number: PlotNumber.rows),
                      field(_azimuth, l10n.plotRowAzimuth, number: PlotNumber.azimuth),
                    ],
                  ),
                  FieldRow(
                    children: [
                      field(_rowSpacing, l10n.plotRowSpacing, number: PlotNumber.spacing),
                      field(_vineSpacing, l10n.plotVineSpacing, number: PlotNumber.spacing),
                    ],
                  ),
                ],
              ),
            ],
          ],
          if (widget.statusEditable)
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.plotFallow),
              subtitle: Text(l10n.plotFallowHint),
              value: _fallow,
              onChanged: (v) => setState(() => _fallow = v),
            ),
          TextFormField(
            controller: _notes,
            decoration: InputDecoration(labelText: l10n.sprayNotes),
            maxLines: 3,
            minLines: 1,
          ),
        ]),
      ),
    );
  }
}

/// The number fields of a plot, with the limits the server checks.
enum PlotNumber { year, rows, spacing, azimuth }

final _wholeNumber = RegExp(r'^\d+$');
final _decimalNumber = RegExp(r'^\d+([.,]\d+)?$');

/// Empty is valid (the fields are optional); "1e9", "1.5 Jahre" are not.
bool plotNumberValid(PlotNumber kind, String text) {
  final t = text.trim();
  if (t.isEmpty) return true;
  switch (kind) {
    case PlotNumber.year:
      final v = _wholeNumber.hasMatch(t) ? int.tryParse(t) : null;
      return v != null && v >= 1900 && v <= 2100;
    case PlotNumber.rows:
      final v = _wholeNumber.hasMatch(t) ? int.tryParse(t) : null;
      return v != null && v >= 1 && v <= 100000;
    case PlotNumber.spacing:
      final v = _decimalNumber.hasMatch(t) ? double.tryParse(t.replaceAll(',', '.')) : null;
      return v != null && v > 0 && v < 1000;
    case PlotNumber.azimuth:
      final v = _decimalNumber.hasMatch(t) ? double.tryParse(t.replaceAll(',', '.')) : null;
      return v != null && v < 360;
  }
}

String plotNumberHint(AppLocalizations l10n, PlotNumber kind) => switch (kind) {
  PlotNumber.year => l10n.plotYearInvalid,
  PlotNumber.rows => l10n.plotRowCountInvalid,
  PlotNumber.spacing => l10n.plotSpacingInvalid,
  PlotNumber.azimuth => l10n.plotAzimuthInvalid,
};
