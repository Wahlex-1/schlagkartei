import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../sync/server_features.dart';
import '../../tasks/task.dart';
import '../../tasks/task_record.dart';
import '../../work/work_master.dart';
import '../fertilising/fert_texts.dart';
import '../spray/spray_texts.dart';
import 'task_texts.dart';

/// A task with its products. On a server before ADR-124 they still stand in the plan
/// the task was made from, and are taken from there.
final materialTaskProvider = Provider.family<TaskInfo?, String>((ref, id) {
  final task = ref.watch(tasksProvider).value?.where((t) => t.id == id).firstOrNull;
  if (task == null || task.materials.isNotEmpty) return task;
  final features = ref.watch(serverFeaturesProvider).value;
  if (features == null || features.contains(ServerFeature.taskMaterials)) return task;
  if (task.sprayPlanId case final planId?) {
    final plan = ref.watch(sprayPlansProvider).value?.where((p) => p.id == planId).firstOrNull;
    if (plan == null) return task;
    return task.copyWith(materials: sprayPlanMaterials(plan), treatment: sprayPlanTreatment(plan));
  }
  if (task.fertiliserPlanId case final planId?) {
    final plan = ref.watch(fertPlansProvider).value?.where((p) => p.id == planId).firstOrNull;
    if (plan == null) return task;
    return task.copyWith(
      materials: [TaskMaterial(productId: plan.productId, amountPerHa: plan.amountKgPerHa)],
    );
  }
  return task;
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
