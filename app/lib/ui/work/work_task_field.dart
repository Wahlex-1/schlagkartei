import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../farm/farm_type.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../overview/overview.dart';
import '../../plots/plot.dart';
import '../../tasks/task.dart';
import '../../work/work_master.dart';
import '../plots/plots_screen.dart';
import '../products/product_texts.dart';
import '../tasks/task_texts.dart';
import '../widgets/form_parts.dart';
import '../widgets/sheet.dart';
import 'work_session_texts.dart';

/// The planned task some work is part of, voluntary (ADR-122). Offers the open tasks
/// the person may work on, the most urgent first.
class WorkTaskField extends ConsumerWidget {
  const WorkTaskField({
    required this.task,
    required this.branch,
    required this.onChanged,
    super.key,
  });

  final TaskInfo? task;

  /// Only tasks with plots of this branch; both for farms with one.
  final FarmType branch;
  final ValueChanged<TaskInfo?> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final types = ref.watch(workTypesProvider).value ?? const <WorkTypeInfo>[];
    final progress = ref.watch(taskProgressProvider);
    final plots = ref.watch(knownPlotsProvider);
    final open = [
      for (final t in pendingTasks(
        ref.watch(tasksProvider).value ?? const [],
        progress,
        berlinToday(),
      ))
        if (taskInBranch(t, branch, plots, types)) t,
    ];
    final current = task;
    if (open.isEmpty && current == null) return const SizedBox.shrink();

    Future<void> choose() async {
      final chosen = await showAppSheet<(TaskInfo?,)>(
        context,
        builder: (context) => SheetList(
          title: Text(l10n.workTaskPick),
          children: [
            NoTaskTile(selected: current == null, onTap: () => Navigator.pop(context, (null,))),
            for (final t in open)
              TaskChoiceTile(
                task: t,
                selected: t.id == current?.id,
                onTap: () => Navigator.pop(context, (t,)),
              ),
          ],
        ),
      );
      if (chosen != null && chosen.$1?.id != current?.id) onChanged(chosen.$1);
    }

    return PickField(
      label: l10n.workTask,
      value: current == null ? null : taskTitle(current, types, language, l10n),
      icon: Icons.task_alt,
      helper: current == null ? l10n.workTaskHint : _plotNames(current, plots, l10n),
      onClear: () => onChanged(null),
      onTap: open.isEmpty ? null : choose,
    );
  }
}

String _plotNames(TaskInfo task, Map<String, PlotInfo> plots, AppLocalizations l10n) =>
    [for (final id in task.plotIds) plots[id]?.name ?? l10n.sprayUnknown].join(', ');

/// A task to choose for work: what, when and where.
class TaskChoiceTile extends ConsumerWidget {
  const TaskChoiceTile({required this.task, required this.onTap, this.selected = false, super.key});

  final TaskInfo task;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final language = Localizations.localeOf(context).languageCode;
    final types = ref.watch(workTypesProvider).value ?? const <WorkTypeInfo>[];
    final progress = ref.watch(taskProgressProvider)[task.id];
    return ListTile(
      minTileHeight: 56,
      selected: selected,
      title: Text(taskTitle(task, types, language, l10n)),
      subtitle: Text(
        [
          if (taskWhenText(l10n, task, progress, locale) case final due?)
            toBeginningOfSentenceCase(due, locale),
          _plotNames(task, ref.watch(knownPlotsProvider), l10n),
        ].join('\n'),
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: selected ? const Icon(Icons.check) : null,
      onTap: onTap,
    );
  }
}

/// The choice next to the tasks: work that belongs to none.
class NoTaskTile extends StatelessWidget {
  const NoTaskTile({required this.onTap, this.selected = false, super.key});

  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) => ListTile(
    minTileHeight: 56,
    selected: selected,
    title: Text(AppLocalizations.of(context).workWithoutTask),
    trailing: selected ? const Icon(Icons.check) : null,
    onTap: onTap,
  );
}

/// Whether [task] belongs to [branch]: by its plots, without any by its work type.
bool taskInBranch(
  TaskInfo task,
  FarmType branch,
  Map<String, PlotInfo> plots,
  List<WorkTypeInfo> types,
) {
  final of = taskBranch([
    for (final id in task.plotIds) ?plots[id]?.kind,
  ], types.where((t) => t.id == task.workTypeId).firstOrNull);
  return (branch.vineyard && of.vineyard) || (branch.arable && of.arable);
}
