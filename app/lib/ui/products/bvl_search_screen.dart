import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../api/product_admin_api.dart';
import '../../auth/auth_controller.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../products/product.dart';
import '../messages.dart';
import '../widgets/app_page.dart';
import '../widgets/sheet.dart';
import 'product_dialogs.dart';
import 'product_texts.dart';
import 'products_screen.dart';

final _bvlStatusProvider = FutureProvider.autoDispose<BvlStatus?>((ref) async {
  final api = ref.watch(servicesProvider)?.productAdmin;
  return api?.bvlStatus();
});

/// Search the BVL authorisation data and add products to the farm's list (admin, online).
class BvlSearchScreen extends ConsumerStatefulWidget {
  const BvlSearchScreen({this.pick = false, super.key});

  /// Opened from a form: closes with the chosen product, new or already in the
  /// list, instead of showing it (ADR-110).
  final bool pick;

  @override
  ConsumerState<BvlSearchScreen> createState() => _BvlSearchScreenState();
}

class _BvlSearchScreenState extends ConsumerState<BvlSearchScreen> {
  Timer? _debounce;
  var _query = '';
  Future<List<BvlProduct>>? _results;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _search(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      final query = value.trim();
      if (query == _query) return;
      setState(() {
        _query = query;
        final api = ref.read(servicesProvider)?.productAdmin;
        _results = query.length < 2 || api == null ? null : api.searchBvl(query);
      });
    });
  }

  void _reload() => setState(() {
    _results = ref.read(servicesProvider)?.productAdmin.searchBvl(_query);
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final status = ref.watch(_bvlStatusProvider);
    final statusText = switch (status) {
      AsyncData(value: final s?) => l10n.bvlStatus(formatDate(s.dataAsOf, locale)),
      AsyncData() => l10n.bvlNotLoaded,
      AsyncError(:final error) => errorText(l10n, error),
      _ => '',
    };

    return Scaffold(
      appBar: PageBar(title: Text(l10n.bvlSearchTitle)),
      // With the keyboard open on a small phone little height is left: the
      // field with its status line scrolls within half of it, so the page
      // never overflows and the results keep the rest.
      body: LayoutBuilder(
        builder: (context, constraints) => Column(
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: constraints.maxHeight / 2),
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: TextField(
                    autofocus: true,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search),
                      hintText: l10n.bvlSearchHint,
                      helperText: statusText,
                    ),
                    onChanged: _search,
                  ),
                ),
              ),
            ),
            Expanded(
              child: _results == null
                  ? const SizedBox.shrink()
                  : FutureBuilder<List<BvlProduct>>(
                      future: _results,
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return Center(child: Text(errorText(l10n, snapshot.error!)));
                        }
                        final items = snapshot.data;
                        if (items == null) return const Center(child: CircularProgressIndicator());
                        if (items.isEmpty) return Center(child: Text(l10n.bvlNoResults));
                        return ListView.separated(
                          itemCount: items.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (context, i) =>
                              _ResultTile(product: items[i], onAdded: _reload, pick: widget.pick),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResultTile extends ConsumerWidget {
  const _ResultTile({required this.product, required this.onAdded, required this.pick});

  final BvlProduct product;
  final VoidCallback onAdded;
  final bool pick;

  /// Closes the search with the product [id] of the farm's list.
  Future<void> _pickExisting(BuildContext context, WidgetRef ref, String id) async {
    final l10n = AppLocalizations.of(context);
    try {
      final known = ref.read(productsProvider).value?.where((p) => p.id == id).firstOrNull;
      final product =
          known ??
          (await ref.read(servicesProvider)!.productAdmin.products())
              .where((p) => p.id == id)
              .firstOrNull;
      if (product != null && context.mounted) Navigator.pop(context, product);
    } on Object catch (e) {
      if (context.mounted) showSnack(context, errorText(l10n, e));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);
    final p = product;
    final ended = p.status != ApprovalStatus.authorized;
    return ListTile(
      title: Text(p.name),
      subtitle: Text(
        [
          [p.registrationNumber, ?p.manufacturer].join(' · '),
          if (p.activeSubstances.isNotEmpty)
            p.activeSubstances.map((s) => substanceText(s, locale)).join(', '),
          [
            if (p.status == ApprovalStatus.authorized && p.authorizedUntil != null)
              l10n.productAuthorizedUntil(formatDate(p.authorizedUntil!, locale))
            else if (p.useBy != null)
              l10n.productUseBy(formatDate(p.useBy!, locale))
            else if (ended)
              l10n.productNotUsable,
            l10n.bvlFarmUses(p.farmUseCount),
          ].join(' · '),
        ].join('\n'),
        style: ended ? TextStyle(color: theme.colorScheme.error) : null,
      ),
      isThreeLine: true,
      trailing: p.productId != null ? Chip(label: Text(l10n.bvlInList)) : null,
      onTap: () async {
        if (pick && p.productId != null) return _pickExisting(context, ref, p.productId!);
        if (p.productId != null) {
          unawaited(context.push('/products/${p.productId}'));
          return;
        }
        final added = await showAppSheet<ProductInfo>(
          context,
          builder: (context) => _PreviewDialog(registrationNumber: p.registrationNumber),
        );
        if (added == null) return;
        if (pick) {
          if (context.mounted) Navigator.pop(context, added);
          return;
        }
        final services = ref.read(servicesProvider);
        await services?.products.refresh();
        await services?.scheduler?.runNow();
        onAdded();
        if (context.mounted) unawaited(context.push('/products/${added.id}'));
      },
    );
  }
}

/// Uses for the farm's crops and conditions, with "add to list".
class _PreviewDialog extends ConsumerStatefulWidget {
  const _PreviewDialog({required this.registrationNumber});

  final String registrationNumber;

  @override
  ConsumerState<_PreviewDialog> createState() => _PreviewDialogState();
}

class _PreviewDialogState extends ConsumerState<_PreviewDialog> {
  late final Future<BvlProduct> _detail = ref
      .read(servicesProvider)!
      .productAdmin
      .bvlProduct(widget.registrationNumber);
  var _busy = false;

  Future<void> _add() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final added = await ref
          .read(servicesProvider)!
          .productAdmin
          .addFromBvl(widget.registrationNumber);
      if (mounted) Navigator.pop(context, added);
    } on Object catch (e) {
      if (mounted) showSheetError(context, productErrorText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return FutureBuilder<BvlProduct>(
      future: _detail,
      builder: (context, snapshot) {
        final p = snapshot.data;
        return SheetForm(
          title: Text(p?.name ?? widget.registrationNumber),
          content: SizedBox(
            width: 640,
            child: switch (snapshot) {
              AsyncSnapshot(:final error?) => Text(errorText(l10n, error)),
              _ when p == null => const Center(child: CircularProgressIndicator()),
              _ => SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      [p.registrationNumber, ?p.manufacturer, ?p.formulation].join(' · '),
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    Text(l10n.productUses, style: theme.textTheme.titleSmall),
                    const SizedBox(height: 4),
                    if (p.uses.isEmpty) Text(l10n.productNoUses),
                    for (final use in p.uses) UseCard(use: use),
                    if (p.restrictions.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(l10n.productRestrictions, style: theme.textTheme.titleSmall),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [for (final r in p.restrictions) RestrictionChip(restriction: r)],
                      ),
                    ],
                  ],
                ),
              ),
            },
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
            FilledButton.icon(
              onPressed: p == null || _busy ? null : _add,
              icon: const Icon(Icons.add),
              label: Text(l10n.bvlAdd),
            ),
          ],
        );
      },
    );
  }
}
