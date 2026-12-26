import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/time.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../products/product.dart';
import '../widgets/sheet.dart';

String productKindText(AppLocalizations l10n, ProductKind kind) => switch (kind) {
  ProductKind.ppp => l10n.productKindPpp,
  ProductKind.fertilizer => l10n.productKindFertilizer,
  ProductKind.other => l10n.productKindOther,
};

String productUnitText(AppLocalizations l10n, ProductUnit unit) => switch (unit) {
  ProductUnit.l => l10n.productUnitL,
  ProductUnit.kg => l10n.productUnitKg,
  ProductUnit.pcs => l10n.productUnitPcs,
};

String formatDate(DateTime date, String locale) => DateFormat.yMd(locale).format(date);

String formatNumber(double value, String locale) =>
    NumberFormat.decimalPattern(locale).format(value);

/// "Tetraconazol 100 g/l"
String substanceText(ActiveSubstance s, String locale) {
  final content = s.content;
  if (content == null || content == 0) return s.name;
  return [s.name, formatNumber(content, locale), ?s.unit].join(' ');
}

/// "400–1.600 l/ha"
String rangeText(num? from, num? to, String? unit, String locale) {
  final parts = [
    if (from != null) formatNumber(from.toDouble(), locale),
    if (to != null && to != from) formatNumber(to.toDouble(), locale),
  ];
  return [parts.join('–'), ?unit].join(' ');
}

/// Today as a calendar date in Europe/Berlin (CLAUDE.md rule 7).
DateTime berlinToday() {
  final now = AppTime.toBerlin(AppTime.nowUtc());
  return DateTime.utc(now.year, now.month, now.day);
}

/// Authorisation line of a BVL product; `warn` when it must no longer be applied.
({String text, bool warn})? approvalText(AppLocalizations l10n, ProductInfo p, String locale) {
  if (!p.isFromBvl) return null;
  final usable = p.usableOn(berlinToday());
  final text = switch (p.approvalStatus) {
    ApprovalStatus.authorized when p.authorizedUntil != null => l10n.productAuthorizedUntil(
      formatDate(p.authorizedUntil!, locale),
    ),
    ApprovalStatus.expired when p.useBy != null => l10n.productUseBy(formatDate(p.useBy!, locale)),
    ApprovalStatus.unknown => l10n.productUnknown,
    _ => l10n.productNotUsable,
  };
  return (text: usable ? text : '$text · ${l10n.productNotUsable}', warn: !usable);
}

/// One use (Anwendung) with crops, pests, stage, doses, waiting period and conditions.
class UseCard extends StatelessWidget {
  const UseCard({required this.use, super.key});

  final ProductUse use;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);
    String names(List<(String, bool)> items) =>
        [for (final (name, excluded) in items) excluded ? l10n.useExcluded(name) : name].join(', ');

    final facts = <(String, String)>[
      if (use.purposes case final purposes? when purposes.isNotEmpty)
        (l10n.purposeTitle, purposes.map((p) => p.name).join(' / ')),
      if (use.pests.isNotEmpty) (l10n.usePests, names(use.pests)),
      if (use.bbchFrom != null || use.bbchTo != null)
        ('BBCH', l10n.useStage(use.bbchFrom ?? '', use.bbchTo ?? '')),
      for (final d in use.doses)
        (
          d.condition ?? l10n.useDose,
          [
            rangeText(d.amount, null, d.unit, locale),
            if (d.waterFrom != null)
              l10n.useWater(rangeText(d.waterFrom, d.waterTo, d.waterUnit, locale)),
          ].join(' · '),
        ),
      if (use.applicationsMax != null || use.intervalFrom != null)
        (
          '',
          [
            if (use.applicationsMax != null) l10n.useApplications(use.applicationsMax!),
            if (use.intervalFrom != null)
              l10n.useInterval(
                rangeText(use.intervalFrom, use.intervalTo, use.intervalUnit, locale),
              ),
          ].join(' · '),
        ),
      for (final w in use.waitingPeriods)
        (
          '${l10n.useWaitingPeriod} ${w.cropName}',
          w.days == null ? (w.note ?? '–') : l10n.useWaitingDays(w.days!),
        ),
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(names(use.crops), style: theme.textTheme.titleSmall),
            if (use.field != null || use.technique != null)
              Text([?use.field, ?use.technique].join(' · '), style: theme.textTheme.bodySmall),
            const SizedBox(height: 8),
            for (final (label, value) in facts)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: 160, child: Text(label, style: theme.textTheme.bodySmall)),
                    Expanded(child: Text(value)),
                  ],
                ),
              ),
            if (use.restrictions.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(l10n.useRestrictions, style: theme.textTheme.bodySmall),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [for (final r in use.restrictions) RestrictionChip(restriction: r)],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Code of a condition; tapping shows its text.
class RestrictionChip extends StatelessWidget {
  const RestrictionChip({required this.restriction, super.key});

  final Restriction restriction;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final r = restriction;
    final label = [
      r.code,
      if (r.distanceM != null) l10n.useDistance(formatNumber(r.distanceM!, locale)),
    ].join(' · ');
    return ActionChip(
      label: Text(label),
      visualDensity: VisualDensity.compact,
      onPressed: () => showDialog<void>(
        context: context,
        builder: (context) => AppAlert(
          title: Text(r.code),
          content: SingleChildScrollView(child: Text([?r.text, ?r.reducedDistances].join('\n\n'))),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.close))],
        ),
      ),
    );
  }
}
