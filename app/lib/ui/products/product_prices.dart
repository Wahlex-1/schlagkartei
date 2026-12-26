import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../api/api_exception.dart';
import '../../auth/auth_controller.dart';
import '../../core/units.dart';
import '../../farm/modules.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../products/product.dart';
import '../../reports/cost_rate.dart';
import '../../stock/stock.dart';
import '../../sync/server_features.dart';
import '../messages.dart';
import '../stock/stock_section.dart';
import '../widgets/form_parts.dart';
import '../widgets/inset_group.dart';
import '../widgets/sheet.dart';
import 'product_texts.dart';

final productPricesProvider = FutureProvider.autoDispose.family<List<ProductPriceInfo>, String>((
  ref,
  productId,
) async {
  final api = ref.watch(servicesProvider)?.reports;
  return api == null ? const [] : api.productPrices(productId);
});

/// Fixed prices of all products, for the list and the notices in the reports.
final allProductPricesProvider = FutureProvider.autoDispose<Map<String, List<ProductPriceInfo>>>((
  ref,
) async {
  final api = ref.watch(servicesProvider)?.reports;
  return api == null ? const {} : api.allProductPrices();
});

/// Whether this person works with prices: `admin` with costs and a server that has them.
final pricesVisibleProvider = Provider<bool>((ref) {
  final modules = ref.watch(farmModulesProvider).value ?? FarmModules.defaults;
  return (ref.watch(servicesProvider)?.session.isAdmin ?? false) &&
      modules.costs &&
      (ref.watch(serverFeaturesProvider).value?.contains(ServerFeature.materialCosts) ?? false);
});

/// What a product costs per unit as far as it is known here: the last purchase with a
/// price, else the fixed price. [known] is false while loading or offline, when nothing
/// may be called missing.
typedef KnownPrice = ({bool known, double? price});

final productPriceProvider = Provider.autoDispose.family<KnownPrice, String>((ref, id) {
  final movements = ref.watch(movementsProvider(id));
  final reversed = reversedIds(movements.value ?? const []);
  final bought = (movements.value ?? const <StockMovement>[])
      .where(
        (m) =>
            m.kind == StockMovementKind.purchase &&
            !m.isReversal &&
            m.unitPrice != null &&
            !reversed.contains(m.id),
      )
      .firstOrNull;
  if (bought != null) return (known: true, price: bought.unitPrice);
  final fixed = ref.watch(allProductPricesProvider);
  final all = fixed.value?[id] ?? const <ProductPriceInfo>[];
  final today = berlinToday();
  // One that starts later is a price too, not a missing one.
  final price = all.where((p) => !p.validFrom.isAfter(today)).firstOrNull ?? all.lastOrNull;
  return (known: movements.hasValue && fixed.hasValue, price: price?.price);
});

/// "12,50 €/l"
String productPriceText(AppLocalizations l10n, double price, ProductUnit unit, String locale) =>
    l10n.stockPriceText(_price(price, locale), productUnitText(l10n, unit));

/// Asks for a fixed price of [product] and stores it.
Future<void> addProductPrice(BuildContext context, WidgetRef ref, ProductInfo product) =>
    ProductPricesSection(product: product)._edit(context, ref, null);

/// Up to four decimals, as the server keeps them: slurry costs 0.004 €/kg.
String _price(double value, String locale) => NumberFormat('#,##0.00##', locale).format(value);

/// Fixed prices of a product with the day they start; `admin`, online (ADR-110).
class ProductPricesSection extends ConsumerWidget {
  const ProductPricesSection({required this.product, super.key});

  final ProductInfo product;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final prices = ref.watch(productPricesProvider(product.id));
    return InsetGroup(
      header: l10n.priceTitle,
      footer: l10n.priceHint,
      children: [
        ...switch (prices) {
          AsyncError(:final error) => [ListTile(title: Text(errorText(l10n, error)))],
          AsyncData(:final value) => [
            if (value.isEmpty) ListTile(title: Text(l10n.priceNone)),
            for (final p in value)
              ListTile(
                title: Text(
                  l10n.stockPriceText(_price(p.price, locale), productUnitText(l10n, product.unit)),
                ),
                subtitle: Text(l10n.costRateValidFrom(formatDate(p.validFrom, locale))),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _edit(context, ref, p),
              ),
          ],
          _ => [const LinearProgressIndicator()],
        },
        if (prices is AsyncData)
          InsetRow(icon: Icons.add, title: l10n.priceAdd, onTap: () => _edit(context, ref, null)),
      ],
    );
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, ProductPriceInfo? price) async {
    final l10n = AppLocalizations.of(context);
    final body = await showAppSheet<Map<String, Object?>>(
      context,
      builder: (_) => _PriceDialog(product: product, price: price),
    );
    final api = ref.read(servicesProvider)?.reports;
    if (body == null || api == null) return;
    try {
      if (price == null) {
        await api.createProductPrice({'product_id': product.id, ...body});
      } else {
        await api.updateProductPrice(price.id, price.version, body);
      }
      ref
        ..invalidate(productPricesProvider(product.id))
        ..invalidate(allProductPricesProvider);
      if (context.mounted) showSnack(context, l10n.saved);
    } on Object catch (e) {
      if (!context.mounted) return;
      final exists = e is ApiException && e.code == 'price_exists';
      showSnack(context, exists ? l10n.priceExists : errorText(l10n, e));
    }
  }
}

class _PriceDialog extends StatefulWidget {
  const _PriceDialog({required this.product, this.price});

  final ProductInfo product;
  final ProductPriceInfo? price;

  @override
  State<_PriceDialog> createState() => _PriceDialogState();
}

class _PriceDialogState extends State<_PriceDialog> {
  final _form = GlobalKey<FormState>();
  late final _value = TextEditingController(
    text: widget.price == null ? '' : plainNumber(widget.price!.price, digits: 4),
  );
  late DateTime _from = widget.price?.validFrom ?? DateTime.utc(DateTime.now().year, 1, 1);

  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final editing = widget.price != null;
    return SheetForm(
      title: Text(editing ? l10n.priceEdit : l10n.priceAdd),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.product.name, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _value,
                  autofocus: true,
                  decoration: InputDecoration(
                    labelText: l10n.priceLabel(productUnitText(l10n, widget.product.unit)),
                  ),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  validator: (v) {
                    final value = Units.parse(v ?? '');
                    return value == null || value < 0 || value >= 1000000
                        ? l10n.stockInvalidNumber
                        : null;
                  },
                ),
                const SizedBox(height: 12),
                PickField(
                  label: l10n.costRateValidFromLabel,
                  value: formatDate(_from, locale),
                  onTap: () async {
                    final picked = await pickDate(
                      context: context,
                      initialDate: _from,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(DateTime.now().year + 5, 12, 31),
                      locale: Locale(locale.split('-').first),
                    );
                    if (picked != null) {
                      setState(() => _from = DateTime.utc(picked.year, picked.month, picked.day));
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        if (editing)
          TextButton(
            onPressed: () => Navigator.pop(context, {'active': false}),
            child: Text(l10n.costRateDelete),
          ),
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(
          onPressed: () {
            if (!(_form.currentState?.validate() ?? false)) return;
            Navigator.pop(context, {
              'price': (Units.parse(_value.text)! * 10000).round() / 10000,
              'valid_from': isoDay(_from),
            });
          },
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
