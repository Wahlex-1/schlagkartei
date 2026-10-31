import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/auth_controller.dart';
import '../../core/time.dart';
import '../../data/database.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../products/product.dart';
import '../../stock/stock.dart';
import '../../stock/stock_repository.dart';
import '../messages.dart';
import 'stock_dialogs.dart';
import 'stock_texts.dart';

final stockProvider = StreamProvider<Map<String, double>>((ref) {
  final stock = ref.watch(servicesProvider)?.stock;
  return stock?.watchStock() ?? Stream.value(const {});
});

final movementsProvider = StreamProvider.family<List<StockMovement>, String>((ref, productId) {
  final stock = ref.watch(servicesProvider)?.stock;
  return stock?.watchMovements(productId) ?? Stream.value(const []);
});

String bookingErrorText(AppLocalizations l10n, Object error) => switch (error) {
  StockBookingRejected(:final reason) => l10n.stockRejected(reason),
  _ => errorText(l10n, error),
};

/// Stock, bookings and booking buttons of one product (docs/SPEC.md §3 Phase 1, ADR-025).
class StockSection extends ConsumerWidget {
  const StockSection({required this.product, super.key});

  final ProductInfo product;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);
    final services = ref.watch(servicesProvider);
    final isAdmin = services?.session.isAdmin ?? false;
    final movements = ref.watch(movementsProvider(product.id));
    final all = movements.value ?? const <StockMovement>[];
    final stock = stockOf(all);
    final reversed = reversedIds(all);

    Future<void> book(BookingMode mode) async {
      if (services == null) return;
      final movement = await showBookingDialog(
        context,
        mode: mode,
        product: product,
        bookings: StockBookings(userId: services.session.user.id),
        booked: stock,
      );
      if (movement == null || !context.mounted) return;
      await _store(context, services.stock, movement);
    }

    Future<void> reverse(StockMovement m) async {
      if (services == null || !await confirmReversal(context, m, product.unit)) return;
      if (!context.mounted) return;
      final reversal = StockBookings(userId: services.session.user.id).reversal(m);
      await _store(context, services.stock, reversal);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.stockTitle, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Card(
          color: stock < 0 ? theme.colorScheme.errorContainer : null,
          child: ListTile(
            leading: const Icon(Icons.warehouse_outlined),
            title: Text(l10n.stockQuantity(quantityText(stock, product.unit, l10n, locale))),
            subtitle: stock < 0 ? Text(l10n.stockNegative) : null,
          ),
        ),
        if (isAdmin)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                icon: const Icon(Icons.add),
                label: Text(l10n.stockPurchase),
                onPressed: () => book(BookingMode.purchase),
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.fact_check_outlined),
                label: Text(l10n.stockInventory),
                onPressed: () => book(BookingMode.inventory),
              ),
              MenuAnchor(
                menuChildren: [
                  MenuItemButton(
                    onPressed: () => book(BookingMode.giveBack),
                    child: Text(l10n.stockGiveBack),
                  ),
                  MenuItemButton(
                    onPressed: () => book(BookingMode.disposal),
                    child: Text(l10n.stockDisposal),
                  ),
                ],
                builder: (context, controller, _) => OutlinedButton.icon(
                  icon: const Icon(Icons.more_horiz),
                  label: Text(l10n.stockMore),
                  onPressed: () => controller.isOpen ? controller.close() : controller.open(),
                ),
              ),
            ],
          ),
        const SizedBox(height: 8),
        switch (movements) {
          AsyncError(:final error) => Text(errorText(l10n, error)),
          AsyncData() when all.isEmpty => Text(l10n.stockEmpty),
          AsyncData() => Column(
            children: [
              for (final m in all)
                _MovementTile(
                  movement: m,
                  unit: product.unit,
                  isReversed: reversed.contains(m.id),
                  onReverse: isAdmin && !m.isReversal && !reversed.contains(m.id)
                      ? () => reverse(m)
                      : null,
                ),
            ],
          ),
          _ => const LinearProgressIndicator(),
        },
      ],
    );
  }

  Future<void> _store(BuildContext context, StockRepository stock, StockMovement movement) async {
    final l10n = AppLocalizations.of(context);
    try {
      await stock.book(movement);
      if (context.mounted) showSnack(context, l10n.stockBookedSnack);
    } on Object catch (e) {
      if (context.mounted) showSnack(context, bookingErrorText(l10n, e));
    }
  }
}

class _MovementTile extends StatelessWidget {
  const _MovementTile({
    required this.movement,
    required this.unit,
    required this.isReversed,
    this.onReverse,
  });

  final StockMovement movement;
  final ProductUnit unit;
  final bool isReversed;
  final VoidCallback? onReverse;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);
    final m = movement;
    final strike = isReversed ? const TextStyle(decoration: TextDecoration.lineThrough) : null;
    final kind = movementKindText(l10n, m.kind);
    final details = movementDetails(l10n, m, unit, locale);
    final status = switch (m.syncState) {
      RowSyncState.pending => l10n.stockPending,
      RowSyncState.rejected => l10n.stockRejected(m.rejectReason ?? ''),
      RowSyncState.synced => null,
    };
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(switch (m.syncState) {
        RowSyncState.rejected => Icons.error_outline,
        RowSyncState.pending => Icons.cloud_upload_outlined,
        _ when m.isReversal => Icons.undo,
        _ when m.quantity > 0 => Icons.south_west,
        _ => Icons.north_east,
      }, color: m.syncState == RowSyncState.rejected ? theme.colorScheme.error : null),
      title: Text(
        [
          if (m.isReversal) '${l10n.stockReversal}: $kind' else kind,
          signedQuantityText(l10n, m.quantity, unit, locale),
          if (isReversed) l10n.stockReversed,
        ].join(' · '),
        style: strike,
      ),
      subtitle: Text(
        [
          [AppTime.formatDate(m.ts, locale), ?m.createdByName].join(' · '),
          if (details.isNotEmpty) details,
          ?status,
        ].join('\n'),
        style: strike,
      ),
      isThreeLine: details.isNotEmpty || status != null,
      trailing: onReverse == null
          ? null
          : IconButton(
              tooltip: l10n.stockReverse,
              icon: const Icon(Icons.undo),
              onPressed: onReverse,
            ),
    );
  }
}
