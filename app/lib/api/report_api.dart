import '../reports/cost_rate.dart';
import '../reports/machine_costs.dart';
import '../reports/report.dart';
import 'api_client.dart';

/// Key figures, costs and hourly rates for `admin`, online only (ADR-034).
class ReportApi {
  ReportApi(this._api);

  final ApiClient _api;

  Future<ReportData> report({
    required DateTime from,
    required DateTime to,
    required bool includeTransit,
  }) async => ReportData.fromJson(
    await _api.get(
      '/api/v1/admin/reports',
      query: {'from': isoDay(from), 'to': isoDay(to), 'include_transit': '$includeTransit'},
    ) as Map<String, dynamic>,
  );

  Future<List<CostRateInfo>> rates() async => [
    for (final j in await _api.get('/api/v1/admin/cost-rates') as List<dynamic>)
      CostRateInfo.fromJson(j as Map<String, dynamic>),
  ];

  Future<CostRateInfo> createRate(Map<String, Object?> body) async => CostRateInfo.fromJson(
    await _api.post('/api/v1/admin/cost-rates', body: body) as Map<String, dynamic>,
  );

  Future<CostRateInfo> updateRate(String id, int version, Map<String, Object?> changes) async =>
      CostRateInfo.fromJson(
        await _api.patch('/api/v1/admin/cost-rates/$id', body: {'version': version, ...changes})
            as Map<String, dynamic>,
      );

  Future<List<CostDefaultsInfo>> costDefaults() async => [
    for (final j in await _api.get('/api/v1/admin/cost-defaults') as List<dynamic>)
      CostDefaultsInfo.fromJson(j as Map<String, dynamic>),
  ];

  Future<void> createCostDefaults(Map<String, Object?> body) =>
      _api.post('/api/v1/admin/cost-defaults', body: body);

  Future<void> updateCostDefaults(String id, int version, Map<String, Object?> body) =>
      _api.patch('/api/v1/admin/cost-defaults/$id', body: {'version': version, ...body});

  Future<List<MachineRateInfo>> machineRates() async => [
    for (final j in await _api.get('/api/v1/admin/machine-rates') as List<dynamic>)
      MachineRateInfo.fromJson(j as Map<String, dynamic>),
  ];

  Future<List<MachineHoursInfo>> machineHours({String? machineId}) async => [
    for (final j in await _api.get(
      '/api/v1/admin/machine-hours',
      query: {'machine_id': ?machineId},
    ) as List<dynamic>)
      MachineHoursInfo.fromJson(j as Map<String, dynamic>),
  ];

  Future<void> addMachineHours(Map<String, Object?> body) =>
      _api.post('/api/v1/admin/machine-hours', body: body);

  Future<void> removeMachineHours(String id, int version) =>
      _api.patch('/api/v1/admin/machine-hours/$id', body: {'version': version, 'active': false});

  /// Fixed prices of all products by product id, newest first (ADR-110, ADR-119).
  Future<Map<String, List<ProductPriceInfo>>> allProductPrices() async {
    final byProduct = <String, List<ProductPriceInfo>>{};
    for (final j in await _api.get('/api/v1/admin/product-prices') as List<dynamic>) {
      final row = j as Map<String, dynamic>;
      (byProduct[row['product_id'] as String] ??= []).add(ProductPriceInfo.fromJson(row));
    }
    return byProduct;
  }

  /// Fixed prices of a product, newest first (ADR-110).
  Future<List<ProductPriceInfo>> productPrices(String productId) async => [
    for (final j in await _api.get(
      '/api/v1/admin/product-prices',
      query: {'product_id': productId},
    ) as List<dynamic>)
      ProductPriceInfo.fromJson(j as Map<String, dynamic>),
  ];

  Future<void> createProductPrice(Map<String, Object?> body) =>
      _api.post('/api/v1/admin/product-prices', body: body);

  Future<void> updateProductPrice(String id, int version, Map<String, Object?> changes) =>
      _api.patch('/api/v1/admin/product-prices/$id', body: {'version': version, ...changes});
}
