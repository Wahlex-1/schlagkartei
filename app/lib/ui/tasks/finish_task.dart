import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/auth_controller.dart';
import '../../core/ids.dart';
import '../../core/units.dart';
import '../../farm/modules.dart';
import '../../fertilising/fertilising.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../../sync/server_features.dart';
import '../../tasks/done_task.dart';
import '../../tasks/task.dart';
import '../../tasks/task_record.dart';
import '../../work/work_session.dart';
import '../../work/work_session_repository.dart';
import '../fertilising/fert_texts.dart';
import '../messages.dart';
import '../plots/plot_groups_screen.dart';
import '../plots/plot_picker_dialog.dart';
import '../plots/plots_screen.dart';
import '../products/product_texts.dart';
import '../spray/application_texts.dart';
import '../spray/spray_texts.dart';
import '../stock/material_need_view.dart';
import '../widgets/form_parts.dart';
import '../widgets/sheet.dart';
import '../work/work_session_texts.dart';
import 'done_fields.dart';
import 'material_task.dart';
import 'record_flow.dart';
import 'record_tick.dart';
import 'task_texts.dart';

/// Where to go on after the sheet: [recordFor] are the plots for the full record,
/// with what is known of the [work]; [times] opens the work form.
typedef FinishAnswer = ({List<String> recordFor, TaskWork? work, bool times});

const FinishAnswer _finished = (recordFor: [], work: null, times: false);

/// With more plots than this a list of ticks is no help: most of the time only some are
/// done, so they are picked on the map instead of taking the others out again.
const manyPlots = 8;

/// The one sheet that finishes a task of any kind (ADR-125): plots, day, people and,
/// where wanted, the time. A fertilising with known products is recorded here at
/// once; every other record follows in its form. [task] comes with its materials, as
/// `materialTaskProvider` gives it, [kind] is the record it leads to.
///
/// [worked]: the work is stored already and only the record is missing; [later] then
/// offers to put it off. [more] are further open plots to add. Null when closed.
Future<FinishAnswer?> showFinishTask(
  BuildContext context, {
  required TaskInfo task,
  required List<String> plotIds,
  List<String> more = const [],
  RecordKind? kind,
  bool worked = false,
  bool later = false,
}) => showAppSheet<FinishAnswer>(
  context,
  builder: (_) => _FinishSheet(
    task: task,
    plotIds: plotIds,
    more: more,
    kind: kind,
    worked: worked,
    later: later,
  ),
);

class _FinishSheet extends ConsumerStatefulWidget {
  const _FinishSheet({
    required this.task,
    required this.plotIds,
    required this.more,
    required this.kind,
    required this.worked,
    required this.later,
  });

  final TaskInfo task;
  final List<String> plotIds;
  final List<String> more;
  final RecordKind? kind;
  final bool worked;
  final bool later;

  @override
  ConsumerState<_FinishSheet> createState() => _FinishSheetState();
}

class _FinishSheetState extends ConsumerState<_FinishSheet> {
  final _timeField = GlobalKey();

  /// Work stored before for the plots, only where the record alone is missing.
  late final _work = widget.worked
      ? taskWork(
          widget.task.id,
          ref.read(workSessionsProvider).value ?? const <WorkSessionInfo>[],
          widget.plotIds,
        )
      : null;
  late final _input = _initialInput();
  late final _amounts = [
    if (widget.kind == RecordKind.fertiliser)
      for (final m in widget.task.materials)
        (material: m, kg: TextEditingController(text: plainNumber(m.amountPerHa, digits: 2))),
  ];
  late final _checked = {
    // Out of many the finished ones are picked, unless their work is stored already.
    if (widget.worked || widget.plotIds.length <= manyPlots)
      for (final id in widget.plotIds)
        // Plots of another day need a record of their own.
        if (!(_work?.otherDays.contains(id) ?? false)) id,
  };
  var _busy = false;

  /// What a failed attempt was about to send. An unchanged retry sends the same rows,
  /// so that nothing is stored twice (rule 3).
  ({String content, WorkSessionInfo? work, List<FertiliserRecordInfo> records})? _prepared;
  var _workStored = false;

  DoneInput _initialInput() {
    final session = ref.read(servicesProvider)!.session;
    final me = session.user.id;
    final input = DoneInput(me: me);
    if (_work case final work?) return input..day = work.day;
    // Whoever finishes it for others most likely enters the people it was given to.
    final assigned = widget.task.assignedUserIds;
    if (session.isAdmin && assigned.isNotEmpty && !assigned.contains(me)) {
      final known = {
        for (final c in ref.read(crewCandidatesProvider).value ?? const <CrewMember>[]) c.id,
      };
      final crew = assigned.where(known.contains).toList();
      if (crew.isNotEmpty) input.crew = crew;
    }
    final before = taskWork(
      widget.task.id,
      ref.read(workSessionsProvider).value ?? const <WorkSessionInfo>[],
      widget.task.plotIds,
    );
    return input
      ..machineId = before?.machineId
      ..implementId = before?.implementId;
  }

  @override
  void dispose() {
    _input.dispose();
    for (final a in _amounts) {
      a.kg.dispose();
    }
    super.dispose();
  }

  void _changed() => setState(() {});

  Future<void> _pickPlots(List<PlotInfo> plots) async {
    final chosen = await showPlotPicker(
      context,
      plots: plots,
      selected: [
        for (final p in plots)
          if (_checked.contains(p.id)) p.id,
      ],
      groups: ref.read(allPlotGroupsProvider),
      title: AppLocalizations.of(context).finishPlotsPick,
      fertiliserAreas: widget.kind == RecordKind.fertiliser,
    );
    if (chosen == null || !mounted) return;
    setState(
      () => _checked
        ..clear()
        ..addAll(chosen),
    );
  }

  /// Many plots: picked on the map or in a list with search, only the chosen ones are
  /// named here.
  List<Widget> _plotChoice(AppLocalizations l10n, List<PlotInfo> plots, List<PlotInfo> chosen) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final area = chosen.fold<double>(0, (sum, p) => sum + plotAreaM2(p));
    final more = chosen.length - manyPlots;
    return [
      if (chosen.isEmpty)
        FieldNote(l10n.finishPlotsNone(plots.length))
      else ...[
        Text(
          l10n.plotPickSummary(chosen.length, Units.hectares(area, locale)),
          style: Theme.of(context).textTheme.titleSmall,
        ),
        Text(
          [
            for (final p in chosen.take(manyPlots)) p.name,
            if (more > 0) l10n.workPlotsMore(more),
          ].join(', '),
        ),
      ],
      const SizedBox(height: 8),
      OutlinedButton.icon(
        icon: const Icon(Icons.add_location_alt_outlined),
        label: Text(l10n.finishPlotsPick),
        onPressed: _busy ? null : () => _pickPlots(plots),
      ),
      if (chosen.length < plots.length)
        TextButton.icon(
          icon: const Icon(Icons.done_all),
          label: Text(l10n.finishPlotsAll(plots.length)),
          onPressed: _busy
              ? null
              : () => setState(() => _checked.addAll([for (final p in plots) p.id])),
        ),
    ];
  }

  WorkSessionInfo? _newWork(List<PlotInfo> plots, {required bool hasRecord}) => widget.worked
      ? null
      : DoneTaskDraft(
          sender: DoneTaskSender(taskId: widget.task.id),
          workTypeId: widget.task.workTypeId,
          plotIds: [for (final p in plots) p.id],
          day: _input.day,
          crewIds: _input.crew,
          helpers: _input.helpers,
          machineId: _input.machineId,
          implementId: _input.implementId,
          time: _input.time,
        ).work(plots, userId: ref.read(servicesProvider)!.session.user.id, hasRecord: hasRecord);

  List<FertiliserRecordInfo> _newRecords(List<PlotInfo> plots, String applicatorId) => [
    for (final a in _amounts)
      if (Units.parse(a.kg.text) case final amount?)
        for (final p in plots)
          FertiliserRecordInfo(
            id: newId(),
            plotId: p.id,
            productId: a.material.productId,
            appliedOn: _input.day,
            season: seasonOf(_input.day),
            amountKgPerHa: amount,
            areaM2: plotAreaM2(p),
            planId: planOfRecord(ref, widget.task),
            taskId: widget.task.id,
            applicatorUserId: applicatorId,
            createdBy: ref.read(servicesProvider)!.session.user.id,
          ),
  ];

  /// [record] false finishes the plots without the record that belongs to them.
  Future<void> _save(List<PlotInfo> plots, String applicatorId, {required bool record}) async {
    final l10n = AppLocalizations.of(context);
    final services = ref.read(servicesProvider);
    if (services == null || showFirstError(context, {_timeField: _input.problem(l10n) != null})) {
      return;
    }
    final kind = record ? widget.kind : null;
    final ids = [for (final p in plots) p.id];
    final content = [
      kind,
      ids.join(','),
      _input.fingerprint,
      for (final a in _amounts) a.kg.text,
      applicatorId,
    ].join('|');
    if (_prepared?.content != content) {
      _prepared = (
        content: content,
        work: _workStored ? null : _newWork(plots, hasRecord: kind != null),
        records: kind == null ? const [] : _newRecords(plots, applicatorId),
      );
    }
    final (content: _, :work, :records) = _prepared!;
    // Work finishes the plots by itself; ticks beside it would outlive its reversal.
    final ticks = records.isEmpty || work != null
        ? const <TaskEventInfo>[]
        : recordTicks(ref, widget.task, ids, day: _input.day);
    if (work != null &&
        !_workStored &&
        _input.time is DoneSpan &&
        (!await confirmNotBookedTwice(context, ref, work) || !mounted)) {
      return;
    }
    setState(() => _busy = true);
    Object? failed;
    try {
      if (work != null && !_workStored) {
        await services.workSessions.record(work);
        _workStored = true;
      }
      if (records.isNotEmpty) {
        await services.fertilising.save(records);
        failed = await storeTicks(services, ticks);
        // There the server ticks the plots; the web has to ask for it.
        if (widget.task.needsRecord) await services.tasks.refresh().catchError((Object _) {});
      }
    } on Object catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        showSheetError(context, workSessionErrorText(l10n, e));
      }
      return;
    }
    if (!mounted) return;
    if (_workStored) ref.invalidate(workSessionsProvider);
    if (records.isNotEmpty) refreshFertilising(ref);
    if (kind == null || records.isNotEmpty) {
      showSnack(context, failed == null ? l10n.saved : taskErrorText(l10n, failed));
      Navigator.pop(context, _finished);
    } else {
      _openForm(ids);
    }
  }

  void _openForm(List<String> plotIds) => Navigator.pop<FinishAnswer>(context, (
    recordFor: plotIds,
    times: false,
    // The record form finds stored work itself.
    work: widget.worked
        ? null
        : TaskWork(
            day: _input.day,
            plotIds: plotIds.toSet(),
            crewIds: _input.crew,
            start: switch (_input.time) {
              DoneSpan(:final start) => start,
              _ => null,
            },
            end: switch (_input.time) {
              DoneSpan(:final end) => end,
              _ => null,
            },
            machineId: _input.machineId,
            implementId: _input.implementId,
          ),
  ));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);
    final session = ref.watch(servicesProvider)?.session;
    final me = session?.user;
    final byId = ref.watch(knownPlotsProvider);
    final kind = widget.kind;
    final recorded = kind == null
        ? const <String>{}
        : ref.watch(taskRecordsProvider)[widget.task.id]?.recorded ?? const <String>{};
    // Recorded by someone else meanwhile: not a second time.
    final plots = [
      for (final id in {...widget.plotIds, ...widget.more})
        if (byId[id] case final plot? when !recorded.contains(id)) plot,
    ];
    final chosen = [
      for (final p in plots)
        if (_checked.contains(p.id)) p,
    ];
    final products = {for (final p in ref.watch(fertiliserProductsProvider)) p.id: p};
    final spread = [
      for (final (:material, kg: field) in _amounts)
        (
          field: field,
          product: products[material.productId],
          name: products[material.productId]?.name ?? material.productName ?? l10n.sprayUnknown,
          perHa: switch (Units.parse(field.text)) {
            final v? when v >= 0 => v,
            _ => null,
          },
        ),
    ];
    final valid = spread.every((s) => s.perHa != null);
    // "200 kg", with several fertilisers "KAS 200 kg · Kali 50 kg".
    String amounts(Iterable<PlotInfo> plots) => [
      for (final s in spread)
        [
          if (spread.length > 1) s.name,
          kg(
            plots.fold(0, (sum, p) => sum + (s.perHa ?? 0) * plotAreaM2(p) / Units.m2PerHa),
            locale,
          ),
        ].join(' '),
    ].join(' · ');
    final stockKnown =
        (ref.watch(farmModulesProvider).value ?? FarmModules.defaults).stock &&
        (ref.watch(serverFeaturesProvider).value?.contains(ServerFeature.materialCosts) ?? false);
    // The record follows in its own form where something has to be added to it.
    final goesOn = kind != null && spread.isEmpty;

    // Others may only be entered by `admin`; whoever fills it in goes first.
    final crew = widget.worked ? _work?.crewIds ?? const <String>[] : _input.crew;
    final forOthers = (session?.isAdmin ?? false) && crew.isNotEmpty && !crew.contains(me?.id);
    final applicators = spread.isEmpty ? null : ref.watch(applicatorsProvider);
    final other = !forOthers
        ? null
        : applicators?.value?.where((a) => crew.contains(a.id)).firstOrNull;
    final waiting = forOthers && (applicators?.isLoading ?? false);
    final maybe = kind == null
        ? const <String>{}
        : {
            ...?ref.watch(taskRecordsProvider)[widget.task.id]?.maybeRecorded([
              for (final p in chosen) p.id,
            ], _input.day),
          };
    final people = ref.watch(crewCandidatesProvider).value ?? const <CrewMember>[];
    // Loaded by the time the plots are picked.
    ref.watch(allPlotGroupsProvider);
    final blocked = _busy || chosen.isEmpty || me == null;
    void save({bool record = true}) => _save(chosen, other?.id ?? me!.id, record: record);

    return SheetForm(
      title: Text(widget.worked ? l10n.fertRecordAdd : l10n.taskFinish),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(
          onPressed: blocked || waiting || !valid ? null : save,
          child: Text(goesOn ? l10n.taskDoneNext : l10n.save),
        ),
      ],
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FormSection(
            title: l10n.sprayPlots,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (plots.length > manyPlots)
                    ..._plotChoice(l10n, plots, chosen)
                  else
                    for (final p in plots)
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        value: _checked.contains(p.id),
                        title: Text(p.name),
                        subtitle: Text(
                          spread.isEmpty ? Units.area(plotAreaM2(p), locale) : amounts([p]),
                        ),
                        onChanged: (v) =>
                            setState(() => v! ? _checked.add(p.id) : _checked.remove(p.id)),
                      ),
                  if (maybe.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: FieldNote(
                        l10n.recordMaybeThere(
                          formatDate(_input.day, locale),
                          [
                            for (final p in chosen)
                              if (maybe.contains(p.id)) p.name,
                          ].join(', '),
                        ),
                        error: true,
                      ),
                    ),
                ],
              ),
            ],
          ),
          if (spread.isNotEmpty)
            FormSection(
              title: l10n.materialsTitle,
              children: [
                for (final s in spread)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(s.name, style: theme.textTheme.titleSmall),
                      if (s.product case final product?
                          when stockKnown && product.fromKg(1) == null)
                        FieldNote(unconvertibleText(l10n, product), error: true),
                      const SizedBox(height: 6),
                      TextField(
                        controller: s.field,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(
                          labelText: l10n.fertAmountPerHa,
                          suffixText: 'kg/ha',
                          errorText: s.perHa == null ? l10n.fertAmountRequired : null,
                        ),
                        onChanged: (_) => _changed(),
                      ),
                    ],
                  ),
                if (chosen.length > 1)
                  Text(
                    '${l10n.fertAmountTotal}: ${amounts(chosen)}',
                    style: theme.textTheme.titleSmall,
                  ),
                Text(
                  '${l10n.fertApplicator}: ${other?.name ?? me?.displayName ?? ''}',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          if (widget.worked)
            DateField(
              label: l10n.fertDate,
              value: _input.day,
              first: DateTime(_input.day.year - 1),
              last: berlinToday(),
              onChanged: (day) => setState(() => _input.day = day),
            )
          else
            DoneFields(
              input: _input,
              people: people,
              plotCount: chosen.length,
              hasRecord: kind != null,
              timeKey: _timeField,
              onChanged: _changed,
            ),
          if (goesOn)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: FieldNote(
                kind == RecordKind.spray ? l10n.finishNextSpray : l10n.finishNextFertiliser,
              ),
            ),
          if (spread.isNotEmpty)
            TextButton(
              onPressed: blocked ? null : () => _openForm([for (final p in chosen) p.id]),
              child: Text(l10n.recordMoreDetails),
            ),
          if (!widget.worked)
            TextButton(
              onPressed: _busy
                  ? null
                  : () => Navigator.pop<FinishAnswer>(context, (
                      recordFor: const [],
                      work: null,
                      times: true,
                    )),
              child: Text(l10n.finishTimesPerPlot),
            ),
          if (widget.later)
            TextButton(
              onPressed: _busy ? null : () => Navigator.pop(context, _finished),
              child: Text(l10n.recordLater),
            ),
          // Where only the record finishes the task there is no way past it (ADR-112).
          if (kind != null && !widget.worked && !widget.task.needsRecord) ...[
            TextButton(
              onPressed: blocked ? null : () => save(record: false),
              child: Text(l10n.finishWithoutRecord),
            ),
            Text(
              l10n.recordWithoutHint,
              style: theme.textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}
