import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/auth_controller.dart';
import '../../core/time.dart';
import '../../farm/farm_type.dart';
import '../../farm/modules.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../machines/machine_upkeep.dart';
import '../../overview/overview.dart';
import '../../plots/plot.dart';
import '../../tasks/task.dart';
import '../../work/gps_assignment.dart';
import '../../work/gps_live.dart';
import '../../work/live_work.dart';
import '../../work/notification_access.dart';
import '../../work/work_master.dart';
import '../../work/work_session.dart';
import '../../work/work_session_repository.dart';
import '../machines/machine_texts.dart';
import '../messages.dart';
import '../plots/plot_groups_screen.dart';
import '../plots/plot_picker_dialog.dart';
import '../plots/plots_screen.dart';
import '../products/product_texts.dart';
import '../spray/spray_texts.dart';
import '../tasks/record_flow.dart';
import '../tasks/task_texts.dart';
import '../widgets/app_page.dart';
import '../widgets/form_parts.dart';
import '../widgets/inset_group.dart';
import '../widgets/select_field.dart';
import '../widgets/sheet.dart';
import 'area_mode_editor.dart';
import 'crew_field.dart';
import 'helper_counter.dart';
import 'live_work_map.dart';
import 'work_session_edit_screen.dart';
import 'work_session_texts.dart';
import 'work_task_field.dart';
import 'work_type_options.dart';

/// Chooses a plot for live work: the open plots of the task first, any other
/// plot on request, or none for work without area. Returns `(plotId,)`, so
/// "no plot" can be told from "cancelled".
Future<(String?,)?> pickLivePlot(
  BuildContext context,
  WidgetRef ref, {
  required List<PlotInfo> plots,
  required bool countsArea,
  TaskInfo? task,
  bool fertiliserAreas = false,
}) async {
  final l10n = AppLocalizations.of(context);
  Future<(String?,)?> any() async {
    final chosen = await showPlotPicker(
      context,
      plots: plots,
      selected: const [],
      groups: ref.read(allPlotGroupsProvider),
      title: l10n.livePickPlot,
      fertiliserAreas: fertiliserAreas,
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

/// Starts live work for oneself or a crew (ADR-032). Opened without a task it first
/// asks which one, or none, and goes on from there (ADR-127).
class LiveWorkStartScreen extends ConsumerStatefulWidget {
  const LiveWorkStartScreen({this.taskId, this.plotId, super.key});

  final String? taskId;

  /// Where the work begins, when started from the page of a plot.
  final String? plotId;

  @override
  ConsumerState<LiveWorkStartScreen> createState() => _LiveWorkStartScreenState();
}

class _LiveWorkStartScreenState extends ConsumerState<LiveWorkStartScreen> {
  late String? _taskId = widget.taskId;

  /// A task or "without a task" is chosen; only then the form follows.
  late var _chosen = widget.taskId != null;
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
  final _typeField = GlobalKey();

  TaskInfo? get _task => ref.read(tasksProvider).value?.where((t) => t.id == _taskId).firstOrNull;

  void _choose(TaskInfo? task) => setState(() {
    _taskId = task?.id;
    _chosen = true;
    if (task == null) return;
    final types = ref.read(workTypesProvider).value ?? const <WorkTypeInfo>[];
    _type = types.where((t) => t.id == task.workTypeId).firstOrNull;
  });

  Future<void> _start(List<PlotInfo> plots) async {
    setState(() => _submitted = true);
    final type = _type;
    final services = ref.read(servicesProvider);
    final store = services?.liveWork;
    showFirstError(context, {_typeField: type == null});
    if (type == null || services == null || store == null) return;
    final task = _task;
    final l10n = AppLocalizations.of(context);
    // Without the GPS module work is booked by tapping the plots (ADR-093).
    final gpsOn = (ref.read(farmModulesProvider).value ?? FarmModules.defaults).gps;
    final gps = gpsOn && !_check && (_gpsChoice ?? type.countsArea);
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
      // Android 13+ hides the "work running" notification without it; the work runs anyway.
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        await requestNotificationAccess();
        if (!mounted) return;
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
          plotId: _check ? null : widget.plotId,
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
    final modules = ref.watch(farmModulesProvider).value ?? FarmModules.defaults;
    final validDefects = ref.watch(validMachineEventsProvider);
    final plots = ref.watch(plotsProvider).value ?? const <PlotInfo>[];
    final candidates = ref.watch(crewCandidatesProvider).value ?? const <CrewMember>[];
    final tasks = ref.watch(tasksProvider);
    final task = tasks.value?.where((t) => t.id == _taskId).firstOrNull;
    if (task != null && _type == null) {
      _type = types.where((t) => t.id == task.workTypeId).firstOrNull;
    }
    final farm = ref.watch(farmTypeProvider).value ?? FarmType.all;

    if (running != null) {
      return Scaffold(
        appBar: PageBar(title: Text(l10n.liveStart)),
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

    if (!_chosen) {
      if (tasks.isLoading && !tasks.hasValue) {
        return Scaffold(
          appBar: PageBar(title: Text(l10n.liveStart)),
          body: const Center(child: CircularProgressIndicator()),
        );
      }
      final progress = ref.watch(taskProgressProvider);
      final plotId = widget.plotId;
      final open = [
        for (final t in pendingTasks(tasks.value ?? const [], progress, berlinToday()))
          if (plotId == null ||
              t.plotIds.contains(plotId) && progress[t.id]?.plots[plotId] != PlotProgress.done)
            t,
      ];
      if (open.isNotEmpty) {
        return AppPage(
          title: l10n.liveStart,
          large: false,
          body: ListView(
            padding: EdgeInsets.only(top: 8, bottom: 24 + MediaQuery.paddingOf(context).bottom),
            children: [
              // First, so that it is in sight however many tasks there are.
              InsetGroup(
                header: l10n.liveWhichTask,
                children: [NoTaskTile(onTap: () => _choose(null))],
              ),
              InsetGroup(
                header: l10n.tasksTitle,
                dividerIndent: 16,
                children: [for (final t in open) TaskChoiceTile(task: t, onTap: () => _choose(t))],
              ),
            ],
          ),
        );
      }
    }

    return Scaffold(
      appBar: PageBar(title: Text(l10n.liveStart)),
      body: FormBody(
        bottom: FilledButton.icon(
          icon: const Icon(Icons.play_arrow),
          label: Text(l10n.liveStartButton),
          onPressed: _busy ? null : () => _start(plots),
        ),
        children: [
          FormSection(
            title: l10n.formWhat,
            children: [
              WorkTaskField(task: task, branch: FarmType.all, onChanged: _choose),
              SelectField<String>(
                key: _typeField,
                label: l10n.workType,
                value: _type?.id,
                valueText: _type?.nameIn(language),
                error: _submitted && _type == null ? l10n.workTypeRequired : null,
                options: workTypeOptions(context, farm.pickable(types, keep: _type?.id)),
                onChanged: task == null
                    ? (id) => setState(() => _type = types.where((t) => t.id == id).firstOrNull)
                    : null,
              ),
              if (task == null)
                FieldNote(
                  recordNeedsTask(ref, _type) ? l10n.liveNeedsRecordHint : l10n.liveNoTaskHint,
                ),
            ],
          ),
          FormSection(
            title: l10n.formWho,
            children: [
              CrewField(
                candidates: candidates,
                crew: _crew,
                helpers: _helpers,
                onCrewChanged: (crew) => setState(() {
                  _crew
                    ..clear()
                    ..addAll(crew);
                }),
                onHelpersChanged: (v) => setState(() => _helpers = v),
                showTitle: false,
              ),
            ],
          ),
          if (modules.machines)
            FormSection(
              title: l10n.formWithWhat,
              children: [
                FieldRow(
                  minWidth: FieldRow.nameWidth,
                  children: [
                    MachineField(
                      label: l10n.workMachine,
                      machines: machines,
                      value: _machineId,
                      onChanged: (v) => setState(() => _machineId = v),
                    ),
                    MachineField(
                      label: l10n.workImplement,
                      machines: machines,
                      value: _implementId,
                      onChanged: (v) => setState(() => _implementId = v),
                    ),
                  ],
                ),
                // A warning only; the machine may still be used (ADR-039).
                for (final id in {?_machineId, ?_implementId})
                  for (final d in openDefects(id, validDefects))
                    Row(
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
              ],
            ),
          FormSection(
            title: l10n.formHow,
            children: [
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.checkMode),
                subtitle: Text(l10n.checkModeHint),
                value: _check,
                onChanged: (v) => setState(() => _check = v),
              ),
              if (!_check && modules.gps)
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.gpsUse),
                  subtitle: Text(l10n.gpsUseHint),
                  value: _gpsChoice ?? _type?.countsArea ?? true,
                  onChanged: (v) => setState(() => _gpsChoice = v),
                ),
              if (!_check)
                FieldNote(
                  modules.gps && (_gpsChoice ?? _type?.countsArea ?? true)
                      ? l10n.gpsLiveHint
                      : l10n.liveHint,
                ),
            ],
          ),
        ],
      ),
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

  Duration get time => fieldTime ?? part.endedAt!.difference(part.startedAt);
}

/// Visits cut where the crew changed, so each piece has one crew (ADR-083).
/// GPS field time is shared by span; the way to a plot stays with its first piece.
List<_Finished> _cutAtCrewChanges(List<_Finished> visits, List<DateTime> changes) => [
  for (final f in visits)
    for (final (k, (from, to)) in cutAt(f.part.startedAt, f.part.endedAt!, changes).indexed)
      _Finished(
        LivePart(plotId: f.part.plotId, startedAt: from, endedAt: to),
        fieldTime: switch (f.fieldTime) {
          final field? when f.part.endedAt!.isAfter(f.part.startedAt) => Duration(
            seconds:
                field.inSeconds *
                to.difference(from).inSeconds ~/
                f.part.endedAt!.difference(f.part.startedAt).inSeconds,
          ),
          final field => field,
        },
        transitTime: k == 0 ? f.transitTime : Duration.zero,
      ),
];

class _LiveWorkScreenState extends ConsumerState<LiveWorkScreen> {
  /// Set while the person checks the parts before saving.
  List<_Finished>? _finished;

  /// What was worked of each plot, entered once for all its visits (ADR-082).
  final _areas = <String?, AreaInput>{};

  AreaInput _area(String? plotId) => _areas.putIfAbsent(plotId, AreaInput.new);

  void _clearAreas() {
    for (final a in _areas.values) {
      a.dispose();
    }
    _areas.clear();
  }

  /// GPS: when finish was pressed; the entry ends there.
  DateTime? _finishedAt;
  final _note = TextEditingController();
  var _busy = false;

  @override
  void dispose() {
    _note.dispose();
    _clearAreas();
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
      fertiliserAreas: type?.fertilising ?? false,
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
      fertiliserAreas:
          ref
              .read(workTypesProvider)
              .value
              ?.where((t) => t.id == work.workTypeId)
              .firstOrNull
              ?.fertilising ??
          false,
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

  /// People come or leave while the work runs; their time counts from now
  /// or up to now (ADR-083).
  Future<void> _changeCrew(LiveWork work) async {
    final l10n = AppLocalizations.of(context);
    final candidates = ref.read(crewCandidatesProvider).value ?? const <CrewMember>[];
    var crew = [...work.crewUserIds];
    var helpers = work.helpers;
    final ok = await showAppSheet<bool>(
      context,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheet) => SheetForm(
          title: Text(l10n.liveCrewChange),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CrewField(
                  candidates: candidates,
                  crew: crew,
                  helpers: helpers,
                  onCrewChanged: (c) => setSheet(() => crew = c),
                  onHelpersChanged: (v) => setSheet(() => helpers = v),
                ),
                const SizedBox(height: 8),
                Text(l10n.liveCrewChangeHint, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l10n.save)),
          ],
        ),
      ),
    );
    if (ok ?? false) await _update((w, now) => w.changeCrew(crew, helpers, now));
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
        _finished = _cutAtCrewChanges([
          for (final b in booked) _Finished(b.part, transitTime: b.transit),
        ], work.crewChanges);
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
      _finished = _cutAtCrewChanges([
        for (final v in state.visits)
          _Finished(
            LivePart(plotId: v.plotId, startedAt: v.start, endedAt: v.end),
            fieldTime: v.fieldTime,
            transitTime: v.transitTime,
          ),
      ], paused.crewChanges);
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
    if (work != null) {
      await services?.liveTrackSharer?.discarded(work);
      await services?.tracks?.delete(work.sessionId);
    }
    if (mounted) context.go('/tasks');
  }

  /// Indexes of the finished visits per plot, in the order of the first visit.
  Map<String?, List<int>> _byPlot() {
    final groups = <String?, List<int>>{};
    for (final (i, f) in (_finished ?? const <_Finished>[]).indexed) {
      groups.putIfAbsent(f.part.plotId, () => []).add(i);
    }
    return groups;
  }

  /// One segment per visit; the area of a plot split over its visits.
  List<WorkSegment> _segments(Map<String, PlotInfo> plots) {
    final finished = _finished ?? const <_Finished>[];
    final segments = List<WorkSegment?>.filled(finished.length, null);
    for (final MapEntry(key: plotId, value: indexes) in _byPlot().entries) {
      final plot = plots[plotId];
      final input = _area(plotId);
      final split = splitArea(
        [for (final i in indexes) finished[i].time],
        mode: input.mode,
        rows: input.rows,
        sharePct: input.sharePct,
        rowCount: plot?.rowCount,
      );
      for (final (k, i) in indexes.indexed) {
        final f = finished[i];
        segments[i] = WorkSegment(
          fieldTime: f.fieldTime,
          transitTime: f.transitTime,
          plotId: plot?.id,
          plotAreaM2: plot == null ? null : plotAreaM2(plot),
          plotRowCount: plot?.rowCount,
          startedAt: f.part.startedAt,
          endedAt: f.part.endedAt!,
          areaMode: split[k].mode,
          rows: split[k].rows,
          sharePct: split[k].sharePct,
        );
      }
    }
    return segments.cast<WorkSegment>();
  }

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
    final sessions = liveEntries(
      work,
      segments,
      bookings: WorkBookings(userId: services.session.user.id),
      source: work.check
          ? checkSource
          : work.gps
          ? 'gps'
          : 'live',
      note: _note.text.trim().isEmpty ? null : _note.text.trim(),
      endedAt: _finishedAt,
    );
    for (final session in sessions) {
      if (!await confirmNotBookedTwice(context, ref, session) || !mounted) return;
    }
    setState(() => _busy = true);
    try {
      for (final session in sessions) {
        await services.workSessions.record(session);
      }
      if (work.gps) {
        // The others on the task see the line end (ADR-087).
        await services.liveTrackSharer?.finished(work);
        await services.tracks?.handOver(
          work.sessionId,
          from: sessions.first.startedAt,
          to: sessions.first.endedAt,
          more: [
            for (final s in sessions.skip(1)) (sessionId: s.id, from: s.startedAt, to: s.endedAt),
          ],
        );
      }
      await services.liveWork?.save(null);
      // A fresh read, so the list and the entry show it at once.
      ref.invalidate(workSessionsProvider);
      if (!mounted) return;
      showSnack(context, l10n.workSaved);
      // Plant protection and fertilising: on to the record (ADR-114).
      final router = GoRouter.of(context);
      final openRecord = await recordAfterWork(context, ref, sessions);
      if (!mounted) return;
      router.go(sessions.length == 1 ? '/work/${sessions.single.id}' : '/work');
      openRecord?.call();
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
    // Loaded by the time the work is saved and may lead on to a record.
    ref.watch(taskRecordsProvider);

    if (work == null) {
      return Scaffold(
        appBar: PageBar(title: Text(l10n.liveTitle), backTo: '/tasks'),
        body: Center(
          child: live.isLoading
              ? const CircularProgressIndicator()
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(l10n.liveNone),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      icon: const Icon(Icons.play_arrow),
                      label: Text(l10n.liveStart),
                      onPressed: () => context.push('/live/start'),
                    ),
                    const SizedBox(height: 8),
                    TextButton(onPressed: () => context.go('/tasks'), child: Text(l10n.tasksTitle)),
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
            onCrew: (ref.watch(crewCandidatesProvider).value?.length ?? 0) > 1
                ? () => _changeCrew(work)
                : null,
          ),
        ),
      );
    }

    Future<void> goOn() async {
      if (work.gps) await _update((w, now) => w.switchTo(null, now));
      if (!mounted) return;
      setState(() {
        _clearAreas();
        _finished = null;
        _finishedAt = null;
      });
    }

    return Scaffold(
      appBar: PageBar(
        backTo: '/tasks',
        title: Text(workTypeName(types, work.workTypeId, language, l10n)),
        actions: [
          IconButton(
            tooltip: l10n.liveDiscard,
            icon: const Icon(Icons.delete_outline),
            onPressed: _discard,
          ),
        ],
      ),
      body: FormBody(
        bottom: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Nothing to book: going on is the way out, discarding deletes the work.
            if (finished.isEmpty) ...[
              FilledButton(onPressed: _busy ? null : goOn, child: Text(l10n.liveContinue)),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(foregroundColor: theme.colorScheme.error),
                icon: const Icon(Icons.delete_outline),
                label: Text(l10n.liveDiscard),
                onPressed: _busy ? null : _discard,
              ),
            ] else ...[
              FilledButton.icon(
                icon: const Icon(Icons.save),
                label: Text(l10n.save),
                onPressed: _busy ? null : () => _save(work, plots, type),
              ),
              const SizedBox(height: 8),
              OutlinedButton(onPressed: _busy ? null : goOn, child: Text(l10n.liveContinue)),
            ],
          ],
        ),
        children: [
          // Who worked when, if people came or left (ADR-083).
          for (var i = 0; i <= work.crewBefore.length; i++)
            Text(
              [
                if (work.crewBefore.isNotEmpty)
                  [
                    AppTime.formatTime(i == 0 ? work.startedAt : work.crewChanges[i - 1], locale),
                    if (i < work.crewBefore.length) AppTime.formatTime(work.crewChanges[i], locale),
                  ].join('–'),
                crewText(l10n, [
                  for (final id in work.crew(i).$1) names[id] ?? l10n.sprayUnknown,
                ], work.crew(i).$2),
              ].join(' · '),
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
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final MapEntry(key: plotId, value: indexes) in _byPlot().entries)
                    Card(
                      margin: const EdgeInsets.only(top: 8),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(plotName(plotId), style: theme.textTheme.titleSmall),
                            // Each visit on its own line, the plot once.
                            for (final i in indexes)
                              Text(
                                work.check
                                    ? l10n.checkTickedAt(
                                        AppTime.formatTime(finished[i].part.startedAt, locale),
                                      )
                                    : '${times(finished[i].part)} · '
                                          '${finished[i].fieldTime == null ? formatHours(finished[i].time) : l10n.gpsVisitTimes(formatHours(finished[i].fieldTime!), formatHours(finished[i].transitTime))}',
                                style: theme.textTheme.bodySmall,
                              ),
                            if (plots[plotId] case final plot?) ...[
                              const SizedBox(height: 8),
                              AreaModeEditor(
                                plot: plot,
                                input: _area(plotId),
                                workedAreaM2: workSegment(
                                  plot,
                                  _area(plotId),
                                  startedAt: finished[indexes.first].part.startedAt,
                                  endedAt: finished[indexes.first].part.endedAt!,
                                ).workedAreaM2,
                                onChanged: () => setState(() {}),
                              ),
                            ],
                            for (final text in {
                              for (final p in problems)
                                if (indexes.contains(p.index))
                                  segmentProblemText(l10n, p, plots[plotId]),
                            })
                              Text(text, style: TextStyle(color: theme.colorScheme.error)),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            }(),
            const SizedBox(height: 16),
            TextField(
              controller: _note,
              decoration: InputDecoration(labelText: l10n.sprayNotes),
              minLines: 1,
              maxLines: 4,
            ),
          ],
        ],
      ),
    );
  }
}
