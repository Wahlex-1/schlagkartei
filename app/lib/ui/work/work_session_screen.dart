import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../assistant/prefill.dart';
import '../../auth/auth_controller.dart';
import '../../core/time.dart';
import '../../core/units.dart';
import '../../data/database.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../work/work_master.dart';
import '../../work/work_session.dart';
import '../day_text.dart';
import '../messages.dart';
import '../plots/plots_screen.dart';
import '../spray/spray_texts.dart';
import '../tasks/task_texts.dart';
import '../widgets/app_page.dart';
import '../widgets/inset_group.dart';
import '../widgets/not_found_view.dart';
import '../widgets/readable.dart';
import '../widgets/sheet.dart';
import 'helper_counter.dart';
import 'session_track_map.dart';
import 'work_session_texts.dart';

/// One entry with its plots and times; reversal by `admin` or the recording
/// person (rule 2, ADR-031).
class WorkSessionScreen extends ConsumerWidget {
  const WorkSessionScreen({required this.sessionId, super.key});

  final String sessionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final language = Localizations.localeOf(context).languageCode;
    final services = ref.watch(servicesProvider);
    final all = ref.watch(workSessionsProvider);
    final s = all.value?.where((x) => x.id == sessionId).firstOrNull;
    final names = ref.watch(personNamesProvider).value ?? const <String, String>{};
    final types = ref.watch(workTypesProvider).value ?? const <WorkTypeInfo>[];
    final machines = {
      for (final m in ref.watch(machinesProvider).value ?? const <MachineInfo>[]) m.id: m.name,
    };
    final plots = ref.watch(knownPlotsProvider);

    if (s == null) {
      return Scaffold(
        appBar: PageBar(title: Text(l10n.workTitle)),
        body: Center(
          child: switch (all) {
            AsyncError(:final error) => Text(errorText(l10n, error)),
            AsyncData() => const NotFoundView(fallback: '/work'),
            _ => const CircularProgressIndicator(),
          },
        ),
      );
    }

    final task = ref.watch(tasksProvider).value?.where((t) => t.id == s.taskId).firstOrNull;
    final reversed = reversedSessions(all.value!);
    final isReversed = reversed.contains(s.id);
    // A change books a reversal and a new entry in its place (ADR-081).
    final replacement = isReversed ? replacementOf(s, all.value!) : null;
    final deleted = isReversed && replacement == null;
    final earlier = s.isReversal || s.correctsId == null
        ? null
        : all.value!.where((x) => x.id == s.correctsId).firstOrNull;
    final canRestore =
        deleted &&
        s.syncState != RowSyncState.rejected &&
        ((services?.session.isAdmin ?? false) || s.createdBy == services?.session.user.id);
    final canReverse = canReverseSession(
      s,
      userId: services?.session.user.id ?? '',
      isAdmin: services?.session.isAdmin ?? false,
      reversed: reversed,
    );
    String person(String id) => names[id] ?? l10n.sprayUnknown;
    // After part of a plot, "whole plot" on a later day is the rest (ADR-079).
    final pass = passAreas(all.value!, {for (final p in plots.values) p.id: plotAreaM2(p)});
    final area = recordsArea(s.records, pass);
    final berlin = AppTime.toBerlin(s.startedAt);
    final day = DateTime.utc(berlin.year, berlin.month, berlin.day);
    final facts = <(String, String)>[
      (l10n.workType, workTypeName(types, s.workTypeId, language, l10n)),
      (l10n.workDay, dayWords(l10n, day, locale)),
      if (!s.isCheck) ...[
        (
          l10n.workTimes,
          s.hoursOnly
              ? l10n.workHoursOnly
              : '${AppTime.formatTime(s.startedAt, locale)}–${AppTime.formatTime(s.endedAt, locale)}',
        ),
        (l10n.workFieldTimeLabel, formatHours(s.fieldTime)),
      ],
      (l10n.workCrew, crewText(l10n, [for (final id in s.crewUserIds) person(id)], s.helpers)),
      if (s.people > 1 && !s.isCheck) (l10n.workCrewTimeLabel, formatHours(s.crewTime)),
      if (s.machineId != null) (l10n.machineOne, machines[s.machineId] ?? l10n.sprayUnknown),
      if (s.implementId != null)
        (l10n.machineKindImplement, machines[s.implementId] ?? l10n.sprayUnknown),
      if (area > 0) (l10n.workArea, Units.area(area, locale)),
      if (s.note != null) (l10n.noteLabel, s.note!),
      (l10n.workRecordedBy, person(s.createdBy)),
    ];

    return AppPage(
      title: workTypeName(types, s.workTypeId, language, l10n),
      large: false,
      actions: [
        if (canReverse)
          PageAction(
            label: l10n.workChange,
            shortLabel: l10n.descChange,
            icon: Icons.edit_outlined,
            onPressed: () => context.push('/work/${s.id}/edit'),
          ),
        if (canReverse)
          PageAction(
            label: l10n.applReverse,
            icon: Icons.undo,
            onPressed: () => reverseSession(context, ref, s),
          ),
      ],
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          if (s.isCheck) StatusBanner(text: l10n.checkNotInReports),
          if (s.isReversal || s.syncState != RowSyncState.synced)
            StatusBanner(
              error: s.syncState == RowSyncState.rejected,
              text: [
                if (s.isReversal) l10n.applReversal,
                if (s.syncState == RowSyncState.pending) l10n.stockPending,
                if (s.syncState == RowSyncState.rejected) l10n.workRejected(s.rejectReason ?? ''),
              ].join(' · '),
            ),
          if (deleted) StatusBanner(text: l10n.workDeletedHint),
          if (canRestore)
            Padding(
              padding: Readable.padding(context, const EdgeInsets.fromLTRB(16, 0, 16, 8)),
              child: FilledButton.tonalIcon(
                icon: const Icon(Icons.restore),
                label: Text(l10n.workRestore),
                onPressed: () => _restore(context, ref, s),
              ),
            ),
          if (canReverse && s.taskId == null && (services?.session.isAdmin ?? false))
            Padding(
              padding: Readable.padding(context, const EdgeInsets.fromLTRB(16, 0, 16, 8)),
              child: OutlinedButton.icon(
                icon: const Icon(Icons.add_task),
                label: Text(l10n.workAddTask),
                onPressed: () => context.push('/tasks/new', extra: taskPrefillFor(s)),
              ),
            ),
          if (replacement != null) _LinkTile(text: l10n.workReplacedHint, to: replacement.id),
          if (earlier != null)
            _LinkTile(
              text: sameWork(earlier, s) ? l10n.workRestoredHint : l10n.workChangedHint,
              to: earlier.id,
            ),
          // From what was done to its task, with materials and records (ADR-125).
          if (task != null)
            InsetGroup(
              children: [
                InsetRow(
                  icon: Icons.task_alt,
                  title: l10n.workTaskOf(taskTitle(task, types, language, l10n)),
                  onTap: () => context.push('/tasks/${task.id}'),
                ),
              ],
            ),
          FactGroup(facts),
          InsetGroup(
            header: l10n.workSegments,
            dividerIndent: 16,
            children: [
              // A plot worked in several visits stands once (ADR-082).
              for (final MapEntry(key: plotId, value: visits) in {
                for (final r in s.segments)
                  r.plotId: [
                    for (final x in s.segments)
                      if (x.plotId == r.plotId) x,
                  ],
              }.entries)
                ListTile(
                  title: Text(switch (plotId) {
                    final id? => plots[id]?.name ?? l10n.sprayUnknown,
                    null => l10n.workNoPlot,
                  }),
                  subtitle: Text(
                    [
                      // Entered afterwards it stands at noon, which is no real time.
                      if (s.isCheck && _isNoon(visits.first.startedAt))
                        l10n.checkTicked
                      else if (s.isCheck)
                        l10n.checkTickedAt(AppTime.formatTime(visits.first.startedAt, locale))
                      else ...[
                        // Noon stands in for an unknown time (ADR-112).
                        if (!s.hoursOnly)
                          [
                            for (final r in visits)
                              '${AppTime.formatTime(r.startedAt, locale)}–${AppTime.formatTime(r.endedAt, locale)}',
                          ].join(', '),
                        formatHours(visits.fold(Duration.zero, (sum, r) => sum + r.fieldTime)),
                      ],
                      if (visits.every((r) => r.workedRows != null))
                        l10n.workRowsCount(visits.fold(0, (sum, r) => sum + r.workedRows!)),
                      if (visits.every((r) => r.workedSharePct != null))
                        '${Units.decimal(visits.fold(0.0, (sum, r) => sum + r.workedSharePct!), locale, digits: 0)} %',
                    ].join(' · '),
                  ),
                  trailing: switch (recordsArea(s.records.where((x) => x.plotId == plotId), pass)) {
                    0 => null,
                    final m2 => Text(Units.area(m2, locale)),
                  },
                ),
            ],
          ),
          if (s.source == 'gps' && !s.isReversal && (services?.session.isAdmin ?? false))
            InsetGroup(
              header: l10n.workTrack,
              children: [
                SessionTrackMap(
                  sessionId: s.id,
                  plots: [
                    for (final p in plots.values)
                      if (p.validTo == null || s.segments.any((r) => r.plotId == p.id)) p,
                  ],
                  workedPlotIds: {for (final r in s.segments) ?r.plotId},
                ),
              ],
            ),
          SizedBox(height: 16 + MediaQuery.paddingOf(context).bottom),
        ],
      ),
    );
  }
}

bool _isNoon(DateTime utc) {
  final t = AppTime.toBerlin(utc);
  return t.hour == 12 && t.minute == 0 && t.second == 0 && t.millisecond == 0;
}

/// A quiet line to the other version of a changed entry.
class _LinkTile extends StatelessWidget {
  const _LinkTile({required this.text, required this.to});

  final String text;
  final String to;

  @override
  Widget build(BuildContext context) => InsetGroup(
    children: [
      ListTile(
        dense: true,
        leading: const Icon(Icons.history, size: 20),
        title: Text(text),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.push('/work/$to'),
      ),
    ],
  );
}

/// Books a deleted entry again in its place (ADR-081).
Future<void> _restore(BuildContext context, WidgetRef ref, WorkSessionInfo s) async {
  final l10n = AppLocalizations.of(context);
  final services = ref.read(servicesProvider);
  if (services == null) return;
  final restored = WorkBookings(userId: services.session.user.id).restore(s);
  try {
    await services.workSessions.record(restored);
    ref.invalidate(workSessionsProvider);
    if (!context.mounted) return;
    showSnack(context, l10n.workRestoredSnack);
    context.pushReplacement('/work/${restored.id}');
  } on Object catch (e) {
    if (context.mounted) showSnack(context, workSessionErrorText(l10n, e));
  }
}

/// Asks, then books the reversal of the whole entry (rule 2).
Future<void> reverseSession(BuildContext context, WidgetRef ref, WorkSessionInfo s) async {
  final l10n = AppLocalizations.of(context);
  final locale = Localizations.localeOf(context).toLanguageTag();
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AppAlert(
      destructive: true,
      content: Text(
        l10n.workReverseConfirm(
          s.hoursOnly || s.isCheck
              ? AppTime.formatDate(s.startedAt, locale)
              : AppTime.formatDateTime(s.startedAt, locale),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l10n.applReverse)),
      ],
    ),
  );
  if (!(confirmed ?? false)) return;
  final services = ref.read(servicesProvider);
  if (services == null) return;
  try {
    await services.workSessions.record(WorkBookings(userId: services.session.user.id).reversal(s));
    if (context.mounted) showSnack(context, l10n.workReversedSnack);
  } on Object catch (e) {
    if (context.mounted) showSnack(context, workSessionErrorText(l10n, e));
  }
}

/// A task for work started without one (ADR-106): its type, plots, people
/// and day; saving it books the work to it.
TaskPrefill taskPrefillFor(WorkSessionInfo s) {
  final day = AppTime.toBerlin(s.startedAt);
  return TaskPrefill(
    workTypeId: s.workTypeId,
    plotIds: [
      ...{for (final r in s.records) ?r.plotId},
    ],
    due: DateTime.utc(day.year, day.month, day.day),
    assignedIds: s.crewUserIds,
    workSessionId: s.id,
  );
}
