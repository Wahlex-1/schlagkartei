import 'package:flutter/material.dart';

import '../../core/units.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../../work/work_session.dart';
import '../spray/spray_texts.dart';

/// How much of a plot was worked, as entered.
class AreaInput {
  var mode = AreaMode.full;
  final amount = TextEditingController();

  int? get rows => mode == AreaMode.rows ? int.tryParse(amount.text.trim()) : null;

  double? get sharePct => mode == AreaMode.share ? Units.parse(amount.text) : null;

  void dispose() => amount.dispose();
}

/// Full plot, a number of rows or a share in percent (docs/SPEC.md §7).
class AreaModeEditor extends StatelessWidget {
  const AreaModeEditor({
    required this.plot,
    required this.input,
    required this.workedAreaM2,
    required this.onChanged,
    super.key,
  });

  final PlotInfo plot;
  final AreaInput input;
  final double? workedAreaM2;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SegmentedButton<AreaMode>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(value: AreaMode.full, label: Text(l10n.workAreaFull)),
            ButtonSegment(
              value: AreaMode.rows,
              label: Text(l10n.workAreaRows),
              enabled: plot.rowCount != null,
            ),
            ButtonSegment(value: AreaMode.share, label: Text(l10n.workAreaShare)),
          ],
          selected: {input.mode},
          onSelectionChanged: (v) {
            input
              ..mode = v.single
              ..amount.clear();
            onChanged();
          },
        ),
        if (input.mode != AreaMode.full)
          SizedBox(
            width: 140,
            child: TextField(
              controller: input.amount,
              decoration: InputDecoration(
                labelText: input.mode == AreaMode.rows
                    ? l10n.workRowsOf(plot.rowCount ?? 0)
                    : l10n.workSharePct,
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (_) => onChanged(),
            ),
          ),
        if (workedAreaM2 case final m2? when input.mode != AreaMode.full)
          Text(Units.area(m2, locale)),
      ],
    );
  }
}

/// The text for a problem of one plot or time span.
String segmentProblemText(AppLocalizations l10n, SegmentProblem p, PlotInfo? plot) => switch (p) {
  EndNotAfterStart() => l10n.workEndNotAfterStart,
  SegmentOverlap() => l10n.workOverlap,
  PlotMissing() => l10n.workPlotMissing,
  RowsInvalid() => l10n.workRowsInvalid(plot?.rowCount ?? 0),
  ShareInvalid() => l10n.sprayShareInvalid,
};

WorkSegment workSegment(
  PlotInfo? plot,
  AreaInput area, {
  required DateTime startedAt,
  required DateTime endedAt,
  Duration? fieldTime,
  Duration transitTime = Duration.zero,
}) => WorkSegment(
  fieldTime: fieldTime,
  transitTime: transitTime,
  plotId: plot?.id,
  plotAreaM2: plot == null ? null : plotAreaM2(plot),
  plotRowCount: plot?.rowCount,
  startedAt: startedAt,
  endedAt: endedAt,
  areaMode: area.mode,
  rows: area.rows,
  sharePct: area.sharePct,
);
