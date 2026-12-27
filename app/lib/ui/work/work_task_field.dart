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
    final locale = Localizations.localeOf(context).toLanguageTag();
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
        // The task of a spray plan is done by applications only, as on its page.
        if (t.sprayPlanId == null && taskInBranch(t, branch, plots, types)) t,
    ];
    final current = task;
    if (open.isEmpty && current == null) return const SizedBox.shrink();

    String names(TaskInfo t) =>
        [for (final id in t.plotIds) plots[id]?.name ?? l10n.sprayUnknown].join(', ');

    Future<void> choose() async {
      final chosen = await showAppSheet<TaskInfo>(
        context,
        builder: (context) => SheetList(
          title: Text(l10n.workTaskPick),
          children: [
            for (final t in open)
              ListTile(
                minTileHeight: 56,
                selected: t.id == current?.id,
                title: Text(taskTitle(t, types, language, l10n)),
                subtitle: Text(
                  [
                    if (taskWhenText(l10n, t, progress[t.id], locale) case final due?)
                      toBeginningOfSentenceCase(due, locale),
                    names(t),
                  ].join('\n'),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: t.id == current?.id ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(context, t),
              ),
          ],
        ),
      );
      if (chosen != null) onChanged(chosen);
    }

    return PickField(
      label: l10n.workTask,
      value: current == null ? null : taskTitle(current, types, language, l10n),
      icon: Icons.task_alt,
      helper: current == null ? l10n.workTaskHint : names(current),
      onClear: () => onChanged(null),
      onTap: open.isEmpty ? null : choose,
    );
  }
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
