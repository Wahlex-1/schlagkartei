import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/api_exception.dart';
import '../../auth/auth_controller.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../products/product.dart';
import 'bvl_search_screen.dart';
import 'product_dialogs.dart';

/// Products are master data: without the server none can be added (CLAUDE.md rule 4).
String addProductErrorText(AppLocalizations l10n, Object error) =>
    error is NetworkException ? l10n.productAddOffline : productErrorText(l10n, error);

/// Asks for the changed product list again without holding up the form.
void refreshProducts(WidgetRef ref) {
  final services = ref.read(servicesProvider);
  if (services == null) return;
  unawaited(services.products.refresh());
  unawaited(services.scheduler?.runNow());
}

/// "Add new" with a choice of where from; [error] appears below it. Nothing for
/// people who may not add products.
class AddNewButton extends ConsumerWidget {
  const AddNewButton({required this.choices, required this.busy, this.error, super.key});

  final List<(IconData, String, VoidCallback)> choices;
  final bool busy;
  final String? error;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!(ref.watch(servicesProvider)?.session.isAdmin ?? false)) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        MenuAnchor(
          menuChildren: [
            for (final (icon, text, onPressed) in choices)
              MenuItemButton(leadingIcon: Icon(icon), onPressed: onPressed, child: Text(text)),
          ],
          builder: (context, controller, _) => TextButton.icon(
            icon: busy
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.add),
            label: Text(l10n.productAddNew),
            onPressed: busy
                ? null
                : () => controller.isOpen ? controller.close() : controller.open(),
          ),
        ),
        if (error case final text?)
          Text(text, style: TextStyle(color: Theme.of(context).colorScheme.error)),
      ],
    );
  }
}

/// Adds a product from the BVL data or by hand while a form is open (ADR-110) and
/// hands it to [onAdded]. For the picker of plans and applications.
class AddProductButton extends ConsumerStatefulWidget {
  const AddProductButton({required this.onAdded, super.key});

  final ValueChanged<ProductInfo> onAdded;

  @override
  ConsumerState<AddProductButton> createState() => _AddProductButtonState();
}

class _AddProductButtonState extends ConsumerState<AddProductButton> {
  var _busy = false;
  String? _error;

  Future<void> _add({required bool bvl}) async {
    final l10n = AppLocalizations.of(context);
    final services = ref.read(servicesProvider);
    if (services == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    ProductInfo? added;
    try {
      // Says at once that there is no connection, not after everything was typed in.
      await services.productAdmin.bvlStatus();
      if (!mounted) return;
      setState(() => _busy = false);
      added = bvl
          ? await Navigator.of(context, rootNavigator: true).push<ProductInfo>(
              MaterialPageRoute(builder: (_) => const BvlSearchScreen(pick: true)),
            )
          : await showManualProductDialog(context, services.productAdmin);
    } on Object catch (e) {
      if (mounted) setState(() => _error = addProductErrorText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (added == null || !mounted) return;
    refreshProducts(ref);
    widget.onAdded(added);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AddNewButton(
      busy: _busy,
      error: _error,
      choices: [
        (Icons.search, l10n.productAddFromBvl, () => _add(bvl: true)),
        (Icons.edit_outlined, l10n.productAddManual, () => _add(bvl: false)),
      ],
    );
  }
}
