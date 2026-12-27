import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../auth/auth_controller.dart';
import '../../core/units.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../overview/overview.dart';
import '../../tasks/task.dart';
import '../../work/work_master.dart';
import '../plots/plots_screen.dart';
import '../products/product_texts.dart';
import '../work/work_session_texts.dart';
import 'record_flow.dart';
import 'task_texts.dart';

/// Plots named in a row; the others as "+3".
const _namesShown = 2;

/// A task in a list, with when, where and how far.
class TaskTile extends ConsumerWidget {
  const TaskTile({super.key, required this.task, this.showMissing = true});

  final TaskInfo task;

  /// False below a heading that says so already.
  final bool showMissing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final language = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final types = ref.watch(workTypesProvider).value ?? const <WorkTypeInfo>[];
    final plots = ref.watch(knownPlotsProvider);
    final names = ref.watch(personNamesProvider).value ?? const <String, String>{};
    final p = ref.watch(taskProgressProvider)[task.id];
    final status = p?.status ?? TaskStatus.open;
    final noRecord = ref.watch(missingRecordsProvider).containsKey(task.id);
    final overdue =
        task.released &&
        status != TaskStatus.done &&
        status != TaskStatus.cancelled &&
        taskUrgency(task, berlinToday()) == TaskUrgency.overdue;
    final when = taskWhenText(l10n, task, p, locale);
    final isAdmin = ref.watch(servicesProvider)?.session.isAdmin ?? false;
    final state = [
      ?when,
      if (status == TaskStatus.inProgress || status == TaskStatus.cancelled)
        taskStatusText(l10n, status),
      if (task.priority == TaskPriority.high && status != TaskStatus.done) l10n.taskStateUrgent,
      if (showMissing && noRecord) l10n.recordMissing,
      if (task.rejectReason case final reason?) l10n.workRejected(reason),
    ];
    final area = status == TaskStatus.inProgress
        ? taskAreaText(l10n, p, locale)
        : Units.area(p?.totalAreaM2 ?? 0, locale);
    final people = [for (final id in task.assignedUserIds) names[id] ?? l10n.sprayUnknown];
    final plotNames = [for (final id in task.plotIds) plots[id]?.name ?? l10n.sprayUnknown];

    return ListTile(
      minTileHeight: 64,
      leading: Icon(
        taskStatusIcon(status),
        color: status == TaskStatus.done ? theme.colorScheme.primary : null,
      ),
      title: Text(taskTitle(task, types, language, l10n)),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (state.isNotEmpty)
            Text(
              toBeginningOfSentenceCase(state.join(' · '), locale),
              style: overdue || noRecord || task.rejectReason != null
                  ? TextStyle(color: theme.colorScheme.error, fontWeight: FontWeight.w600)
                  : const TextStyle(fontWeight: FontWeight.w600),
            ),
          // Long names are cut, how many more and the area stay readable.
          _OneLine(
            text: plotNames.take(_namesShown).join(', '),
            end: '${_more(plotNames.length)} · $area',
          ),
          if (status == TaskStatus.inProgress) TaskProgressBar(p),
          // Everyone else only sees what is theirs or open to all.
          if (isAdmin && people.isNotEmpty)
            _OneLine(text: people.take(_namesShown).join(', '), end: _more(people.length)),
        ],
      ),
      trailing: TaskBadge.of(l10n, task),
      onTap: () => context.push('/tasks/${task.id}'),
    );
  }
}

String _more(int count) => count > _namesShown ? ' +${count - _namesShown}' : '';

/// One line whose [text] is cut where it does not fit; [end] is always shown.
class _OneLine extends StatelessWidget {
  const _OneLine({required this.text, required this.end});

  final String text;
  final String end;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Flexible(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis)),
      Text(end),
    ],
  );
}
