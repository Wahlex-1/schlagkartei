import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/auth_controller.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../products/product.dart';
import '../app_menu.dart';
import '../home_screen.dart';
import '../main_navigation.dart';
import '../messages.dart';
import '../stock/stock_section.dart';
import '../stock/stock_texts.dart';
import 'product_dialogs.dart';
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

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.productsTitle),
        actions: [
          if (services?.scheduler != null)
            IconButton(
              tooltip: l10n.syncNow,
              icon: const Icon(Icons.sync),
              onPressed: () => unawaited(services!.scheduler!.runNow()),
            ),
          const AppMenu(),
        ],
      ),
      body: Column(
        children: [
          if (services?.sync != null) const SyncStatusBar(),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SegmentedButton<ProductKind?>(
                  segments: [
                    ButtonSegment(value: null, label: Text(l10n.plotsFilterAll)),
                    for (final k in ProductKind.values)
                      ButtonSegment(value: k, label: Text(productKindText(l10n, k))),
                  ],
                  selected: {_kind},
                  onSelectionChanged: (v) => setState(() => _kind = v.single),
                ),
                SizedBox(
                  width: 260,
                  child: TextField(
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search),
                      hintText: l10n.productsSearch,
                      isDense: true,
                    ),
                    onChanged: (q) => setState(() => _query = q.trim().toLowerCase()),
                  ),
                ),
              ],
            ),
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
                if (shown.isEmpty) return Center(child: Text(l10n.productsEmpty));
                return ListView.separated(
                  padding: const EdgeInsets.only(bottom: 88),
                  itemCount: shown.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, i) => _ProductTile(product: shown[i]),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: isAdmin ? const _AddButton() : null,
      bottomNavigationBar: const MainNavigation(current: MainTab.products),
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
    final error = Theme.of(context).colorScheme.error;
    return ListTile(
      leading: Icon(switch (p.kind) {
        ProductKind.ppp => Icons.science_outlined,
        ProductKind.fertilizer => Icons.grass,
        ProductKind.other => Icons.inventory_2_outlined,
      }),
      title: Text(p.name),
      subtitle: Text(
        [
          ?p.registrationNumber,
          if (p.activeSubstances.isNotEmpty)
            p.activeSubstances.map((s) => substanceText(s, locale)).join(', ')
          else
            productKindText(l10n, p.kind),
          productUnitText(l10n, p.unit),
        ].join(' · '),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (stock != null)
            Text(
              quantityText(stock, p.unit, l10n, locale),
              style: TextStyle(color: stock < 0 ? error : null),
            ),
          if (approval != null) ...[
            const SizedBox(width: 12),
            Tooltip(
              message: approval.text,
              child: Icon(
                approval.warn ? Icons.block : Icons.verified_outlined,
                color: approval.warn ? error : null,
              ),
            ),
          ],
        ],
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
      builder: (context, controller, _) => FloatingActionButton.extended(
        onPressed: () => controller.isOpen ? controller.close() : controller.open(),
        icon: const Icon(Icons.add),
        label: Text(l10n.productAdd),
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
