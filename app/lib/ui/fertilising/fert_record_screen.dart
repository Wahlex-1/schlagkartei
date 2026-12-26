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
import '../products/product_texts.dart';
import '../stock/material_need_view.dart';
import '../tasks/done_task_save.dart';
import '../tasks/record_flow.dart';
import '../tasks/record_tick.dart';
import '../tasks/task_texts.dart';
import '../widgets/app_page.dart';
import '../widgets/discard_guard.dart';
import '../widgets/readable.dart';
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
    final form = _RecordForm(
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
    return draft == null ? form : DiscardGuard(dirty: true, child: form);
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
      setState(() {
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
    if (!_form.currentState!.validate() ||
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
      const SizedBox(height: 16),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: FertiliserField(
              key: ObjectKey(m),
              options: fertilisers,
              value: m.product?.id,
              onChanged: (p) => setState(() => m.product = p),
            ),
          ),
          IconButton(
            tooltip: l10n.fertMoreRemove,
            icon: const Icon(Icons.close),
            onPressed: () => setState(() {
              _more.remove(m);
              m.amount.dispose();
            }),
          ),
        ],
      ),
      if (m.product != null &&
          [_productId, for (final x in _more.take(i)) x.product?.id].contains(m.product!.id))
        Text(l10n.fertTwice, style: TextStyle(color: theme.colorScheme.error)),
      const SizedBox(height: 12),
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
    TextButton.icon(
      icon: const Icon(Icons.add),
      label: Text(l10n.fertMore),
      onPressed: () => setState(() => _more.add(_MoreFertiliser())),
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

    return Scaffold(
      appBar: PageBar(
        title: Text(editing ? l10n.fertRecordEdit : l10n.fertRecordAdd),
        actions: [
          if (editing)
            IconButton(
              tooltip: l10n.fertRecordDelete,
              icon: const Icon(Icons.delete_outline),
              onPressed: _busy ? null : _delete,
            ),
          SaveAction(label: l10n.save, onPressed: _busy ? null : _save),
        ],
      ),
      body: Form(
        key: _form,
        onChanged: () => setState(() {}),
        child: ListView(
          padding: Readable.padding(context, const EdgeInsets.all(16)),
          children: [
            if (editing)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(l10n.fertRecordEditHint, style: theme.textTheme.bodySmall),
              ),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                OutlinedButton.icon(
                  icon: const Icon(Icons.event),
                  label: Text('${l10n.fertDate}: ${formatDate(_day, locale)}'),
                  // The day of a finished task was chosen with the task.
                  onPressed: widget.draft != null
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
                            setState(() {
                              final seasonFollows = _season == seasonOf(_day);
                              _day = DateTime.utc(picked.year, picked.month, picked.day);
                              if (seasonFollows) _season = seasonOf(_day);
                            });
                          }
                        },
                ),
                DropdownButton<int>(
                  value: _season,
                  items: [
                    for (final y in {for (var y = now + 1; y >= now - 3; y--) y, _season})
                      DropdownMenuItem(value: y, child: Text(l10n.fertSeasonShort(y))),
                  ],
                  onChanged: (v) => setState(() => _season = v ?? _season),
                ),
              ],
            ),
            const SizedBox(height: 16),
            FertiliserField(
              options: fertilisers,
              value: _productId,
              onChanged: (p) => setState(() => _chosen = p),
            ),
            if (product != null &&
                product.fromKg(1) == null &&
                (ref.watch(farmModulesProvider).value ?? FarmModules.defaults).stock &&
                (ref.watch(serverFeaturesProvider).value?.contains(ServerFeature.materialCosts) ??
                    false))
              Text(
                unconvertibleText(l10n, product),
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
              ),
            if (fertilisers.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(l10n.fertNoFertilisers, style: theme.textTheme.bodySmall),
              ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: l10n.fertAmountPerHa, suffixText: 'kg/ha'),
              validator: (v) {
                final x = Units.parse(v ?? '');
                return x == null || x < 0 ? l10n.fertAmountRequired : null;
              },
            ),
            if (widget.draft != null) ..._moreFertilisers(l10n, theme, fertilisers),
            const SizedBox(height: 16),
            Row(
              children: [
                Text(l10n.sprayPlots, style: theme.textTheme.titleMedium),
                const Spacer(),
                if (!editing)
                  TextButton.icon(
                    icon: const Icon(Icons.checklist),
                    label: Text(l10n.sprayPlotsChoose),
                    onPressed: _choosePlots,
                  ),
              ],
            ),
            if (_plotIds.isEmpty && _submitted)
              Text(l10n.sprayPlotsRequired, style: TextStyle(color: theme.colorScheme.error)),
            for (final id in _plotIds)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${_plotById[id]?.name ?? l10n.sprayUnknown}\n'
                        '${kg(amount * _areaOf(id) / 10000, locale)}',
                      ),
                    ),
                    SizedBox(
                      width: 120,
                      child: TextFormField(
                        controller: _areas.putIfAbsent(id, TextEditingController.new),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(
                          isDense: true,
                          labelText: l10n.fertAreaHa,
                          hintText: plainNumber(_plotArea(id) / 10000, digits: 4),
                          suffixText: 'ha',
                        ),
                      ),
                    ),
                    if (!editing)
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(() => _plotIds.remove(id)),
                      ),
                  ],
                ),
              ),
            if (_plotIds.length > 1)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  '${l10n.fertAmountTotal}: ${kg(total, locale)}',
                  style: theme.textTheme.titleSmall,
                ),
              ),
            if (_applicators.isNotEmpty) ...[
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _applicators.any((a) => a.id == _applicatorId) ? _applicatorId : null,
                decoration: InputDecoration(labelText: l10n.fertApplicator),
                items: [
                  for (final a in _applicators) DropdownMenuItem(value: a.id, child: Text(a.name)),
                ],
                onChanged: (v) => setState(() => _applicatorId = v),
              ),
            ],
            const SizedBox(height: 12),
            TextFormField(
              controller: _notes,
              maxLines: 3,
              decoration: InputDecoration(labelText: l10n.sprayNotes),
            ),
          ],
        ),
      ),
    );
  }
}
