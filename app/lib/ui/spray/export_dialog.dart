import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/auth_controller.dart';
import '../../export/file_saver.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../../products/product.dart';
import '../../spray/spray_application.dart';
import '../messages.dart';
import '../plots/plot_groups_screen.dart';
import '../plots/plot_picker_dialog.dart';
import '../plots/plots_screen.dart';
import '../products/product_texts.dart';
import '../products/products_screen.dart';
import '../widgets/sheet.dart';
import 'application_texts.dart';
import 'export_applications_picker.dart';

enum ExportFormat { csv, json, pdf }

enum ExportOrder { date, plot }

const _mimeTypes = {
  ExportFormat.csv: 'text/csv',
  ExportFormat.json: 'application/json',
  ExportFormat.pdf: 'application/pdf',
};

String _day(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// Query of the export endpoint; no plot ids means all plots (ADR-029), no
/// application ids all applications of the period.
Map<String, Object> exportQuery({
  required DateTime from,
  required DateTime to,
  required ExportFormat format,
  required ExportOrder order,
  List<String>? plotIds,
  List<String>? applicationIds,
}) => {
  'from': _day(from),
  'to': _day(to),
  'format': format.name,
  'order': order.name,
  'plot_ids': ?plotIds,
  'application_ids': ?applicationIds,
};

String exportFileName(DateTime from, DateTime to, ExportFormat format) =>
    'pflanzenschutz_${_day(from)}_${_day(to)}.${format.name}';

/// Plant protection record for a period and plots (docs/SPEC.md §8); admin, online.
/// Opened via [showAppSheet], which gives the [SheetForm] its surface; a bare
/// showDialog left it transparent over the page.
Future<void> showExportDialog(BuildContext context) =>
    showAppSheet<void>(context, builder: (_) => const _ExportDialog());

class _ExportDialog extends ConsumerStatefulWidget {
  const _ExportDialog();

  @override
  ConsumerState<_ExportDialog> createState() => _ExportDialogState();
}

class _ExportDialogState extends ConsumerState<_ExportDialog> {
  late DateTime _from = DateTime.utc(berlinToday().year);
  late DateTime _to = berlinToday();

  /// Null exports all plots.
  List<String>? _plotIds;

  /// Null exports every application of the period; otherwise the ticked ones.
  Set<String>? _applicationIds;
  var _format = ExportFormat.pdf;
  var _order = ExportOrder.date;
  var _busy = false;

  void _year(int year) => setState(() {
    _applicationIds = null;
    _from = DateTime.utc(year);
    final today = berlinToday();
    _to = year == today.year ? today : DateTime.utc(year, 12, 31);
  });

  Future<void> _pickPeriod() async {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final picked = await showDateRangePicker(
      context: context,
      initialDateRange: DateTimeRange(start: _from, end: _to),
      firstDate: DateTime(2020),
      lastDate: DateTime(berlinToday().year + 1, 12, 31),
      locale: Locale(locale.split('-').first),
    );
    if (picked == null) return;
    setState(() {
      _applicationIds = null;
      _from = DateTime.utc(picked.start.year, picked.start.month, picked.start.day);
      _to = DateTime.utc(picked.end.year, picked.end.month, picked.end.day);
    });
  }

  Future<void> _pickPlots(List<PlotInfo> plots) async {
    final chosen = await showPlotPicker(
      context,
      plots: plots,
      selected: _plotIds ?? const [],
      groups: ref.read(allPlotGroupsProvider),
    );
    if (chosen != null) {
      setState(() {
        _plotIds = chosen.isEmpty ? null : chosen;
        _applicationIds = null;
      });
    }
  }

  Future<void> _pickApplications(List<SprayApplicationInfo> candidates) async {
    final chosen = await showExportApplicationsPicker(
      context,
      applications: candidates,
      selected: _applicationIds ?? {for (final a in candidates) a.id},
      plots: {for (final p in ref.read(plotsProvider).value ?? const <PlotInfo>[]) p.id: p},
      products: {
        for (final p in ref.read(productsProvider).value ?? const <ProductInfo>[]) p.id: p,
      },
    );
    if (chosen == null) return;
    setState(() => _applicationIds = chosen.length == candidates.length ? null : chosen);
  }

  Future<void> _export() async {
    final l10n = AppLocalizations.of(context);
    final services = ref.read(servicesProvider);
    if (services == null) return;
    final box = context.findRenderObject() as RenderBox?;
    final origin = box == null ? null : box.localToGlobal(Offset.zero) & box.size;
    setState(() => _busy = true);
    try {
      final bytes = await services.api.getBytes(
        '/api/v1/admin/spray-applications/export',
        query: exportQuery(
          from: _from,
          to: _to,
          format: _format,
          order: _order,
          plotIds: _plotIds,
          applicationIds: _applicationIds?.toList(),
        ),
      );
      await saveFile(
        bytes,
        exportFileName(_from, _to, _format),
        _mimeTypes[_format]!,
        origin: origin,
      );
      if (mounted) Navigator.pop(context);
    } on Object catch (e) {
      if (mounted) showSheetError(context, errorText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);
    final plots = ref.watch(plotsProvider).value ?? const <PlotInfo>[];
    final year = berlinToday().year;
    final plotIds = _plotIds;
    final candidates = exportableApplications(
      ref.watch(sprayApplicationsProvider).value ?? const [],
      from: _from,
      to: _to,
      plotIds: plotIds,
    );
    final chosen = _applicationIds;

    return SheetForm(
      title: Text(l10n.exportTitle),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.exportPeriod, style: theme.textTheme.titleSmall),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OutlinedButton.icon(
                    icon: const Icon(Icons.date_range),
                    label: Text('${formatDate(_from, locale)} – ${formatDate(_to, locale)}'),
                    onPressed: _pickPeriod,
                  ),
                  ActionChip(label: Text('$year'), onPressed: () => _year(year)),
                  ActionChip(label: Text('${year - 1}'), onPressed: () => _year(year - 1)),
                ],
              ),
              const SizedBox(height: 16),
              Text(l10n.sprayPlots, style: theme.textTheme.titleSmall),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OutlinedButton.icon(
                    icon: const Icon(Icons.checklist),
                    label: Text(
                      plotIds == null ? l10n.exportAllPlots : l10n.sprayPlotsCount(plotIds.length),
                    ),
                    onPressed: () => _pickPlots(plots),
                  ),
                  if (plotIds != null)
                    TextButton(
                      onPressed: () => setState(() => _plotIds = null),
                      child: Text(l10n.exportAllPlots),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text(l10n.exportApplications, style: theme.textTheme.titleSmall),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OutlinedButton.icon(
                    icon: const Icon(Icons.checklist),
                    label: Text(
                      chosen == null
                          ? l10n.exportAllApplications(candidates.length)
                          : l10n.exportApplicationsCount(chosen.length),
                    ),
                    onPressed: candidates.isEmpty ? null : () => _pickApplications(candidates),
                  ),
                  if (chosen != null)
                    TextButton(
                      onPressed: () => setState(() => _applicationIds = null),
                      child: Text(l10n.exportAllApplications(candidates.length)),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text(l10n.exportFormat, style: theme.textTheme.titleSmall),
              const SizedBox(height: 4),
              SegmentedButton<ExportFormat>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(value: ExportFormat.pdf, label: Text(l10n.exportPdf)),
                  ButtonSegment(value: ExportFormat.csv, label: Text(l10n.exportCsv)),
                  const ButtonSegment(value: ExportFormat.json, label: Text('JSON')),
                ],
                selected: {_format},
                onSelectionChanged: (v) => setState(() => _format = v.single),
              ),
              if (_format == ExportFormat.pdf) ...[
                const SizedBox(height: 16),
                Text(l10n.exportOrder, style: theme.textTheme.titleSmall),
                const SizedBox(height: 4),
                SegmentedButton<ExportOrder>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(value: ExportOrder.date, label: Text(l10n.exportByDate)),
                    ButtonSegment(value: ExportOrder.plot, label: Text(l10n.exportByPlot)),
                  ],
                  selected: {_order},
                  onSelectionChanged: (v) => setState(() => _order = v.single),
                ),
              ],
              const SizedBox(height: 12),
              Text(l10n.exportHint, style: theme.textTheme.bodySmall),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton.icon(
          icon: _busy
              ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator())
              : const Icon(Icons.download),
          label: Text(l10n.exportStart),
          onPressed: _busy ? null : _export,
        ),
      ],
    );
  }
}
