import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../api/product_admin_api.dart';
import '../../auth/auth_controller.dart';
import '../../core/units.dart';
import '../../farm/modules.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../products/product.dart';
import '../../sync/server_features.dart';
import '../messages.dart';
import '../stock/stock_section.dart';
import '../stock/stock_texts.dart';
import '../widgets/app_page.dart';
import '../widgets/form_parts.dart';
import '../widgets/grouped_list.dart';
import '../widgets/inset_group.dart';
import '../widgets/not_found_view.dart';
import '../widgets/readable.dart';
import '../widgets/sheet.dart';
import 'product_dialogs.dart';
import 'product_prices.dart';
import 'product_texts.dart';
import 'products_screen.dart';

/// One product with its authorisation, active substances and the uses for the farm's crops.
class ProductDetailScreen extends ConsumerWidget {
  const ProductDetailScreen({required this.productId, super.key});

  final String productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final products = ref.watch(productsProvider);
    final isAdmin = ref.watch(servicesProvider)?.session.isAdmin ?? false;
    final product = products.value?.where((p) => p.id == productId).firstOrNull;
    final modules = ref.watch(farmModulesProvider).value ?? FarmModules.defaults;

    return AppPage(
      title: product?.name ?? l10n.productsTitle,
      large: false,
      actions: [
        if (product != null && isAdmin) ...[
          PageAction(
            label: l10n.productEdit,
            icon: Icons.edit_outlined,
            onPressed: () => editProduct(context, ref, product),
          ),
          _AdminActions(product: product),
        ],
      ],
      body: switch (products) {
        AsyncError(:final error) => Center(child: Text(errorText(l10n, error))),
        AsyncData() when product == null => const NotFoundView(fallback: '/products'),
        _ when product == null => const Center(child: CircularProgressIndicator()),
        _ => ProductBody(
          product: product,
          showStock: modules.stock,
          showPrices: ref.watch(pricesVisibleProvider),
        ),
      },
    );
  }
}

class _AdminActions extends ConsumerWidget {
  const _AdminActions({required this.product});

  final ProductInfo product;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return PopupMenuButton<String>(
      onSelected: (_) async {
        final services = ref.read(servicesProvider);
        if (services == null) return;
        try {
          if (!await _deactivate(context, services.productAdmin)) return;
          await services.products.refresh();
          await services.scheduler?.runNow();
          if (!context.mounted) return;
          showSnack(context, l10n.saved);
          context.pop();
        } on Object catch (e) {
          if (context.mounted) showSnack(context, productErrorText(l10n, e));
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(value: 'deactivate', child: Text(l10n.productDeactivate)),
      ],
    );
  }

  Future<bool> _deactivate(BuildContext context, ProductAdminApi api) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AppAlert(
        destructive: true,
        content: Text(l10n.productDeactivateConfirm(product.name)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.productDeactivate),
          ),
        ],
      ),
    );
    if (!(confirmed ?? false)) return false;
    await api.update(product.id, product.version, {'active': false});
    return true;
  }
}

/// What keeps the costs from being right, with the way to enter it (ADR-119).
class _Missing extends ConsumerWidget {
  const _Missing({required this.product, required this.showPrices});

  final ProductInfo product;
  final bool showPrices;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final notices = <Widget>[
      if (densityMissing(product) &&
          (ref.watch(serverFeaturesProvider).value?.contains(ServerFeature.materialCosts) ?? false))
        DensityNotice(product: product),
      if (showPrices)
        if (ref.watch(productPriceProvider(product.id)) case (known: true, price: null))
          FieldNotice(
            l10n.priceMissingHint,
            action: TextButton(
              onPressed: () => addProductPrice(context, ref, product),
              child: Text(l10n.priceAdd),
            ),
          ),
    ];
    if (notices.isEmpty) return const SizedBox.shrink();
    return InsetGroup(
      dividerIndent: 16,
      children: [
        for (final n in notices)
          Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 8), child: n),
      ],
    );
  }
}

/// Facts, uses and conditions of a product; also used for the BVL preview.
class ProductBody extends StatelessWidget {
  const ProductBody({
    required this.product,
    this.showStock = false,
    this.showPrices = false,
    super.key,
  });

  final ProductInfo product;

  /// Stock section for products of the farm's list (not in the BVL preview).
  final bool showStock;

  /// Fixed prices, for `admin` (ADR-110).
  final bool showPrices;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);
    final p = product;
    final approval = approvalText(l10n, p, locale);
    final facts = <(String, String)>[
      (l10n.productKind, productKindText(l10n, p.kind)),
      if (p.registrationNumber != null) (l10n.productRegistrationNumber, p.registrationNumber!),
      if (p.manufacturer != null) (l10n.productManufacturer, p.manufacturer!),
      (l10n.productUnit, productUnitText(l10n, p.unit)),
      if (p.packageSize != null)
        (
          l10n.stockPackageSize(productUnitText(l10n, p.unit)),
          quantityText(p.packageSize!, p.unit, l10n, locale),
        ),
      if (p.densityKgPerL != null) (l10n.productDensity, plainNumber(p.densityKgPerL, digits: 3)),
      if (p.activeSubstances.isNotEmpty)
        (
          l10n.productActiveSubstances,
          p.activeSubstances.map((s) => substanceText(s, locale)).join(', '),
        ),
      if (p.notes != null) (l10n.productNotes, p.notes!),
    ];
    final inset = Readable.padding(
      context,
      const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    );
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        if (approval != null)
          InsetGroup(
            children: [
              ListTile(
                tileColor: approval.warn ? theme.colorScheme.errorContainer : null,
                leading: Icon(approval.warn ? Icons.block : Icons.verified_outlined),
                title: Text(approval.text),
              ),
            ],
          )
        else
          Padding(
            padding: inset,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Chip(label: Text(l10n.productOwn)),
            ),
          ),
        if (showPrices || showStock) _Missing(product: p, showPrices: showPrices),
        if (showStock) StockSection(product: p),
        if (showPrices) ProductPricesSection(product: p),
        FactGroup(facts),
        if (p.isFromBvl) ...[
          GroupHeader(l10n.productUses),
          if (p.uses.isEmpty) Padding(padding: inset, child: Text(l10n.productNoUses)),
          for (final use in p.uses)
            Padding(
              padding: inset,
              child: UseCard(use: use),
            ),
          if (p.restrictions.isNotEmpty) ...[
            GroupHeader(l10n.productRestrictions),
            Padding(
              padding: inset,
              child: Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [for (final r in p.restrictions) RestrictionChip(restriction: r)],
              ),
            ),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(32, 12, 32, 0),
            child: Text(l10n.bvlSource, style: theme.textTheme.bodySmall),
          ),
        ],
        SizedBox(height: 24 + MediaQuery.paddingOf(context).bottom),
      ],
    );
  }
}
