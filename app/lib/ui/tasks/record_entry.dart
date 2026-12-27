import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../assistant/prefill.dart';
import '../../auth/auth_controller.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../sync/server_features.dart';
import '../widgets/app_page.dart';
import 'record_flow.dart';
import 'task_texts.dart';

/// Ways to something new in plant protection and fertilising (ADR-124): what is still to
/// do starts as a task, which leads to its record; what is done as a finished one.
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

/// The "+" above the records: a task, planned or done, makes the record (ADR-126).
class AddRecordAction extends ConsumerWidget {
  const AddRecordAction(this.area, {super.key});

  final RecordArea area;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final alone = ref.watch(_recordAloneProvider);
    if (!ref.watch(mayCreateTasksProvider)) {
      return alone
          ? AddAction(tooltip: l10n.recordWithoutTask, onPressed: () => area.addRecord(context))
          : const SizedBox.shrink();
    }
    return AddMenuAction(
      tooltip: l10n.add,
      choices: [
        (icon: Icons.add_task, label: l10n.taskAdd, onPressed: () => area.addTask(context)),
        if (alone)
          (
            icon: Icons.assignment_outlined,
            label: l10n.recordWithoutTask,
            onPressed: () => area.addRecord(context),
          )
        else
          // A finished task with its record and working hours (ADR-112).
          (
            icon: Icons.task_alt,
            label: l10n.taskAddDone,
            onPressed: () => area.addTask(context, done: true),
          ),
      ],
    );
  }
}

/// Only on an older server, which cannot take a finished task from this person: without
/// this way the mandatory record could not be made at all (rule 8).
final _recordAloneProvider = Provider<bool>((ref) {
  final services = ref.watch(servicesProvider);
  final features = ref.watch(serverFeaturesProvider).value;
  if (features == null || !mayRecord(services)) return false;
  return !features.contains(
    services!.session.isAdmin ? ServerFeature.doneTasks : ServerFeature.staffTasks,
  );
});

/// Instead of an empty list of records; tells where work is planned.
class NoRecords extends ConsumerWidget {
  const NoRecords(this.area, {required this.text, super.key});

  final RecordArea area;
  final String text;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final create = ref.watch(mayCreateTasksProvider);
    final alone = ref.watch(_recordAloneProvider);
    final other = alone ? l10n.recordWithoutTask : l10n.taskAddDone;
    void openOther() => alone ? area.addRecord(context) : area.addTask(context, done: true);
    if (!create) {
      return EmptyState(
        icon: area.icon,
        text: text,
        actionLabel: alone ? other : null,
        onAction: openOther,
      );
    }
    return EmptyState(
      icon: area.icon,
      text: '$text\n\n${l10n.recordTaskHint}',
      actionLabel: l10n.taskAdd,
      onAction: () => area.addTask(context),
      otherLabel: other,
      onOther: openOther,
    );
  }
}
