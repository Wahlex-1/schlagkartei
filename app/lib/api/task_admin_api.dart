import '../tasks/task.dart';
import 'api_client.dart';

/// Tasks for `admin`, online only (rule 4, ADR-032).
class TaskAdminApi {
  TaskAdminApi(this._api);

  final ApiClient _api;

  Future<TaskInfo> create(Map<String, Object?> body) async =>
      TaskInfo.fromJson(await _api.post('/api/v1/admin/tasks', body: body) as Map<String, dynamic>);

  /// A task that is already done, with all its records in one go; the same
  /// request may be sent again (ADR-112).
  Future<TaskInfo> createDone(Map<String, Object?> body) async => TaskInfo.fromJson(
    await _api.post('/api/v1/admin/tasks/done', body: body) as Map<String, dynamic>,
  );

  Future<TaskInfo> update(String id, int version, Map<String, Object?> body) async =>
      TaskInfo.fromJson(
        await _api.put('/api/v1/admin/tasks/$id', body: {...body, 'version': version})
            as Map<String, dynamic>,
      );

  /// Removes a provisional task with everything booked for it (ADR-126).
  Future<void> erase(String id) => _api.delete('/api/v1/admin/tasks/$id');

  Future<TaskInfo> setActive(String id, int version, {required bool active}) async =>
      TaskInfo.fromJson(
        await _api.patch('/api/v1/admin/tasks/$id', body: {'version': version, 'active': active})
            as Map<String, dynamic>,
      );
}
