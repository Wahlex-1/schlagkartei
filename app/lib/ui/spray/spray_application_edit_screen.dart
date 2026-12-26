import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/auth_controller.dart';
import '../../core/time.dart';
import '../../core/units.dart';
import '../../farm/farm_type.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../../products/product.dart';
import '../../spray/plan_checks.dart';
import '../../spray/spray_application.dart';
import '../../spray/spray_plan.dart';
import '../../spray/treatment_choice.dart';
import '../../spray/use_rules.dart';
import '../../stock/stock.dart';
import '../../sync/server_features.dart';
import '../../tasks/done_task.dart';
import '../../tasks/task.dart';
import '../../tasks/task_record.dart';
import '../messages.dart';
import '../plots/plot_groups_screen.dart';
import '../plots/plot_picker_dialog.dart';
import '../plots/plots_screen.dart';
import '../plots/purpose_texts.dart';
import '../products/product_texts.dart';
import '../products/products_screen.dart';
import '../stock/material_need_view.dart';
import '../stock/stock_section.dart';
import '../tasks/done_task_save.dart';
import '../tasks/record_flow.dart';
import '../tasks/record_tick.dart';
import '../tasks/task_texts.dart';
import '../widgets/app_page.dart';
import '../widgets/discard_guard.dart';
import '../widgets/readable.dart';
import '../widgets/sheet.dart';
import '../work/work_session_texts.dart';
import 'application_crop_choice.dart';
import 'application_texts.dart';
import 'bbch_field.dart';
import 'spray_form_loading.dart';
import 'spray_plan_edit_screen.dart';
import 'spray_texts.dart';
import 'treatment_choice_view.dart';
import 'use_rules_view.dart';

/// Records a plant protection application, prefilled from [planId] if given
/// (docs/SPEC.md §8, ADR-028). Writes locally on mobile (rule 1).
class SprayApplicationEditScreen extends ConsumerWidget {
  const SprayApplicationEditScreen({this.planId, this.taskId, this.plotIds, this.draft, super.key});

  final String? planId;

  /// The task this record belongs to (ADR-112, ADR-114); its plots without one and
  /// what recorded work tells are filled in.
  final String? taskId;

  /// Plots to tick; else all of the plan or task without a record.
  final List<String>? plotIds;

  /// A finished task to store together with the application (ADR-112).
  final DoneTaskDraft? draft;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final plans = ref.watch(sprayPlansProvider);
    final plots = ref.watch(plotsProvider);
    final products = ref.watch(productsProvider);
    final applications = ref.watch(sprayApplicationsProvider);
    final tasks = taskId == null ? null : ref.watch(tasksProvider);
    // The task of the plan is ticked with the record (ADR-114).
    if (planId != null || taskId != null) ref.watch(taskRecordsProvider);
    final sessions = tasks == null ? null : ref.watch(workSessionsProvider);
    final applicators = draft == null && tasks == null ? null : ref.watch(applicatorsProvider);
    final ready =
        plans.hasValue &&
        plots.hasValue &&
        products.hasValue &&
        applications.hasValue &&
        (tasks?.hasValue ?? true) &&
        (draft == null || (applicators?.hasValue ?? true)) &&
        // Only a help for filling in.
        !(draft == null && (applicators?.isLoading ?? false)) &&
        !(sessions?.isLoading ?? false);
    final plan = plans.value?.where((p) => p.id == planId).firstOrNull;
    final error = plans.error ?? plots.error ?? products.error ?? applications.error;

    if (!ready || (planId != null && plan == null)) {
      return SprayFormLoading(title: l10n.applAdd, ready: ready, error: error);
    }
    final task = tasks?.value?.where((t) => t.id == taskId).firstOrNull;
    final recorded = {
      if (plan != null) ...recordedPlots(applications.value!, plan.id),
      if (task != null) ...TaskRecords.spray(task, applications.value!).recorded,
    };
    final progress = task == null ? null : ref.read(taskProgressProvider)[task.id];
    final wanted = [
      for (final id in plotIds ?? plan?.plotIds ?? task?.plotIds ?? const <String>[])
        if (!recorded.contains(id) &&
            !((task?.needsRecord ?? false) && progress?.plots[id] == PlotProgress.done))
          id,
    ];
    final work = task == null ? null : taskWork(task.id, sessions?.value ?? const [], wanted);
    final me = ref.read(servicesProvider)?.session;
    final crew = draft?.crewIds ?? work?.crewIds ?? const <String>[];
    final form = _ApplicationForm(
      plan: plan,
      task: task,
      work: work,
      wanted: task == null && plotIds == null ? null : wanted.toSet(),
      taskPlotIds: plan == null ? wanted : const [],
      draft: draft,
      // Others may only be entered by `admin`; whoever fills it in goes first.
      draftApplicatorId: draft == null && (!(me?.isAdmin ?? false) || crew.contains(me?.user.id))
          ? null
          : crew.where((id) => applicators?.value?.any((a) => a.id == id) ?? false).firstOrNull,
      recorded: recorded,
      plots: plots.value!,
      products: products.value!,
    );
    return draft == null ? form : DiscardGuard(dirty: true, child: form);
  }
}

class _Item {
  _Item(this.product, double? dose, [this.useIds = const []])
    : dose = TextEditingController(text: dose == null ? '' : plainNumber(dose));

  final ProductInfo product;
  final TextEditingController dose;
  final total = TextEditingController();

  /// Authorised uses chosen for the checks, at most one per crop (ADR-111).
  List<String> useIds;

  /// The last calculated total; once the field holds something else, it was
  /// typed in and no longer follows dose and area.
  var calculated = '';

  bool get totalEdited => total.text != calculated;

  void dispose() {
    dose.dispose();
    total.dispose();
  }
}

class _ApplicationForm extends ConsumerStatefulWidget {
  const _ApplicationForm({
    required this.plan,
    required this.recorded,
    required this.plots,
    required this.products,
    this.task,
    this.work,
    this.wanted,
    this.taskPlotIds = const [],
    this.draft,
    this.draftApplicatorId,
  });

  final SprayPlanInfo? plan;
  final TaskInfo? task;

  /// What recorded work tells about the day, the time and the person.
  final TaskWork? work;

  /// Plots ticked at first; null for all without a record.
  final Set<String>? wanted;
  final List<String> taskPlotIds;
  final DoneTaskDraft? draft;
  final String? draftApplicatorId;

  /// Plots of the plan or task that already have an application.
  final Set<String> recorded;
  final List<PlotInfo> plots;
  final List<ProductInfo> products;

  @override
  ConsumerState<_ApplicationForm> createState() => _ApplicationFormState();
}

class _ApplicationFormState extends ConsumerState<_ApplicationForm> {
  final _form = GlobalKey<FormState>();
  late String _applicatorId =
      widget.draftApplicatorId ?? ref.read(servicesProvider)!.session.user.id;
  late DateTime _start = _initialStart();
  late DateTime? _end = widget.draft == null ? widget.work?.end : null;

  /// The start is part of the record (§8) and never guessed: known from the work,
  /// or to be chosen. Only a new application without plan and task starts with now.
  late var _startChosen = switch (widget.draft) {
    final draft? => draft.time is DoneSpan,
    null => widget.work?.start != null || (widget.plan == null && widget.task == null),
  };
  late final _plotIds = <String>[
    ...?widget.plan?.plotIds,
    ...widget.taskPlotIds,
    ...?widget.draft?.plotIds,
  ];
  late final _checked = <String>{
    for (final id in _plotIds)
      if (!widget.recorded.contains(id) &&
          (widget.wanted?.contains(id) ?? true) &&
          // Plots of another day need an application of their own.
          !(widget.work?.otherDays.contains(id) ?? false))
        id,
  };
  late final _share = TextEditingController(text: plainNumber(widget.plan?.treatedSharePct ?? 100));
  late final _water = TextEditingController(
    text: widget.plan == null ? '' : plainNumber(widget.plan!.waterLPerHa),
  );

  /// Season of the crop chosen per plot, where the day fits two crops (ADR-109); from
  /// the plan the same as planned (ADR-111).
  late final _cropSeasons = <String, int>{
    for (final c in widget.plan?.plotCrops ?? const <PlanPlotCrop>[]) c.plotId: c.season,
  };
  late TreatmentChoice _choice = TreatmentChoice.of(
    [for (final id in _plotIds) ?_plotById[id]],
    _start,
    onlyKind: ref.read(farmTypeProvider).value?.onlyKind,
    cropSeasons: _cropSeasons,
  );
  final _bbch = TextEditingController();
  final _height = TextEditingController();
  final _target = TextEditingController();
  final _weather = TextEditingController();
  late final _notes = TextEditingController();
  late final List<_Item> _items = [
    for (final i in widget.plan?.items ?? const <SprayPlanItemInfo>[])
      if (_productById[i.productId] case final p?) _Item(p, i.dosePerHa, i.useIds),
  ];
  var _busy = false;
  var _submitted = false;

  late final _productById = {for (final p in widget.products) p.id: p};
  late final _plotById = {for (final p in widget.plots) p.id: p};

  @override
  void didUpdateWidget(_ApplicationForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Products added or changed while the form is open (ADR-110).
    for (final p in widget.products) {
      _productById[p.id] = p;
    }
  }

  bool get _heightAllowed =>
      ref.read(serverFeaturesProvider).value?.contains(ServerFeature.plantHeight) ?? false;

  DateTime _initialStart() {
    if (widget.draft case final draft?) {
      return switch (draft.time) {
        DoneSpan(:final start) => start,
        _ => draft.noon,
      };
    }
    final t = switch ((widget.work, widget.plan)) {
      (TaskWork(:final start?), _) => start,
      (final work?, _) => AppTime.onDay(work.day),
      (_, final plan?) => AppTime.onDay(plan.plannedDate),
      _ => AppTime.nowUtc(),
    };
    return DateTime.utc(t.year, t.month, t.day, t.hour, t.minute);
  }

  @override
  void initState() {
    super.initState();
    _recalculate();
  }

  @override
  void dispose() {
    for (final c in [_share, _water, _bbch, _height, _target, _weather, _notes]) {
      c.dispose();
    }
    for (final i in _items) {
      i.dispose();
    }
    super.dispose();
  }

  List<PlotInfo> get _checkedPlots => [
    for (final id in _plotIds)
      if (_checked.contains(id)) ?_plotById[id],
  ];

  /// Treated area of [plot]: official (else drawn) area times the share.
  double _areaM2(PlotInfo plot) {
    final share = Units.parse(_share.text) ?? 0;
    return (plotAreaM2(plot) * share / 100 * 10).round() / 10;
  }

  double get _totalAreaM2 => _checkedPlots.fold(0, (s, p) => s + _areaM2(p));

  double _calculatedTotal(_Item item) =>
      roundQuantity((Units.parse(item.dose.text) ?? 0) * _totalAreaM2 / Units.m2PerHa);

  /// Totals follow dose and area until they are typed in.
  void _recalculate() {
    for (final i in _items) {
      if (i.totalEdited) continue;
      i.calculated = plainNumber(_calculatedTotal(i), digits: 3);
      i.total.text = i.calculated;
    }
  }

  void _changed() => setState(_recalculate);

  String? _positive(String? v) {
    final l10n = AppLocalizations.of(context);
    final value = Units.parse(v ?? '');
    if (value == null || value <= 0) return l10n.stockInvalidNumber;
    // Catches a slipped finger (99999999999 l); no tank, water or dose gets there.
    return value > sprayValueMax ? l10n.sprayValueTooLarge : null;
  }

  String? _optionalPositive(String? v) => (v ?? '').trim().isEmpty ? null : _positive(v);

  String? _text(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

  List<ApplicationBlocker> get _blockers => applicationBlockers(
    day: _start,
    plots: _checkedPlots,
    products: [for (final i in _items) i.product],
    cropSeasons: _cropSeasons,
  );

  Future<void> _save() async {
    setState(() => _submitted = true);
    final valid = _form.currentState?.validate() ?? false;
    final endValid = _end == null || !_end!.isBefore(_start);
    if (!valid || !endValid || _checked.isEmpty || _items.isEmpty || _blockers.isNotEmpty) return;
    if (!_startChosen) return;
    final l10n = AppLocalizations.of(context);
    final services = ref.read(servicesProvider);
    if (services == null) return;
    final record = ApplicationBookings(userId: services.session.user.id).create(
      planId: widget.plan?.id,
      // The application of a plan finds its task by the plan, also on older servers.
      taskId: widget.draft?.taskId ?? (widget.plan == null ? widget.task?.id : null),
      applicatorUserId: _applicatorId,
      startedAt: _start,
      endedAt: _end,
      bbchStage: _bbch.text.trim(),
      // Only sent to servers that know the field (ADR-076).
      plantHeightCm: _heightAllowed ? Units.parse(_height.text) : null,
      waterLPerHa: Units.parse(_water.text),
      target: _text(_target),
      weatherNote: _text(_weather),
      notes: _text(_notes),
      plots: [
        for (final p in _checkedPlots)
          (plotId: p.id, areaM2: _areaM2(p), crop: cropOf(p, _start, season: _cropSeasons[p.id])!),
      ],
      cropPurposes: {
        // Only sent to servers that know the field (ADR-113). Vineyards stay without:
        // wine grapes are an assumption, nothing the farm entered.
        if (ref.read(serverFeaturesProvider).value?.contains(ServerFeature.cropPurpose) ?? false)
          for (final p in _checkedPlots)
            p.id: ?cropInfoOf(p, _start, season: _cropSeasons[p.id])?.grownFor,
      },
      items: [
        for (final i in _items)
          (
            productId: i.product.id,
            dosePerHa: Units.parse(i.dose.text)!,
            total: Units.parse(i.total.text)!,
          ),
      ],
    );
    setState(() => _busy = true);
    try {
      if (widget.draft case final draft?) {
        final id = await saveDoneTask(
          context,
          ref,
          draft,
          plots: _checkedPlots,
          application: record,
        );
        if (id != null && mounted) context.pop(id);
        return;
      }
      final ticks = recordTicks(
        ref,
        taskOfRecord(ref, task: widget.task, sprayPlanId: widget.plan?.id),
        _checked,
        day: berlinDay(_start),
      );
      await services.sprayApplications.record(record);
      final failed = await storeTicks(services, ticks);
      // The server ticks the plots of the task; the web has to ask for it.
      if (widget.task != null && ticks.isEmpty) await services.tasks.refresh();
      if (!mounted) return;
      refreshStock(ref);
      showSnack(context, failed == null ? l10n.applSaved : taskErrorText(l10n, failed));
      context.pushReplacement('/spray-applications/${record.application.id}');
    } on Object catch (e) {
      if (mounted) showSnack(context, applicationErrorText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _choose(TreatmentChoice choice) => setState(() {
    // A new harvest year holds for the plots chosen already, too.
    if (choice.season != null && choice.season != _choice.season) {
      for (final id in _plotIds) {
        if (_plotById[id]?.kind == PlotKind.arable) _cropSeasons[id] = choice.season!;
      }
    }
    _choice = choice;
  });

  Future<void> _choosePlots() async {
    final chosen = await showPlotPicker(
      context,
      // Plots chosen already stay, also where they do not match the choice.
      plots: [
        for (final p in widget.plots)
          if (_choice.fits(p, _start) || _plotIds.contains(p.id)) p,
      ],
      selected: _plotIds,
      groups: ref.read(allPlotGroupsProvider),
    );
    if (chosen == null) return;
    setState(() {
      for (final id in chosen) {
        if (_choice.season case final season? when !_plotIds.contains(id)) {
          _cropSeasons[id] = season;
        }
      }
      _checked
        ..removeWhere((id) => !chosen.contains(id))
        ..addAll(chosen.where((id) => !_plotIds.contains(id) && !widget.recorded.contains(id)));
      _plotIds
        ..clear()
        ..addAll(chosen);
      _recalculate();
    });
  }

  Future<void> _addProduct() async {
    final l10n = AppLocalizations.of(context);
    final cropList = cropsOfPlots(l10n, _checkedPlots, _start, _cropSeasons);
    final chosen = _choice.uses;
    final taken = {for (final i in _items) i.product.id};
    final product = await showAppSheet<ProductInfo>(
      context,
      builder: (context) => ProductPickerDialog(
        products: [
          for (final p in widget.products)
            if (!taken.contains(p.id)) p,
        ],
        crops: chosen.isEmpty
            ? {for (final c in cropList) (code: c.code, purpose: c.purpose)}
            : chosen,
        grown: grownCodes(widget.plots, berlinToday()),
        cropNames: switch (_choice) {
          TreatmentChoice(isArable: true, :final crops) when crops.isNotEmpty =>
            crops.map((c) => cropTitle(l10n, c)).join(', '),
          TreatmentChoice(branch: PlotKind.vineyard) => l10n.bbchScaleVine,
          _ => cropList.map((c) => c.name).join(', '),
        },
      ),
    );
    // From the search one already chosen may come back.
    if (product == null || taken.contains(product.id)) return;
    _productById[product.id] = product;
    final crops = {
      for (final p in _checkedPlots) ?cropUseOf(p, _start, season: _cropSeasons[p.id]),
    };
    final suggestions = doseSuggestions(product, crops);
    setState(() {
      _items.add(_Item(product, suggestions.length == 1 ? suggestions.single : null));
      _recalculate();
    });
  }

  /// The start: on the day of a finished task only the time.
  Future<DateTime?> _pickStart() async {
    final draft = widget.draft;
    if (draft == null) return _pickTime(_start);
    final berlin = AppTime.toBerlin(_start);
    final time = await pickTime(
      context: context,
      initialTime: TimeOfDay(hour: berlin.hour, minute: berlin.minute),
    );
    if (time == null) return null;
    final day = draft.day;
    return AppTime.fromBerlin(day.year, day.month, day.day, time.hour, time.minute);
  }

  Future<DateTime?> _pickTime(DateTime initial) async {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final berlin = AppTime.toBerlin(initial);
    final day = await pickDate(
      context: context,
      initialDate: DateTime(berlin.year, berlin.month, berlin.day),
      firstDate: DateTime(berlin.year - 1),
      lastDate: DateTime(berlin.year + 1, 12, 31),
      locale: Locale(locale.split('-').first),
    );
    if (day == null || !mounted) return null;
    final time = await pickTime(
      context: context,
      initialTime: TimeOfDay(hour: berlin.hour, minute: berlin.minute),
    );
    if (time == null) return null;
    return AppTime.fromBerlin(day.year, day.month, day.day, time.hour, time.minute);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);
    final error = theme.colorScheme.error;
    final services = ref.watch(servicesProvider);
    final isAdmin = services?.session.isAdmin ?? false;
    final applicators = ref.watch(applicatorsProvider).value ?? const [];
    final stock = ref.watch(stockVisibleProvider) ? ref.watch(stockProvider).value : null;
    final plan = widget.plan;
    final checkedPlots = _checkedPlots;
    final totalArea = _totalAreaM2;
    final water = Units.parse(_water.text);
    final blockers = _blockers;
    final cropList = cropsOfPlots(l10n, checkedPlots, _start, _cropSeasons);
    final history = ref.watch(sprayHistoryProvider);
    final misplaced = [
      for (final p in checkedPlots)
        if (!_choice.fits(p, _start, own: _cropSeasons[p.id])) p,
    ];
    final grown = grownCodes(widget.plots, berlinToday());
    final unfit = [
      for (final i in _items)
        if (productFit(i.product, _choice.uses, grown) == ProductFit.none) i,
    ];
    final warnings = checkPlan(
      day: _start,
      bbchStage: _bbch.text.trim(),
      useIds: {for (final i in _items) i.product.id: i.useIds},
      history: history,
      plots: checkedPlots,
      items: [for (final i in _items) (i.product, Units.parse(i.dose.text) ?? 0)],
      totals: {for (final i in _items) i.product.id: Units.parse(i.total.text) ?? 0},
      stock: stock,
      cropSeasons: _cropSeasons,
    );

    return Scaffold(
      appBar: PageBar(
        title: Text(l10n.applAdd),
        actions: [SaveAction(label: l10n.save, onPressed: _busy ? null : _save)],
      ),
      body: Form(
        key: _form,
        onChanged: _changed,
        child: ListView(
          padding: Readable.padding(context, const EdgeInsets.all(16)),
          children: [
            if (plan != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  l10n.applFromPlan(formatDate(plan.plannedDate, locale)),
                  style: theme.textTheme.bodySmall,
                ),
              ),
            if (isAdmin && applicators.isNotEmpty)
              DropdownButtonFormField<String>(
                initialValue: _applicatorId,
                decoration: InputDecoration(labelText: l10n.applApplicator),
                items: [
                  for (final a in applicators) DropdownMenuItem(value: a.id, child: Text(a.name)),
                ],
                onChanged: (v) => setState(() => _applicatorId = v ?? _applicatorId),
              )
            else
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.person_outline),
                title: Text(services?.session.user.displayName ?? ''),
                subtitle: Text(l10n.applApplicator),
              ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  icon: const Icon(Icons.schedule),
                  label: Text(
                    '${l10n.applStart}: ${_startChosen ? AppTime.formatDateTime(_start, locale) : l10n.applStartChoose}',
                  ),
                  onPressed: () async {
                    final t = await _pickStart();
                    if (t != null) {
                      setState(() {
                        _start = t;
                        _startChosen = true;
                      });
                    }
                  },
                ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.schedule_outlined),
                  label: Text(
                    _end == null
                        ? l10n.applEndNone
                        : '${l10n.applEnd}: ${AppTime.formatDateTime(_end!, locale)}',
                  ),
                  onPressed: () async {
                    final t = await _pickTime(_end ?? _start);
                    if (t != null) setState(() => _end = t);
                  },
                ),
                if (_end != null)
                  IconButton(
                    tooltip: l10n.applEndClear,
                    icon: const Icon(Icons.close),
                    onPressed: () => setState(() => _end = null),
                  ),
              ],
            ),
            if (_submitted && !_startChosen)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(l10n.applStartRequired, style: TextStyle(color: error)),
              ),
            if (_end != null && _end!.isBefore(_start))
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(l10n.applEndBeforeStart, style: TextStyle(color: error)),
              ),
            const SizedBox(height: 12),
            BbchField(
              controller: _bbch,
              // Before a plot is chosen the choice below tells the scale.
              crops: cropList.isEmpty
                  ? [for (final c in _choice.codes) (code: c, name: c, purpose: null, areaM2: 0)]
                  : cropList,
              label: l10n.applBbch,
              onChanged: () => setState(() {}),
            ),
            if (plan?.bbchStage case final planned?)
              Text('${l10n.bbchPlanned}: $planned', style: theme.textTheme.bodySmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                if (ref.watch(serverFeaturesProvider).value?.contains(ServerFeature.plantHeight) ??
                    false)
                  SizedBox(
                    width: 200,
                    child: TextFormField(
                      controller: _height,
                      decoration: InputDecoration(labelText: l10n.applPlantHeight),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      validator: (v) {
                        if ((v ?? '').trim().isEmpty) return null;
                        final value = Units.parse(v!);
                        return value != null && value > 0 && value < 1000
                            ? null
                            : l10n.applPlantHeightInvalid;
                      },
                    ),
                  ),
                SizedBox(
                  width: 260,
                  child: TextFormField(
                    controller: _target,
                    decoration: InputDecoration(labelText: l10n.applTarget),
                    maxLength: 200,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TreatmentChoiceView(
              plots: widget.plots,
              day: _start,
              choice: _choice,
              onChanged: _choose,
            ),
            for (final c in plan?.plotCrops ?? const <PlanPlotCrop>[])
              if (_plotById[c.plotId] case final plot? when _checked.contains(plot.id))
                if (cropOf(plot, _start, season: _cropSeasons[plot.id]) case final now?
                    when now != c.cropEppoCode && _cropSeasons[plot.id] == c.season)
                  Text(
                    l10n.treatCropChanged(
                      plot.name,
                      cropLabel(c.cropEppoCode),
                      cropNameOf(l10n, plot, _start, season: _cropSeasons[plot.id]) ?? now,
                    ),
                    style: TextStyle(color: error),
                  ),
            Row(
              children: [
                Text(l10n.sprayPlots, style: theme.textTheme.titleMedium),
                const Spacer(),
                TextButton.icon(
                  icon: const Icon(Icons.checklist),
                  label: Text(l10n.sprayPlotsChoose),
                  onPressed: _choosePlots,
                ),
              ],
            ),
            if (_checked.isEmpty && _submitted)
              Text(l10n.sprayPlotsRequired, style: TextStyle(color: error)),
            if (misplaced.isNotEmpty)
              MismatchNotice(
                text: l10n.treatPlotMismatch(misplaced.map((p) => p.name).join(', ')),
                onRemove: () => setState(() {
                  for (final p in misplaced) {
                    _checked.remove(p.id);
                    // Plots of the plan stay in the list, only without the tick.
                    if (!(plan?.plotIds.contains(p.id) ?? false)) _plotIds.remove(p.id);
                  }
                  _recalculate();
                }),
              ),
            for (final id in _plotIds)
              if (_plotById[id] case final plot?) ...[
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  value: _checked.contains(id),
                  title: Text(plot.name),
                  subtitle: Text(
                    [
                      Units.area(_areaM2(plot), locale),
                      ?cropNameOf(l10n, plot, _start, season: _cropSeasons[id]),
                      if (widget.recorded.contains(id)) l10n.applPlotRecorded,
                    ].join(' · '),
                  ),
                  onChanged: (v) => setState(() {
                    v == true ? _checked.add(id) : _checked.remove(id);
                    _recalculate();
                  }),
                ),
                if (_checked.contains(id))
                  ApplicationCropChoice(
                    plot: plot,
                    day: _start,
                    season: _cropSeasons[id],
                    onChanged: (season) => setState(() => _cropSeasons[id] = season),
                  ),
              ],
            const SizedBox(height: 8),
            Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                SizedBox(
                  width: 200,
                  child: TextFormField(
                    controller: _share,
                    decoration: InputDecoration(
                      labelText: l10n.sprayShare,
                      helperText: l10n.sprayShareHint,
                    ),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    validator: (v) {
                      final value = Units.parse(v ?? '');
                      return value == null || value <= 0 || value > 100
                          ? l10n.sprayShareInvalid
                          : null;
                    },
                  ),
                ),
                SizedBox(
                  width: 160,
                  child: TextFormField(
                    controller: _water,
                    decoration: InputDecoration(labelText: l10n.sprayWater),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    validator: _optionalPositive,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              [
                l10n.sprayTotalArea(Units.area(totalArea, locale)),
                if (water != null && water > 0)
                  l10n.sprayWaterTotal(litres(water * totalArea / Units.m2PerHa, locale)),
              ].join(' · '),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Text(l10n.sprayProducts, style: theme.textTheme.titleMedium),
                const Spacer(),
                TextButton.icon(
                  icon: const Icon(Icons.add),
                  label: Text(l10n.sprayProductAdd),
                  onPressed: _addProduct,
                ),
              ],
            ),
            if (_items.isEmpty && _submitted)
              Text(l10n.sprayProductsRequired, style: TextStyle(color: error)),
            if (unfit.isNotEmpty)
              MismatchNotice(
                text: l10n.treatProductMismatch(unfit.map((i) => i.product.name).join(', ')),
                onRemove: () => setState(() {
                  for (final i in unfit) {
                    _items.remove(i);
                    i.dispose();
                  }
                }),
              ),
            for (final item in _items) _itemCard(item, l10n, theme, cropList, history),
            const SizedBox(height: 8),
            TextFormField(
              controller: _weather,
              decoration: InputDecoration(labelText: l10n.applWeather),
              maxLength: 500,
            ),
            TextFormField(
              controller: _notes,
              decoration: InputDecoration(labelText: l10n.sprayNotes),
              minLines: 1,
              maxLines: 4,
            ),
            const SizedBox(height: 16),
            if (blockers.isNotEmpty)
              Card(
                color: theme.colorScheme.errorContainer,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final b in blockers)
                        Text(switch (b) {
                          NoCropBlocker(:final plot) => l10n.applNoCrop(plot.name),
                          NoRegistrationBlocker(:final product) => l10n.applNoRegistration(
                            product.name,
                          ),
                        }),
                    ],
                  ),
                ),
              ),
            WarningsView(warnings: warnings),
            if (_items.any((i) => i.product.kind == ProductKind.ppp)) const RulesFooter(),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _itemCard(
    _Item item,
    AppLocalizations l10n,
    ThemeData theme,
    List<CropArea> crops,
    SprayHistory? history,
  ) {
    final unit = productUnitShort(l10n, item.product);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 4, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    [item.product.name, ?item.product.registrationNumber].join(' · '),
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(() {
                    _items.remove(item);
                    item.dispose();
                  }),
                ),
              ],
            ),
            Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                SizedBox(
                  width: 180,
                  child: TextFormField(
                    controller: item.dose,
                    decoration: InputDecoration(labelText: l10n.sprayDose(unit)),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    validator: _positive,
                  ),
                ),
                SizedBox(
                  width: 220,
                  child: TextFormField(
                    controller: item.total,
                    decoration: InputDecoration(
                      labelText: l10n.applTotal(unit),
                      helperText: item.totalEdited ? null : l10n.applTotalHint,
                      suffixIcon: item.totalEdited
                          ? IconButton(
                              tooltip: l10n.applTotalReset,
                              icon: const Icon(Icons.calculate_outlined),
                              onPressed: () => setState(() {
                                item.total.text = item.calculated;
                                _recalculate();
                              }),
                            )
                          : null,
                    ),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    validator: _positive,
                  ),
                ),
              ],
            ),
            UseRulesView(
              product: item.product,
              crops: crops,
              useIds: item.useIds,
              unchecked: checkUses(
                day: _start,
                plots: _checkedPlots,
                product: item.product,
                dose: Units.parse(item.dose.text) ?? 0,
                cropSeasons: _cropSeasons,
                bbchStage: _bbch.text.trim(),
                useIds: item.useIds,
                history: history,
              ).unchecked,
              onChanged: (ids) => setState(() => item.useIds = ids),
            ),
          ],
        ),
      ),
    );
  }
}
