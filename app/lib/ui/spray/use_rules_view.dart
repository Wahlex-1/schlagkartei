import 'package:flutter/material.dart';

import '../../l10n/gen/app_localizations.dart';
import '../../products/product.dart';
import '../../spray/use_rules.dart';
import '../products/product_texts.dart';
import '../widgets/sheet.dart';
import 'treatment_choice_view.dart';

String uncheckedText(AppLocalizations l10n, Unchecked u) => switch (u) {
  Unchecked.uses => l10n.uncheckedUses,
  Unchecked.crop => l10n.uncheckedCrop,
  Unchecked.purpose => l10n.uncheckedPurpose,
  Unchecked.purposeUnclear => l10n.uncheckedPurposeUnclear,
  Unchecked.purposeData => l10n.uncheckedPurposeData,
  Unchecked.dose => l10n.uncheckedDose,
  Unchecked.stage => l10n.uncheckedStage,
  Unchecked.count => l10n.uncheckedCount,
  Unchecked.history => l10n.uncheckedHistory,
  Unchecked.interval => l10n.uncheckedInterval,
  Unchecked.perInfestation => l10n.uncheckedPerInfestation,
  Unchecked.perYear => l10n.uncheckedPerYear,
  Unchecked.date => l10n.uncheckedDate,
};

String aspectText(AppLocalizations l10n, UseAspect a) => switch (a) {
  UseAspect.dose => l10n.aspectDose,
  UseAspect.stage => l10n.aspectStage,
  UseAspect.count => l10n.aspectCount,
  UseAspect.interval => l10n.aspectInterval,
  UseAspect.calendar => l10n.aspectCalendar,
};

String _pests(AppLocalizations l10n, ProductUse use) => use.pests.isEmpty
    ? [for (final (name, _) in use.crops) name].join(', ')
    : [for (final (name, excluded) in use.pests) excluded ? l10n.useExcluded(name) : name]
          .join(', ');

/// The rules of one use in a line: stage, dose, number, interval, waiting period.
String useSummary(AppLocalizations l10n, ProductUse use, String locale) => [
  if (use.purposes case final purposes? when purposes.isNotEmpty)
    l10n.usePurpose(purposes.map((p) => p.name).join(' / ')),
  if (use.bbchFrom != null || use.bbchTo != null)
    l10n.useStage(use.bbchFrom ?? '00', use.bbchTo ?? '99')
  else
    l10n.useAnyStage,
  for (final d in use.doses) [?d.condition, rangeText(d.amount, null, d.unit, locale)].join(' '),
  if (use.applicationsMax case final n?) l10n.useCount(n),
  if (use.applicationsPerInfestation case final n?) l10n.usePerInfestation(n),
  if (use.maxPerYear case final m? when m.amount != null)
    l10n.useMaxAmount(rangeText(m.amount, null, m.unit, locale)),
  if (use.intervalFrom != null || use.intervalTo != null)
    l10n.useInterval(rangeText(use.intervalFrom, use.intervalTo, use.intervalUnit, locale)),
  for (final w in use.waitingPeriods)
    '${l10n.useWaitingPeriod}: ${w.days == null ? (w.note ?? '–') : l10n.useWaitingDays(w.days!)}',
].join(' · ');

/// What the BVL data say about [product] for the chosen crops: the uses, their
/// conditions, and what the app did not check (ADR-111).
class UseRulesView extends StatelessWidget {
  const UseRulesView({
    required this.product,
    required this.crops,
    required this.useIds,
    required this.unchecked,
    this.onChanged,
    super.key,
  });

  final ProductInfo product;
  final List<CropArea> crops;
  final List<String> useIds;
  final Set<Unchecked> unchecked;

  /// Null shows the choice without changing it.
  final ValueChanged<List<String>>? onChanged;

  @override
  Widget build(BuildContext context) {
    if (product.kind != ProductKind.ppp) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final small = Theme.of(context).textTheme.bodySmall;
    final known = product.uses.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (known)
          for (final crop in crops) _CropRules(view: this, crop: crop),
        if (unchecked.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.help_outline, size: 16),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    l10n.rulesUnchecked(
                      [for (final u in unchecked) uncheckedText(l10n, u)].join('; '),
                    ),
                    style: small,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _CropRules extends StatelessWidget {
  const _CropRules({required this.view, required this.crop});

  final UseRulesView view;
  final CropArea crop;

  /// Uses listed before the rest is only counted.
  static const _shown = 4;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);
    final (:code, :name, :purpose, areaM2: _) = crop;
    final all = fittingUses(view.product, code, purpose);
    final small = theme.textTheme.bodySmall;
    if (all.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(l10n.rulesNoUse(name), style: small),
      );
    }
    final uses = fittingUses(view.product, code, purpose, view.useIds);
    final chosen = all.where((u) => view.useIds.contains(u.id)).firstOrNull;

    // Uses with the same rules share a line; different ones are never mixed into one.
    final lines = <String, List<ProductUse>>{};
    for (final u in uses) {
      (lines[useSummary(l10n, u, locale)] ??= []).add(u);
    }
    final restrictions = <String, Restriction>{
      for (final r in view.product.restrictions) r.code: r,
      for (final u in uses)
        for (final r in u.restrictions) r.code: r,
    };
    bool common(Restriction r) =>
        view.product.restrictions.any((x) => x.code == r.code) ||
        uses.every((u) => u.restrictions.any((x) => x.code == r.code));
    final conditions = [
      for (final r in restrictions.values)
        if (r.condition && common(r)) r,
    ];
    final others = [
      for (final r in restrictions.values)
        if (!r.condition && common(r)) r,
    ];
    final onChanged = view.onChanged;
    return Padding(
      padding: const EdgeInsets.only(top: 8, right: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.rulesCrop(name), style: theme.textTheme.labelLarge),
          if (all.length > 1 && onChanged != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: DropdownButtonFormField<String?>(
                key: ValueKey((code, purpose, chosen?.id)),
                initialValue: chosen?.id,
                isExpanded: true,
                decoration: InputDecoration(labelText: l10n.rulesPick, isDense: true),
                items: [
                  DropdownMenuItem(child: Text(l10n.rulesPickNone)),
                  for (final u in all)
                    DropdownMenuItem(
                      value: u.id,
                      child: Text(
                        [
                          _pests(l10n, u),
                          if (u.bbchFrom != null || u.bbchTo != null)
                            l10n.useStage(u.bbchFrom ?? '00', u.bbchTo ?? '99'),
                        ].join(' · '),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (id) {
                  final here = {for (final u in all) u.id};
                  onChanged([
                    for (final u in view.useIds)
                      if (!here.contains(u)) u,
                    ?id,
                  ]);
                },
              ),
            )
          else if (chosen != null || all.length == 1)
            Text(_pests(l10n, chosen ?? all.single), style: small),
          if (lines.length > 1) Text(l10n.rulesDiffer, style: small),
          for (final MapEntry(key: summary, value: same) in lines.entries.take(_shown))
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                lines.length == 1
                    ? summary
                    : '• ${{for (final u in same) _pests(l10n, u)}.join('; ')}: $summary',
              ),
            ),
          if (lines.length > _shown)
            Text(
              l10n.rulesMoreUses(lines.values.skip(_shown).fold(0, (n, same) => n + same.length)),
              style: small,
            ),
          if (conditions.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(l10n.rulesConditions, style: small),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [for (final r in conditions) RestrictionChip(restriction: r)],
            ),
          ],
          if (restrictions.values.any((r) => !common(r)))
            Text(l10n.rulesConditionsMore, style: small),
          Wrap(
            spacing: 8,
            children: [
              if (others.isNotEmpty)
                TextButton(
                  onPressed: () => _showRestrictions(context, others),
                  child: Text(l10n.rulesOther(others.length)),
                ),
              TextButton(onPressed: () => _showUses(context, uses), child: Text(l10n.rulesDetails)),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _showRestrictions(BuildContext context, List<Restriction> restrictions) =>
      showAppSheet<void>(
        context,
        builder: (context) => SheetList(
          title: Text(view.product.name),
          children: [
            for (final r in restrictions)
              ListTile(
                title: Text(r.code),
                subtitle: Text([?r.text, ?r.reducedDistances].join('\n')),
              ),
          ],
        ),
      );

  Future<void> _showUses(BuildContext context, List<ProductUse> uses) => showAppSheet<void>(
    context,
    builder: (context) => SheetList(
      title: Text(view.product.name),
      children: [
        for (final u in uses)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: UseCard(use: u),
          ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            '${AppLocalizations.of(context).rulesFooter}\n${AppLocalizations.of(context).bvlSource}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    ),
  );
}
