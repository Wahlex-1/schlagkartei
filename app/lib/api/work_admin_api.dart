import '../work/work_master.dart';
import 'api_client.dart';

/// Work types and machines for `admin`, online only (rule 4, ADR-030).
class WorkAdminApi {
  WorkAdminApi(this._api);

  final ApiClient _api;

  Future<List<WorkTypeInfo>> workTypes() async => [
    for (final j in await _api.get('/api/v1/admin/work-types') as List<dynamic>)
      WorkTypeInfo.fromJson(j as Map<String, dynamic>),
  ];

  Future<WorkTypeInfo> createWorkType(Map<String, Object?> body) async => WorkTypeInfo.fromJson(
    await _api.post('/api/v1/admin/work-types', body: body) as Map<String, dynamic>,
  );

  Future<WorkTypeInfo> updateWorkType(String id, int version, Map<String, Object?> changes) async =>
      WorkTypeInfo.fromJson(
        await _api.patch('/api/v1/admin/work-types/$id', body: {'version': version, ...changes})
            as Map<String, dynamic>,
      );

  Future<List<MachineInfo>> machines() async => [
    for (final j in await _api.get('/api/v1/admin/machines') as List<dynamic>)
      MachineInfo.fromJson(j as Map<String, dynamic>),
  ];

  Future<MachineInfo> createMachine(Map<String, Object?> body) async => MachineInfo.fromJson(
    await _api.post('/api/v1/admin/machines', body: body) as Map<String, dynamic>,
  );

  /// Optional fields are cleared by sending them as null.
  Future<MachineInfo> updateMachine(String id, int version, Map<String, Object?> changes) async =>
      MachineInfo.fromJson(
        await _api.patch('/api/v1/admin/machines/$id', body: {'version': version, ...changes})
            as Map<String, dynamic>,
      );
}
