import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/auth_controller.dart';
import '../../core/units.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../reports/report.dart';
import '../../research/benchmark.dart';
import '../messages.dart';
import '../plots/description_texts.dart';
import '../products/product_texts.dart';
import '../widgets/app_page.dart';
import '../widgets/inset_group.dart';
import '../widgets/readable.dart';
import '../widgets/select_field.dart';

/// The farm's AKh/ha next to other farms, the master's thesis and KTBL; admin
/// (ADR-059).
class BenchmarkScreen extends ConsumerStatefulWidget {
  const BenchmarkScreen({super.key});

  @override
  ConsumerState<BenchmarkScreen> createState() => _BenchmarkScreenState();
}

class _BenchmarkScreenState extends ConsumerState<BenchmarkScreen> {
  late var _season = seasonOf(berlinToday());
  Benchmark? _data;
  Object? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final api = ref.read(servicesProvider)?.api;
    if (api == null) return;
    setState(() => _error = null);
    try {
      final data = await loadBenchmark(api, _season);
      if (mounted) setState(() => _data = data);
    } on Object catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final language = Localizations.localeOf(context).languageCode;
    final current = seasonOf(berlinToday());
    final data = _data;
    String n(double v) => Units.decimal(v, locale);
    final showOthers = data != null && data.joined && data.othersReachable && data.approved;

    Widget row(BenchmarkRow r) {
      final others = r.others;
      final thesis = [for (final v in r.thesis) v == null ? '–' : n(v)].join(' / ');
      final ktbl = r.ktblMin == null
          ? null
          : r.ktblMin == r.ktblMax
          ? n(r.ktblMin!)
          : '${n(r.ktblMin!)}–${n(r.ktblMax!)}';
      final verdict = switch (r.againstKtbl()) {
        -1 => l10n.benchmarkBelow,
        0 => l10n.benchmarkWithin,
        1 => l10n.benchmarkAbove,
        _ => null,
      };
      final muted = Theme.of(context).textTheme.bodySmall
          ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
      Widget line(String label, String value, {TextStyle? style}) => Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 150, child: Text(label, style: muted)),
            Expanded(child: Text(value, style: style)),
          ],
        ),
      );
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(r.label(language), style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            line(
              l10n.benchmarkOwn,
              r.own == null
                  ? l10n.benchmarkOwnNone
                  : '${n(r.own!)} AKh/ha · ${l10n.benchmarkOwnDetail(Units.decimal(r.ownHours, locale, digits: 1), n(r.ownAreaHa))}'
                        '${verdict == null ? '' : ' · $verdict'}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            if (showOthers)
              line(
                l10n.benchmarkOthers,
                others == null
                    ? l10n.benchmarkOthersTooFew
                    : l10n.benchmarkOthersValue(
                        n(others.median),
                        n(others.p25),
                        n(others.p75),
                        others.farms,
                      ),
              ),
            for (final t in r.byTraining)
              line(
                l10n.benchmarkOnlyTraining(groupText(l10n, t.training)),
                [
                  if (t.own == null)
                    l10n.benchmarkOwnNone
                  else
                    '${n(t.own!)} AKh/ha · ${n(t.ownAreaHa)} ha',
                  if (showOthers)
                    t.others == null
                        ? l10n.benchmarkOthersTooFew
                        : l10n.benchmarkOthersShort(n(t.others!.median), t.others!.farms),
                ].join(' · '),
              ),
            if (r.thesis.isNotEmpty) line(l10n.benchmarkThesis, thesis),
            if (ktbl != null)
              line(l10n.benchmarkKtbl, r.ktblNote == null ? ktbl : '$ktbl · ${r.ktblNote}'),
            const SizedBox(height: 8),
            _ScaleBar(row: r),
          ],
        ),
      );
    }

    return AppPage(
      title: l10n.benchmarkTitle,
      backTo: '/reports',
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: EdgeInsets.only(bottom: 24 + MediaQuery.paddingOf(context).bottom),
          children: [
            Padding(
              padding: Readable.padding(context, const EdgeInsets.fromLTRB(16, 8, 16, 0)),
              child: Align(
                alignment: Alignment.centerLeft,
                child: SelectButton<int>(
                  label: l10n.reportSeasonLabel,
                  value: _season,
                  options: [
                    for (var s = current; s >= current - 5; s--)
                      SelectOption(s, l10n.reportSeason(s)),
                  ],
                  onChanged: (v) {
                    if (v == null) return;
                    setState(() => _season = v);
                    unawaited(_load());
                  },
                ),
              ),
            ),
            Padding(
              padding: Readable.padding(context, const EdgeInsets.fromLTRB(20, 4, 20, 8)),
              child: Text(l10n.benchmarkHint, style: Theme.of(context).textTheme.bodySmall),
            ),
            if (_error != null)
              Padding(
                padding: Readable.padding(context, const EdgeInsets.all(20)),
                child: Text(errorText(l10n, _error!)),
              )
            else if (data == null)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else ...[
              if (!data.joined)
                Padding(
                  padding: Readable.padding(context, const EdgeInsets.fromLTRB(20, 0, 20, 8)),
                  child: Text(l10n.benchmarkJoinHint),
                )
              else if (!data.othersReachable)
                Padding(
                  padding: Readable.padding(context, const EdgeInsets.fromLTRB(20, 0, 20, 8)),
                  child: Text(l10n.benchmarkUnreachable),
                ),
              if (data.joined && data.othersReachable && !data.approved)
                Padding(
                  padding: Readable.padding(context, const EdgeInsets.fromLTRB(20, 0, 20, 8)),
                  child: Text(l10n.benchmarkAwaitingApproval),
                ),
              InsetGroup(dividerIndent: 16, children: [for (final r in data.rows) row(r)]),
              if (data.rows.any((r) => r.byTraining.isNotEmpty))
                Padding(
                  padding: Readable.padding(context, const EdgeInsets.fromLTRB(20, 8, 20, 0)),
                  child: Text(
                    l10n.benchmarkTrainingHint,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              if (data.joined && data.minFarms != null)
                Padding(
                  padding: Readable.padding(context, const EdgeInsets.fromLTRB(20, 8, 20, 8)),
                  child: Text(
                    l10n.benchmarkPrivacy(data.minFarms!),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// One line from zero: KTBL range in grey, other farms' middle half in blue with
/// the median, the thesis farms as rings and the own farm as a filled dot.
class _ScaleBar extends StatelessWidget {
  const _ScaleBar({required this.row});

  final BenchmarkRow row;

  @override
  Widget build(BuildContext context) {
    final values = [?row.own, ?row.ktblMax, ?row.others?.p75, for (final v in row.thesis) ?v];
    if (values.isEmpty || row.own == null && row.others == null && row.ktblMax == null) {
      return const SizedBox.shrink();
    }
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 22,
      child: CustomPaint(
        painter: _ScalePainter(
          row: row,
          max: values.reduce(math.max) * 1.15,
          track: scheme.surfaceContainerHighest,
          ktbl: scheme.outline.withValues(alpha: 0.45),
          others: scheme.primary.withValues(alpha: 0.35),
          median: scheme.primary,
          thesis: scheme.tertiary,
          own: scheme.onSurface,
        ),
      ),
    );
  }
}

class _ScalePainter extends CustomPainter {
  _ScalePainter({
    required this.row,
    required this.max,
    required this.track,
    required this.ktbl,
    required this.others,
    required this.median,
    required this.thesis,
    required this.own,
  });

  final BenchmarkRow row;
  final double max;
  final Color track;
  final Color ktbl;
  final Color others;
  final Color median;
  final Color thesis;
  final Color own;

  @override
  void paint(Canvas canvas, Size size) {
    final mid = size.height / 2;
    double x(double v) => (v / max).clamp(0, 1) * size.width;
    void band(double from, double to, Color color, double height) {
      final left = x(from);
      final right = math.max(x(to), left + 3);
      canvas.drawRRect(
        RRect.fromLTRBR(left, mid - height / 2, right, mid + height / 2, const Radius.circular(3)),
        Paint()..color = color,
      );
    }

    band(0, max, track, 4);
    if (row.ktblMin != null && row.ktblMax != null) band(row.ktblMin!, row.ktblMax!, ktbl, 14);
    final o = row.others;
    if (o != null) {
      band(o.p25, o.p75, others, 10);
      canvas.drawLine(
        Offset(x(o.median), mid - 7),
        Offset(x(o.median), mid + 7),
        Paint()
          ..color = median
          ..strokeWidth = 2,
      );
    }
    for (final v in row.thesis) {
      if (v == null) continue;
      canvas.drawCircle(
        Offset(x(v), mid),
        4,
        Paint()
          ..color = thesis
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
    if (row.own != null) canvas.drawCircle(Offset(x(row.own!), mid), 6, Paint()..color = own);
  }

  @override
  bool shouldRepaint(_ScalePainter old) => old.row != row || old.max != max;
}
