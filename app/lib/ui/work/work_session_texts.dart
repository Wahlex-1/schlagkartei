import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/auth_controller.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../work/work_master.dart';
import '../../work/work_session.dart';
import '../../work/work_session_repository.dart';
import '../messages.dart';

final workSessionsProvider = StreamProvider<List<WorkSessionInfo>>((ref) {
  final sessions = ref.watch(servicesProvider)?.workSessions;
  return sessions?.watchAll() ?? Stream.value(const []);
});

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
