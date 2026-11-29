import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/plot_admin_api.dart';
import '../../farm/farm_type.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import 'plot_texts.dart';

/// Editable master data of a plot; [values] returns them as the admin API expects.
class PlotFieldsForm extends ConsumerStatefulWidget {
  const PlotFieldsForm({
    required this.varieties,
    this.initial,
    this.kindEditable = true,
    this.statusEditable = false,
    super.key,
  });

  final List<Variety> varieties;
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

  bool validate() => _form.currentState?.validate() ?? false;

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
    String? decimalCheck(String? v) =>
        v == null || v.trim().isEmpty || _decimal(v) != null ? null : l10n.plotRowSpacing;
    Widget field(
      TextEditingController c,
      String label, {
      bool number = false,
      double width = 200,
    }) => SizedBox(
      width: width,
      child: TextFormField(
        controller: c,
        decoration: InputDecoration(labelText: label),
        keyboardType: number ? const TextInputType.numberWithOptions(decimal: true) : null,
        validator: number ? decimalCheck : null,
      ),
    );
    final vineyard = _kind == PlotKind.vineyard;
    final varieties = [...widget.varieties.where((v) => v.active || v.id == _varietyId)]
      ..sort((a, b) => a.name.compareTo(b.name));

    return Form(
      key: _form,
      child: Wrap(
        spacing: 16,
        runSpacing: 8,
        children: [
          SizedBox(
            width: 416,
            child: TextFormField(
              controller: _name,
              decoration: InputDecoration(labelText: l10n.plotName),
              validator: (v) => v == null || v.trim().isEmpty ? l10n.plotName : null,
            ),
          ),
          field(_fieldName, l10n.plotFieldName, width: 416),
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
            SizedBox(
              width: 200,
              child: DropdownButtonFormField<String?>(
                initialValue: _varietyId,
                decoration: InputDecoration(labelText: l10n.plotVariety),
                items: [
                  DropdownMenuItem(value: null, child: Text(l10n.plotVarietyNone)),
                  for (final v in varieties) DropdownMenuItem(value: v.id, child: Text(v.name)),
                ],
                onChanged: (v) => setState(() => _varietyId = v),
              ),
            ),
            field(_rootstock, l10n.plotRootstock),
            field(_plantingYear, l10n.plotPlantingYear, number: true),
            field(_rowCount, l10n.plotRowCount, number: true),
            field(_rowSpacing, l10n.plotRowSpacing, number: true),
            field(_vineSpacing, l10n.plotVineSpacing, number: true),
            field(_azimuth, l10n.plotRowAzimuth, number: true),
            field(_training, l10n.plotTrainingSystem),
          ],
          if (widget.statusEditable)
            SizedBox(
              width: 632,
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.plotFallow),
                subtitle: Text(l10n.plotFallowHint),
                value: _fallow,
                onChanged: (v) => setState(() => _fallow = v),
              ),
            ),
          SizedBox(
            width: 632,
            child: TextFormField(
              controller: _notes,
              decoration: InputDecoration(labelText: l10n.plotNotes),
              maxLines: 3,
              minLines: 1,
            ),
          ),
        ],
      ),
    );
  }
}
