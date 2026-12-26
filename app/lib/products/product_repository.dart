import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';

import '../api/product_admin_api.dart';
import '../data/database.dart';
import 'product.dart';

/// Read access to the farm's product list, independent of the platform (ADR-013).
abstract class ProductRepository {
  /// Active products, sorted by name.
  Stream<List<ProductInfo>> watchActive();

  /// Fetch again after an admin edit; a no-op where data arrives by sync.
  Future<void> refresh();

  void dispose() {}
}

/// A product as kept on the device.
ProductInfo productOf(LocalProduct row) => ProductInfo.fromJson({
  ...jsonDecode(row.data) as Map<String, dynamic>,
  'id': row.id,
  'version': row.version,
  'active': row.active,
});

/// Mobile: products come from the local database, filled by pull (rule 1).
class LocalProductRepository implements ProductRepository {
  LocalProductRepository(this.db);

  final AppDatabase db;

  @override
  Stream<List<ProductInfo>> watchActive() =>
      (db.select(db.localProducts)
            ..where((p) => p.active.equals(true))
            ..orderBy([(p) => OrderingTerm.asc(p.name.lower())]))
          .watch()
          .map((rows) => [for (final r in rows) productOf(r)]);

  Future<List<ProductInfo>> load() => watchActive().first;

  @override
  Future<void> refresh() async {}

  @override
  void dispose() {}
}

/// Web: online only (ADR-013); reads the admin API.
class RemoteProductRepository implements ProductRepository {
  RemoteProductRepository(this.api, {required this.enabled});

  final ProductAdminApi api;

  /// The product API is admin-only; others see an empty list.
  final bool enabled;
  final _products = StreamController<List<ProductInfo>>.broadcast();
  List<ProductInfo>? _last;

  @override
  Stream<List<ProductInfo>> watchActive() async* {
    if (_last == null) unawaited(refresh());
    if (_last != null) yield _last!;
    yield* _products.stream;
  }

  @override
  Future<void> refresh() async {
    if (!enabled) {
      _publish(const []);
      return;
    }
    try {
      _publish(await api.products());
    } on Object catch (e, s) {
      if (!_products.isClosed) _products.addError(e, s);
    }
  }

  void _publish(List<ProductInfo> products) {
    _last = products;
    if (!_products.isClosed) _products.add(products);
  }

  @override
  void dispose() => unawaited(_products.close());
}
