import 'package:flutter/material.dart';

import '../../core/units.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../products/product.dart';
import '../../spray/tank_calculator.dart';
import '../stock/stock_texts.dart';
import '../widgets/app_page.dart';

/// A product with its amount per hectare; [unit] is null where nobody knows it.
typedef MaterialAmount = ({String id, String name, double perHa, ProductUnit? unit});

/// "2,5 l"
String materialAmountText(double value, ProductUnit? unit, AppLocalizations l10n, String locale) =>
    switch (unit) {
      null => Units.decimal(value, locale),
      // Fertiliser goes by the hundredweight; decimals only where the amount is small.
      ProductUnit.kg when value >= 100 => '${Units.decimal(value, locale, digits: 0)} kg',
      _ => quantityText(value, unit, l10n, locale),
    };

/// What to spray or spread: every product per hectare and in total, the fillings where
/// water and tank are known, then every plot with its amounts. Takes plain values,
/// because seasonal workers have no products on their device (ADR-124).
class MaterialsView extends StatelessWidget {
  const MaterialsView({
    required this.materials,
    required this.result,
    required this.plotNames,
    this.sharePct = 100,
    this.title,
    super.key,
  });

  final List<MaterialAmount> materials;
  final TankResult result;

  /// Name by plot id, in the order to show.
  final Map<String, String> plotNames;
  final double sharePct;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final text = Theme.of(context).textTheme;
    final known = result.totalM2 > 0;
    String amount(MaterialAmount m, double value) =>
        materialAmountText(value, m.unit, l10n, locale);
    String all(double Function(MaterialAmount m) of) =>
        [for (final m in materials) '${m.name} ${amount(m, of(m))}'].join(' · ');
    double forPlot(MaterialAmount m, String id) =>
        m.perHa * (result.treatedM2[id] ?? 0) / Units.m2PerHa;
    String litres(double value) => '${Units.decimal(value, locale, digits: 0)} l';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: spaced(gap: 10, [
        if (title != null) Text(title!, style: text.titleMedium),
        for (final m in materials)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(m.name, style: text.titleMedium),
              Text(
                // Without the plots on this device there is no total to tell.
                known
                    ? l10n.sprayProductTotal(
                        amount(m, m.perHa),
                        amount(m, result.products[m.id] ?? 0),
                      )
                    : '${amount(m, m.perHa)}/ha',
                style: text.bodyLarge,
              ),
            ],
          ),
        if (known)
          Text(
            [
              l10n.sprayTotalArea(Units.area(result.totalM2, locale)),
              if (sharePct != 100) l10n.sprayShareText(Units.decimal(sharePct, locale, digits: 0)),
              if (result.waterL > 0) l10n.sprayWaterTotal(litres(result.waterL)),
            ].join(' · '),
          ),
        if (result.fills.isNotEmpty) ...[
          const Divider(height: 1),
          Text(l10n.sprayFills(result.fills.length), style: text.titleSmall),
          for (final (i, fill) in result.fills.indexed)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fill.isRest
                      ? l10n.sprayFillRest(litres(fill.waterL))
                      : l10n.sprayFill(i + 1, litres(fill.waterL)),
                  style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
                Text(all((m) => fill.products[m.id] ?? 0)),
              ],
            ),
        ],
        if (known) ...[
          const Divider(height: 1),
          Text(l10n.sprayPlots, style: text.titleSmall),
          for (final MapEntry(key: id, value: name) in plotNames.entries)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 12,
                  children: [
                    Text(name),
                    Text(
                      [
                        Units.area(result.treatedM2[id] ?? 0, locale),
                        if (materials.length == 1)
                          amount(materials.single, forPlot(materials.single, id)),
                      ].join(' · '),
                    ),
                  ],
                ),
                if (materials.length > 1) Text(all((m) => forPlot(m, id))),
              ],
            ),
        ],
      ]),
    );
  }
}
