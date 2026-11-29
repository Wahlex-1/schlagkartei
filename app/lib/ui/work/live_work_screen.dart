import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/auth_controller.dart';
import '../../core/time.dart';
import '../../farm/farm_type.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../machines/machine_upkeep.dart';
import '../../plots/plot.dart';
import '../../tasks/task.dart';
import '../../work/gps_assignment.dart';
import '../../work/gps_live.dart';
import '../../work/live_work.dart';
import '../../work/work_master.dart';
import '../../work/work_session.dart';
import '../../work/work_session_repository.dart';
import '../machines/machine_texts.dart';
import '../messages.dart';
import '../plots/plot_groups_screen.dart';
import '../plots/plot_picker_dialog.dart';
import '../plots/plots_screen.dart';
import '../tasks/task_texts.dart';
import '../widgets/readable.dart';
import '../widgets/sheet.dart';
import 'area_mode_editor.dart';
import 'helper_counter.dart';
import 'live_work_map.dart';
import 'work_session_texts.dart';

/// Chooses a plot for live work: the open plots of the task first, any other
/// plot on request, or none for work without area. Returns `(plotId,)`, so
/// "no plot" can be told from "cancelled".
Future<(String?,)?> pickLivePlot(
  BuildContext context,
  WidgetRef ref, {
  required List<PlotInfo> plots,
  required bool countsArea,
  TaskInfo? task,
}) async {
  final l10n = AppLocalizations.of(context);
  Future<(String?,)?> any() async {
    final chosen = await showPlotPicker(
      context,
      plots: plots,
      selected: const [],
      groups: ref.read(allPlotGroupsProvider),
      title: l10n.livePickPlot,
    );
    return chosen == null || chosen.isEmpty ? null : (chosen.first,);
  }

  if (task == null && countsArea) return any();
  final byId = {for (final p in plots) p.id: p};
  final progress = task == null ? null : ref.read(taskProgressProvider)[task.id];
  final choice = await showAppSheet<Object>(
    context,
    builder: (context) => SheetList(
      title: Text(l10n.livePickPlot),
      children: [
        if (task != null)
          for (final id in task.plotIds)
            if (byId[id] case final plot?)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, id),
                child: Row(
                  children: [
                    Icon(switch (progress?.plots[id]) {
                      PlotProgress.done => Icons.check_circle,
                      PlotProgress.started => Icons.timelapse,
                      _ => Icons.radio_button_unchecked,
                    }, size: 20),
                    const SizedBox(width: 12),
                    Expanded(child: Text(plot.name)),
                  ],
                ),
              ),
        if (!countsArea)
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, const _NoPlot()),
            child: Text(l10n.workNoPlot),
          ),
        SimpleDialogOption(
          onPressed: () => Navigator.pop(context, const _OtherPlot()),
          child: Text(l10n.liveOtherPlot),
        ),
      ],
    ),
  );
  if (!context.mounted) return null;
  return switch (choice) {
    final String id => (id,),
    _NoPlot() => (null,),
    _OtherPlot() => any(),
    _ => null,
  };
}

class _NoPlot {
  const _NoPlot();
}

class _OtherPlot {
  const _OtherPlot();
}

/// Starts live work for oneself or a crew, optionally for a task (ADR-032).
class LiveWorkStartScreen extends ConsumerStatefulWidget {
  const LiveWorkStartScreen({this.taskId, super.key});

  final String? taskId;

  @override
  ConsumerState<LiveWorkStartScreen> createState() => _LiveWorkStartScreenState();
}

class _LiveWorkStartScreenState extends ConsumerState<LiveWorkStartScreen> {
  WorkTypeInfo? _type;
  String? _machineId;
  String? _implementId;

  /// Null follows the work type: GPS for work on plots (ADR-035).
  bool? _gpsChoice;

  /// Only ticking off plots, without times (ADR-047).
  var _check = false;
  late final _crew = <String>[ref.read(servicesProvider)!.session.user.id];

  /// Helpers without a name (ADR-049).
  var _helpers = 0;
  var _submitted = false;
  var _busy = false;

  TaskInfo? get _task =>
      ref.read(tasksProvider).value?.where((t) => t.id == widget.taskId).firstOrNull;

  Future<void> _chooseCrew(List<CrewMember> candidates) async {
    final l10n = AppLocalizations.of(context);
    final chosen = await showAppSheet<Set<String>>(
      context,
      builder: (context) => _CrewDialog(candidates: candidates, selected: {..._crew}, l10n: l10n),
    );
    if (chosen == null || chosen.isEmpty) return;
    setState(() {
      _crew
        ..clear()
        ..addAll([
          for (final c in candidates)
            if (chosen.contains(c.id)) c.id,
        ]);
    });
  }

  Future<void> _start(List<PlotInfo> plots) async {
    setState(() => _submitted = true);
    final type = _type;
    final services = ref.read(servicesProvider);
    final store = services?.liveWork;
    if (type == null || services == null || store == null) return;
    final task = _task;
    final l10n = AppLocalizations.of(context);
    final gps = !_check && (_gpsChoice ?? type.countsArea);
    if (gps) {
      final access = await services.location?.ensureAccess() ?? LocationAccess.denied;
      if (!mounted) return;
      if (access != LocationAccess.granted) {
        showSnack(
          context,
          access == LocationAccess.serviceOff ? l10n.gpsServiceOff : l10n.gpsDenied,
        );
        return;
      }
    }
    setState(() => _busy = true);
    try {
      final now = AppTime.nowUtc();
      await store.save(
        LiveWork.start(
          crewUserIds: _crew,
          helpers: _helpers,
          workTypeId: type.id,
          machineId: _machineId,
          implementId: _implementId,
          taskId: task?.id,
          gps: gps,
          check: _check,
          now: now,
        ),
      );
      if (task != null) {
        await services.tasks.recordEvent(
          TaskBookings(userId: services.session.user.id)
              .event(task.id, TaskEventKind.started, ts: now),
        );
      }
      if (mounted) context.go('/live');
    } on Object catch (e) {
      if (mounted) showSnack(context, taskErrorText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final running = ref.watch(liveWorkProvider).value;
    final types = ref.watch(workTypesProvider).value ?? const <WorkTypeInfo>[];
    final machines = ref.watch(machinesProvider).value ?? const <MachineInfo>[];
    final validDefects = ref.watch(validMachineEventsProvider);
    final plots = ref.watch(plotsProvider).value ?? const <PlotInfo>[];
    final candidates = ref.watch(crewCandidatesProvider).value ?? const <CrewMember>[];
    final names = {for (final c in candidates) c.id: c.name};
    final task = ref.watch(tasksProvider).value?.where((t) => t.id == widget.taskId).firstOrNull;
    if (task != null && _type == null) {
      _type = types.where((t) => t.id == task.workTypeId).firstOrNull;
    }
    final farm = ref.watch(farmTypeProvider).value ?? FarmType.all;
    final sorted = [...farm.pickable(types, keep: _type?.id)]
      ..sort((a, b) {
        final c = a.category.index.compareTo(b.category.index);
        return c != 0 ? c : a.nameIn(language).compareTo(b.nameIn(language));
      });

    if (running != null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.liveStart)),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10n.liveAlreadyRunning),
              const SizedBox(height: 12),
              FilledButton(onPressed: () => context.go('/live'), child: Text(l10n.liveOpen)),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.liveStart)),
      body: ListView(
        padding: Readable.padding(context, const EdgeInsets.all(16)),
        children: [
          if (task != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                l10n.workForTask(taskTitle(task, types, language, l10n)),
                style: theme.textTheme.bodySmall,
              ),
            ),
          DropdownButtonFormField<WorkTypeInfo>(
            initialValue: _type,
            decoration: InputDecoration(
              labelText: l10n.workType,
              errorText: _submitted && _type == null ? l10n.workTypeRequired : null,
            ),
            items: [
              for (final t in sorted) DropdownMenuItem(value: t, child: Text(t.nameIn(language))),
            ],
            onChanged: task == null ? (v) => setState(() => _type = v) : null,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Text(l10n.workCrew, style: theme.textTheme.titleMedium),
              const Spacer(),
              if (candidates.length > 1)
                TextButton.icon(
                  icon: const Icon(Icons.group_add_outlined),
                  label: Text(l10n.workCrewChoose),
                  onPressed: () => _chooseCrew(candidates),
                ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final id in _crew)
                InputChip(
                  avatar: const Icon(Icons.person_outline, size: 18),
                  label: Text(names[id] ?? l10n.sprayUnknown),
                  onDeleted: _crew.length > 1 ? () => setState(() => _crew.remove(id)) : null,
                ),
            ],
          ),
          if (candidates.length > 1)
            HelperCounter(count: _helpers, onChanged: (v) => setState(() => _helpers = v)),
          const SizedBox(height: 12),
          for (final (label, value, set) in [
            (l10n.workMachine, _machineId, (String? v) => _machineId = v),
            (l10n.workImplement, _implementId, (String? v) => _implementId = v),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: DropdownButtonFormField<String?>(
                initialValue: value,
                isExpanded: true,
                decoration: InputDecoration(labelText: label),
                items: [
                  DropdownMenuItem(value: null, child: Text(l10n.workMachineNone)),
                  for (final m in machines) DropdownMenuItem(value: m.id, child: Text(m.name)),
                ],
                onChanged: (v) => setState(() => set(v)),
              ),
            ),
          // A warning only; the machine may still be used (ADR-039).
          for (final id in {?_machineId, ?_implementId})
            for (final d in openDefects(id, validDefects))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Icon(Icons.report_problem, color: theme.colorScheme.error),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.machineDefectWarning(
                          machines.where((m) => m.id == id).firstOrNull?.name ?? '',
                          d.text ?? '',
                        ),
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    ),
                  ],
                ),
              ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.checkMode),
            subtitle: Text(l10n.checkModeHint),
            value: _check,
            onChanged: (v) => setState(() => _check = v),
          ),
          if (!_check) ...[
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.gpsUse),
              subtitle: Text(l10n.gpsUseHint),
              value: _gpsChoice ?? _type?.countsArea ?? true,
              onChanged: (v) => setState(() => _gpsChoice = v),
            ),
            const SizedBox(height: 8),
            Text(
              (_gpsChoice ?? _type?.countsArea ?? true) ? l10n.gpsLiveHint : l10n.liveHint,
              style: theme.textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: 16),
          FilledButton.icon(
            icon: const Icon(Icons.play_arrow),
            label: Text(l10n.liveStartButton),
            onPressed: _busy ? null : () => _start(plots),
          ),
        ],
      ),
    );
  }
}

class _CrewDialog extends StatefulWidget {
  const _CrewDialog({required this.candidates, required this.selected, required this.l10n});

  final List<CrewMember> candidates;
  final Set<String> selected;
  final AppLocalizations l10n;

  @override
  State<_CrewDialog> createState() => _CrewDialogState();
}

class _CrewDialogState extends State<_CrewDialog> {
  late final _chosen = {...widget.selected};

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    return SheetForm(
      title: Text(l10n.workCrewChoose),
      content: SizedBox(
        width: 360,
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final c in widget.candidates)
              CheckboxListTile(
                value: _chosen.contains(c.id),
                title: Text(c.name),
                onChanged: (v) =>
                    setState(() => v == true ? _chosen.add(c.id) : _chosen.remove(c.id)),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(
          onPressed: _chosen.isEmpty ? null : () => Navigator.pop(context, _chosen),
          child: Text(l10n.workCrewApply(_chosen.length)),
        ),
      ],
    );
  }
}

/// The running live work: change plot, pause, finish (ADR-032).
class LiveWorkScreen extends ConsumerStatefulWidget {
  const LiveWorkScreen({super.key});

  @override
  ConsumerState<LiveWorkScreen> createState() => _LiveWorkScreenState();
}

class _Finished {
  _Finished(this.part, {this.fieldTime, this.transitTime = Duration.zero});

  final LivePart part;

  /// From GPS (ADR-033); null is the whole part.
  final Duration? fieldTime;
  final Duration transitTime;
  final area = AreaInput();
}

class _LiveWorkScreenState extends ConsumerState<LiveWorkScreen> {
  /// Set while the person checks the parts before saving.
  List<_Finished>? _finished;

  /// GPS: when finish was pressed; the entry ends there.
  DateTime? _finishedAt;
  final _note = TextEditingController();
  var _busy = false;

  @override
  void dispose() {
    _note.dispose();
    for (final f in _finished ?? const <_Finished>[]) {
      f.area.dispose();
    }
    super.dispose();
  }

  Future<void> _update(LiveWork Function(LiveWork w, DateTime now) change) async {
    final store = ref.read(servicesProvider)?.liveWork;
    final work = await store?.load();
    if (store == null || work == null) return;
    await store.save(change(work, AppTime.nowUtc()));
  }

  Future<void> _switch(LiveWork work, List<PlotInfo> plots, WorkTypeInfo? type) async {
    final task = ref.read(tasksProvider).value?.where((t) => t.id == work.taskId).firstOrNull;
    final plot = await pickLivePlot(
      context,
      ref,
      plots: plots,
      countsArea: type?.countsArea ?? true,
      task: task,
    );
    if (plot == null) return;
    await _update((w, now) => w.switchTo(plot.$1, now));
  }

  /// Ticking off: chooses the plots from a list, e.g. several at once.
  Future<void> _pickChecks(LiveWork work, List<PlotInfo> plots) async {
    final chosen = await showPlotPicker(
      context,
      plots: plots,
      selected: work.checked.keys.toList(),
      groups: ref.read(allPlotGroupsProvider),
    );
    if (chosen == null) return;
    await _update((w, now) {
      var next = w;
      for (final id in {...w.checked.keys, ...chosen}) {
        if (w.checked.containsKey(id) != chosen.contains(id)) next = next.toggle(id, now);
      }
      return next;
    });
  }

  Future<void> _finish(LiveWork work) async {
    final now = AppTime.nowUtc();
    if (work.check) {
      // Each plot at the moment it was ticked off, in that order.
      final ticks = work.checked.entries.toList()..sort((a, b) => a.value.compareTo(b.value));
      setState(() {
        _finishedAt = null;
        _finished = [
          for (final t in ticks)
            _Finished(LivePart(plotId: t.key, startedAt: t.value, endedAt: t.value)),
        ];
      });
      return;
    }
    if (!work.gps) {
      final type = ref
          .read(workTypesProvider)
          .value
          ?.where((t) => t.id == work.workTypeId)
          .firstOrNull;
      final booked = liveBookings(work, now, countsArea: type?.countsArea ?? true);
      setState(() {
        _finishedAt = work.recorded(now).last.endedAt;
        _finished = [for (final b in booked) _Finished(b.part, transitTime: b.transit)];
      });
      return;
    }
    // Recording stops while the person checks; "continue" resumes it.
    final paused = work.pause(now);
    await ref.read(servicesProvider)?.liveWork?.save(paused);
    final services = ref.read(servicesProvider);
    final points = await services?.tracks?.points(work.sessionId) ?? const <TrackPoint>[];
    final params = await ref.read(gpsParamsProvider.future);
    final plots = ref.read(plotsProvider).value ?? const <PlotInfo>[];
    final end = paused.parts.last.endedAt!;
    final state = gpsState(
      work: paused,
      points: points,
      index: plotIndex(plots, params),
      params: params,
      now: end,
      finished: true,
    );
    if (!mounted) return;
    setState(() {
      _finishedAt = end;
      _finished = [
        for (final v in state.visits)
          _Finished(
            LivePart(plotId: v.plotId, startedAt: v.start, endedAt: v.end),
            fieldTime: v.fieldTime,
            transitTime: v.transitTime,
          ),
      ];
    });
  }

  Future<void> _discard() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AppAlert(
        destructive: true,
        content: Text(l10n.liveDiscardConfirm),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.liveDiscard),
          ),
        ],
      ),
    );
    if (!(confirmed ?? false)) return;
    final services = ref.read(servicesProvider);
    final work = await services?.liveWork?.load();
    await services?.liveWork?.save(null);
    if (work != null) await services?.tracks?.delete(work.sessionId);
    if (mounted) context.go('/tasks');
  }

  List<WorkSegment> _segments(Map<String, PlotInfo> plots) => [
    for (final f in _finished ?? const <_Finished>[])
      workSegment(
        plots[f.part.plotId],
        f.area,
        startedAt: f.part.startedAt,
        endedAt: f.part.endedAt!,
        fieldTime: f.fieldTime,
        transitTime: f.transitTime,
      ),
  ];

  Future<void> _save(LiveWork work, Map<String, PlotInfo> plots, WorkTypeInfo? type) async {
    final segments = _segments(plots);
    final l10n = AppLocalizations.of(context);
    if (segments.isEmpty ||
        checkSegments(
          segments,
          countsArea: type?.countsArea ?? true,
          mayOverlap: work.gps,
          untimed: work.check,
        ).isNotEmpty) {
      // Never silently: the red notes on the plots say what is missing.
      showSnack(context, l10n.liveCannotSave);
      return;
    }
    final services = ref.read(servicesProvider);
    if (services == null) return;
    final session = WorkBookings(userId: services.session.user.id).create(
      crewUserIds: work.crewUserIds,
      helpers: work.helpers,
      workTypeId: work.workTypeId,
      machineId: work.machineId,
      implementId: work.implementId,
      taskId: work.taskId,
      source: work.check
          ? checkSource
          : work.gps
          ? 'gps'
          : 'live',
      note: _note.text.trim().isEmpty ? null : _note.text.trim(),
      segments: segments,
      // The entry runs from start to stop (ADR-036); from GPS it keeps the id
      // of its points.
      id: work.gps ? work.sessionId : null,
      // Ticked off: from the first to the last tick, like the plots.
      startedAt: work.check ? null : work.startedAt,
      endedAt: work.check ? null : _finishedAt,
    );
    if (!await confirmNotBookedTwice(context, ref, session) || !mounted) return;
    setState(() => _busy = true);
    try {
      await services.workSessions.record(session);
      if (work.gps) {
        await services.tracks?.handOver(
          work.sessionId,
          from: session.startedAt,
          to: session.endedAt,
        );
      }
      await services.liveWork?.save(null);
      // A fresh read, so the list and the entry show it at once.
      ref.invalidate(workSessionsProvider);
      if (!mounted) return;
      showSnack(context, l10n.workSaved);
      context.go('/work/${session.id}');
    } on Object catch (e) {
      if (mounted) showSnack(context, workSessionErrorText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final language = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final live = ref.watch(liveWorkProvider);
    final types = ref.watch(workTypesProvider).value ?? const <WorkTypeInfo>[];
    final plotList = ref.watch(plotsProvider).value ?? const <PlotInfo>[];
    final plots = {for (final p in plotList) p.id: p};
    final names = ref.watch(personNamesProvider).value ?? const <String, String>{};
    final work = live.value;

    if (work == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.liveTitle)),
        body: Center(
          child: live.isLoading
              ? const CircularProgressIndicator()
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(l10n.liveNone),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => context.go('/tasks'),
                      child: Text(l10n.tasksTitle),
                    ),
                  ],
                ),
        ),
      );
    }
    final type = types.where((t) => t.id == work.workTypeId).firstOrNull;
    String plotName(String? id) =>
        id == null ? l10n.workNoPlot : plots[id]?.name ?? l10n.sprayUnknown;
    String times(LivePart p) => [
      AppTime.formatTime(p.startedAt, locale),
      if (p.endedAt != null) AppTime.formatTime(p.endedAt!, locale),
    ].join('–');
    final finished = _finished;
    final task = ref.watch(tasksProvider).value?.where((t) => t.id == work.taskId).firstOrNull;

    if (finished == null) {
      // The map fills the screen; its controls float over it as glass.
      final dark = theme.brightness == Brightness.dark;
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        child: Scaffold(
          body: LiveWorkMap(
            work: work,
            title: workTypeName(types, work.workTypeId, language, l10n),
            type: type,
            plots: plotList,
            task: task,
            onSwitch: (id) => _update((w, now) => w.switchTo(id, now)),
            onPause: () => _update((w, now) => w.pause(now)),
            onResume: () =>
                _update((w, now) => w.switchTo(w.gps ? null : w.parts.last.plotId, now)),
            onFinish: () => _finish(work),
            onList: () => work.check ? _pickChecks(work, plotList) : _switch(work, plotList, type),
            onToggle: (id) => _update((w, now) => w.toggle(id, now)),
            onBack: () => context.canPop() ? context.pop() : context.go('/tasks'),
            onDiscard: _discard,
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(workTypeName(types, work.workTypeId, language, l10n)),
        actions: [
          IconButton(
            tooltip: l10n.liveDiscard,
            icon: const Icon(Icons.delete_outline),
            onPressed: _discard,
          ),
        ],
      ),
      body: ListView(
        padding: Readable.padding(context, const EdgeInsets.all(16)),
        children: [
          Text(
            crewText(l10n, [
              for (final id in work.crewUserIds) names[id] ?? l10n.sprayUnknown,
            ], work.helpers),
            style: theme.textTheme.bodySmall,
          ),
          ...[
            const SizedBox(height: 16),
            Text(l10n.liveCheck, style: theme.textTheme.titleMedium),
            if (finished.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  work.check
                      ? l10n.checkNone
                      : work.gps
                      ? l10n.gpsNoPlots
                      : l10n.liveTooShort,
                ),
              ),
            () {
              final segments = _segments(plots);
              // As on saving: from GPS, plots may overlap in time.
              final problems = checkSegments(
                segments,
                countsArea: type?.countsArea ?? true,
                mayOverlap: work.gps,
                untimed: work.check,
              );
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (i, f) in finished.indexed)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              work.check
                                  ? '${plotName(f.part.plotId)} · '
                                        '${l10n.checkTickedAt(AppTime.formatTime(f.part.startedAt, locale))}'
                                  : '${plotName(f.part.plotId)} · ${times(f.part)} · '
                                        '${f.fieldTime == null ? formatHours(f.part.durationAt(f.part.endedAt!)) : l10n.gpsVisitTimes(formatHours(f.fieldTime!), formatHours(f.transitTime))}',
                              style: theme.textTheme.titleSmall,
                            ),
                            if (plots[f.part.plotId] case final plot?) ...[
                              const SizedBox(height: 8),
                              AreaModeEditor(
                                plot: plot,
                                input: f.area,
                                workedAreaM2: segments[i].workedAreaM2,
                                onChanged: () => setState(() {}),
                              ),
                            ],
                            for (final p in problems)
                              if (p.index == i)
                                Text(
                                  segmentProblemText(l10n, p, plots[f.part.plotId]),
                                  style: TextStyle(color: theme.colorScheme.error),
                                ),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            }(),
            TextField(
              controller: _note,
              decoration: InputDecoration(labelText: l10n.sprayNotes),
              minLines: 1,
              maxLines: 4,
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                // Nothing to book: saving is not possible, discarding is.
                if (finished.isEmpty)
                  FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: theme.colorScheme.error),
                    icon: const Icon(Icons.delete_outline),
                    label: Text(l10n.liveDiscard),
                    onPressed: _busy ? null : _discard,
                  )
                else
                  FilledButton.icon(
                    icon: const Icon(Icons.save),
                    label: Text(l10n.save),
                    onPressed: _busy ? null : () => _save(work, plots, type),
                  ),
                OutlinedButton(
                  onPressed: () async {
                    if (work.gps) await _update((w, now) => w.switchTo(null, now));
                    setState(() {
                      for (final f in finished) {
                        f.area.dispose();
                      }
                      _finished = null;
                      _finishedAt = null;
                    });
                  },
                  child: Text(l10n.liveContinue),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
