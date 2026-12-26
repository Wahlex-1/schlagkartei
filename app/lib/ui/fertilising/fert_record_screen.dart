import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/auth_controller.dart';
import '../../core/ids.dart';
import '../../core/units.dart';
import '../../farm/modules.dart';
import '../../fertilising/fertilising.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../../products/product.dart';
import '../../spray/spray_application_repository.dart';
import '../../sync/server_features.dart';
import '../../tasks/done_task.dart';
import '../../tasks/task.dart';
import '../../tasks/task_record.dart';
import '../messages.dart';
import '../plots/plot_groups_screen.dart';
import '../plots/plot_picker_dialog.dart';
import '../plots/plots_screen.dart';
import '../products/product_dialogs.dart';
import '../tasks/done_task_save.dart';
import '../tasks/record_flow.dart';
import '../tasks/record_tick.dart';
import '../tasks/task_texts.dart';
import '../widgets/app_page.dart';
import '../widgets/discard_guard.dart';
import '../widgets/form_parts.dart';
import '../widgets/sheet.dart' show pickDate;
import '../work/work_session_texts.dart';
import 'fert_texts.dart';
import 'fertiliser_field.dart';

/// Records a fertiliser on one or more plots, offline on mobile (ADR-091).
/// With [recordId] the record is changed: reversal plus the record as it
/// should read (CLAUDE.md rule 2); "delete" writes the reversal alone.
class FertRecordScreen extends ConsumerWidget {
  const FertRecordScreen({
    this.recordId,
    this.season,
    this.planId,
    this.taskId,
    this.plotIds,
    this.draft,
    super.key,
  });

  final String? recordId;
  final int? season;
  final String? planId;
  final String? taskId;

  /// Plots to fill in; else those of the plan or task without a record.
  final List<String>? plotIds;

  /// A finished task to store together with its records (ADR-112).
  final DoneTaskDraft? draft;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final plots = ref.watch(plotsProvider);
    final plans = ref.watch(fertPlansProvider);
    final records = ref.watch(fertRecordsProvider(season ?? seasonOf(DateTime.now())));
    final tasks = taskId == null ? null : ref.watch(tasksProvider);
    // The task of the plan is ticked with the record (ADR-114).
    if (planId != null || taskId != null) ref.watch(taskRecordsProvider);
    final sessions = taskId == null ? null : ref.watch(workSessionsProvider);
    final ready =
        plots.hasValue &&
        plans.hasValue &&
        records.hasValue &&
        (tasks?.hasValue ?? true) &&
        // Only a help for filling in.
        !(sessions?.isLoading ?? false);
    if (!ready) {
      final error = plots.error ?? plans.error ?? records.error;
      return Scaffold(
        appBar: PageBar(title: Text(l10n.fertRecordAdd)),
        body: Center(
          child: error == null ? const CircularProgressIndicator() : Text(errorText(l10n, error)),
        ),
      );
    }
    final record = recordId == null
        ? null
        : validFertiliserRecords(records.value!).where((r) => r.id == recordId).firstOrNull;
    if (recordId != null && record == null) {
      return Scaffold(
        appBar: PageBar(title: Text(l10n.fertRecordEdit)),
        body: Center(child: Text(l10n.fertRecordGone)),
      );
    }
    final plan = plans.value!.where((p) => p.id == (record?.planId ?? planId)).firstOrNull;
    final task = tasks?.value?.where((t) => t.id == taskId).firstOrNull;
    final done = {
      for (final r in validFertiliserRecords(records.value!))
        if (task != null && r.taskId == task.id) r.plotId,
      ...?ref.read(taskRecordsProvider)[task?.id]?.recorded,
    };
    final open = [
      for (final id in plotIds ?? task?.plotIds ?? const <String>[])
        if (!done.contains(id) &&
            !((task?.needsRecord ?? false) &&
                ref.read(taskProgressProvider)[task!.id]?.plots[id] == PlotProgress.done))
          id,
    ];
    return _RecordForm(
      plots: plots.value!,
      draft: draft,
      task: task,
      work: task == null ? null : taskWork(task.id, sessions?.value ?? const [], open),
      // Those of a plan come from the plan, unless they were chosen.
      taskPlotIds: plan == null || plotIds != null ? open : null,
      record: record,
      plan: plan,
      taskId: record?.taskId ?? taskId,
      recorded: {
        for (final r in validFertiliserRecords(records.value!))
          if (plan != null && r.planId == plan.id) r.plotId,
      },
    );
  }
}

/// Another fertiliser spread in the same pass, for a finished task.
class _MoreFertiliser {
  ProductInfo? product;
  final amount = TextEditingController();
}

class _RecordForm extends ConsumerStatefulWidget {
  const _RecordForm({
    required this.plots,
    required this.recorded,
    this.record,
    this.plan,
    this.taskId,
    this.task,
    this.work,
    this.taskPlotIds,
    this.draft,
  });

  final List<PlotInfo> plots;
  final FertiliserRecordInfo? record;
  final FertiliserPlanInfo? plan;
  final String? taskId;
  final TaskInfo? task;

  /// What recorded work tells about the day and the person.
  final TaskWork? work;
  final List<String>? taskPlotIds;
  final DoneTaskDraft? draft;

  /// Plots of [plan] that already have a record.
  final Set<String> recorded;

  @override
  ConsumerState<_RecordForm> createState() => _RecordFormState();
}

class _RecordFormState extends ConsumerState<_RecordForm> {
  final _form = GlobalKey<FormState>();
  late final _plotById = {for (final p in widget.plots) p.id: p};
  late var _day = widget.record?.appliedOn ?? widget.draft?.day ?? widget.work?.day ?? _today();
  late var _season = widget.record?.season ?? seasonOf(_day);
  late final _plotIds = <String>[
    if (widget.record case final r?)
      r.plotId
    else if (widget.taskPlotIds case final ids? when widget.draft == null)
      // Plots of another day need a record of their own.
      ...ids.where((id) => !(widget.work?.otherDays.contains(id) ?? false))
    else if (widget.plan case final p?)
      ...p.plotIds.where((id) => !widget.recorded.contains(id))
    else
      ...?widget.draft?.plotIds,
  ];
  final _more = <_MoreFertiliser>[];

  /// Chosen in this form, perhaps just added and not in the product list yet.
  ProductInfo? _chosen;
  String? get _productId => _chosen?.id ?? widget.record?.productId ?? widget.plan?.productId;
  late final _amount = TextEditingController(
    text: plainNumber(widget.record?.amountKgPerHa ?? widget.plan?.amountKgPerHa, digits: 2),
  );

  /// Area per plot in m², when it differs from the whole plot.
  late final _areas = <String, TextEditingController>{
    if (widget.record case final r?)
      r.plotId: TextEditingController(text: plainNumber(r.areaM2 / 10000, digits: 4)),
  };
  late final _notes = TextEditingController(text: widget.record?.notes ?? '');
  String? _applicatorId;
  List<Applicator> _applicators = const [];
  var _busy = false;
  var _submitted = false;

  /// Something was entered; leaving asks first.
  var _dirty = false;

  void _edit(VoidCallback change) => setState(() {
    _dirty = true;
    change();
  });

  static DateTime _today() {
    final now = DateTime.now();
    return DateTime.utc(now.year, now.month, now.day);
  }

  @override
  void initState() {
    super.initState();
    final services = ref.read(servicesProvider);
    _applicatorId = widget.record?.applicatorUserId ?? services?.session.user.id;
    if (services?.session.isAdmin ?? false) {
      unawaited(
        services!.sprayApplications.applicators().then((a) {
          if (!mounted) return;
          setState(() {
            _applicators = a;
            // The first of the crew who may be entered, else the farm manager.
            final crew = widget.draft?.crewIds ?? widget.work?.crewIds ?? const <String>[];
            if (widget.record != null) return;
            _applicatorId = widget.draft == null && crew.contains(_applicatorId)
                ? _applicatorId
                : crew.where((id) => a.any((x) => x.id == id)).firstOrNull ?? _applicatorId;
          });
        }),
      );
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _notes.dispose();
    for (final c in _areas.values) {
      c.dispose();
    }
    for (final m in _more) {
      m.amount.dispose();
    }
    super.dispose();
  }

  double _plotArea(String id) {
    final plot = _plotById[id];
    return plot == null ? 0 : (plot.areaM2Official ?? plot.areaM2Calc);
  }

  double _areaOf(String id) {
    final ha = Units.parse(_areas[id]?.text ?? '');
    return ha == null || ha <= 0 ? _plotArea(id) : ha * 10000;
  }

  Future<void> _choosePlots() async {
    final chosen = await showPlotPicker(
      context,
      plots: widget.plots,
      selected: _plotIds,
      groups: ref.read(allPlotGroupsProvider),
      fertiliserAreas: true,
    );
    if (chosen != null) {
      _edit(() {
        _plotIds
          ..clear()
          ..addAll(chosen);
      });
    }
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final services = ref.read(servicesProvider);
    setState(() => _submitted = true);
    final amount = Units.parse(_amount.text);
    if (!checkForm(context, _form) ||
        _plotIds.isEmpty ||
        _productId == null ||
        amount == null ||
        services == null) {
      return;
    }
    final spread = [
      (productId: _productId!, amount: amount),
      for (final m in _more)
        if ((m.product?.id, Units.parse(m.amount.text)) case (final id?, final kg?))
          (productId: id, amount: kg),
    ];
    if (spread.length <= _more.length ||
        {for (final s in spread) s.productId}.length != spread.length) {
      return;
    }
    final me = services.session.user.id;
    final old = widget.record;
    final notes = _notes.text.trim();
    final rows = <FertiliserRecordInfo>[
      if (old != null) old.reversal(id: newId(), createdBy: me),
      for (final s in spread)
        for (final plotId in _plotIds)
          FertiliserRecordInfo(
            id: newId(),
            plotId: plotId,
            productId: s.productId,
            appliedOn: _day,
            season: _season,
            amountKgPerHa: s.amount,
            areaM2: _areaOf(plotId),
            planId: widget.plan?.id,
            taskId: widget.draft?.taskId ?? widget.taskId,
            applicatorUserId: _applicatorId ?? me,
            notes: notes.isEmpty ? null : notes,
            correctsId: old?.id,
            createdBy: me,
          ),
    ];
    setState(() => _busy = true);
    try {
      if (widget.draft case final draft?) {
        final id = await saveDoneTask(
          context,
          ref,
          draft,
          plots: [for (final id in _plotIds) ?_plotById[id]],
          records: rows,
        );
        if (id != null && mounted) context.pop(id);
        return;
      }
      final ticks = old != null
          ? const <TaskEventInfo>[]
          : recordTicks(
              ref,
              taskOfRecord(ref, task: widget.task, fertiliserPlanId: widget.plan?.id),
              _plotIds,
              day: _day,
            );
      await services.fertilising.save(rows);
      final failed = await storeTicks(services, ticks);
      if (!mounted) return;
      refreshFertilising(ref);
      // The server ticks the plots of the task; the web has to ask for it.
      if (widget.taskId != null && ticks.isEmpty) await services.tasks.refresh();
      if (mounted) {
        showSnack(context, failed == null ? l10n.saved : taskErrorText(l10n, failed));
        context.pop();
      }
    } on Object catch (e) {
      if (mounted) showSnack(context, errorText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final services = ref.read(servicesProvider);
    final old = widget.record;
    if (old == null || services == null) return;
    final ok = await fertConfirm(
      context,
      title: l10n.fertRecordDelete,
      message: l10n.fertRecordDeleteHint,
      action: l10n.fertRecordDelete,
    );
    if (!ok) return;
    try {
      await services.fertilising.save([
        old.reversal(id: newId(), createdBy: services.session.user.id),
      ]);
      refreshFertilising(ref);
      if (widget.taskId != null) await services.tasks.refresh();
      if (mounted) context.pop();
    } on Object catch (e) {
      if (mounted) showSnack(context, errorText(l10n, e));
    }
  }

  /// Further fertilisers of the same pass; each gets its own record.
  List<Widget> _moreFertilisers(
    AppLocalizations l10n,
    ThemeData theme,
    List<ProductInfo> fertilisers,
  ) => [
    for (final (i, m) in _more.indexed) ...[
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: FertiliserField(
              key: ObjectKey(m),
              options: fertilisers,
              value: m.product?.id,
              onChanged: (p) => _edit(() => m.product = p),
            ),
          ),
          IconButton(
            tooltip: l10n.fertMoreRemove,
            icon: const Icon(Icons.close),
            onPressed: () => _edit(() {
              _more.remove(m);
              m.amount.dispose();
            }),
          ),
        ],
      ),
      if (m.product != null &&
          [_productId, for (final x in _more.take(i)) x.product?.id].contains(m.product!.id))
        FieldCheck(always: true, error: l10n.fertTwice),
      TextFormField(
        controller: m.amount,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: l10n.fertAmountPerHa, suffixText: 'kg/ha'),
        validator: (v) {
          final x = Units.parse(v ?? '');
          return x == null || x < 0 ? l10n.fertAmountRequired : null;
        },
      ),
    ],
    OutlinedButton.icon(
      icon: const Icon(Icons.add),
      label: Text(l10n.fertMore),
      onPressed: () => _edit(() => _more.add(_MoreFertiliser())),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);
    final fertilisers = ref.watch(fertiliserProductsProvider);
    final product = fertilisers.where((p) => p.id == _productId).firstOrNull ?? _chosen;
    final amount = Units.parse(_amount.text) ?? 0;
    final editing = widget.record != null;
    final total = _plotIds.fold(0.0, (s, id) => s + amount * _areaOf(id) / 10000);
    final now = seasonOf(DateTime.now());

    final save = _busy ? null : _save;

    return DiscardGuard(
      dirty: widget.draft != null || _dirty,
      child: Scaffold(
        appBar: PageBar(
          title: Text(editing ? l10n.fertRecordEdit : l10n.fertRecordAdd),
          actions: [
            if (editing)
              IconButton(
                tooltip: l10n.fertRecordDelete,
                icon: const Icon(Icons.delete_outline),
                onPressed: _busy ? null : _delete,
              ),
            SaveAction(label: l10n.save, onPressed: save),
          ],
        ),
        body: Form(
          key: _form,
          autovalidateMode: _submitted ? AutovalidateMode.always : AutovalidateMode.disabled,
          onChanged: () => _edit(() {}),
          child: FormBody(
            children: [
              if (editing) Text(l10n.fertRecordEditHint, style: theme.textTheme.bodySmall),
              FormSection(
                title: l10n.fertWhat,
                children: [
                  FertiliserField(
                    options: fertilisers,
                    value: _productId,
                    onChanged: (p) => _edit(() => _chosen = p),
                  ),
                  if (fertilisers.isEmpty)
                    Text(l10n.fertNoFertilisers, style: theme.textTheme.bodySmall),
                  if (product != null &&
                      product.fromKg(1) == null &&
                      (ref.watch(farmModulesProvider).value ?? FarmModules.defaults).stock &&
                      (ref
                              .watch(serverFeaturesProvider)
                              .value
                              ?.contains(ServerFeature.materialCosts) ??
                          false))
                    DensityNotice(product: product),
                  TextFormField(
                    controller: _amount,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: l10n.fertAmountPerHa,
                      suffixText: 'kg/ha',
                    ),
                    validator: (v) {
                      final x = Units.parse(v ?? '');
                      return x == null || x < 0 ? l10n.fertAmountRequired : null;
                    },
                  ),
                  if (widget.draft != null) ..._moreFertilisers(l10n, theme, fertilisers),
                ],
              ),
              FormSection(
                title: l10n.sprayPlots,
                trailing: editing || _plotIds.isEmpty ? null : _choosePlotsButton(l10n),
                children: [
                  FieldCheck(
                    error: _plotIds.isEmpty ? l10n.sprayPlotsRequired : null,
                    child: editing || _plotIds.isNotEmpty ? null : _choosePlotsButton(l10n),
                  ),
                  if (_plotIds.isNotEmpty)
                    Card(
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final id in _plotIds) _plotRow(id, amount, l10n, theme, locale),
                          ],
                        ),
                      ),
                    ),
                  if (_plotIds.length > 1)
                    Text(
                      '${l10n.fertAmountTotal}: ${kg(total, locale)}',
                      style: theme.textTheme.titleSmall,
                    ),
                ],
              ),
              FormSection(
                title: l10n.formWhenWho,
                children: [
                  FieldRow(
                    minWidth: 200,
                    children: [
                      PickField(
                        label: l10n.fertDate,
                        value: fullDayText(l10n, _day, locale),
                        // The day of a finished task was chosen with the task.
                        onTap: widget.draft != null
                            ? null
                            : () async {
                                final picked = await pickDate(
                                  context: context,
                                  initialDate: _day,
                                  firstDate: DateTime(_day.year - 2),
                                  lastDate: DateTime(_today().year, 12, 31),
                                  locale: Locale(locale.split('-').first),
                                );
                                if (picked != null) {
                                  _edit(() {
                                    final seasonFollows = _season == seasonOf(_day);
                                    _day = DateTime.utc(picked.year, picked.month, picked.day);
                                    if (seasonFollows) _season = seasonOf(_day);
                                  });
                                }
                              },
                      ),
                      DropdownButtonFormField<int>(
                        // Built anew when the season follows the day.
                        key: ValueKey(_season),
                        initialValue: _season,
                        isExpanded: true,
                        decoration: InputDecoration(labelText: l10n.fertSeasonLabel),
                        items: [
                          for (final y in {for (var y = now + 1; y >= now - 3; y--) y, _season})
                            DropdownMenuItem(value: y, child: Text('$y')),
                        ],
                        onChanged: (v) => _edit(() => _season = v ?? _season),
                      ),
                    ],
                  ),
                  if (_applicators.isNotEmpty)
                    DropdownButtonFormField<String>(
                      initialValue: _applicators.any((a) => a.id == _applicatorId)
                          ? _applicatorId
                          : null,
                      isExpanded: true,
                      decoration: InputDecoration(labelText: l10n.fertApplicator),
                      items: [
                        for (final a in _applicators)
                          DropdownMenuItem(value: a.id, child: Text(a.name)),
                      ],
                      onChanged: (v) => _edit(() => _applicatorId = v),
                    ),
                ],
              ),
              MoreDetails(
                filled: _notes.text.isNotEmpty,
                children: [
                  TextFormField(
                    controller: _notes,
                    minLines: 1,
                    maxLines: 4,
                    decoration: InputDecoration(labelText: l10n.sprayNotes),
                  ),
                ],
              ),
              SaveAtEnd(label: l10n.save, onPressed: save),
            ],
          ),
        ),
      ),
    );
  }

  Widget _choosePlotsButton(AppLocalizations l10n) => AddPartButton(
    icon: Icons.checklist,
    label: l10n.sprayPlotsChoose,
    onPressed: _choosePlots,
    empty: _plotIds.isEmpty,
  );

  /// The amount for the plot next to its area, which may be only a part of it.
  Widget _plotRow(String id, double amount, AppLocalizations l10n, ThemeData theme, String locale) {
    final name = _plotById[id]?.name ?? l10n.sprayUnknown;
    return Padding(
      key: ValueKey('plot-$id'),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name),
                Text(kg(amount * _areaOf(id) / 10000, locale), style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: MediaQuery.textScalerOf(context).scale(120).clamp(120, 170),
            child: TextFormField(
              controller: _areas.putIfAbsent(id, TextEditingController.new),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: l10n.fertAreaHa,
                // The whole plot's area shows until another one is entered.
                floatingLabelBehavior: FloatingLabelBehavior.always,
                hintText: plainNumber(_plotArea(id) / 10000, digits: 4),
                suffixText: 'ha',
                errorMaxLines: 5,
              ),
              // An unreadable area must not silently count as the whole plot.
              validator: (v) => (v ?? '').trim().isEmpty || (Units.parse(v!) ?? 0) > 0
                  ? null
                  : l10n.fertAreaInvalid,
            ),
          ),
          if (widget.record == null)
            IconButton(
              tooltip: l10n.fertPlotRemove(name),
              icon: const Icon(Icons.close),
              onPressed: () => _edit(() => _plotIds.remove(id)),
            )
          else
            const SizedBox(width: 8),
        ],
      ),
    );
  }
}
