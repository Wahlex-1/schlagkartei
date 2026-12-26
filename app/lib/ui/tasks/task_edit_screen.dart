import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../assistant/prefill.dart';
import '../../auth/auth_controller.dart';
import '../../core/units.dart';
import '../../farm/farm_type.dart';
import '../../farm/modules.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../../sync/server_features.dart';
import '../../tasks/done_task.dart';
import '../../tasks/task.dart';
import '../../work/work_master.dart';
import '../../work/work_session_repository.dart';
import '../messages.dart';
import '../plots/plot_groups_screen.dart';
import '../plots/plot_picker_dialog.dart';
import '../plots/plots_screen.dart';
import '../products/product_texts.dart';
import '../spray/spray_texts.dart';
import '../widgets/app_page.dart';
import '../widgets/discard_guard.dart';
import '../widgets/form_blocks.dart';
import '../work/work_session_texts.dart';
import '../work/work_type_menu.dart';
import 'done_fields.dart';
import 'done_task_save.dart';
import 'task_texts.dart';

/// Plans or changes a task; `admin`, online (rule 4, ADR-032).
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
    final ready = tasks.hasValue && types.hasValue && plots.hasValue && people.hasValue;
    final task = tasks.value?.where((t) => t.id == taskId).firstOrNull;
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
  ].join(';');

  @override
  void initState() {
    super.initState();
    _initial;
    _title.addListener(_changed);
    _notes.addListener(_changed);
  }

  void _changed() => setState(() {});

  bool get _fromPlan => widget.task?.sprayPlanId != null || widget.task?.fertiliserPlanId != null;

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    _doneInput.dispose();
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
    if (showFirstError({
          _typeField: type == null,
          _plotsField: _plotIds.isEmpty,
          _timeField: _doneInput.problem(l10n) != null,
        }) ||
        type == null) {
      return;
    }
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
    if (showFirstError({_typeField: workTypeId == null, _plotsField: _plotIds.isEmpty}) ||
        workTypeId == null) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    final services = ref.read(servicesProvider);
    if (services == null) return;
    final body = TaskInfo(
      id: widget.task?.id ?? '',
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
    ).toJson();
    setState(() => _busy = true);
    try {
      final saved = widget.task == null
          ? await services.taskAdmin.create(body)
          : await services.taskAdmin.update(widget.task!.id, widget.task!.version, body);
      await refreshTasks(services);
      final workId = widget.task == null ? widget.prefill?.workSessionId : null;
      final booked = workId != null && await bookWorkToTask(ref, workId, saved.id);
      if (!mounted) return;
      showSnack(context, booked ? l10n.workBookedToTask : l10n.taskSaved);
      context.pushReplacement('/tasks/${saved.id}');
    } on Object catch (e) {
      if (mounted) showSnack(context, errorText(l10n, e));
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
    final typeMenu = WorkTypeMenu(context, types, (t) => t.id);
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

    return DiscardGuard(
      dirty: !_busy && _fingerprint() != _initial,
      child: Scaffold(
        appBar: PageBar(
          title: Text(widget.task == null ? l10n.taskAdd : l10n.taskEdit),
          actions: [
            SaveAction(
              label: done && hasRecord ? l10n.taskDoneNext : l10n.save,
              onPressed: _busy
                  ? null
                  : done
                  ? _saveDone
                  : _save,
            ),
          ],
        ),
        body: FormBody(
          children: [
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
                DropdownButtonFormField<String>(
                  key: _typeField,
                  isExpanded: true,
                  initialValue: types.any((t) => t.id == _workTypeId) ? _workTypeId : null,
                  decoration: InputDecoration(
                    labelText: l10n.workType,
                    errorText: _submitted && _workTypeId == null ? l10n.workTypeRequired : null,
                  ),
                  items: typeMenu.items,
                  selectedItemBuilder: (_) => typeMenu.selected,
                  onChanged: _fromPlan ? null : (v) => setState(() => _workTypeId = v),
                ),
                if (done && hasRecord)
                  FieldNote(
                    chosen!.plantProtection ? l10n.taskDoneNextSpray : l10n.taskDoneNextFertiliser,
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
                ],
              ),
            ],
            MoreFields(
              contents: done ? l10n.taskMoreContentsDone : l10n.taskMoreContents,
              hasValue:
                  _title.text.isNotEmpty ||
                  _notes.text.isNotEmpty ||
                  _priority != TaskPriority.normal,
              children: [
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
          ],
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
