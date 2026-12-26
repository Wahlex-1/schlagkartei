import 'package:intl/intl.dart';

import '../../l10n/gen/app_localizations.dart';
import '../../products/product.dart';
import '../../stock/stock.dart';
import '../products/product_texts.dart';

String movementKindText(AppLocalizations l10n, StockMovementKind kind) => switch (kind) {
  StockMovementKind.purchase => l10n.stockPurchase,
  StockMovementKind.consumption => l10n.stockConsumption,
  StockMovementKind.inventoryCorrection => l10n.stockInventory,
  StockMovementKind.giveBack => l10n.stockGiveBack,
  StockMovementKind.disposal => l10n.stockDisposal,
};

String _number(double value, String locale) => NumberFormat.decimalPatternDigits(
  locale: locale,
  decimalDigits: 3,
).format(value).replaceFirst(RegExp(r'[,.]?0+$'), '');

/// "14,5 l"
String quantityText(double value, ProductUnit unit, AppLocalizations l10n, String locale) =>
    '${_number(value, locale)} ${productUnitText(l10n, unit)}';

/// "+20 l" / "−5 l"
String signedQuantityText(AppLocalizations l10n, double value, ProductUnit unit, String locale) =>
    '${value > 0
        ? '+'
        : value < 0
        ? '−'
        : ''}${quantityText(value.abs(), unit, l10n, locale)}';

/// "4 × 5 l · 12,50 €/l · gezählt 14 l"
String movementDetails(AppLocalizations l10n, StockMovement m, ProductUnit unit, String locale) {
  final unitText = productUnitText(l10n, unit);
  return [
    if (m.packageCount != null && m.packageSize != null)
      l10n.stockPackagesText(m.packageCount!, quantityText(m.packageSize!, unit, l10n, locale)),
    if (m.unitPrice != null)
      l10n.stockPriceText(
        NumberFormat.decimalPatternDigits(locale: locale, decimalDigits: 2).format(m.unitPrice),
        unitText,
      ),
    if (m.countedQuantity != null)
      l10n.stockCountedText(quantityText(m.countedQuantity!, unit, l10n, locale)),
    if (m.fertiliserRecordId != null) l10n.stockFromFertRecord,
    ?m.notes,
  ].join(' · ');
}
