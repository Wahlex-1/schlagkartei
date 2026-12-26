import '../core/ids.dart';
import '../core/time.dart';
import '../data/database.dart';

/// `stock_movements.kind` (docs/SPEC.md §4); [wire] is the value in the API.
enum StockMovementKind {
  purchase('purchase'),
  consumption('consumption'),
  inventoryCorrection('inventory_correction'),

  /// Given back to the dealer.
  giveBack('return'),
  disposal('disposal');

  const StockMovementKind(this.wire);

  final String wire;

  static StockMovementKind fromWire(String value) => values.firstWhere((k) => k.wire == value);
}

/// One stock booking (Lagerbuchung), movement data (CLAUDE.md rule 2, ADR-025).
class StockMovement {
  const StockMovement({
    required this.id,
    required this.productId,
    required this.kind,
    required this.quantity,
    required this.ts,
    required this.createdBy,
    this.packageCount,
    this.packageSize,
    this.unitPrice,
    this.countedQuantity,
    this.notes,
    this.isReversal = false,
    this.correctsId,
    this.sprayApplicationId,
    this.fertiliserRecordId,
    this.createdByName,
    this.syncState = RowSyncState.synced,
    this.rejectReason,
  });

  factory StockMovement.fromJson(Map<String, dynamic> j) => StockMovement(
    id: j['id'] as String,
    productId: j['product_id'] as String,
    kind: StockMovementKind.fromWire(j['kind'] as String),
    quantity: (j['quantity'] as num).toDouble(),
    packageCount: j['package_count'] as int?,
    packageSize: (j['package_size'] as num?)?.toDouble(),
    unitPrice: (j['unit_price'] as num?)?.toDouble(),
    countedQuantity: (j['counted_quantity'] as num?)?.toDouble(),
    ts: DateTime.parse(j['ts'] as String).toUtc(),
    notes: j['notes'] as String?,
    isReversal: j['is_reversal'] as bool? ?? false,
    correctsId: j['corrects_id'] as String?,
    sprayApplicationId: j['spray_application_id'] as String?,
    fertiliserRecordId: j['fertiliser_record_id'] as String?,
    createdBy: j['created_by'] as String,
    createdByName: j['created_by_name'] as String?,
  );

  final String id;
  final String productId;
  final StockMovementKind kind;

  /// In the product's unit; positive into the store, negative out of it.
  final double quantity;
  final int? packageCount;
  final double? packageSize;

  /// EUR per unit of the product.
  final double? unitPrice;

  /// Inventory: the stock that was counted.
  final double? countedQuantity;
  final DateTime ts;
  final String? notes;
  final bool isReversal;
  final String? correctsId;

  /// Consumption booked for this spray application (ADR-028).
  final String? sprayApplicationId;

  /// Consumption the server booked for this fertiliser record (ADR-110). It follows
  /// the record, so it is neither sent nor reversed on its own.
  final String? fertiliserRecordId;
  final String createdBy;
  final String? createdByName;
  final RowSyncState syncState;
  final String? rejectReason;

  /// Body for sync push; the server adds author and device.
  Map<String, Object?> toPayload() => {
    'product_id': productId,
    'kind': kind.wire,
    'quantity': quantity,
    'package_count': packageCount,
    'package_size': packageSize,
    'unit_price': unitPrice,
    'counted_quantity': countedQuantity,
    'ts': ts.toIso8601String(),
    'notes': notes,
    'is_reversal': isReversal,
    'corrects_id': correctsId,
    'spray_application_id': sprayApplicationId,
  };
}

/// Quantities are kept to 3 decimals, as on the server; avoids 3 × 0.1 = 0.30000000000000004.
double roundQuantity(double value) => (value * 1000).round() / 1000;

/// Stock = sum of all bookings; reversals cancel their originals. Rejected ones don't count.
double stockOf(Iterable<StockMovement> movements) => roundQuantity(
  movements
      .where((m) => m.syncState != RowSyncState.rejected)
      .fold(0, (sum, m) => sum + m.quantity),
);

/// Ids of bookings that have been reversed.
Set<String> reversedIds(Iterable<StockMovement> movements) => {
  for (final m in movements)
    if (m.isReversal && m.syncState != RowSyncState.rejected) ?m.correctsId,
};

/// Builds new bookings for the signed-in user.
class StockBookings {
  const StockBookings({required this.userId});

  final String userId;

  StockMovement _new({
    required String productId,
    required StockMovementKind kind,
    required double quantity,
    required DateTime ts,
    int? packageCount,
    double? packageSize,
    double? unitPrice,
    double? countedQuantity,
    String? notes,
    bool isReversal = false,
    String? correctsId,
    String? sprayApplicationId,
  }) => StockMovement(
    id: newId(),
    productId: productId,
    kind: kind,
    quantity: roundQuantity(quantity),
    packageCount: packageCount,
    packageSize: packageSize,
    unitPrice: unitPrice,
    countedQuantity: countedQuantity,
    ts: ts,
    notes: notes,
    isReversal: isReversal,
    correctsId: correctsId,
    sprayApplicationId: sprayApplicationId,
    createdBy: userId,
    syncState: RowSyncState.pending,
  );

  /// Purchase or give-back: [count] packages of [size], or a plain [quantity].
  StockMovement packages({
    required String productId,
    required StockMovementKind kind,
    required DateTime ts,
    int? count,
    double? size,
    double? quantity,
    double? unitPrice,
    String? notes,
  }) {
    assert(kind == StockMovementKind.purchase || kind == StockMovementKind.giveBack);
    final amount = count != null && size != null ? count * size : quantity!;
    return _new(
      productId: productId,
      kind: kind,
      quantity: kind == StockMovementKind.purchase ? amount : -amount,
      packageCount: count,
      packageSize: count == null ? null : size,
      unitPrice: unitPrice,
      ts: ts,
      notes: notes,
    );
  }

  /// Disposal of [quantity] units.
  StockMovement disposal({
    required String productId,
    required double quantity,
    required DateTime ts,
    String? notes,
  }) => _new(
    productId: productId,
    kind: StockMovementKind.disposal,
    quantity: -quantity,
    ts: ts,
    notes: notes,
  );

  /// Books the difference between [counted] and [booked]; null if they match.
  StockMovement? inventory({
    required String productId,
    required double counted,
    required double booked,
    required DateTime ts,
    String? notes,
  }) {
    final difference = roundQuantity(counted - booked);
    if (difference == 0) return null;
    return _new(
      productId: productId,
      kind: StockMovementKind.inventoryCorrection,
      quantity: difference,
      countedQuantity: roundQuantity(counted),
      ts: ts,
      notes: notes,
    );
  }

  /// Consumption of [quantity] units by a spray application.
  StockMovement consumption({
    required String productId,
    required double quantity,
    required DateTime ts,
    required String sprayApplicationId,
  }) => _new(
    productId: productId,
    kind: StockMovementKind.consumption,
    quantity: -quantity,
    ts: ts,
    sprayApplicationId: sprayApplicationId,
  );

  /// Cancels [original]; the stock returns to what it was without it.
  /// Consumption is reversed for the reversing application [sprayApplicationId].
  StockMovement reversal(StockMovement original, {String? notes, String? sprayApplicationId}) =>
      _new(
        productId: original.productId,
        kind: original.kind,
        quantity: -original.quantity,
        ts: AppTime.nowUtc(),
        notes: notes,
        isReversal: true,
        correctsId: original.id,
        sprayApplicationId: sprayApplicationId ?? original.sprayApplicationId,
      );
}
