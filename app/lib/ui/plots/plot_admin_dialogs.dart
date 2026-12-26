import 'package:flutter/material.dart';

import '../../api/plot_admin_api.dart';
import '../../core/season.dart';
import '../../core/time.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../messages.dart';
import '../widgets/form_blocks.dart';
import '../widgets/sheet.dart';
import 'crop_picker.dart';
import 'plot_fields_form.dart';

/// Edits the master data of the current period; returns true if saved.
Future<bool?> showPlotFieldsDialog(BuildContext context, PlotAdminApi api, PlotInfo plot) async {
  final (varieties, catalogue) = await (api.varieties(), api.varietyCatalogue()).wait;
  if (!context.mounted) return false;
  final form = GlobalKey<PlotFieldsFormState>();
  return showAppSheet<bool>(
    context,
    builder: (context) {
      final l10n = AppLocalizations.of(context);
      return SheetForm(
        title: Text(l10n.plotEdit),
        content: SingleChildScrollView(
          child: SizedBox(
            width: 640,
            child: PlotFieldsForm(
              key: form,
              varieties: varieties,
              catalogue: catalogue,
              initial: plot,
              kindEditable: false,
              statusEditable: true,
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          FilledButton(
            onPressed: () async {
              final state = form.currentState;
              if (state == null || !state.validate()) return;
              try {
                await state.saveNewVariety(api);
                final values = state.values()..remove('kind');
                await api.updatePlot(plot.id, plot.version, values);
                if (context.mounted) Navigator.pop(context, true);
              } on Object catch (e) {
                if (context.mounted) showSheetError(context, errorText(l10n, e));
              }
            },
            child: Text(l10n.save),
          ),
        ],
      );
    },
  );
}

/// Starts a new validity period (clearing, replanting, other outline, ADR-021).
Future<bool?> showNewPeriodDialog(BuildContext context, PlotAdminApi api, PlotInfo plot) async {
  final (varieties, catalogue) = await (api.varieties(), api.varietyCatalogue()).wait;
  if (!context.mounted) return false;
  final form = GlobalKey<PlotFieldsFormState>();
  final today = AppTime.toBerlin(AppTime.nowUtc());
  var from = DateTime(today.year, today.month, today.day);
  // The new period starts at least a day after the current one.
  final first = plot.validFrom.add(const Duration(days: 1));
  if (from.isBefore(DateTime(first.year, first.month, first.day))) {
    from = DateTime(first.year, first.month, first.day);
  }
  return showAppSheet<bool>(
    context,
    builder: (context) {
      final l10n = AppLocalizations.of(context);
      return StatefulBuilder(
        builder: (context, setState) => SheetForm(
          title: Text(l10n.plotNewPeriod),
          content: SingleChildScrollView(
            child: SizedBox(
              width: 640,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(l10n.plotNewPeriodHint),
                  const SizedBox(height: 12),
                  DateField(
                    label: l10n.plotNewPeriodFrom,
                    value: DateTime.utc(from.year, from.month, from.day),
                    first: first,
                    last: DateTime(from.year + 2),
                    onChanged: (d) => setState(() => from = DateTime(d.year, d.month, d.day)),
                  ),
                  const SizedBox(height: 12),
                  PlotFieldsForm(
                    key: form,
                    varieties: varieties,
                    catalogue: catalogue,
                    initial: plot,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
            FilledButton(
              onPressed: () async {
                final state = form.currentState;
                if (state == null || !state.validate()) return;
                try {
                  await state.saveNewVariety(api);
                  await api.startSuccessor(plot.id, plot.version, from, state.values());
                  if (context.mounted) Navigator.pop(context, true);
                } on Object catch (e) {
                  if (context.mounted) showSheetError(context, errorText(l10n, e));
                }
              },
              child: Text(l10n.save),
            ),
          ],
        ),
      );
    },
  );
}

/// Adds the crop of an arable plot for one season.
Future<bool?> showAddCropDialog(
  BuildContext context,
  PlotAdminApi api,
  PlotInfo plot, {
  required bool withPurpose,
}) => showAppSheet<bool>(
  context,
  builder: (context) => AddCropForm(
    searchBvl: api.searchBvlCrops,
    withPurpose: withPurpose,
    onSave: (season, crop) => api.addCrop(plot.id, season, crop),
  ),
);

/// Season and crop, picked from the list instead of typing an EPPO code (ADR-109).
class AddCropForm extends StatefulWidget {
  const AddCropForm({
    required this.searchBvl,
    required this.onSave,
    this.withPurpose = false,
    super.key,
  });

  final Future<List<BvlCropHit>> Function(String query) searchBvl;
  final Future<void> Function(int season, PickedCrop crop) onSave;

  /// The server keeps the intended use of a crop (ADR-113).
  final bool withPurpose;

  @override
  State<AddCropForm> createState() => _AddCropFormState();
}

class _AddCropFormState extends State<AddCropForm> {
  final _season = TextEditingController(text: '${seasonOf(DateTime.now())}');
  PickedCrop? _crop;
  var _submitted = false;
  var _busy = false;

  @override
  void dispose() {
    _season.dispose();
    super.dispose();
  }

  int? get _year {
    final year = int.tryParse(_season.text.trim());
    return year != null && year >= 1900 && year <= 2100 ? year : null;
  }

  Future<void> _save() async {
    setState(() => _submitted = true);
    final year = _year;
    final crop = _crop;
    if (year == null || crop == null) return;
    setState(() => _busy = true);
    try {
      await widget.onSave(year, crop);
      if (mounted) Navigator.pop(context, true);
    } on Object catch (e) {
      if (mounted) showSheetError(context, errorText(AppLocalizations.of(context), e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SheetForm(
      title: Text(l10n.plotAddCrop),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _season,
            decoration: InputDecoration(
              labelText: l10n.plotCropSeason,
              errorText: _submitted && _year == null ? l10n.plotYearInvalid : null,
            ),
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 12),
          CropField(
            value: _crop,
            searchBvl: widget.searchBvl,
            withPurpose: widget.withPurpose,
            error: _submitted && _crop == null ? l10n.fertRequired : null,
            onChanged: (crop) => setState(() => _crop = crop),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
        FilledButton(onPressed: _busy ? null : _save, child: Text(l10n.add)),
      ],
    );
  }
}
