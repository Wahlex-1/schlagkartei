import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/auth_controller.dart';
import '../../core/time.dart';
import '../../data/database.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../../work/work_master.dart';
import '../../work/work_session.dart';
import '../app_menu.dart';
import '../home_screen.dart';
import '../main_navigation.dart';
import '../messages.dart';
import '../plots/plots_screen.dart';
import '../tasks/task_texts.dart';
import 'live_work_banner.dart';
import 'work_session_texts.dart';

/// Recorded work, newest first (docs/SPEC.md §2, ADR-031).
class WorkSessionsScreen extends ConsumerWidget {
  const WorkSessionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final services = ref.watch(servicesProvider);
    final sessions = ref.watch(workSessionsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navWork),
        bottom: const WorkAreaSwitch(tasks: false),
        actions: [
          if (services?.scheduler != null)
            IconButton(
              tooltip: l10n.syncNow,
              icon: const Icon(Icons.sync),
              onPressed: () => unawaited(services!.scheduler!.runNow()),
            ),
          const AppMenu(),
        ],
      ),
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/work/new'),
        icon: const Icon(Icons.edit_calendar),
        label: Text(l10n.workAdd),
      ),
      bottomNavigationBar: const MainNavigation(current: MainTab.work),
    );
  }
}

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
    final reversed = reversedSessions(sessions);
    return ListView.separated(
      itemCount: sessions.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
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
        return ListTile(
          leading: Icon(switch (s.syncState) {
            RowSyncState.rejected => Icons.error_outline,
            RowSyncState.pending => Icons.cloud_upload_outlined,
            _ when s.isReversal => Icons.undo,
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
          subtitle: Text(
            [
              [
                '${AppTime.formatTime(s.startedAt, locale)}–${AppTime.formatTime(s.endedAt, locale)}',
                formatHours(s.fieldTime),
                if (s.crewUserIds.length > 1) l10n.workCrewCount(s.crewUserIds.length),
              ].join(' · '),
              if (plotNames.isNotEmpty) plotNames.join(', '),
              if (s.crewUserIds.length > 1) crew.join(', '),
              if (s.syncState == RowSyncState.rejected) l10n.workRejected(s.rejectReason ?? ''),
            ].join('\n'),
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: strike,
          ),
          isThreeLine: true,
          onTap: () => context.push('/work/${s.id}'),
        );
      },
    );
  }
}
