import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../assistant/prefill.dart';
import '../../auth/auth_controller.dart';
import '../../core/time.dart';
import '../../core/units.dart';
import '../../farm/farm_type.dart';
import '../../farm/modules.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../../tasks/done_task.dart';
import '../../tasks/task.dart';
import '../../work/work_master.dart';
import '../../work/work_session.dart';
import '../../work/work_session_repository.dart';
import '../messages.dart';
import '../plots/plot_map_picker.dart';
import '../plots/plots_screen.dart';
import '../spray/spray_texts.dart';
import '../tasks/finish_task.dart' show manyPlots;
import '../tasks/record_flow.dart';
import '../tasks/task_texts.dart';
import '../widgets/app_page.dart';
import '../widgets/discard_guard.dart';
import '../widgets/form_parts.dart';
import '../widgets/select_field.dart';
import '../widgets/sheet.dart';
import 'area_mode_editor.dart';
import 'crew_field.dart';
import 'work_session_texts.dart';
import 'work_task_field.dart';
import 'work_type_options.dart';

/// Enters work afterwards for oneself or a crew, with from-to times (ADR-031)
/// or only ticked off without them (ADR-047). Writes locally on mobile (rule 1).
/// Changing an entry books its reversal plus the changed entry (rule 2, ADR-051).
class WorkSessionEditScreen extends ConsumerWidget {
  const WorkSessionEditScreen({this.taskId, this.correctsId, this.prefill, super.key});

  /// Chosen at first; the work is part of it (ADR-122).
  final String? taskId;

  /// The entry to change; the form starts with all of it.
  final String? correctsId;

  /// A suggestion of the assistant for a new entry (ADR-095).
  final WorkPrefill? prefill;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final types = ref.watch(workTypesProvider);
    final plots = ref.watch(plotsProvider);
    final machines = ref.watch(machinesProvider);
    final tasks = ref.watch(tasksProvider);
    final sessions = ref.watch(workSessionsProvider);
    final original = correctsId == null
        ? null
        : sessions.value?.where((s) => s.id == correctsId).firstOrNull;
    final ready =
        types.hasValue &&
        plots.hasValue &&
        machines.hasValue &&
        tasks.hasValue &&
        (correctsId == null || original != null);
    final error = types.error ?? plots.error ?? machines.error ?? tasks.error ?? sessions.error;
    final task = tasks.value?.where((t) => t.id == (original?.taskId ?? taskId)).firstOrNull;

    if (!ready) {
      return Scaffold(
        appBar: PageBar(title: Text(correctsId == null ? l10n.workAdd : l10n.workChange)),
        body: Center(
          child: error != null ? Text(errorText(l10n, error)) : const CircularProgressIndicator(),
        ),
      );
    }
    return _WorkForm(
      types: types.value!,
      plots: plots.value!,
      machines: machines.value!,
      task: task,
      original: original,
      prefill: original == null ? prefill : null,
    );
  }
}

/// One plot (or a time span without plot) in the form.
class _Segment {
  _Segment({required this.start, required this.end, this.plot, this.from});

  final PlotInfo? plot;
  TimeOfDay start;
  TimeOfDay end;
  final area = AreaInput();

  /// Hours of an entry without clock times (ADR-112).
  final hours = TextEditingController();

  /// The record of the entry being changed; its GPS times stay while the
  /// from-to times do.
  final WorkRecordInfo? from;

  /// Its card in the form, to scroll there.
  final card = GlobalKey();

  void dispose() {
    area.dispose();
    hours.dispose();
  }
}

int _minutes(TimeOfDay t) => t.hour * 60 + t.minute;

TimeOfDay _plusMinutes(TimeOfDay t, int minutes) {
  final m = (_minutes(t) + minutes).clamp(0, 23 * 60 + 59);
  return TimeOfDay(hour: m ~/ 60, minute: m % 60);
}

class _WorkForm extends ConsumerStatefulWidget {
  const _WorkForm({
    required this.types,
    required this.plots,
    required this.machines,
    this.task,
    this.original,
    this.prefill,
  });

  final List<WorkTypeInfo> types;
  final List<PlotInfo> plots;
  final List<MachineInfo> machines;
  final TaskInfo? task;
  final WorkSessionInfo? original;
  final WorkPrefill? prefill;

  @override
  ConsumerState<_WorkForm> createState() => _WorkFormState();
}

class _WorkFormState extends ConsumerState<_WorkForm> {
  late WorkTypeInfo? _type = widget.types
      .where(
        (t) =>
            t.id ==
            (widget.original?.workTypeId ?? widget.task?.workTypeId ?? widget.prefill?.workTypeId),
      )
      .firstOrNull;
  late String? _machineId =
      widget.original?.machineId ??
      widget.machines.where((m) => m.id == widget.prefill?.machineId).firstOrNull?.id;
  late String? _implementId = widget.original?.implementId;
  late DateTime _day = switch (widget.original) {
    final o? => _dayOf(o.startedAt),
    null => widget.prefill?.day ?? _today(),
  };
  late final _crew = <String>[
    ...(widget.original?.crewUserIds ??
        switch (widget.prefill?.crewIds) {
          final ids? when ids.isNotEmpty => ids,
          _ => [ref.read(servicesProvider)!.session.user.id],
        }),
  ];

  /// Helpers without a name (ADR-049).
  late var _helpers = widget.original?.helpers ?? 0;
  final _segments = <_Segment>[];
  late final _note = TextEditingController(text: widget.original?.note ?? widget.prefill?.note);

  /// The planned task this work is part of; may be chosen here, too (ADR-122).
  late TaskInfo? _task = widget.task;

  /// Narrows tasks, work types and plots where the farm has both branches; it only
  /// helps choosing and is not stored (ADR-086).
  late FarmType _branch = taskBranch([
    for (final id in [
      ...?widget.original?.segments.map((r) => r.plotId),
      ...?widget.prefill?.plotIds,
      if (widget.original == null) ...?widget.task?.plotIds,
    ])
      ?_plotById[id]?.kind,
  ], _type);
  var _busy = false;
  var _submitted = false;

  // Where saving goes when one of them is missing or wrong.
  final _typeField = GlobalKey();
  final _plotsField = GlobalKey();

  /// Only ticked off, without times (ADR-047).
  late var _check = widget.original?.isCheck ?? false;

  /// Only the number of hours is known; asked for instead of from-to (ADR-112).
  late final _hoursOnly = widget.original?.hoursOnly ?? false;

  late final _plotById = {for (final p in widget.plots) p.id: p};

  static DateTime _today() => _dayOf(AppTime.nowUtc());

  static DateTime _dayOf(DateTime utc) {
    final t = AppTime.toBerlin(utc);
    return DateTime.utc(t.year, t.month, t.day);
  }

  static TimeOfDay _timeOf(DateTime utc) {
    final t = AppTime.toBerlin(utc);
    return TimeOfDay(hour: t.hour, minute: t.minute);
  }

  @override
  void initState() {
    super.initState();
    for (final r in widget.original?.segments ?? const <WorkRecordInfo>[]) {
      final s = _Segment(
        plot: _plotById[r.plotId],
        start: _timeOf(r.startedAt),
        end: _timeOf(r.endedAt),
        from: r,
      );
      if (_hoursOnly) {
        s.hours.text = Units.decimal(r.fieldTime.inSeconds / 3600, 'de', digits: 2);
        s.hours.addListener(_changed);
      }
      s.area.mode = r.areaMode;
      if (r.workedRows case final rows?) s.area.amount.text = '$rows';
      if (r.workedSharePct case final pct?) {
        s.area.amount.text = Units.decimal(pct, 'de', digits: 2);
      }
      _segments.add(s);
    }
    _addPrefilledPlots();
    _initial = _fingerprint();
    _note.addListener(_changed);
  }

  void _changed() => setState(() {});

  /// What the form holds when opened, prefill included; leaving asks only
  /// once the person has changed something of it.
  late final String _initial;

  String _fingerprint() => [
    _type?.id,
    _machineId,
    _implementId,
    _day,
    _crew.join(','),
    _task?.id,
    _helpers,
    _check,
    _note.text.trim(),
    for (final s in _segments)
      '${s.plot?.id}|${s.start}|${s.end}|${s.hours.text}|${s.area.mode}|${s.area.amount.text}',
  ].join(';');

  /// The suggested plots one after the other, the hours shared evenly among them.
  void _addPrefilledPlots() {
    final prefill = widget.prefill;
    if (prefill == null) return;
    final plots = [for (final id in prefill.plotIds) ?_plotById[id]];
    if (plots.isEmpty) return;
    final minutes = switch (prefill.hours) {
      final h? => ((h * 60) / plots.length).round().clamp(1, 24 * 60),
      null => 60,
    };
    var start = prefill.start ?? const TimeOfDay(hour: 7, minute: 0);
    for (final plot in plots) {
      final end = _plusMinutes(start, minutes);
      _segments.add(_Segment(plot: plot, start: start, end: end));
      start = end;
    }
  }

  @override
  void dispose() {
    _note.dispose();
    for (final s in _segments) {
      s.dispose();
    }
    super.dispose();
  }

  DateTime _at(TimeOfDay t) =>
      AppTime.fromBerlin(_day.year, _day.month, _day.day, t.hour, t.minute);

  /// Ticked off: every plot at noon of the day, so it stays on that day.
  List<WorkSegment> get _workSegments => [
    for (final s in _segments)
      if (_check)
        workSegment(s.plot, s.area, startedAt: _at(_noon), endedAt: _at(_noon))
      else if (_hoursOnly)
        workSegment(
          s.plot,
          s.area,
          startedAt: _at(_noon),
          endedAt: _at(_noon),
          fieldTime: _hoursOf(s) ?? Duration.zero,
        )
      else
        _timed(s),
  ];

  /// The hours typed for [s]; untouched ones to the second as recorded.
  Duration? _hoursOf(_Segment s) {
    final from = s.from?.fieldTime;
    final shown = from == null ? null : Units.decimal(from.inSeconds / 3600, 'de', digits: 2);
    return s.hours.text == shown ? from : parseHours(s.hours.text);
  }

  WorkSegment _timed(_Segment s) {
    final startedAt = _at(s.start);
    final endedAt = _at(s.end);
    final from = s.from;
    // Field and transit time from GPS only fit the times they were measured in.
    final same =
        from != null &&
        !widget.original!.isCheck &&
        from.startedAt.difference(startedAt).inMinutes == 0 &&
        from.endedAt.difference(endedAt).inMinutes == 0;
    return workSegment(
      s.plot,
      s.area,
      startedAt: same ? from.startedAt : startedAt,
      endedAt: same ? from.endedAt : endedAt,
      fieldTime: same && from.fieldTimeS != null ? from.fieldTime : null,
      transitTime: same ? Duration(seconds: from.transitTimeS) : Duration.zero,
    );
  }

  static const _noon = TimeOfDay(hour: 12, minute: 0);

  /// New segments start where the latest one ended.
  TimeOfDay get _nextStart {
    if (_segments.isEmpty) return const TimeOfDay(hour: 7, minute: 0);
    return _segments.map((s) => s.end).reduce((a, b) => _minutes(a) >= _minutes(b) ? a : b);
  }

  void _setBranch(FarmType branch) => setState(() {
    _branch = branch;
    if (_type case final type? when !branch.showsWorkType(type)) _type = null;
    if (_task case final task? when !taskInBranch(task, branch, _plotById, widget.types)) {
      _task = null;
    }
    // Plots chosen already keep their times and can be removed one by one.
  });

  /// The work is part of [task]: its work type, its branch. The plots stay to be
  /// chosen, as often only some of them were worked on.
  void _setTask(TaskInfo? task) => setState(() {
    _task = task;
    if (task == null) return;
    final type = widget.types.where((t) => t.id == task.workTypeId).firstOrNull;
    if (type != null) _type = type;
    final own = taskBranch([for (final id in task.plotIds) ?_plotById[id]?.kind], type);
    final chosen = {for (final s in _segments) ?s.plot?.kind};
    _branch = chosen.every(own.allows) ? own : FarmType.all;
  });

  /// Plots of the task that are still open and not in the form yet.
  List<PlotInfo> _openTaskPlots(TaskProgressInfo? progress) {
    final taken = {for (final s in _segments) ?s.plot?.id};
    return [
      for (final id in _task?.plotIds ?? const <String>[])
        if (!taken.contains(id) && progress?.plots[id] != PlotProgress.done) ?_plotById[id],
    ];
  }

  void _addPlots(Iterable<PlotInfo> plots) {
    for (final plot in plots) {
      final start = _nextStart;
      final s = _Segment(plot: plot, start: start, end: _plusMinutes(start, 60));
      s.hours.addListener(_changed);
      _segments.add(s);
    }
  }

  /// Plots on the map or from the list; the whole plot each time, no part of it.
  Future<void> _choosePlots() async {
    final chosen = await showPlotMapPicker(
      context,
      // Plots chosen already stay, also where they do not match the branch.
      plots: [
        for (final p in widget.plots)
          if (_branch.allows(p.kind) || _segments.any((s) => s.plot?.id == p.id)) p,
      ],
      selected: [for (final s in _segments) ?s.plot?.id],
      fertiliserAreas: _type?.fertilising ?? false,
    );
    if (chosen == null) return;
    setState(() {
      final keep = chosen.toSet();
      for (final s
          in _segments.where((s) => s.plot != null && !keep.contains(s.plot!.id)).toList()) {
        _segments.remove(s);
        s.dispose();
      }
      final taken = {for (final s in _segments) ?s.plot?.id};
      _addPlots([
        for (final id in chosen)
          if (!taken.contains(id)) ?_plotById[id],
      ]);
    });
  }

  /// Out of many open plots of the task only the ones worked on; a few come at once.
  Future<void> _addTaskPlots(List<PlotInfo> open) async {
    var chosen = open;
    if (open.length > manyPlots) {
      final ids = await showPlotMapPicker(
        context,
        plots: open,
        selected: const [],
        title: AppLocalizations.of(context).finishPlotsPick,
        fertiliserAreas: _type?.fertilising ?? false,
      );
      if (ids == null || !mounted) return;
      chosen = [for (final id in ids) ?_plotById[id]];
    }
    setState(() => _addPlots(chosen));
  }

  void _addTimeSpan() => setState(() {
    final start = _nextStart;
    _segments.add(_Segment(start: start, end: _plusMinutes(start, 60)));
  });

  Future<void> _pickTime(_Segment s, {required bool start}) async {
    final picked = await pickTime(context: context, initialTime: start ? s.start : s.end);
    if (picked == null) return;
    setState(() {
      if (start) {
        // The end stays unless the span would be gone; then it keeps its length.
        final length = _minutes(s.end) - _minutes(s.start);
        s.start = picked;
        if (_minutes(s.end) <= _minutes(picked)) {
          s.end = _plusMinutes(picked, length > 0 ? length : 60);
        }
      } else {
        s.end = picked;
      }
      _shiftFollowing(s);
    });
  }

  /// Plots after [s] that would now overlap it move behind it, keeping their
  /// length, so a longer span does not leave an overlap to sort out by hand.
  void _shiftFollowing(_Segment s) {
    if (_check) return;
    var end = s.end;
    for (final next in _segments.skip(_segments.indexOf(s) + 1)) {
      if (_minutes(next.start) >= _minutes(end)) break;
      final length = _minutes(next.end) - _minutes(next.start);
      next
        ..start = end
        ..end = _plusMinutes(end, length > 0 ? length : 60);
      end = next.end;
    }
  }

  Future<void> _save() async {
    setState(() => _submitted = true);
    final type = _type;
    final segments = _workSegments;
    if (showFirstError(context, {_typeField: type == null, _plotsField: segments.isEmpty}) ||
        type == null ||
        _crew.isEmpty) {
      return;
    }
    final problems = checkSegments(
      segments,
      countsArea: type.countsArea,
      untimed: _check || _hoursOnly,
    );
    if (problems.isNotEmpty) {
      showFirstError(context, {for (final p in problems) _segments[p.index].card: true});
      return;
    }
    if (_hoursOnly && !_check) {
      if (showFirstError(context, {for (final s in _segments) s.card: _hoursOf(s) == null})) return;
      if (segments.fold(Duration.zero, (s, x) => s + x.fieldTime!) > const Duration(hours: 24)) {
        showSnack(context, AppLocalizations.of(context).doneHoursInvalid);
        return;
      }
    }
    final l10n = AppLocalizations.of(context);
    final services = ref.read(servicesProvider);
    if (services == null) return;
    final original = widget.original;
    final bookings = WorkBookings(userId: services.session.user.id);
    final session = bookings.create(
      correctsId: original?.id,
      crewUserIds: _crew,
      helpers: _helpers,
      workTypeId: type.id,
      machineId: _machineId,
      implementId: _implementId,
      // A task the person no longer sees stays with a changed entry.
      taskId: _task?.id ?? (widget.task == null ? original?.taskId : null),
      source: _check
          ? checkSource
          : original != null && !original.isCheck
          ? original.source
          : 'manual',
      note: _note.text.trim().isEmpty ? null : _note.text.trim(),
      segments: segments,
    );
    if (!await confirmNotBookedTwice(context, ref, session) || !mounted) return;
    setState(() => _busy = true);
    try {
      // First the reversal, so the changed entry never counts twice (rule 2).
      final reversal = original == null ? null : bookings.reversal(original);
      if (reversal != null) await services.workSessions.record(reversal);
      await services.workSessions.record(session);
      if (!mounted) return;
      // A fresh read, so the list and the entry show it at once.
      ref.invalidate(workSessionsProvider);
      if (!mounted) return;
      showSnack(context, l10n.workSaved);
      // Plant protection and fertilising: on to the record (ADR-114).
      final router = GoRouter.of(context);
      final openRecord = await recordAfterWork(context, ref, [?reversal, session]);
      if (!mounted) return;
      unawaited(router.pushReplacement('/work/${session.id}'));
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
    final candidates = ref.watch(crewCandidatesProvider).value ?? const <CrewMember>[];
    final type = _type;
    final segments = _workSegments;
    final problems = type == null
        ? const <SegmentProblem>[]
        : checkSegments(segments, countsArea: type.countsArea, untimed: _check || _hoursOnly);
    final fieldTime = segments.fold(
      Duration.zero,
      (s, x) => s + (_hoursOnly ? x.fieldTime ?? Duration.zero : x.endedAt.difference(x.startedAt)),
    );
    final area = totalWorkedArea([
      for (final x in segments) (plotId: x.plotId, m2: x.workedAreaM2, plotM2: x.plotAreaM2),
    ]);
    final farm = ref.watch(farmTypeProvider).value ?? FarmType.all;
    // Loaded by the time the entry is saved and may lead on to a record.
    ref.watch(taskRecordsProvider);
    final task = _task;
    final recordHint = recordNeedsTask(ref, type);
    final needsRecord = widget.original == null && task == null && type != null && recordHint;
    final openTaskPlots = _openTaskPlots(
      task == null ? null : ref.watch(taskProgressProvider)[task.id],
    );

    return DiscardGuard(
      dirty: !_busy && _fingerprint() != _initial,
      child: Scaffold(
        appBar: PageBar(
          title: Text(widget.original == null ? l10n.workAdd : l10n.workChange),
          actions: [SaveAction(label: l10n.save, onPressed: _busy ? null : _save)],
        ),
        body: FormBody(
          children: [
            if (widget.original != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: FieldNote(l10n.workChangeHint),
              ),
            FormSection(
              title: l10n.formWhat,
              children: [
                if (farm.both)
                  Semantics(
                    label: l10n.workBranch,
                    container: true,
                    explicitChildNodes: true,
                    child: ChoiceFilter<(bool, bool)>(
                      choices: {
                        (true, true): l10n.farmTypeBoth,
                        (true, false): l10n.farmTypeVineyard,
                        (false, true): l10n.farmTypeArable,
                      },
                      current: (_branch.vineyard, _branch.arable),
                      onChanged: (v) => _setBranch(FarmType(vineyard: v.$1, arable: v.$2)),
                    ),
                  ),
                WorkTaskField(
                  task: task,
                  branch: farm.both ? _branch : FarmType.all,
                  onChanged: _setTask,
                ),
                SelectField<String>(
                  key: _typeField,
                  label: l10n.workType,
                  value: _type?.id,
                  valueText: _type?.nameIn(language),
                  error: _submitted && type == null ? l10n.workTypeRequired : null,
                  options: workTypeOptions(
                    context,
                    (farm.both ? _branch : farm).pickable(widget.types, keep: _type?.id),
                  ),
                  onChanged: (id) =>
                      setState(() => _type = widget.types.where((t) => t.id == id).firstOrNull),
                ),
                // Without a task nothing would ask for the mandatory record (ADR-126).
                if (needsRecord) ...[
                  FieldNote(l10n.workNeedsRecordHint),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.task_alt),
                    label: Text(l10n.taskAddDone),
                    onPressed: () => context.pushReplacement(
                      '/tasks/new',
                      extra: TaskPrefill(
                        done: true,
                        workTypeId: type.id,
                        plotIds: [
                          ...{for (final s in segments) ?s.plotId},
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
            FormSection(
              title: l10n.formWhereWhen,
              children: [
                DateField(
                  label: l10n.workDay,
                  value: _day,
                  first: DateTime(_day.year - 1),
                  last: _today(),
                  onChanged: (d) => setState(() => _day = d),
                ),
                Column(
                  key: _plotsField,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, s) in _segments.indexed)
                      _segmentCard(
                        s,
                        [
                          for (final p in problems)
                            if (p.index == i) p,
                        ],
                        l10n,
                        locale,
                        theme,
                      ),
                    if (segments.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4, bottom: 10),
                        child: Text(
                          [
                            if (_check)
                              l10n.checkTicked
                            else ...[
                              l10n.workFieldTime(formatHours(fieldTime)),
                              if (_crew.length + _helpers > 1)
                                l10n.workCrewTime(
                                  formatHours(fieldTime * (_crew.length + _helpers)),
                                ),
                            ],
                            if (area > 0) Units.area(area, locale),
                          ].join(' · '),
                          style: theme.textTheme.titleSmall,
                        ),
                      ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.add_location_alt_outlined),
                      label: Text(l10n.workPlotsPick),
                      onPressed: _choosePlots,
                    ),
                    if (openTaskPlots.isNotEmpty)
                      TextButton.icon(
                        icon: const Icon(Icons.playlist_add),
                        label: Text(
                          openTaskPlots.length > manyPlots
                              ? l10n.workTaskPlotsPick(openTaskPlots.length)
                              : l10n.workTaskPlots(openTaskPlots.length),
                        ),
                        onPressed: () => _addTaskPlots(openTaskPlots),
                      ),
                    if (type != null && !type.countsArea && !_check && !_hoursOnly)
                      TextButton.icon(
                        icon: const Icon(Icons.more_time),
                        label: Text(l10n.workAddTimeSpan),
                        onPressed: _addTimeSpan,
                      ),
                    if (_segments.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: FieldNote(
                          _submitted ? l10n.workSegmentsRequired : l10n.workPlotsNone,
                          error: _submitted,
                        ),
                      ),
                  ],
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.workCheckOnly),
                  subtitle: Text(l10n.workCheckOnlyHint),
                  value: _check,
                  onChanged: (v) => setState(() {
                    _check = v;
                    // Ticked off only on plots; time spans without one go.
                    if (v) {
                      for (final s in _segments.where((s) => s.plot == null).toList()) {
                        _segments.remove(s);
                        s.dispose();
                      }
                    }
                  }),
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
                  showHint: true,
                  showTitle: false,
                ),
              ],
            ),
            // Without the machines module no picker; stored machines stay (ADR-093).
            if ((ref.watch(farmModulesProvider).value ?? FarmModules.defaults).machines)
              FormSection(
                title: l10n.formWithWhat,
                children: [
                  FieldRow(
                    minWidth: FieldRow.nameWidth,
                    children: [
                      MachineField(
                        label: l10n.workMachine,
                        machines: widget.machines,
                        value: _machineId,
                        onChanged: (v) => setState(() => _machineId = v),
                      ),
                      MachineField(
                        label: l10n.workImplement,
                        machines: widget.machines,
                        value: _implementId,
                        onChanged: (v) => setState(() => _implementId = v),
                      ),
                    ],
                  ),
                ],
              ),
            TextField(
              controller: _note,
              decoration: InputDecoration(labelText: l10n.sprayNotes),
              minLines: 1,
              maxLines: 4,
            ),
            SaveAtEnd(label: l10n.save, onPressed: _busy ? null : _save),
          ],
        ),
      ),
    );
  }

  Widget _segmentCard(
    _Segment s,
    List<SegmentProblem> problems,
    AppLocalizations l10n,
    String locale,
    ThemeData theme,
  ) {
    final plot = s.plot;
    final segment = _workSegments[_segments.indexOf(s)];
    final duration = segment.endedAt.difference(segment.startedAt);
    return Card(
      key: s.card,
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    [
                      plot?.name ?? l10n.workNoPlot,
                      if (plot != null) Units.area(plotAreaM2(plot), locale),
                    ].join(' · '),
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                IconButton(
                  tooltip: l10n.workRemovePlot(plot?.name ?? l10n.workNoPlot),
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(() {
                    _segments.remove(s);
                    s.dispose();
                  }),
                ),
              ],
            ),
            if (!_check && _hoursOnly)
              TextField(
                controller: s.hours,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: l10n.doneHoursPerPerson,
                  suffixText: 'h',
                  errorText: _submitted && _hoursOf(s) == null ? l10n.doneHoursInvalid : null,
                ),
              ),
            if (!_check && !_hoursOnly)
              FieldRow(
                minWidth: 120,
                children: [
                  PickField(
                    label: l10n.timeFrom,
                    value: s.start.format(context),
                    icon: Icons.schedule,
                    onTap: () => _pickTime(s, start: true),
                  ),
                  PickField(
                    label: l10n.timeTo,
                    value: s.end.format(context),
                    icon: Icons.schedule,
                    helper: duration > Duration.zero ? formatHours(duration) : null,
                    onTap: () => _pickTime(s, start: false),
                  ),
                ],
              ),
            for (final p in problems)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  segmentProblemText(l10n, p, plot),
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Picks a machine or implement, or none.
class MachineField extends StatelessWidget {
  const MachineField({
    required this.label,
    required this.machines,
    required this.value,
    required this.onChanged,
    super.key,
  });

  final String label;
  final List<MachineInfo> machines;
  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SelectField<String>(
      label: label,
      value: value,
      options: [
        SelectOption(null, l10n.workMachineNone),
        for (final m in machines) SelectOption(m.id, m.name),
      ],
      onChanged: onChanged,
    );
  }
}
