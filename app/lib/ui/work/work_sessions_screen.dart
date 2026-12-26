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
import '../day_text.dart';
import '../home_screen.dart';
import '../messages.dart';
import '../plots/plots_screen.dart';
import '../spray/spray_texts.dart';
import '../tasks/task_texts.dart';
import '../widgets/app_page.dart';
import '../widgets/grouped_list.dart';
import '../widgets/sheet.dart';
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
    // On the phone work can be started right away, also without a task
    // (ADR-106); the web has no live work and books afterwards only.
    void add() => services?.liveWork == null
        ? unawaited(context.push('/work/new'))
        : unawaited(_chooseAdd(context));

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
        PopupMenuButton<String>(
          onSelected: (v) => context.push('/work/deleted'),
          itemBuilder: (_) => [PopupMenuItem(value: 'deleted', child: Text(l10n.workDeleted))],
        ),
        AddAction(tooltip: l10n.workAdd, onPressed: add),
      ],
      body: Column(
        children: [
          if (services?.sync != null) const SyncStatusBar(),
          const LiveWorkBanner(),
          Expanded(
            child: switch (sessions) {
              AsyncError(:final error) => Center(child: Text(errorText(l10n, error))),
              AsyncData(:final value) when visibleSessions(value).isEmpty => EmptyState(
                icon: Icons.history,
                text: l10n.workIntro,
                actionLabel: l10n.workAdd,
                onAction: add,
              ),
              AsyncData(:final value) => _SessionList(all: value, shown: visibleSessions(value)),
              _ => const Center(child: CircularProgressIndicator()),
            },
          ),
        ],
      ),
    );
  }
}

/// Entries that were deleted, to look at and book again (ADR-081).
class DeletedWorkScreen extends ConsumerWidget {
  const DeletedWorkScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final sessions = ref.watch(workSessionsProvider);
    return AppPage(
      title: l10n.workDeleted,
      backTo: '/work',
      large: false,
      body: switch (sessions) {
        AsyncError(:final error) => Center(child: Text(errorText(l10n, error))),
        AsyncData(:final value) when deletedSessions(value).isEmpty => Center(
          child: Text(l10n.workDeletedEmpty),
        ),
        AsyncData(:final value) => _SessionList(
          all: value,
          shown: deletedSessions(value),
          swipe: false,
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

/// Plots named in a line of the list; the others as "+3 more".
const _plotsShown = 2;

class _SessionList extends ConsumerWidget {
  const _SessionList({required this.all, required this.shown, this.swipe = true});

  /// All entries, for what is reversed; [shown] are the lines.
  final List<WorkSessionInfo> all;
  final List<WorkSessionInfo> shown;
  final bool swipe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final language = Localizations.localeOf(context).languageCode;
    final plots = {for (final p in ref.watch(plotsProvider).value ?? const <PlotInfo>[]) p.id: p};
    final types = ref.watch(workTypesProvider).value ?? const <WorkTypeInfo>[];
    final names = ref.watch(personNamesProvider).value ?? const <String, String>{};
    final services = ref.watch(servicesProvider);
    final reversed = reversedSessions(all);
    // After part of a plot, "whole plot" on a later day is the rest (ADR-079).
    final pass = passAreas(all, {for (final p in plots.values) p.id: plotAreaM2(p)});
    // A block per day, built lazily: the list holds years.
    final days = [for (final s in shown) _dayOf(s)];
    return ListView.builder(
      padding: EdgeInsets.only(top: 8, bottom: 24 + MediaQuery.paddingOf(context).bottom),
      itemCount: shown.length,
      itemBuilder: (context, i) {
        final s = shown[i];
        final first = i == 0 || days[i - 1] != days[i];
        final plotNames = {
          for (final r in s.segments)
            if (r.plotId case final id?) plots[id]?.name ?? l10n.sprayUnknown,
        };
        final crew = [for (final id in s.crewUserIds) names[id] ?? l10n.sprayUnknown];
        final area = recordsArea(s.records, pass);
        final Widget row = SwipeToReverse(
          key: ValueKey('reverse-${s.id}'),
          enabled:
              swipe &&
              canReverseSession(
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
              ].join(' · '),
            ),
            subtitle: DefaultTextStyle.merge(
              overflow: TextOverflow.ellipsis,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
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
                  Text(
                    [
                      if (s.isCheck)
                        l10n.checkTicked
                      else ...[
                        if (!s.hoursOnly)
                          '${AppTime.formatTime(s.startedAt, locale)}–${AppTime.formatTime(s.endedAt, locale)}',
                        formatHours(s.fieldTime),
                      ],
                      if (s.people > 1) l10n.workCrewCount(s.people),
                      if (area > 0) Units.area(area, locale),
                    ].join(' · '),
                    maxLines: 2,
                  ),
                  if (s.people > 1) Text(crewText(l10n, crew, s.helpers), maxLines: 1),
                  if (s.syncState == RowSyncState.rejected)
                    Text(l10n.workRejected(s.rejectReason ?? ''), maxLines: 2),
                ],
              ),
            ),
            onTap: () => context.push('/work/${s.id}'),
          ),
        );
        final cell = GroupedCell(
          first: first,
          last: i == shown.length - 1 || days[i + 1] != days[i],
          child: row,
        );
        return first
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [GroupHeader(dayWords(l10n, days[i], locale)), cell],
              )
            : cell;
      },
    );
  }
}

/// The day in Berlin, as UTC midnight.
DateTime _dayOf(WorkSessionInfo s) {
  final t = AppTime.toBerlin(s.startedAt);
  return DateTime.utc(t.year, t.month, t.day);
}

/// "Start now" or "Book afterwards" (ADR-106).
Future<void> _chooseAdd(BuildContext context) async {
  final l10n = AppLocalizations.of(context);
  final route = await showAppSheet<String>(
    context,
    builder: (context) => SheetList(
      title: Text(l10n.workAdd),
      children: [
        ListTile(
          leading: const Icon(Icons.play_arrow_outlined),
          title: Text(l10n.workStartNow),
          subtitle: Text(l10n.workStartNowHint),
          onTap: () => Navigator.pop(context, '/live/start'),
        ),
        ListTile(
          leading: const Icon(Icons.edit_calendar_outlined),
          title: Text(l10n.workBookLater),
          subtitle: Text(l10n.workBookLaterHint),
          onTap: () => Navigator.pop(context, '/work/new'),
        ),
      ],
    ),
  );
  if (route != null && context.mounted) await context.push(route);
}
