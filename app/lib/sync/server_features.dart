import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_controller.dart';
import '../data/database.dart';

/// Fields that only newer servers accept (ADR-076). An app must not send them to an
/// older server, which would reject the whole record.
abstract final class ServerFeature {
  static const plantHeight = 'plant_height';

  /// Fertiliser records take their consumption out of the stock, fertilisers have a
  /// density, products fixed prices (ADR-110).
  static const materialCosts = 'material_costs';

  /// Spray plans keep crop per plot, growth stage and authorised use (ADR-111).
  static const sprayPlanCrops = 'spray_plan_crops';

  /// Tasks can be created as already done, applications belong to a task (ADR-112).
  static const doneTasks = 'done_tasks';

  /// Crops have an intended use, applications keep it (ADR-113).
  static const cropPurpose = 'crop_purpose';

  /// Applications keep machine and implement (ADR-120).
  static const sprayMachines = 'spray_machines';

  /// Tasks carry products, treatment and drafts; there are no plans any more (ADR-124).
  static const taskMaterials = 'task_materials';
}

/// What the server understands: on mobile from the last pull, on the web always all,
/// because the web client is served by the server itself.
final serverFeaturesProvider = StreamProvider<Set<String>>((ref) {
  final services = ref.watch(servicesProvider);
  final db = services?.db;
  if (db == null) {
    return Stream.value(const {
      ServerFeature.plantHeight,
      ServerFeature.materialCosts,
      ServerFeature.sprayPlanCrops,
      ServerFeature.doneTasks,
      ServerFeature.cropPurpose,
      ServerFeature.sprayMachines,
      ServerFeature.taskMaterials,
    });
  }
  return db.watchKeyValue(AppDatabase.serverFeaturesKey).map(parseServerFeatures);
});

/// The features as kept after the last pull.
Set<String> parseServerFeatures(String? value) => {
  ...?value?.split(',').where((f) => f.isNotEmpty),
};
