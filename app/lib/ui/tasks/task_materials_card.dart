import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/gen/app_localizations.dart';
import '../../products/product.dart';
import '../../spray/tank_calculator.dart';
import '../../tasks/task.dart';
import '../../tasks/task_record.dart';
import '../../work/work_master.dart';
import '../plots/plots_screen.dart';
import '../products/products_screen.dart';
import '../spray/materials_view.dart';
import '../spray/spray_texts.dart';
import '../widgets/inset_group.dart';
import '../widgets/sheet.dart';
import '../work/work_session_texts.dart';
import 'material_task.dart';

/// The products of [task] with name and unit: from the products on this device, else
/// as the server copied them into the task for seasonal workers (ADR-124).
List<MaterialAmount> taskAmounts(
  TaskInfo task, {
  required Iterable<ProductInfo> products,
  required bool fertilising,
  required AppLocalizations l10n,
}) {
  final byId = {for (final p in products) p.id: p};
  return [
    for (final m in task.materials)
      (
        id: m.productId,
        name: byId[m.productId]?.name ?? m.productName ?? l10n.sprayUnknown,
        perHa: m.amountPerHa,
        unit: fertilising ? ProductUnit.kg : byId[m.productId]?.unit ?? m.unit,
      ),
  ];
}

bool isFertilisingTask(TaskInfo task, Iterable<WorkTypeInfo> types) =>
    materialKindOf(types.where((t) => t.id == task.workTypeId).firstOrNull) ==
    RecordKind.fertiliser;

/// What to spray or spread for a task, per hectare, plot and filling.
class TaskMaterialsView extends ConsumerWidget {
  const TaskMaterialsView({required this.task, super.key});

  /// As `materialTaskProvider` gives it.
  final TaskInfo task;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final plots = ref.watch(knownPlotsProvider);
    final fertilising = isFertilisingTask(task, ref.watch(workTypesProvider).value ?? const []);
    return MaterialsView(
      materials: taskAmounts(
        task,
        products: ref.watch(productsProvider).value ?? const [],
        fertilising: fertilising,
        l10n: l10n,
      ),
      result: taskTank(task, plotAreasM2(task.plotIds, plots)),
      sharePct: task.treatment?.treatedSharePct ?? 100,
      plotNames: {for (final id in task.plotIds) id: plots[id]?.name ?? l10n.sprayUnknown},
    );
  }
}

/// The same as a block of the task page; empty without products.
class TaskMaterialsCard extends ConsumerWidget {
  const TaskMaterialsCard({required this.taskId, super.key});

  final String taskId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final task = ref.watch(materialTaskProvider(taskId));
    if (task == null || task.materials.isEmpty) return const SizedBox.shrink();
    return InsetGroup(
      header: AppLocalizations.of(context).materialsTitle,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TaskMaterialsView(task: task),
        ),
      ],
    );
  }
}

/// All of it while working, where the map leaves room for one line only.
Future<void> showTaskMaterials(BuildContext context, TaskInfo task) => showAppSheet<void>(
  context,
  builder: (context) => SheetForm(
    title: Text(AppLocalizations.of(context).materialsTitle),
    content: TaskMaterialsView(task: task),
  ),
);
