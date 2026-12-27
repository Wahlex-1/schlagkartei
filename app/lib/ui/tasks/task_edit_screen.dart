import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../assistant/prefill.dart';
import '../../auth/auth_controller.dart';
import '../../core/ids.dart';
import '../../core/units.dart';
import '../../farm/farm_type.dart';
import '../../farm/modules.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../../products/product.dart';
import '../../sync/server_features.dart';
import '../../tasks/done_task.dart';
import '../../tasks/task.dart';
import '../../tasks/task_record.dart';
import '../../work/work_master.dart';
import '../../work/work_session_repository.dart';
import '../messages.dart';
import '../plots/plot_groups_screen.dart';
import '../plots/plot_picker_dialog.dart';
import '../plots/plots_screen.dart';
import '../products/product_texts.dart';
import '../products/products_screen.dart';
import '../spray/spray_texts.dart';
import '../widgets/app_page.dart';
import '../widgets/discard_guard.dart';
import '../widgets/form_parts.dart';
import '../widgets/select_field.dart';
import '../widgets/sheet.dart';
import '../work/work_session_texts.dart';
import '../work/work_type_options.dart';
import 'done_fields.dart';
import 'done_task_save.dart';
import 'material_task.dart';
import 'spray_materials_fields.dart';
import 'task_materials_input.dart';
import 'task_materials_section.dart';
import 'task_texts.dart';

/// Plans or changes a task: `admin` online (rule 4, ADR-032). Staff only create them, on
/// the device (ADR-126).
class TaskEditScreen extends ConsumerWidget {
  const TaskEditScreen({this.taskId, this.prefill, super.key});

  final String? taskId;

  /// A suggestion of the assistant for a new task (ADR-095).
  final TaskPrefill? prefill;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tasks = ref.watch(tasksProvider);
    final types = ref.watch(workTypesProvider);
    final plots = ref.watch(plotsProvider);
    final people = ref.watch(crewCandidatesProvider);
    final task = tasks.value?.where((t) => t.id == taskId).firstOrNull;
    // Names and units of the products it has; without them the copies in the task do.
    final products = ref.watch(productsProvider);
    final ready =
        tasks.hasValue &&
        types.hasValue &&
        plots.hasValue &&
        people.hasValue &&
        ((task?.materials.isEmpty ?? true) || !products.isLoading);
    if (!ready || (taskId != null && task == null)) {
      final error = tasks.error ?? types.error ?? plots.error ?? people.error;
      return Scaffold(
        appBar: PageBar(title: Text(taskId == null ? l10n.taskAdd : l10n.taskEdit)),
        body: Center(
          child: error != null
              ? Text(errorText(l10n, error))
              : ready
              ? Text(l10n.tasksEmpty)
              : const CircularProgressIndicator(),
        ),
      );
    }
    return _TaskForm(
      task: task,
      types: types.value!,
      plots: plots.value!,
      people: people.value!,
      prefill: task == null ? prefill : null,
    );
  }
}

class _TaskForm extends ConsumerStatefulWidget {
  const _TaskForm({
    required this.task,
    required this.types,
    required this.plots,
    required this.people,
    this.prefill,
  });

  final TaskInfo? task;
  final List<WorkTypeInfo> types;
  final List<PlotInfo> plots;
  final List<CrewMember> people;
  final TaskPrefill? prefill;

  @override
  ConsumerState<_TaskForm> createState() => _TaskFormState();
}

class _TaskFormState extends ConsumerState<_TaskForm> {
  late final _title = TextEditingController(
    text: widget.task?.title ?? widget.prefill?.title ?? '',
  );
  late final _notes = TextEditingController(
    text: widget.task?.notes ?? widget.prefill?.notes ?? '',
  );
  late String? _workTypeId =
      widget.task?.workTypeId ??
      widget.types
          .where(
            (t) =>
                t.id == widget.prefill?.workTypeId ||
                (t.key != null && t.key == widget.prefill?.workTypeKey),
          )
          .firstOrNull
          ?.id;
  late final _plotIds = <String>[
    ...?widget.task?.plotIds,
    if (widget.task == null)
      for (final id in widget.prefill?.plotIds ?? const <String>[])
        if (widget.plots.any((p) => p.id == id)) id,
  ];
  late DateTime? _due = widget.task?.dueDate ?? widget.prefill?.due;
  late var _priority = widget.task?.priority ?? widget.prefill?.priority ?? TaskPriority.normal;
  late final _assigned = <String>{
    ...?widget.task?.assignedUserIds,
    if (widget.task == null)
      for (final id in widget.prefill?.assignedIds ?? const <String>[])
        if (widget.people.any((p) => p.id == id)) id,
  };
  var _submitted = false;
  var _busy = false;

  // Where saving goes when one of them is missing or wrong.
  final _typeField = GlobalKey();
  final _plotsField = GlobalKey();
  final _timeField = GlobalKey();

  /// Created as already done (ADR-112).
  late var _done = widget.task == null && (widget.prefill?.done ?? false);
  late final _doneInput = DoneInput(me: ref.read(servicesProvider)?.session.user.id ?? '');

  /// Only for new tasks, and not when finishing work that is booked already
  /// (ADR-106); an older server does not know the request.
  bool get _canBeDone =>
      widget.task == null &&
      widget.prefill?.workSessionId == null &&
      (ref.watch(serverFeaturesProvider).value?.contains(ServerFeature.doneTasks) ?? false);

  /// The kinds of work that need their record of the module (docs/SPEC.md §8).
  bool _needsRecord(WorkTypeInfo? type, FarmModules modules) =>
      type != null &&
      (type.plantProtection && modules.spray || type.fertilising && modules.fertilising);

  /// Vineyards, arable land or both: limits work types and plots (ADR-086).
  /// Not stored; an existing task shows the branch of its plots.
  late FarmType _branch = taskBranch([
    for (final p in widget.plots)
      if (_plotIds.contains(p.id)) p.kind,
  ], widget.types.where((t) => t.id == _workTypeId).firstOrNull);

  void _setBranch(FarmType branch) => setState(() {
    _branch = branch;
    final kinds = {for (final p in widget.plots) p.id: p.kind};
    _plotIds.removeWhere((id) => kinds[id] != null && !branch.allows(kinds[id]!));
    final type = widget.types.where((t) => t.id == _workTypeId).firstOrNull;
    if (type != null && !branch.showsWorkType(type)) _workTypeId = null;
  });

  /// What the form holds when opened, prefill included; leaving asks only
  /// once the person has changed something of it.
  late final String _initial = _fingerprint();

  String _fingerprint() => [
    _title.text.trim(),
    _notes.text.trim(),
    _workTypeId,
    _plotIds.join(','),
    _due,
    _priority,
    ([..._assigned]..sort()).join(','),
    _done,
    _doneInput.fingerprint,
    _materials.fingerprint,
    _draft,
  ].join(';');

  @override
  void initState() {
    super.initState();
    _initial;
    _title.addListener(_changed);
    _notes.addListener(_changed);
    _materials.addListener(_changed);
  }

  void _changed() => setState(() {});

  bool get _fromPlan =>
      !_withMaterials(ref.watch(serverFeaturesProvider).value) &&
      (widget.task?.sprayPlanId != null || widget.task?.fertiliserPlanId != null);

  /// An older server keeps the products in plans, which decide about their tasks.
  static bool _withMaterials(Set<String>? features) =>
      features?.contains(ServerFeature.taskMaterials) ?? false;

  final _form = GlobalKey<FormState>();

  /// Products and treatment (ADR-124).
  late final _materials = TaskMaterialsInput(
    task: widget.task,
    kind: materialKindOf(_typeOf(widget.task?.workTypeId)),
    products: {for (final p in ref.read(productsProvider).value ?? const <ProductInfo>[]) p.id: p},
  );

  /// Not released yet: only `admin` sees it.
  late var _draft = !(widget.task?.released ?? true);

  WorkTypeInfo? _typeOf(String? id) => widget.types.where((t) => t.id == id).firstOrNull;

  /// The day the checks are about.
  DateTime _day({required bool done}) => done ? _doneInput.day : _due ?? berlinToday();

  List<PlotInfo> get _plots {
    final byId = {for (final p in widget.plots) p.id: p};
    return [for (final id in _plotIds) ?byId[id]];
  }

  MaterialsContext _fields({required bool done}) => MaterialsContext(
    input: _materials,
    plots: _plots,
    allPlots: widget.plots,
    day: _day(done: done),
    onlyKind: _branch.onlyKind,
    task: widget.task,
    onChanged: setState,
  );

  /// Products only go with the kind of work they were entered for.
  Future<void> _setType(String? id) async {
    final l10n = AppLocalizations.of(context);
    if (_materials.lines.isNotEmpty && materialKindOf(_typeOf(id)) != _materials.kind) {
      final names = [for (final l in _materials.lines) ?l.product?.name].join(', ');
      final drop = await showDialog<bool>(
        context: context,
        builder: (context) => AppAlert(
          destructive: true,
          title: Text(l10n.materialsDropTitle),
          content: Text(l10n.materialsDropBody(names)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.materialsDrop),
            ),
          ],
        ),
      );
      if (!mounted) return;
      if (!(drop ?? false)) {
        // The field shows the new choice already.
        if (_typeField.currentState case final FormFieldState<String> field) {
          field.didChange(_workTypeId);
        }
        return;
      }
      _materials.clearLines();
    }
    setState(() => _workTypeId = id);
  }

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    _doneInput.dispose();
    _materials.dispose();
    super.dispose();
  }

  Future<void> _pickPlots() async {
    final chosen = await showPlotPicker(
      context,
      plots: [
        for (final p in widget.plots)
          if (_branch.allows(p.kind) || _plotIds.contains(p.id)) p,
      ],
      selected: _plotIds,
      groups: ref.read(allPlotGroupsProvider),
      fertiliserAreas:
          widget.types.where((t) => t.id == _workTypeId).firstOrNull?.fertilising ?? false,
    );
    if (chosen == null) return;
    setState(() {
      _plotIds
        ..clear()
        ..addAll(chosen);
    });
  }

  /// Stores the finished task: ordinary work at once, plant protection and
  /// fertilising through the form of their record, which saves all of it.
  Future<void> _saveDone() async {
    setState(() => _submitted = true);
    final type = widget.types.where((t) => t.id == _workTypeId).firstOrNull;
    final l10n = AppLocalizations.of(context);
    if (showFirstError(context, {
          _typeField: type == null,
          _plotsField: _plotIds.isEmpty,
          _timeField: _doneInput.problem(l10n) != null,
        }) ||
        !checkForm(context, _form) ||
        type == null) {
      return;
    }
    final withMaterials =
        materialKindOf(type) != null && _withMaterials(ref.read(serverFeaturesProvider).value);
    final modules = ref.read(farmModulesProvider).value ?? FarmModules.defaults;
    String? text(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
    final draft = DoneTaskDraft(
      sender: _doneInput.sender,
      workTypeId: type.id,
      plotIds: [..._plotIds],
      day: _doneInput.day,
      crewIds: _doneInput.crew,
      helpers: _doneInput.helpers,
      title: text(_title),
      notes: text(_notes),
      machineId: _doneInput.machineId,
      implementId: _doneInput.implementId,
      time: _doneInput.time,
      materials: withMaterials ? _materials.materials : const [],
      treatment: withMaterials && type.plantProtection
          ? _materials.treatment(_plots, _day(done: true), withStage: false)
          : null,
    );
    setState(() => _busy = true);
    try {
      final id = _needsRecord(type, modules)
          ? await context.push<String>(
              type.plantProtection ? '/spray-applications/new' : '/fertilising/records/new',
              extra: draft,
            )
          : await saveDoneTask(
              context,
              ref,
              draft,
              plots: [
                for (final id in _plotIds) ?widget.plots.where((p) => p.id == id).firstOrNull,
              ],
            );
      if (id != null && mounted) context.pushReplacement('/tasks/$id');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    setState(() => _submitted = true);
    final workTypeId = _workTypeId;
    if (showFirstError(context, {_typeField: workTypeId == null, _plotsField: _plotIds.isEmpty}) ||
        !checkForm(context, _form) ||
        workTypeId == null) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    final services = ref.read(servicesProvider);
    if (services == null) return;
    // Products belong to these two kinds of work only; nothing hidden is sent along.
    final kind = materialKindOf(_typeOf(workTypeId));
    final entered = TaskInfo(
      id: widget.task?.id ?? newId(),
      title: _title.text.trim().isEmpty ? null : _title.text.trim(),
      workTypeId: workTypeId,
      plotIds: _plotIds,
      dueDate: _due,
      priority: _priority,
      assignedUserIds: [
        for (final p in widget.people)
          if (_assigned.contains(p.id)) p.id,
      ],
      notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      active: true,
      version: widget.task?.version ?? 1,
      materials: kind == null ? const [] : _materials.materials,
      treatment: kind == RecordKind.spray ? _materials.treatment(_plots, _day(done: false)) : null,
      released: !_draft,
    );
    final body = entered.toJson(
      withMaterials: _withMaterials(ref.read(serverFeaturesProvider).value),
    );
    setState(() => _busy = true);
    try {
      final String id;
      if (services.session.isAdmin) {
        id = switch (widget.task) {
          final task? => await services.taskAdmin.update(task.id, task.version, body),
          null => await services.taskAdmin.create(body),
        }.id;
        await refreshTasks(services);
      } else {
        await services.tasks.create(entered, userId: services.session.user.id);
        id = entered.id;
      }
      final workId = widget.task == null ? widget.prefill?.workSessionId : null;
      final booked = workId != null && await bookWorkToTask(ref, workId, id);
      if (!mounted) return;
      showSnack(context, booked ? l10n.workBookedToTask : l10n.taskSaved);
      context.pushReplacement('/tasks/$id');
    } on Object catch (e) {
      if (mounted) showSnack(context, taskSaveErrorText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);
    final farm = ref.watch(farmTypeProvider).value ?? FarmType.all;
    final types = [
      for (final t in farm.pickable(widget.types, keep: _workTypeId))
        if (t.id == _workTypeId || _branch.showsWorkType(t)) t,
    ];
    final canBeDone = _canBeDone;
    final done = canBeDone && _done;
    final chosen = widget.types.where((t) => t.id == _workTypeId).firstOrNull;
    final hasRecord = _needsRecord(
      chosen,
      ref.watch(farmModulesProvider).value ?? FarmModules.defaults,
    );
    final doneChoice = canBeDone
        ? SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: false, label: Text(l10n.taskPlanned)),
              ButtonSegment(value: true, label: Text(l10n.taskDoneSwitch)),
            ],
            selected: {_done},
            onSelectionChanged: (v) => setState(() => _done = v.single),
          )
        : null;

    final withMaterials = _withMaterials(ref.watch(serverFeaturesProvider).value);
    final materialKind = withMaterials && hasRecord ? materialKindOf(chosen) : null;
    final fields = _fields(done: done);
    final spraying = materialKind == RecordKind.spray;
    final begun =
        (ref.watch(taskProgressProvider)[widget.task?.id]?.status ?? TaskStatus.open) !=
        TaskStatus.open;
    final isAdmin = ref.watch(servicesProvider)?.session.isAdmin ?? false;
    final showDraft = isAdmin && withMaterials && !done && (_draft || !begun);

    final saveLabel = done && hasRecord ? l10n.taskDoneNext : l10n.save;
    final save = _busy ? null : (done ? _saveDone : _save);

    return DiscardGuard(
      dirty: !_busy && _fingerprint() != _initial,
      child: Scaffold(
        appBar: PageBar(
          title: Text(widget.task == null ? l10n.taskAdd : l10n.taskEdit),
          actions: [SaveAction(label: saveLabel, onPressed: save)],
        ),
        body: Form(
          key: _form,
          autovalidateMode: _submitted ? AutovalidateMode.always : AutovalidateMode.disabled,
          onChanged: _changed,
          child: FormBody(
            children: [
              if (!isAdmin)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: FieldNote(l10n.taskProvisionalFormHint),
                ),
              if (_fromPlan)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: FieldNote(l10n.taskFromPlanHint),
                ),
              FormSection(
                title: l10n.formWhatWhere,
                children: [
                  // Only a farm with both branches chooses (ADR-061, ADR-086);
                  // it narrows the two fields below.
                  if (farm.both && !_fromPlan)
                    Semantics(
                      label: l10n.taskBranch,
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
                  SelectField<String>(
                    key: _typeField,
                    label: l10n.workType,
                    value: _workTypeId,
                    valueText: chosen?.nameIn(Localizations.localeOf(context).languageCode),
                    error: _submitted && _workTypeId == null ? l10n.workTypeRequired : null,
                    options: workTypeOptions(context, types),
                    onChanged: _fromPlan ? null : _setType,
                  ),
                  if (done && hasRecord)
                    FieldNote(
                      chosen!.plantProtection
                          ? l10n.taskDoneNextSpray
                          : l10n.taskDoneNextFertiliser,
                    ),
                  PickField(
                    key: _plotsField,
                    label: l10n.sprayPlots,
                    value: _plotIds.isEmpty ? null : _plotsText(l10n, locale),
                    icon: Icons.checklist,
                    error: _submitted && _plotIds.isEmpty ? l10n.sprayPlotsRequired : null,
                    onTap: _fromPlan ? null : _pickPlots,
                  ),
                ],
              ),
              if (materialKind != null) TaskMaterialsSection(kind: materialKind, fields: fields),
              if (done)
                DoneFields(
                  leading: doneChoice,
                  timeKey: _timeField,
                  input: _doneInput,
                  people: widget.people,
                  plotCount: _plotIds.length,
                  hasRecord: hasRecord,
                  onChanged: _changed,
                )
              else ...[
                FormSection(
                  title: l10n.formWhen,
                  children: [
                    ?doneChoice,
                    DateField(
                      label: l10n.taskDueDay,
                      value: _due,
                      first: DateTime(berlinToday().year - 1),
                      last: DateTime(berlinToday().year + 2, 12, 31),
                      onChanged: _fromPlan ? null : (d) => setState(() => _due = d),
                      onClear: () => setState(() => _due = null),
                    ),
                  ],
                ),
                FormSection(
                  title: l10n.formWho,
                  hint: l10n.taskAssignedHint,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        for (final p in widget.people)
                          FilterChip(
                            label: Text(p.name),
                            selected: _assigned.contains(p.id),
                            onSelected: (v) =>
                                setState(() => v ? _assigned.add(p.id) : _assigned.remove(p.id)),
                          ),
                      ],
                    ),
                    if (showDraft)
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: Text(l10n.taskDraft),
                        subtitle: Text(l10n.taskDraftHint),
                        value: _draft,
                        onChanged: (v) => setState(() => _draft = v),
                      ),
                  ],
                ),
              ],
              MoreFields(
                contents: [
                  if (done) l10n.taskMoreContentsDone else l10n.taskMoreContents,
                  if (spraying) done ? l10n.taskMoreShare : l10n.taskMoreShareStage,
                ].join(', '),
                hasValue:
                    (spraying &&
                        (_materials.share.text.trim() != '100' ||
                            (!done && _materials.bbch.text.isNotEmpty))) ||
                    _title.text.isNotEmpty ||
                    _notes.text.isNotEmpty ||
                    _priority != TaskPriority.normal,
                children: [
                  if (spraying) ...sprayMoreFields(context, fields, stage: !done),
                  TextField(
                    controller: _title,
                    decoration: InputDecoration(
                      labelText: l10n.taskTitleLabel,
                      helperText: l10n.taskTitleHint,
                    ),
                    maxLength: 200,
                    buildCounter: counterNearLimit,
                  ),
                  if (!done)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(l10n.taskPriority, style: theme.textTheme.titleSmall),
                        const SizedBox(height: 6),
                        SegmentedButton<TaskPriority>(
                          showSelectedIcon: false,
                          segments: [
                            for (final p in TaskPriority.values)
                              ButtonSegment(value: p, label: Text(taskPriorityText(l10n, p))),
                          ],
                          selected: {_priority},
                          onSelectionChanged: (v) => setState(() => _priority = v.single),
                        ),
                      ],
                    ),
                  TextField(
                    controller: _notes,
                    decoration: InputDecoration(labelText: l10n.sprayNotes),
                    minLines: 1,
                    maxLines: 4,
                  ),
                ],
              ),
              SaveAtEnd(label: saveLabel, onPressed: save),
            ],
          ),
        ),
      ),
    );
  }

  /// "3 plots · 1,51 ha", then their names.
  String _plotsText(AppLocalizations l10n, String locale) {
    final byId = {for (final p in widget.plots) p.id: p};
    final area = _plotIds.fold(
      0.0,
      (sum, id) => sum + (byId[id] == null ? 0 : plotAreaM2(byId[id]!)),
    );
    return '${l10n.plotPickSummary(_plotIds.length, Units.area(area, locale))}\n'
        '${[for (final id in _plotIds) byId[id]?.name ?? l10n.sprayUnknown].join(', ')}';
  }
}
