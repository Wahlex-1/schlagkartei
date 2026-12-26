import '../products/product.dart';
import 'api_client.dart';

/// Which BVL data set the server holds (ADR-024).
class BvlStatus {
  const BvlStatus({required this.dataAsOf, required this.syncedAt, required this.products});

  factory BvlStatus.fromJson(Map<String, dynamic> j) => BvlStatus(
    dataAsOf: DateTime.parse(j['data_as_of'] as String),
    syncedAt: DateTime.parse(j['synced_at'] as String),
    products: j['products'] as int,
  );

  final DateTime dataAsOf;
  final DateTime syncedAt;
  final int products;
}

/// Online-only product management for `admin` (CLAUDE.md rule 4).
class ProductAdminApi {
  ProductAdminApi(this._api);

  final ApiClient _api;

  Future<BvlStatus?> bvlStatus() async {
    final json = await _api.get('/api/v1/admin/bvl/status');
    return json == null ? null : BvlStatus.fromJson(json as Map<String, dynamic>);
  }

  Future<List<BvlProduct>> searchBvl(String query) async => [
    for (final p
        in await _api.get('/api/v1/admin/bvl/products', query: {'q': query}) as List<dynamic>)
      BvlProduct.fromJson(p as Map<String, dynamic>),
  ];

  /// With the uses for the farm's crops and the restrictions.
  Future<BvlProduct> bvlProduct(String registrationNumber) async => BvlProduct.fromJson(
    await _api.get('/api/v1/admin/bvl/products/${Uri.encodeComponent(registrationNumber)}')
        as Map<String, dynamic>,
  );

  Future<List<ProductInfo>> products() async => [
    for (final p in await _api.get('/api/v1/admin/products') as List<dynamic>)
      ProductInfo.fromJson(p as Map<String, dynamic>),
  ];

  Future<ProductInfo> addFromBvl(
    String registrationNumber, {
    String? name,
    ProductUnit? unit,
  }) async => ProductInfo.fromJson(
    await _api.post(
      '/api/v1/admin/products/from-bvl',
      body: {'registration_number': registrationNumber, 'name': ?name, 'unit': ?unit?.name},
    ) as Map<String, dynamic>,
  );

  Future<ProductInfo> create({
    required ProductKind kind,
    required String name,
    required ProductUnit unit,
    double? packageSize,
    double? densityKgPerL,
    String? registrationNumber,
    String? manufacturer,
    String? notes,
  }) async => ProductInfo.fromJson(
    await _api.post(
      '/api/v1/admin/products',
      body: {
        'kind': kind.name,
        'name': name,
        'unit': unit.name,
        'package_size': ?packageSize,
        'density_kg_per_l': ?densityKgPerL,
        'registration_number': ?registrationNumber,
        'manufacturer': ?manufacturer,
        'notes': ?notes,
      },
    ) as Map<String, dynamic>,
  );

  /// [changes] as in the API: `name`, `unit`, `package_size`, `manufacturer`, `notes`, `active`.
  Future<ProductInfo> update(String id, int version, Map<String, Object?> changes) async =>
      ProductInfo.fromJson(
        await _api.patch('/api/v1/admin/products/$id', body: {'version': version, ...changes})
            as Map<String, dynamic>,
      );
}
