import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../auth/auth_controller.dart';
import '../../core/units.dart';
import '../../export/file_saver.dart';
import '../../farm/farm_type.dart';
import '../../farm/modules.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../reports/cost_rate.dart';
import '../../reports/report.dart';
import '../messages.dart';
import '../products/product_texts.dart';
import '../widgets/app_page.dart';
import 'machine_usage.dart';

typedef ReportQuery = ({DateTime from, DateTime to, bool includeTransit});

/// Key figures and costs of a period; admin, online (docs/SPEC.md §9, ADR-034).
final reportProvider = FutureProvider.autoDispose.family<ReportData?, ReportQuery>((ref, q) async {
  final api = ref.watch(servicesProvider)?.reports;
  return api?.report(from: q.from, to: q.to, includeTransit: q.includeTransit);
});

String reportViewText(AppLocalizations l10n, ReportView v) => switch (v) {
  ReportView.plots => l10n.reportViewPlots,
  ReportView.varieties => l10n.reportViewVarieties,
  ReportView.workTypes => l10n.reportViewWorkTypes,
  ReportView.machines => l10n.reportViewMachines,
  ReportView.material => l10n.reportViewMaterial,
};

String reportMetricText(AppLocalizations l10n, ReportMetric m) => switch (m) {
  ReportMetric.areaHa => l10n.reportAreaHa,
  ReportMetric.hours => l10n.reportHours,
  ReportMetric.transitHours => l10n.reportTransitHours,
  ReportMetric.transitSharePct => l10n.reportTransitShare,
  ReportMetric.workedAreaHa => l10n.reportWorkedAreaHa,
  ReportMetric.akhPerHa => l10n.reportAkhPerHa,
  ReportMetric.machineHours => l10n.reportMachineHours,
  ReportMetric.quantity => l10n.reportQuantity,
  ReportMetric.labourCost => l10n.reportLabourCost,
  ReportMetric.machineCost => l10n.reportMachineCost,
  ReportMetric.materialCost => l10n.reportMaterialCost,
  ReportMetric.totalCost => l10n.reportTotalCost,
  ReportMetric.costPerHa => l10n.reportCostPerHa,
};

String _euro(double v, String locale) =>
    NumberFormat.currency(locale: locale, symbol: '€').format(v);

String formatMetric(ReportMetric m, double? v, String locale, {String? unit}) {
  if (v == null) return '–';
  if (isCost(m)) return _euro(v, locale);
  return switch (m) {
    ReportMetric.transitSharePct => '${Units.decimal(v, locale, digits: 0)} %',
    ReportMetric.areaHa || ReportMetric.workedAreaHa => '${Units.decimal(v, locale)} ha',
    ReportMetric.quantity => '${Units.decimal(v, locale)} ${unit ?? ''}'.trim(),
    _ => '${Units.decimal(v, locale, digits: 1)} h',
  };
}

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  late var _season = seasonOf(berlinToday());

  /// A free period instead of the season.
  DateTimeRange? _range;
  var _includeTransit = true;
  var _view = ReportView.plots;
  ReportMetric? _sortBy;
  var _ascending = true;

  ReportQuery get _query {
    final range = _range;
    if (range != null) return (from: range.start, to: range.end, includeTransit: _includeTransit);
    final (from, to) = seasonBounds(_season);
    return (from: from, to: to, includeTransit: _includeTransit);
  }

  Future<void> _pickRange() async {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final q = _query;
    final picked = await showDateRangePicker(
      context: context,
      initialDateRange: DateTimeRange(start: q.from, end: q.to),
      firstDate: DateTime(2020),
      lastDate: DateTime(berlinToday().year + 1, 12, 31),
      locale: Locale(locale.split('-').first),
    );
    if (picked == null) return;
    setState(
      () => _range = DateTimeRange(
        start: DateTime.utc(picked.start.year, picked.start.month, picked.start.day),
        end: DateTime.utc(picked.end.year, picked.end.month, picked.end.day),
      ),
    );
  }

  List<ReportRow> _sorted(List<ReportRow> rows) {
    final by = _sortBy;
    if (by == null) return _ascending ? rows : rows.reversed.toList();
    return [...rows]..sort((a, b) {
      final c = (a.values[by] ?? -1).compareTo(b.values[by] ?? -1);
      return _ascending ? c : -c;
    });
  }

  Future<void> _export(ReportData data, List<ReportRow> rows) async {
    final l10n = AppLocalizations.of(context);
    final costs = (ref.read(farmModulesProvider).value ?? FarmModules.defaults).costs;
    final columns = reportColumnsFor(_view, costs: costs);
    final withUnit = _view == ReportView.material;
    final box = context.findRenderObject() as RenderBox?;
    final origin = box == null ? null : box.localToGlobal(Offset.zero) & box.size;
    final bytes = reportCsv(
      [
        reportViewText(l10n, _view),
        if (withUnit) l10n.reportUnit,
        for (final c in columns) reportMetricText(l10n, c),
      ],
      rows,
      columns,
      withUnit: withUnit,
    );
    try {
      await saveFile(
        bytes,
        'auswertung_${_view.name}_${isoDay(data.firstDay)}_${isoDay(data.lastDay)}.csv',
        'text/csv',
        origin: origin,
      );
    } on Object catch (e) {
      if (mounted) showSnack(context, errorText(l10n, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final language = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final report = ref.watch(reportProvider(_query));
    final data = report.value;
    final rows = data == null
        ? const <ReportRow>[]
        : _sorted(
            reportRows(
              data,
              _view,
              language,
              noVariety: l10n.reportNoVariety,
              addedHours: l10n.reportAddedHours,
            ),
          );
    final current = seasonOf(berlinToday());
    final modules = ref.watch(farmModulesProvider).value ?? FarmModules.defaults;

    // A main area: large title like Übersicht and Arbeit.
    return AppPage(
      title: l10n.reportsTitle,
      fullWidth: true,
      backTo: '/more',
      actions: [
        // The comparison covers vineyards only (ADR-059, ADR-061).
        if ((ref.watch(farmTypeProvider).value ?? FarmType.all).vineyard && modules.research)
          PageAction(
            label: l10n.benchmarkTitle,
            icon: Icons.leaderboard_outlined,
            onPressed: () => context.push('/reports/benchmark'),
          ),
        if (modules.costs)
          PageAction(
            label: l10n.costRatesTitle,
            icon: Icons.euro,
            onPressed: () async {
              await context.push('/admin/cost-rates');
              ref.invalidate(reportProvider);
            },
          ),
        PageAction(
          label: l10n.reportExportCsv,
          icon: Icons.download,
          onPressed: data == null || rows.isEmpty ? null : () => _export(data, rows),
        ),
      ],
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              DropdownButton<int?>(
                value: _range == null ? _season : null,
                hint: Text(
                  _range == null
                      ? ''
                      : '${formatDate(_range!.start, locale)} – ${formatDate(_range!.end, locale)}',
                ),
                items: [
                  for (var s = current; s >= current - 5; s--)
                    DropdownMenuItem(value: s, child: Text(l10n.reportSeason(s))),
                ],
                onChanged: (v) => setState(() {
                  _range = null;
                  _season = v ?? _season;
                }),
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.date_range),
                label: Text(l10n.reportPeriod),
                onPressed: _pickRange,
              ),
              // Travel time only changes the costs (ADR-093: no costs, no switch).
              if (modules.costs)
                FilterChip(
                  label: Text(l10n.reportIncludeTransit),
                  selected: _includeTransit,
                  onSelected: (v) => setState(() => _includeTransit = v),
                ),
            ],
          ),
          if (_range == null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                l10n.reportSeasonHint(
                  formatDate(_query.from, locale),
                  formatDate(_query.to, locale),
                ),
                style: theme.textTheme.bodySmall,
              ),
            ),
          const SizedBox(height: 16),
          switch (report) {
            AsyncError(:final error) => Text(errorText(l10n, error)),
            AsyncData() when data != null => _Summary(data: data, costs: modules.costs),
            _ => const Center(child: CircularProgressIndicator()),
          },
          const SizedBox(height: 16),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SegmentedButton<ReportView>(
              showSelectedIcon: false,
              segments: [
                for (final v in reportViewsFor(machines: modules.machines))
                  ButtonSegment(value: v, label: Text(reportViewText(l10n, v))),
              ],
              selected: {_view},
              onSelectionChanged: (v) => setState(() {
                _view = v.single;
                _sortBy = null;
                _ascending = true;
              }),
            ),
          ),
          const SizedBox(height: 16),
          if (data != null && rows.isEmpty && _view != ReportView.machines) Text(l10n.reportEmpty),
          if (data != null && rows.isNotEmpty) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: _BarChart(
                  rows: rows,
                  metric: reportChartMetricFor(_view, costs: modules.costs),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Card(
              child: _Table(
                view: _view,
                costs: modules.costs,
                rows: rows,
                sortBy: _sortBy,
                ascending: _ascending,
                onSort: (metric, ascending) => setState(() {
                  _sortBy = metric;
                  _ascending = ascending;
                }),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _view == ReportView.workTypes ? l10n.reportPerPassHint : l10n.reportPerPlotHint,
              style: theme.textTheme.bodySmall,
            ),
          ],
          if (data != null &&
              modules.costs &&
              _view == ReportView.machines &&
              data.machineYears.isNotEmpty) ...[
            const SizedBox(height: 24),
            MachineUsageSection(data: data, onChanged: () => ref.invalidate(reportProvider)),
          ],
        ],
      ),
    );
  }
}

/// Costs that include work only ticked off, marked with "*" (ADR-080).
bool _withEstimate(ReportMetric m) => isCost(m) && m != ReportMetric.materialCost;

class _Summary extends StatelessWidget {
  const _Summary({required this.data, required this.costs});

  final ReportData data;
  final bool costs;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);
    final t = reportTotals(data);
    final tiles = [
      (l10n.reportHours, formatMetric(ReportMetric.hours, t.hours, locale)),
      (l10n.reportTransitHours, formatMetric(ReportMetric.hours, t.transitHours, locale)),
      (l10n.reportMachineHours, formatMetric(ReportMetric.hours, t.machineHours, locale)),
      if (costs) ...[
        (l10n.reportLabourCost, _euro(t.labourCost, locale)),
        (l10n.reportMachineCost, _euro(t.machineCost, locale)),
        (l10n.reportMaterialCost, _euro(t.materialCost, locale)),
        (l10n.reportTotalCost, _euro(t.totalCost, locale)),
      ],
    ];
    final gaps = [
      if (costs) ...[
        if (t.hoursWithoutRate > 0)
          l10n.reportHoursWithoutRate(Units.decimal(t.hoursWithoutRate, locale, digits: 1)),
        if (t.machineHoursWithoutRate > 0)
          l10n.reportMachineHoursWithoutRate(
            Units.decimal(t.machineHoursWithoutRate, locale, digits: 1),
          ),
        if (t.productsWithoutPrice > 0) l10n.reportProductsWithoutPrice(t.productsWithoutPrice),
        if (t.productsWithoutDensity > 0)
          l10n.reportProductsWithoutDensity(t.productsWithoutDensity),
      ],
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (label, value) in tiles)
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: theme.textTheme.bodySmall),
                      Text(value, style: theme.textTheme.titleMedium),
                    ],
                  ),
                ),
              ),
          ],
        ),
        for (final g in gaps)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              children: [
                Icon(Icons.warning_amber, size: 18, color: theme.colorScheme.error),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(g, style: TextStyle(color: theme.colorScheme.error)),
                ),
              ],
            ),
          ),
        // Only there for whoever looks: no icon, no colour.
        if (costs && t.estimatedCost > 0)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              l10n.reportEstimatedHint,
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
            ),
          ),
      ],
    );
  }
}

/// Horizontal bars of the largest values, drawn without a chart package.
class _BarChart extends StatelessWidget {
  const _BarChart({required this.rows, required this.metric});

  final List<ReportRow> rows;
  final ReportMetric metric;

  static const _maxBars = 15;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);
    final bars = [
      for (final r in rows)
        if ((r.values[metric] ?? 0) > 0) r,
    ]..sort((a, b) => b.values[metric]!.compareTo(a.values[metric]!));
    if (bars.isEmpty) return const SizedBox.shrink();
    final shown = bars.take(_maxBars).toList();
    final top = shown.first.values[metric]!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(reportMetricText(l10n, metric), style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            final labelWidth = math.min(180.0, constraints.maxWidth * 0.35);
            return Column(
              children: [
                for (final r in shown)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      children: [
                        SizedBox(
                          width: labelWidth,
                          child: Text(r.label, overflow: TextOverflow.ellipsis),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: FractionallySizedBox(
                              widthFactor: math.max(0.01, r.values[metric]! / top),
                              child: Container(
                                height: 16,
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary,
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 90,
                          child: Text(
                            formatMetric(metric, r.values[metric], locale, unit: r.unit),
                            textAlign: TextAlign.right,
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
        if (bars.length > _maxBars)
          Text(l10n.reportChartTop(_maxBars, bars.length), style: theme.textTheme.bodySmall),
      ],
    );
  }
}

class _Table extends StatelessWidget {
  const _Table({
    required this.view,
    required this.costs,
    required this.rows,
    required this.sortBy,
    required this.ascending,
    required this.onSort,
  });

  final ReportView view;
  final bool costs;
  final List<ReportRow> rows;
  final ReportMetric? sortBy;
  final bool ascending;
  final void Function(ReportMetric? metric, bool ascending) onSort;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final columns = reportColumnsFor(view, costs: costs);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        sortColumnIndex: sortBy == null ? 0 : columns.indexOf(sortBy!) + 1,
        sortAscending: ascending,
        columnSpacing: 20,
        columns: [
          DataColumn(
            label: Text(reportViewText(l10n, view)),
            onSort: (_, asc) => onSort(null, asc),
          ),
          for (final c in columns)
            DataColumn(
              label: Text(reportMetricText(l10n, c)),
              numeric: true,
              onSort: (_, asc) => onSort(c, asc),
            ),
        ],
        rows: [
          for (final r in rows)
            DataRow(
              cells: [
                DataCell(Text(r.label)),
                for (final c in columns)
                  DataCell(
                    Text(
                      formatMetric(c, r.values[c], locale, unit: r.unit) +
                          (r.estimated && _withEstimate(c) && r.values[c] != null ? '*' : ''),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
