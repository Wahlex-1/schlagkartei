import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/auth_controller.dart';
import '../../l10n/gen/app_localizations.dart';
import '../widgets/app_page.dart';

/// The "+" of the list of work, the same for open and done (ADR-125): plan it, start it
/// now or enter it afterwards. Only `admin` creates tasks (rule 4), and only phones
/// have live work (ADR-106).
class AddWorkAction extends ConsumerWidget {
  const AddWorkAction({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final services = ref.watch(servicesProvider);
    void later() => context.push('/work/new');
    final choices = [
      if (services?.session.isAdmin ?? false)
        (
          icon: Icons.add_task,
          label: l10n.taskAdd,
          onPressed: () {
            context.push('/tasks/new');
          },
        ),
      if (services?.liveWork != null)
        (
          icon: Icons.play_arrow_outlined,
          label: l10n.liveStart,
          onPressed: () {
            context.push('/live/start');
          },
        ),
      (icon: Icons.edit_calendar_outlined, label: l10n.workAdd, onPressed: later),
    ];
    return choices.length == 1
        ? AddAction(tooltip: l10n.workAdd, onPressed: later)
        : AddMenuAction(tooltip: l10n.add, choices: choices);
  }
}
