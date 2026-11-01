import '../reports/cost_rate.dart';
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
}
