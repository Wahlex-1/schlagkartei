import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/auth_controller.dart';
import '../../sync/server_features.dart';
import '../../tasks/plan_materials.dart';
import '../../tasks/task.dart';
import '../../tasks/task_record.dart';
import '../../work/work_master.dart';
import 'task_texts.dart';

/// What stands in the plans of a server before ADR-124; empty everywhere else. The web
/// client comes from the server itself, which has none any more.
final planMaterialsProvider = StreamProvider<Map<String, PlanMaterials>>((ref) {
  final db = ref.watch(servicesProvider)?.db;
  if (db == null) return Stream.value(const {});
  return switch (ref.watch(serverFeaturesProvider).value) {
    // Not known yet: the forms wait for it.
    null => const Stream.empty(),
    final features when features.contains(ServerFeature.taskMaterials) => Stream.value(const {}),
    _ => watchPlanMaterials(db),
  };
});

/// A task with its products. On a server before ADR-124 they still stand in the plan
/// the task was made from, and are taken from there.
final materialTaskProvider = Provider.family<TaskInfo?, String>((ref, id) {
  final task = ref.watch(tasksProvider).value?.where((t) => t.id == id).firstOrNull;
  if (task == null || task.materials.isNotEmpty) return task;
  final plan = ref.watch(planMaterialsProvider).value?[task.sprayPlanId ?? task.fertiliserPlanId];
  return plan == null ? task : task.copyWith(materials: plan.materials, treatment: plan.treatment);
});

/// The plan a record of [task] has to name: only on a server before ADR-124, which
/// counts it there. Everywhere else the task alone is enough.
String? planOfRecord(WidgetRef ref, TaskInfo? task) {
  final features = ref.read(serverFeaturesProvider).value;
  if (task == null || features == null || features.contains(ServerFeature.taskMaterials)) {
    return null;
  }
  return task.sprayPlanId ?? task.fertiliserPlanId;
}

/// Which products belong to work of [type], whatever modules are on.
RecordKind? materialKindOf(WorkTypeInfo? type) => type == null
    ? null
    : type.plantProtection
    ? RecordKind.spray
    : type.fertilising
    ? RecordKind.fertiliser
    : null;
