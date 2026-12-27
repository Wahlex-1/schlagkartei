import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../assistant/prefill.dart';
import '../../auth/auth_controller.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../sync/server_features.dart';
import '../widgets/app_page.dart';

/// Ways to something new in plant protection and fertilising (ADR-124): what is still to
/// do starts as a task, which leads to its record; a record alone is possible, too.
enum RecordArea {
  spray('plant_protection', '/spray-applications/new', Icons.water_drop_outlined),
  fertilising('fertilising', '/fertilising/records/new', Icons.grass_outlined);

  const RecordArea(this.workTypeKey, this.recordPath, this.icon);

  /// Chosen in the form of the new task.
  final String workTypeKey;
  final String recordPath;
  final IconData icon;

  void addTask(BuildContext context, {bool done = false}) => context.push(
    '/tasks/new',
    extra: TaskPrefill(done: done, workTypeKey: workTypeKey),
  );

  void addRecord(BuildContext context) => context.push(recordPath);
}

/// The "+" above the records. Only `admin` creates tasks (rule 4); for others it opens
/// the record at once.
class AddRecordAction extends ConsumerWidget {
  const AddRecordAction(this.area, {super.key});

  final RecordArea area;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final features = ref.watch(serverFeaturesProvider).value;
    if (!(ref.watch(servicesProvider)?.session.isAdmin ?? false)) {
      return AddAction(tooltip: l10n.recordWithoutTask, onPressed: () => area.addRecord(context));
    }
    return AddMenuAction(
      tooltip: l10n.add,
      choices: [
        (icon: Icons.add_task, label: l10n.taskAdd, onPressed: () => area.addTask(context)),
        // A finished task with its record and working hours (ADR-112).
        if (features?.contains(ServerFeature.doneTasks) ?? false)
          (
            icon: Icons.task_alt,
            label: l10n.taskAddDone,
            onPressed: () => area.addTask(context, done: true),
          ),
        (
          icon: Icons.assignment_outlined,
          label: l10n.recordWithoutTask,
          onPressed: () => area.addRecord(context),
        ),
      ],
    );
  }
}

/// Instead of an empty list of records; tells `admin` where work is planned.
class NoRecords extends ConsumerWidget {
  const NoRecords(this.area, {required this.text, super.key});

  final RecordArea area;
  final String text;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    if (!(ref.watch(servicesProvider)?.session.isAdmin ?? false)) {
      return EmptyState(
        icon: area.icon,
        text: text,
        actionLabel: l10n.recordWithoutTask,
        onAction: () => area.addRecord(context),
      );
    }
    return EmptyState(
      icon: area.icon,
      text: '$text\n\n${l10n.recordTaskHint}',
      actionLabel: l10n.taskAdd,
      onAction: () => area.addTask(context),
      otherLabel: l10n.recordWithoutTask,
      onOther: () => area.addRecord(context),
    );
  }
}
