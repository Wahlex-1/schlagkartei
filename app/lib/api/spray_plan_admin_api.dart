import '../spray/spray_plan.dart';
import 'api_client.dart';

/// Online-only spray plan management for `admin` (ADR-026).
class SprayPlanAdminApi {
  SprayPlanAdminApi(this._api);

  final ApiClient _api;

  Future<List<SprayPlanInfo>> plans() async => [
    for (final p in await _api.get('/api/v1/admin/spray-plans') as List<dynamic>)
      SprayPlanInfo.fromJson(p as Map<String, dynamic>),
  ];

  Future<SprayPlanInfo> create(SprayPlanDraft draft) async => SprayPlanInfo.fromJson(
    await _api.post('/api/v1/admin/spray-plans', body: draft.toJson()) as Map<String, dynamic>,
  );

  Future<SprayPlanInfo> update(String id, int version, SprayPlanDraft draft) async =>
      SprayPlanInfo.fromJson(
        await _api.put(
          '/api/v1/admin/spray-plans/$id',
          body: {...draft.toJson(), 'version': version},
        ) as Map<String, dynamic>,
      );

  Future<SprayPlanInfo> setStatus(String id, int version, SprayPlanStatus status) async =>
      _patch(id, {'version': version, 'status': status.name});

  Future<SprayPlanInfo> remove(String id, int version) async =>
      _patch(id, {'version': version, 'active': false});

  Future<SprayPlanInfo> _patch(String id, Map<String, Object?> body) async =>
      SprayPlanInfo.fromJson(
        await _api.patch('/api/v1/admin/spray-plans/$id', body: body) as Map<String, dynamic>,
      );
}
