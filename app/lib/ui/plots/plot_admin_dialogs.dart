import 'package:flutter/material.dart';

import '../../api/plot_admin_api.dart';
import '../../core/season.dart';
import '../../core/time.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../messages.dart';
import '../widgets/sheet.dart';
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
                if (context.mounted) showSnack(context, errorText(l10n, e));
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
  return showAppSheet<bool>(
    context,
    builder: (context) {
      final l10n = AppLocalizations.of(context);
      final locale = Localizations.localeOf(context).toLanguageTag();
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
                  OutlinedButton.icon(
                    icon: const Icon(Icons.event),
                    label: Text(
                      '${l10n.plotNewPeriodFrom}: ${MaterialLocalizations.of(context).formatCompactDate(from)}',
                    ),
                    onPressed: () async {
                      final picked = await pickDate(
                        context: context,
                        initialDate: from,
                        firstDate: plot.validFrom.add(const Duration(days: 1)),
                        lastDate: DateTime(from.year + 2),
                        locale: Locale(locale.split('-').first),
                      );
                      if (picked != null) setState(() => from = picked);
                    },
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
                  if (context.mounted) showSnack(context, errorText(l10n, e));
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
Future<bool?> showAddCropDialog(BuildContext context, PlotAdminApi api, PlotInfo plot) {
  final season = TextEditingController(text: '${seasonOf(DateTime.now())}');
  final eppo = TextEditingController();
  final name = TextEditingController();
  return showAppSheet<bool>(
    context,
    builder: (context) {
      final l10n = AppLocalizations.of(context);
      return SheetForm(
        title: Text(l10n.plotAddCrop),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: season,
              decoration: InputDecoration(labelText: l10n.plotCropSeason),
              keyboardType: TextInputType.number,
            ),
            TextField(
              controller: name,
              decoration: InputDecoration(labelText: l10n.plotCropName),
            ),
            TextField(
              controller: eppo,
              decoration: InputDecoration(labelText: l10n.plotCropEppo, hintText: 'TRZAW'),
              textCapitalization: TextCapitalization.characters,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          FilledButton(
            onPressed: () async {
              final year = int.tryParse(season.text.trim());
              if (year == null || name.text.trim().isEmpty || eppo.text.trim().isEmpty) return;
              try {
                await api.addCrop(plot.id, year, eppo.text.trim().toUpperCase(), name.text.trim());
                if (context.mounted) Navigator.pop(context, true);
              } on Object catch (e) {
                if (context.mounted) showSnack(context, errorText(l10n, e));
              }
            },
            child: Text(l10n.add),
          ),
        ],
      );
    },
  ).whenComplete(() {
    season.dispose();
    eppo.dispose();
    name.dispose();
  });
}
