import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/auth_controller.dart';
import '../../farm/modules.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../products/product.dart';
import '../home_screen.dart';
import '../messages.dart';
import '../spray/spray_area_switcher.dart';
import '../stock/stock_section.dart';
import '../stock/stock_texts.dart';
import '../widgets/app_page.dart';
import '../widgets/grouped_list.dart';
import 'product_dialogs.dart';
import 'product_prices.dart';
import 'product_texts.dart';

final productsProvider = StreamProvider<List<ProductInfo>>((ref) {
  final products = ref.watch(servicesProvider)?.products;
  return products?.watchActive() ?? Stream.value(const []);
});

/// The farm's product list (Mittelstamm, docs/SPEC.md §3 Phase 1, ADR-024).
class ProductsScreen extends ConsumerStatefulWidget {
  const ProductsScreen({super.key});

  @override
  ConsumerState<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends ConsumerState<ProductsScreen> {
  ProductKind? _kind;
  var _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final services = ref.watch(servicesProvider);
    final products = ref.watch(productsProvider);
    final isAdmin = services?.session.isAdmin ?? false;
    // Without plant protection products stay reachable for the stock (ADR-093).
    final spray = (ref.watch(farmModulesProvider).value ?? FarmModules.defaults).spray;

    return AppPage(
      title: spray ? l10n.sprayAreaTitle : l10n.navProductsStock,
      bottom: spray ? const SprayAreaSwitcher(current: SprayPart.products) : null,
      actions: [
        if (services?.scheduler != null)
          IconButton(
            tooltip: l10n.syncNow,
            icon: const Icon(Icons.sync),
            onPressed: () => unawaited(services!.scheduler!.runNow()),
          ),
        if (isAdmin) const _AddButton(),
      ],
      body: Column(
        children: [
          if (services?.sync != null) const SyncStatusBar(),
          FilterBar(
            children: [
              ChoiceFilter<ProductKind?>(
                choices: {
                  null: l10n.plotsFilterAll,
                  for (final k in ProductKind.values) k: productKindText(l10n, k),
                },
                current: _kind,
                onChanged: (k) => setState(() => _kind = k),
              ),
              SearchField(
                hint: l10n.productsSearch,
                onChanged: (q) => setState(() => _query = q.trim().toLowerCase()),
              ),
            ],
          ),
          Expanded(
            child: products.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text(errorText(l10n, e))),
              data: (all) {
                final shown = [
                  for (final p in all)
                    if ((_kind == null || p.kind == _kind) && _matches(p)) p,
                ];
                // Two ways to add one, behind the button at the top.
                if (all.isEmpty) {
                  return EmptyState(icon: Icons.inventory_2_outlined, text: l10n.productsIntro);
                }
                if (shown.isEmpty) {
                  return EmptyState(icon: Icons.filter_alt_outlined, text: l10n.listNoMatch);
                }
                return GroupedList(
                  itemCount: shown.length,
                  itemBuilder: (context, i) => _ProductTile(product: shown[i]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  bool _matches(ProductInfo p) =>
      _query.isEmpty ||
      p.name.toLowerCase().contains(_query) ||
      (p.registrationNumber?.toLowerCase().contains(_query) ?? false) ||
      p.activeSubstances.any((s) => s.name.toLowerCase().contains(_query));
}

class _ProductTile extends ConsumerWidget {
  const _ProductTile({required this.product});

  final ProductInfo product;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stock = ref.watch(stockProvider).value?[product.id];
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final p = product;
    final approval = approvalText(l10n, p, locale);
    final theme = Theme.of(context);
    final error = theme.colorScheme.error;
    final price = ref.watch(pricesVisibleProvider) ? ref.watch(productPriceProvider(p.id)) : null;
    final unit = productUnitText(l10n, p.unit);
    final missing = [
      if (price case (known: true, price: null)) l10n.priceMissing,
      if (price != null && densityMissing(p)) l10n.productDensityShort,
    ];
    return ListTile(
      leading: Icon(switch (p.kind) {
        ProductKind.ppp => Icons.science_outlined,
        ProductKind.fertilizer => Icons.grass,
        ProductKind.other => Icons.inventory_2_outlined,
      }),
      title: Text(p.name),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // What is there and what it costs, then what it is.
          Text.rich(
            TextSpan(
              children: [
                if (stock != null)
                  TextSpan(
                    text: l10n.stockInStore(quantityText(stock, p.unit, l10n, locale)),
                    style: TextStyle(
                      color: stock < 0 ? error : theme.colorScheme.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  )
                else if (price?.price == null)
                  TextSpan(text: unit),
                if (price?.price case final value?)
                  TextSpan(
                    text:
                        '${stock == null ? '' : ' · '}'
                        '${productPriceText(l10n, value, p.unit, locale)}',
                  ),
              ],
            ),
          ),
          Text(
            [
              ?p.registrationNumber,
              if (p.activeSubstances.isNotEmpty)
                p.activeSubstances.map((s) => substanceText(s, locale)).join(', ')
              else
                productKindText(l10n, p.kind),
            ].join(' · '),
          ),
          if (missing.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Row(
                children: [
                  Icon(Icons.warning_amber, size: 16, color: error),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(missing.join(' · '), style: TextStyle(color: error)),
                  ),
                ],
              ),
            ),
        ],
      ),
      trailing: approval == null
          ? const Icon(Icons.chevron_right)
          : Tooltip(
              message: approval.text,
              child: Icon(
                approval.warn ? Icons.block : Icons.verified_outlined,
                color: approval.warn ? error : null,
              ),
            ),
      onTap: () => context.push('/products/${p.id}'),
    );
  }
}

class _AddButton extends ConsumerWidget {
  const _AddButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return MenuAnchor(
      menuChildren: [
        MenuItemButton(
          leadingIcon: const Icon(Icons.search),
          onPressed: () => context.push('/products/bvl'),
          child: Text(l10n.productAddFromBvl),
        ),
        MenuItemButton(
          leadingIcon: const Icon(Icons.edit_outlined),
          onPressed: () => _addManual(context, ref),
          child: Text(l10n.productAddManual),
        ),
      ],
      builder: (context, controller, _) => AddAction(
        tooltip: l10n.productAdd,
        onPressed: () => controller.isOpen ? controller.close() : controller.open(),
      ),
    );
  }

  Future<void> _addManual(BuildContext context, WidgetRef ref) async {
    final services = ref.read(servicesProvider);
    if (services == null) return;
    final created = await showManualProductDialog(context, services.productAdmin);
    if (created == null) return;
    await services.products.refresh();
    await services.scheduler?.runNow();
    if (context.mounted) unawaited(context.push('/products/${created.id}'));
  }
}
