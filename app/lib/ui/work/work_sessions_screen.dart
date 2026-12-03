import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/auth_controller.dart';
import '../../core/time.dart';
import '../../core/units.dart';
import '../../data/database.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../../work/work_master.dart';
import '../../work/work_session.dart';
import '../home_screen.dart';
import '../messages.dart';
import '../plots/plots_screen.dart';
import '../tasks/task_texts.dart';
import '../widgets/app_page.dart';
import '../widgets/grouped_list.dart';
import 'helper_counter.dart';
import 'live_work_banner.dart';
import 'work_session_screen.dart';
import 'work_session_texts.dart';

/// Recorded work, newest first (docs/SPEC.md §2, ADR-031).
class WorkSessionsScreen extends ConsumerWidget {
  const WorkSessionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final services = ref.watch(servicesProvider);
    final sessions = ref.watch(workSessionsProvider);

    return AppPage(
      title: l10n.navWork,
      bottom: const WorkAreaSwitch(tasks: false),
      actions: [
        if (services?.scheduler != null)
          IconButton(
            tooltip: l10n.syncNow,
            icon: const Icon(Icons.sync),
            onPressed: () => unawaited(services!.scheduler!.runNow()),
          ),
        AddAction(tooltip: l10n.workAdd, onPressed: () => context.push('/work/new')),
      ],
      body: Column(
        children: [
          if (services?.sync != null) const SyncStatusBar(),
          const LiveWorkBanner(),
          Expanded(
            child: switch (sessions) {
              AsyncError(:final error) => Center(child: Text(errorText(l10n, error))),
              AsyncData(:final value) when value.isEmpty => Center(child: Text(l10n.workEmpty)),
              AsyncData(:final value) => _SessionList(sessions: value),
              _ => const Center(child: CircularProgressIndicator()),
            },
          ),
        ],
      ),
    );
  }
}

/// Plots named in a line of the list; the others as "+3 more".
const _plotsShown = 2;

class _SessionList extends ConsumerWidget {
  const _SessionList({required this.sessions});

  final List<WorkSessionInfo> sessions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final language = Localizations.localeOf(context).languageCode;
    final plots = {for (final p in ref.watch(plotsProvider).value ?? const <PlotInfo>[]) p.id: p};
    final types = ref.watch(workTypesProvider).value ?? const <WorkTypeInfo>[];
    final names = ref.watch(personNamesProvider).value ?? const <String, String>{};
    final services = ref.watch(servicesProvider);
    final reversed = reversedSessions(sessions);
    return GroupedList(
      itemCount: sessions.length,
      itemBuilder: (context, i) {
        final s = sessions[i];
        final strike = reversed.contains(s.id)
            ? const TextStyle(decoration: TextDecoration.lineThrough)
            : null;
        final plotNames = {
          for (final r in s.segments)
            if (r.plotId case final id?) plots[id]?.name ?? l10n.sprayUnknown,
        };
        final crew = [for (final id in s.crewUserIds) names[id] ?? l10n.sprayUnknown];
        return SwipeToReverse(
          key: ValueKey('reverse-${s.id}'),
          enabled: canReverseSession(
            s,
            userId: services?.session.user.id ?? '',
            isAdmin: services?.session.isAdmin ?? false,
            reversed: reversed,
          ),
          onReverse: () => reverseSession(context, ref, s),
          child: ListTile(
            leading: Icon(switch (s.syncState) {
              RowSyncState.rejected => Icons.error_outline,
              RowSyncState.pending => Icons.cloud_upload_outlined,
              _ when s.isReversal => Icons.undo,
              _ when s.isCheck => Icons.checklist,
              _ => Icons.work_outline,
            }),
            title: Text(
              [
                if (s.isReversal) l10n.applReversal,
                workTypeName(types, s.workTypeId, language, l10n),
                AppTime.formatDate(s.startedAt, locale),
                if (reversed.contains(s.id)) l10n.applReversed,
              ].join(' · '),
              style: strike,
            ),
            subtitle: DefaultTextStyle.merge(
              style: strike,
              overflow: TextOverflow.ellipsis,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    [
                      if (s.isCheck)
                        l10n.checkTicked
                      else ...[
                        '${AppTime.formatTime(s.startedAt, locale)}–${AppTime.formatTime(s.endedAt, locale)}',
                        formatHours(s.fieldTime),
                      ],
                      if (s.people > 1) l10n.workCrewCount(s.people),
                      if (s.workedAreaM2 > 0) Units.area(s.workedAreaM2, locale),
                    ].join(' · '),
                    maxLines: 2,
                  ),
                  // Only the first plots; all of them are in the entry itself.
                  if (plotNames.isNotEmpty)
                    Text(
                      [
                        ...plotNames.take(_plotsShown),
                        if (plotNames.length > _plotsShown)
                          l10n.workPlotsMore(plotNames.length - _plotsShown),
                      ].join(', '),
                      maxLines: 1,
                    ),
                  if (s.people > 1) Text(crewText(l10n, crew, s.helpers), maxLines: 1),
                  if (s.syncState == RowSyncState.rejected)
                    Text(l10n.workRejected(s.rejectReason ?? ''), maxLines: 2),
                ],
              ),
            ),
            isThreeLine: true,
            onTap: () => context.push('/work/${s.id}'),
          ),
        );
      },
    );
  }
}
