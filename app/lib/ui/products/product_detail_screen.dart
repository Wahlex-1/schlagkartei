import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../api/product_admin_api.dart';
import '../../auth/auth_controller.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../products/product.dart';
import '../messages.dart';
import '../stock/stock_section.dart';
import '../stock/stock_texts.dart';
import 'product_dialogs.dart';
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

    return Scaffold(
      appBar: AppBar(
        title: Text(product?.name ?? l10n.productsTitle),
        actions: [if (product != null && isAdmin) _AdminActions(product: product)],
      ),
      body: switch (products) {
        AsyncError(:final error) => Center(child: Text(errorText(l10n, error))),
        AsyncData() when product == null => Center(child: Text(l10n.productsEmpty)),
        _ when product == null => const Center(child: CircularProgressIndicator()),
        _ => ProductBody(product: product, showStock: true),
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
      onSelected: (action) async {
        final services = ref.read(servicesProvider);
        if (services == null) return;
        try {
          final changed = action == 'edit'
              ? await showProductEditDialog(context, services.productAdmin, product)
              : await _deactivate(context, services.productAdmin);
          if (!(changed ?? false)) return;
          await services.products.refresh();
          await services.scheduler?.runNow();
          if (!context.mounted) return;
          showSnack(context, l10n.saved);
          if (action == 'deactivate') context.pop();
        } on Object catch (e) {
          if (context.mounted) showSnack(context, productErrorText(l10n, e));
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(value: 'edit', child: Text(l10n.productEdit)),
        PopupMenuItem(value: 'deactivate', child: Text(l10n.productDeactivate)),
      ],
    );
  }

  Future<bool> _deactivate(BuildContext context, ProductAdminApi api) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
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

/// Facts, uses and conditions of a product; also used for the BVL preview.
class ProductBody extends StatelessWidget {
  const ProductBody({required this.product, this.showStock = false, super.key});

  final ProductInfo product;

  /// Stock section for products of the farm's list (not in the BVL preview).
  final bool showStock;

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
      if (p.activeSubstances.isNotEmpty)
        (
          l10n.productActiveSubstances,
          p.activeSubstances.map((s) => substanceText(s, locale)).join(', '),
        ),
      if (p.notes != null) (l10n.productNotes, p.notes!),
    ];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (approval != null)
          Card(
            color: approval.warn ? theme.colorScheme.errorContainer : null,
            child: ListTile(
              leading: Icon(approval.warn ? Icons.block : Icons.verified_outlined),
              title: Text(approval.text),
            ),
          )
        else
          Chip(label: Text(l10n.productOwn)),
        const SizedBox(height: 8),
        for (final (label, value) in facts)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 180, child: Text(label, style: theme.textTheme.bodySmall)),
                Expanded(child: SelectableText(value)),
              ],
            ),
          ),
        if (showStock) ...[const SizedBox(height: 16), StockSection(product: p)],
        if (p.isFromBvl) ...[
          const SizedBox(height: 16),
          Text(l10n.productUses, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          if (p.uses.isEmpty) Text(l10n.productNoUses),
          for (final use in p.uses) UseCard(use: use),
          if (p.restrictions.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(l10n.productRestrictions, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [for (final r in p.restrictions) RestrictionChip(restriction: r)],
            ),
          ],
          const SizedBox(height: 16),
          Text(l10n.bvlSource, style: theme.textTheme.bodySmall),
        ],
        const SizedBox(height: 24),
      ],
    );
  }
}
