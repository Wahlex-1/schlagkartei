import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/auth_controller.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../work/work_master.dart';
import '../../work/work_session.dart';
import '../../work/work_session_repository.dart';
import '../messages.dart';
import '../widgets/sheet.dart';

final workSessionsProvider = StreamProvider<List<WorkSessionInfo>>((ref) {
  final sessions = ref.watch(servicesProvider)?.workSessions;
  return sessions?.watchAll() ?? Stream.value(const []);
});

/// Books work started without a task to [taskId], created afterwards
/// (ADR-106): a reversal and the same entry with the task, as entries are
/// never changed (rule 2). False if the entry was changed or deleted meanwhile.
Future<bool> bookWorkToTask(WidgetRef ref, String sessionId, String taskId) async {
  final services = ref.read(servicesProvider);
  if (services == null) return false;
  final all = await services.workSessions.watchAll().first;
  final original = all.where((s) => s.id == sessionId).firstOrNull;
  if (original == null ||
      original.taskId != null ||
      original.isReversal ||
      reversedSessions(all).contains(original.id)) {
    return false;
  }
  final bookings = WorkBookings(userId: services.session.user.id);
  await services.workSessions.record(bookings.reversal(original));
  await services.workSessions.record(bookings.withTask(original, taskId));
  ref.invalidate(workSessionsProvider);
  return true;
}

final workTypesProvider = StreamProvider<List<WorkTypeInfo>>((ref) {
  final work = ref.watch(servicesProvider)?.work;
  return work?.watchWorkTypes() ?? Stream.value(const []);
});

final machinesProvider = StreamProvider<List<MachineInfo>>((ref) {
  final work = ref.watch(servicesProvider)?.work;
  return work?.watchMachines() ?? Stream.value(const []);
});

final crewCandidatesProvider = FutureProvider<List<CrewMember>>((ref) async {
  final services = ref.watch(servicesProvider);
  if (services == null) return const [];
  final list = await services.workSessions.crewCandidates();
  final me = services.session.user;
  // The own name is always known, also where the list is not available.
  return [if (!list.any((c) => c.id == me.id)) (id: me.id, name: me.displayName), ...list];
});

final personNamesProvider = FutureProvider<Map<String, String>>((ref) async {
  final services = ref.watch(servicesProvider);
  if (services == null) return const {};
  final me = services.session.user;
  return {me.id: me.displayName, ...await services.workSessions.names()};
});

String workSessionErrorText(AppLocalizations l10n, Object error) => switch (error) {
  WorkSessionRejected(:final reason) => l10n.workRejected(reason),
  _ => errorText(l10n, error),
};

/// "2:05 h"; durations of entries are whole minutes.
String formatHours(Duration d) {
  final minutes = d.inMinutes;
  return '${minutes ~/ 60}:${(minutes % 60).toString().padLeft(2, '0')} h';
}

String workTypeName(List<WorkTypeInfo> types, String id, String language, AppLocalizations l10n) =>
    types.where((t) => t.id == id).firstOrNull?.nameIn(language) ?? l10n.sprayUnknown;

/// Asks before saving [entry] when someone of the crew already has work at
/// that time; true means save.
Future<bool> confirmNotBookedTwice(
  BuildContext context,
  WidgetRef ref,
  WorkSessionInfo entry,
) async {
  final all = ref.read(workSessionsProvider).value ?? const <WorkSessionInfo>[];
  final twice = crewAlreadyBooked(entry, all);
  if (twice.isEmpty) return true;
  final names = await ref
      .read(personNamesProvider.future)
      .catchError((Object _) => const <String, String>{});
  if (!context.mounted) return false;
  final l10n = AppLocalizations.of(context);
  final list = [for (final id in twice) names[id] ?? l10n.sprayUnknown]..sort();
  final answer = await showDialog<bool>(
    context: context,
    builder: (context) => AppAlert(
      title: Text(l10n.workAlreadyBookedTitle),
      content: Text(l10n.workAlreadyBooked(list.join(', '))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(l10n.workSaveAnyway),
        ),
      ],
    ),
  );
  return answer ?? false;
}
