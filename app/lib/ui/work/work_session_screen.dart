import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/auth_controller.dart';
import '../../core/time.dart';
import '../../core/units.dart';
import '../../data/database.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../../work/work_master.dart';
import '../../work/work_session.dart';
import '../messages.dart';
import '../plots/plots_screen.dart';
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
    final theme = Theme.of(context);
    final services = ref.watch(servicesProvider);
    final all = ref.watch(workSessionsProvider);
    final s = all.value?.where((x) => x.id == sessionId).firstOrNull;
    final names = ref.watch(personNamesProvider).value ?? const <String, String>{};
    final types = ref.watch(workTypesProvider).value ?? const <WorkTypeInfo>[];
    final machines = {
      for (final m in ref.watch(machinesProvider).value ?? const <MachineInfo>[]) m.id: m.name,
    };
    final plots = {for (final p in ref.watch(plotsProvider).value ?? const <PlotInfo>[]) p.id: p};

    if (s == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.workTitle)),
        body: Center(
          child: switch (all) {
            AsyncError(:final error) => Text(errorText(l10n, error)),
            AsyncData() => Text(l10n.workEmpty),
            _ => const CircularProgressIndicator(),
          },
        ),
      );
    }

    final reversed = reversedSessions(all.value!);
    final isReversed = reversed.contains(s.id);
    final canReverse = canReverseSession(
      s,
      userId: services?.session.user.id ?? '',
      isAdmin: services?.session.isAdmin ?? false,
      reversed: reversed,
    );
    String person(String id) => names[id] ?? l10n.sprayUnknown;
    final facts = <(String, String)>[
      (l10n.workType, workTypeName(types, s.workTypeId, language, l10n)),
      (l10n.workDay, AppTime.formatDate(s.startedAt, locale)),
      (
        l10n.workTimes,
        '${AppTime.formatTime(s.startedAt, locale)}–${AppTime.formatTime(s.endedAt, locale)}',
      ),
      (l10n.workFieldTimeLabel, formatHours(s.fieldTime)),
      (l10n.workCrew, [for (final id in s.crewUserIds) person(id)].join(', ')),
      if (s.crewUserIds.length > 1) (l10n.workCrewTimeLabel, formatHours(s.crewTime)),
      if (s.machineId != null) (l10n.workMachine, machines[s.machineId] ?? l10n.sprayUnknown),
      if (s.implementId != null) (l10n.workImplement, machines[s.implementId] ?? l10n.sprayUnknown),
      if (s.workedAreaM2 > 0) (l10n.workArea, Units.area(s.workedAreaM2, locale)),
      if (s.note != null) (l10n.sprayNotes, s.note!),
      (l10n.workRecordedBy, person(s.createdBy)),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(workTypeName(types, s.workTypeId, language, l10n)),
        actions: [
          if (canReverse)
            IconButton(
              tooltip: l10n.applReverse,
              icon: const Icon(Icons.undo),
              onPressed: () => _reverse(context, ref, s),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (s.isReversal || isReversed || s.syncState != RowSyncState.synced)
            Card(
              color: s.syncState == RowSyncState.rejected ? theme.colorScheme.errorContainer : null,
              child: ListTile(
                title: Text(
                  [
                    if (s.isReversal) l10n.applReversal,
                    if (isReversed) l10n.applReversed,
                    if (s.syncState == RowSyncState.pending) l10n.stockPending,
                    if (s.syncState == RowSyncState.rejected)
                      l10n.workRejected(s.rejectReason ?? ''),
                  ].join(' · '),
                ),
              ),
            ),
          for (final (label, value) in facts)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 160, child: Text(label, style: theme.textTheme.bodySmall)),
                  Expanded(child: SelectableText(value)),
                ],
              ),
            ),
          const SizedBox(height: 12),
          Text(l10n.workSegments, style: theme.textTheme.titleMedium),
          for (final r in s.segments)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(switch (r.plotId) {
                final id? => plots[id]?.name ?? l10n.sprayUnknown,
                null => l10n.workNoPlot,
              }),
              subtitle: Text(
                [
                  '${AppTime.formatTime(r.startedAt, locale)}–${AppTime.formatTime(r.endedAt, locale)}',
                  formatHours(r.fieldTime),
                  if (r.workedRows != null) l10n.workRowsCount(r.workedRows!),
                  if (r.workedSharePct != null)
                    '${Units.decimal(r.workedSharePct!, locale, digits: 0)} %',
                ].join(' · '),
              ),
              trailing: r.workedAreaM2 == null ? null : Text(Units.area(r.workedAreaM2!, locale)),
            ),
          if (s.source == 'gps' && !s.isReversal && (services?.session.isAdmin ?? false)) ...[
            const SizedBox(height: 12),
            Text(l10n.workTrack, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            SessionTrackMap(
              sessionId: s.id,
              plots: plots.values.toList(),
              workedPlotIds: {for (final r in s.segments) ?r.plotId},
            ),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Future<void> _reverse(BuildContext context, WidgetRef ref, WorkSessionInfo s) async {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(l10n.workReverseConfirm(AppTime.formatDateTime(s.startedAt, locale))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.applReverse),
          ),
        ],
      ),
    );
    if (!(confirmed ?? false)) return;
    final services = ref.read(servicesProvider);
    if (services == null) return;
    try {
      await services.workSessions.record(
        WorkBookings(userId: services.session.user.id).reversal(s),
      );
      if (context.mounted) showSnack(context, l10n.workReversedSnack);
    } on Object catch (e) {
      if (context.mounted) showSnack(context, workSessionErrorText(l10n, e));
    }
  }
}
