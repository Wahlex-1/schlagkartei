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
import '../widgets/form_parts.dart';
import '../widgets/grouped_list.dart';
import '../widgets/inset_group.dart';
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

/// After a change that booked consumption: the browser reads the stock again
/// (devices follow their database).
void refreshStock(WidgetRef ref) => ref
  ..invalidate(stockProvider)
  ..invalidate(movementsProvider);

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
    // Consumption of a fertiliser record is reversed with the record (ADR-110).
    bool reversible(StockMovement m) =>
        isAdmin && !m.isReversal && m.fertiliserRecordId == null && !reversed.contains(m.id);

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
        InsetGroup(
          header: l10n.stockTitle,
          children: [
            ListTile(
              tileColor: stock < 0 ? theme.colorScheme.errorContainer : null,
              leading: const Icon(Icons.warehouse_outlined),
              title: Text(l10n.stockQuantity(quantityText(stock, product.unit, l10n, locale))),
              subtitle: stock < 0 ? Text(l10n.stockNegative) : null,
            ),
            if (isAdmin) ...[
              InsetRow(
                icon: Icons.add,
                title: l10n.stockPurchase,
                onTap: () => book(BookingMode.purchase),
              ),
              InsetRow(
                icon: Icons.fact_check_outlined,
                title: l10n.stockInventory,
                onTap: () => book(BookingMode.inventory),
              ),
              InsetRow(
                icon: Icons.keyboard_return,
                title: l10n.stockGiveBack,
                onTap: () => book(BookingMode.giveBack),
              ),
              InsetRow(
                icon: Icons.delete_outline,
                title: l10n.stockDisposal,
                onTap: () => book(BookingMode.disposal),
              ),
            ],
          ],
        ),
        InsetGroup(
          header: l10n.stockMovements,
          children: [
            switch (movements) {
              AsyncError(:final error) => ListTile(title: Text(errorText(l10n, error))),
              AsyncData() when all.isEmpty => ListTile(title: Text(l10n.stockEmpty)),
              AsyncData() => Column(
                children: [
                  for (final (i, m) in all.indexed) ...[
                    if (i > 0) const Divider(indent: 56, height: 0.5),
                    SwipeToReverse(
                      key: ValueKey('reverse-${m.id}'),
                      enabled: reversible(m),
                      onReverse: () => reverse(m),
                      child: _MovementTile(
                        movement: m,
                        unit: product.unit,
                        isReversed: reversed.contains(m.id),
                        onReverse: reversible(m) ? () => reverse(m) : null,
                      ),
                    ),
                  ],
                ],
              ),
              _ => const LinearProgressIndicator(),
            },
          ],
        ),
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
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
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
          [nearDayText(l10n, AppTime.toBerlin(m.ts), locale), ?m.createdByName].join(' · '),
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
