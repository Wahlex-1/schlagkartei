import '../data/database.dart';
import '../fertilising/fertilising.dart';
import '../products/product.dart';
import 'stock.dart';

/// Consumption of fertiliser records the server has not booked yet (ADR-110).
///
/// The server alone books the stock for fertiliser records. Until a record made on
/// this device has been there and back, its consumption is worked out here in the
/// same way, so the stock is right offline. [unsynced] are records without a
/// server_seq, in the order they were made; [booked] the bookings on this device.
List<StockMovement> pendingFertiliserBookings({
  required Iterable<FertiliserRecordInfo> unsynced,
  required Iterable<StockMovement> booked,
  required Map<String, ProductInfo> products,
}) {
  final byRecord = {for (final m in booked) ?m.fertiliserRecordId: m};
  final pending = <String, StockMovement>{};
  for (final r in unsynced) {
    if (r.syncState == RowSyncState.rejected || byRecord.containsKey(r.id)) continue;
    final original = byRecord[r.correctsId] ?? pending[r.correctsId];
    final double? quantity;
    if (r.isReversal) {
      quantity = original == null ? null : -original.quantity;
    } else if (r.correctsId != null && original == null) {
      // Corrects a record from before the bookings: nothing is booked for it either.
      quantity = null;
    } else {
      final used = products[r.productId]?.fromKg(r.amountKg);
      quantity = used == null ? null : -used;
    }
    if (quantity == null || roundQuantity(quantity) == 0) continue;
    pending[r.id] = StockMovement(
      id: 'pending-${r.id}',
      productId: r.productId,
      kind: StockMovementKind.consumption,
      quantity: roundQuantity(quantity),
      ts: r.appliedOn.add(const Duration(hours: 11)),
      createdBy: r.createdBy,
      isReversal: r.isReversal,
      correctsId: r.isReversal ? original?.id : null,
      fertiliserRecordId: r.id,
      syncState: RowSyncState.pending,
    );
  }
  return pending.values.toList();
}
