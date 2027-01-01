import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../assistant/prefill.dart';
import '../../auth/auth_controller.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../sync/server_features.dart';
import '../tasks/task_texts.dart';
import '../widgets/app_page.dart';

/// The "+" of the list of work, the same for open and done (ADR-125): plan it, start it
/// now or enter it afterwards. Only phones have live work (ADR-106).
class AddWorkAction extends ConsumerWidget {
  const AddWorkAction({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final services = ref.watch(servicesProvider);
    final running = ref.watch(liveWorkProvider).value != null;
    final mayCreate = ref.watch(mayCreateTasksProvider);
    void later() => context.push('/work/new');
    final choices = [
      if (services?.liveWork != null)
        (
          icon: Icons.play_arrow_outlined,
          // Only one work runs at a time.
          label: running ? l10n.liveOpen : l10n.liveStart,
          onPressed: () {
            context.push(running ? '/live' : '/live/start');
          },
        ),
      (icon: Icons.edit_calendar_outlined, label: l10n.workAdd, onPressed: later),
      // What was done without being planned (ADR-112).
      if (mayCreate &&
          (ref.watch(serverFeaturesProvider).value?.contains(ServerFeature.doneTasks) ?? false))
        (
          icon: Icons.task_alt,
          label: l10n.taskAddDone,
          onPressed: () {
            context.push('/tasks/new', extra: const TaskPrefill(done: true));
          },
        ),
      if (mayCreate)
        (
          icon: Icons.add_task,
          label: l10n.taskAdd,
          onPressed: () {
            context.push('/tasks/new');
          },
        ),
    ];
    return choices.length == 1
        ? AddAction(tooltip: l10n.workAdd, onPressed: later)
        : AddMenuAction(tooltip: l10n.add, choices: choices);
  }
}
