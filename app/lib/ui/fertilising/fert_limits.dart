import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../fertilising/fertilising_api.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../tasks/task.dart';
import 'fert_texts.dart';

/// Nitrogen against the need of a plot and what the rules say, one per line; empty
/// where there is nothing to say.
String fertLimitText(
  AppLocalizations l10n,
  PlanPlot row,
  String locale, {
  bool showRecorded = true,
}) => [
  if (row.needName != null && row.nLimit != null)
    l10n.fertPlanNLine(
      kgHa(row.applied['n_available'] ?? 0, locale),
      kgHa(row.planned['n_available'] ?? 0, locale),
      kgHa(row.nLimit!, locale),
    ),
  if (row.remainingN case final r?) l10n.fertRemaining(kgHa(r, locale)),
  if (row.recorded && showRecorded) l10n.fertPlanPlotRecorded,
  for (final w in row.warnings) fertWarningText(l10n, w, locale),
].join('\n');

/// The limits of every plot for what is entered (ADR-091, ADR-124). Only a help: while
/// the server does not answer there is nothing here, and saving works all the same.
class FertLimits extends ConsumerStatefulWidget {
  const FertLimits({
    required this.day,
    required this.plotIds,
    required this.materials,
    this.taskId,
    super.key,
  });

  final DateTime day;
  final List<String> plotIds;

  /// Only complete ones, with an amount above zero.
  final List<TaskMaterial> materials;

  /// The saved task; its own records do not count as spread before.
  final String? taskId;

  @override
  ConsumerState<FertLimits> createState() => _FertLimitsState();
}

class _FertLimitsState extends ConsumerState<FertLimits> {
  static const _wait = Duration(milliseconds: 350);

  Timer? _debounce;
  List<PlanPlot> _rows = const [];

  /// What was asked last, so that only changes ask again.
  late String _asked = _question(widget);

  static String _question(FertLimits w) => [
    dayText(w.day),
    w.taskId,
    ...w.plotIds,
    for (final m in w.materials) '${m.productId}=${m.amountPerHa}',
  ].join(',');

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  @override
  void didUpdateWidget(FertLimits oldWidget) {
    super.didUpdateWidget(oldWidget);
    final question = _question(widget);
    if (question == _asked) return;
    _asked = question;
    // The old figures would stand beside the new amounts.
    _rows = const [];
    _schedule();
  }

  void _schedule() {
    _debounce?.cancel();
    if (widget.plotIds.isEmpty || widget.materials.isEmpty) return;
    _debounce = Timer(_wait, () async {
      final api = ref.read(fertilisingApiProvider);
      final asked = _asked;
      if (api == null) return;
      try {
        final rows = await api.previewTask(
          day: widget.day,
          plotIds: widget.plotIds,
          materials: widget.materials,
          taskId: widget.taskId,
        );
        if (mounted && asked == _asked) setState(() => _rows = rows);
      } on Object {
        // Offline or an older server.
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);
    final rows = [
      for (final r in _rows)
        // With several fertilisers a record of one of them does not mean all.
        if (fertLimitText(l10n, r, locale, showRecorded: widget.materials.length == 1)
            case final text when text.isNotEmpty)
          (row: r, text: text),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();
    return Card(
      margin: EdgeInsets.zero,
      child: Column(
        children: [
          for (final (:row, :text) in rows)
            ListTile(
              title: Text(row.plotName),
              subtitle: Text(
                text,
                style: row.warnings.isEmpty ? null : TextStyle(color: theme.colorScheme.error),
              ),
            ),
        ],
      ),
    );
  }
}
