import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/auth_controller.dart';
import '../../core/time.dart';
import '../../core/units.dart';
import '../../farm/farm_type.dart';
import '../../farm/modules.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/crop_purpose.dart';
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
import '../../work/work_master.dart';
import '../day_text.dart';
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
import '../tasks/material_task.dart';
import '../tasks/record_flow.dart';
import '../tasks/record_tick.dart';
import '../tasks/task_texts.dart';
import '../widgets/app_page.dart';
import '../widgets/discard_guard.dart';
import '../widgets/form_parts.dart';
import '../widgets/select_field.dart';
import '../widgets/sheet.dart';
import '../work/work_session_edit_screen.dart';
import '../work/work_session_texts.dart';
import 'application_crop_choice.dart';
import 'application_texts.dart';
import 'bbch_field.dart';
import 'product_picker.dart';
import 'spray_form_loading.dart';
import 'spray_texts.dart';
import 'treatment_choice_view.dart';
import 'treatment_item_card.dart';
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
    final machines = ref.watch(machinesProvider);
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
        !machines.isLoading &&
        !(sessions?.isLoading ?? false);
    final plan = plans.value?.where((p) => p.id == planId).firstOrNull;
    final error = plans.error ?? plots.error ?? products.error ?? applications.error;

    if (!ready || (planId != null && plan == null)) {
      return SprayFormLoading(title: l10n.applAdd, ready: ready, error: error);
    }
    final task = taskId == null ? null : ref.watch(materialTaskProvider(taskId!));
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
    return _ApplicationForm(
      plan: plan,
      task: task,
      work: work,
      wanted: task == null && plotIds == null ? null : wanted.toSet(),
      taskPlotIds: plan == null || task != null ? wanted : const [],
      draft: draft,
      // Others may only be entered by `admin`; whoever fills it in goes first.
      draftApplicatorId: draft == null && (!(me?.isAdmin ?? false) || crew.contains(me?.user.id))
          ? null
          : crew.where((id) => applicators?.value?.any((a) => a.id == id) ?? false).firstOrNull,
      recorded: recorded,
      plots: plots.value!,
      products: products.value!,
      machines: machines.value ?? const [],
    );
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
    required this.machines,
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
  final List<MachineInfo> machines;

  @override
  ConsumerState<_ApplicationForm> createState() => _ApplicationFormState();
}

class _ApplicationFormState extends ConsumerState<_ApplicationForm> {
  final _form = GlobalKey<FormState>();
  late String _applicatorId =
      widget.draftApplicatorId ?? ref.read(servicesProvider)!.session.user.id;
  late DateTime _start = _initialStart();

  /// Taken over from the work, where somebody chose them already (ADR-120).
  late String? _machineId = _knownMachine(widget.draft?.machineId ?? widget.work?.machineId);
  late String? _implementId = _knownMachine(widget.draft?.implementId ?? widget.work?.implementId);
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

  /// What the task, the finished work or the plan says is to be applied (ADR-124).
  late final List<TaskMaterial> _named =
      widget.draft?.materials ??
      widget.task?.materials ??
      (widget.plan == null ? const [] : sprayPlanMaterials(widget.plan!));
  late final TaskTreatment? _planned = widget.draft != null
      ? widget.draft!.treatment
      : widget.task != null
      ? widget.task!.treatment
      : widget.plan == null
      ? null
      : sprayPlanTreatment(widget.plan!);

  /// Named there but not active any more.
  late final _gone = [
    for (final m in _named)
      if (!_productById.containsKey(m.productId)) m.productName ?? '–',
  ];
  late final _share = TextEditingController(text: plainNumber(_planned?.treatedSharePct ?? 100));
  late final _water = TextEditingController(text: plainNumber(_planned?.waterLPerHa));

  /// Season of the crop chosen per plot, where the day fits two crops (ADR-109); from
  /// the task the same as planned (ADR-111).
  late final _cropSeasons = <String, int>{...?_planned?.cropSeasons};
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
    for (final m in _named)
      if (_productById[m.productId] case final p?) _Item(p, m.amountPerHa, m.useIds),
  ];
  var _busy = false;
  var _submitted = false;

  /// Something was entered; leaving asks first.
  var _dirty = false;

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

  String? _knownMachine(String? id) => widget.machines.any((m) => m.id == id) ? id : null;

  /// Only with the machines module and on servers that know the fields (ADR-120).
  bool _machinesAllowed({required bool modules, required Set<String>? features}) =>
      modules && (features?.contains(ServerFeature.sprayMachines) ?? false);

  DateTime _initialStart() {
    if (widget.draft case final draft?) {
      return switch (draft.time) {
        DoneSpan(:final start) => start,
        _ => draft.noon,
      };
    }
    final due = widget.task?.dueDate ?? widget.plan?.plannedDate;
    final t = switch (widget.work) {
      TaskWork(:final start?) => start,
      final work? => AppTime.onDay(work.day),
      _ when due != null => AppTime.onDay(due),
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
      // Empty while there is nothing to calculate with, not a zero to be saved.
      final total = _calculatedTotal(i);
      i.calculated = total > 0 ? plainNumber(total, digits: 3) : '';
      i.total.text = i.calculated;
    }
  }

  void _edit(VoidCallback change) => setState(() {
    _dirty = true;
    change();
  });

  void _changed() => _edit(_recalculate);

  /// Crops to suggest doses for: those of the plots, before that the chosen ones.
  Set<CropUse> get _suggestionCrops {
    final crops = {
      for (final p in _checkedPlots) ?cropUseOf(p, _start, season: _cropSeasons[p.id]),
    };
    return crops.isEmpty ? _choice.uses : crops;
  }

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
    if (!checkForm(context, _form)) return;
    // The form asks for all of it; nothing incomplete is ever recorded (rule 8).
    final endValid = _end == null || !_end!.isBefore(_start);
    if (!endValid || _checked.isEmpty || _items.isEmpty || _blockers.isNotEmpty) return;
    if (!_startChosen) return;
    final l10n = AppLocalizations.of(context);
    final services = ref.read(servicesProvider);
    if (services == null) return;
    final withMachines = _machinesAllowed(
      modules: (ref.read(farmModulesProvider).value ?? FarmModules.defaults).machines,
      features: ref.read(serverFeaturesProvider).value,
    );
    final record = ApplicationBookings(userId: services.session.user.id).create(
      planId: widget.task == null ? widget.plan?.id : planOfRecord(ref, widget.task),
      taskId: widget.draft?.taskId ?? widget.task?.id,
      applicatorUserId: _applicatorId,
      machineId: withMachines ? _machineId : null,
      implementId: withMachines ? _implementId : null,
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

  void _choose(TreatmentChoice choice) => _edit(() {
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
    _edit(() {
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
    _edit(() {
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

    final byProduct = <String, List<PlanWarning>>{};
    for (final w in warnings) {
      (byProduct[w.product.id] ??= []).add(w);
    }
    final cropBlockers = blockers.whereType<NoCropBlocker>();
    final save = _busy ? null : _save;

    return DiscardGuard(
      dirty: widget.draft != null || _dirty,
      child: Scaffold(
        appBar: PageBar(
          title: Text(l10n.applAdd),
          actions: [SaveAction(label: l10n.save, onPressed: save)],
        ),
        body: Form(
          key: _form,
          autovalidateMode: _submitted ? AutovalidateMode.always : AutovalidateMode.disabled,
          onChanged: _changed,
          child: FormBody(
            children: [
              if (plan != null && widget.task == null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    l10n.applFromPlan(formatDate(plan.plannedDate, locale)),
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              const SizedBox(height: 8),
              TreatmentChoiceView(
                plots: widget.plots,
                day: _start,
                choice: _choice,
                onChanged: _choose,
              ),
              FormSection(
                title: l10n.sprayProducts,
                trailing: _items.isEmpty ? null : _addProductButton(l10n, filled: false),
                children: [
                  FieldCheck(
                    error: _items.isEmpty ? l10n.sprayProductsRequired : null,
                    child: _items.isEmpty ? _addProductButton(l10n, filled: true) : null,
                  ),
                  if (_gone.isNotEmpty) FieldNotice(l10n.materialsSkipped(_gone.join(', '))),
                  if (unfit.isNotEmpty)
                    MismatchNotice(
                      text: l10n.treatProductMismatch(unfit.map((i) => i.product.name).join(', ')),
                      onRemove: () => _edit(() {
                        for (final i in unfit) {
                          _items.remove(i);
                          i.dispose();
                        }
                      }),
                    ),
                  for (final item in _items)
                    _itemCard(
                      item,
                      l10n,
                      theme,
                      cropList,
                      history,
                      byProduct[item.product.id] ?? const [],
                      noRegistration: blockers.whereType<NoRegistrationBlocker>().any(
                        (b) => b.product.id == item.product.id,
                      ),
                    ),
                  if (_items.any((i) => i.product.kind == ProductKind.ppp)) const RulesFooter(),
                  TextFormField(
                    controller: _water,
                    decoration: InputDecoration(
                      labelText: l10n.applWater,
                      helperText: water != null && water > 0 && totalArea > 0
                          ? l10n.sprayWaterTotal(litres(water * totalArea / Units.m2PerHa, locale))
                          : null,
                    ),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    validator: _optionalPositive,
                  ),
                ],
              ),
              FormSection(
                title: l10n.sprayPlots,
                trailing: _plotIds.isEmpty ? null : _choosePlotsButton(l10n, filled: false),
                children: [
                  FieldCheck(
                    error: _checked.isEmpty ? l10n.sprayPlotsRequired : null,
                    child: _plotIds.isEmpty
                        ? _choosePlotsButton(l10n, filled: true)
                        : _plotList(l10n, theme, locale),
                  ),
                  for (final c in _planned?.plotCrops ?? const <PlanPlotCrop>[])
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
                  for (final b in cropBlockers)
                    FieldCheck(always: true, error: l10n.applNoCrop(b.plot.name)),
                  if (misplaced.isNotEmpty)
                    MismatchNotice(
                      text: l10n.treatPlotMismatch(misplaced.map((p) => p.name).join(', ')),
                      onRemove: () => _edit(() {
                        for (final p in misplaced) {
                          _checked.remove(p.id);
                          // Plots of the plan or task stay in the list, only without the tick.
                          if (!(widget.task?.plotIds ?? plan?.plotIds ?? const []).contains(p.id)) {
                            _plotIds.remove(p.id);
                          }
                        }
                        _recalculate();
                      }),
                    ),
                  TextFormField(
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
                  if (totalArea > 0)
                    Text(
                      l10n.sprayTotalArea(Units.area(totalArea, locale)),
                      style: theme.textTheme.titleSmall,
                    ),
                ],
              ),
              FormSection(
                title: l10n.formWhenWho,
                children: [
                  FieldRow(
                    minWidth: 250,
                    children: [
                      FieldCheck(
                        error: _startChosen ? null : l10n.applStartRequired,
                        child: PickField(
                          label: l10n.applStart,
                          icon: Icons.schedule,
                          value: _startChosen ? longDayTime(l10n, _start, locale) : null,
                          helper: _startChosen ? null : l10n.applStartHint,
                          onTap: () async {
                            final t = await _pickStart();
                            if (t != null) {
                              _edit(() {
                                _start = t;
                                _startChosen = true;
                              });
                            }
                          },
                        ),
                      ),
                      FieldCheck(
                        always: true,
                        error: _end != null && _end!.isBefore(_start)
                            ? l10n.applEndBeforeStart
                            : null,
                        child: PickField(
                          label: l10n.applEndNone,
                          icon: Icons.schedule,
                          value: _end == null ? null : longDayTime(l10n, _end!, locale),
                          onClear: () => _edit(() => _end = null),
                          onTap: () async {
                            final t = await _pickTime(_end ?? _start);
                            if (t != null) _edit(() => _end = t);
                          },
                        ),
                      ),
                    ],
                  ),
                  if (isAdmin && applicators.isNotEmpty)
                    SelectField<String>(
                      label: l10n.applApplicator,
                      value: _applicatorId,
                      valueText: ref.watch(personNamesProvider).value?[_applicatorId],
                      options: [for (final a in applicators) SelectOption(a.id, a.name)],
                      onChanged: (v) => _edit(() => _applicatorId = v ?? _applicatorId),
                    )
                  else
                    PickField(
                      label: l10n.applApplicator,
                      value: services?.session.user.displayName ?? '',
                      onTap: null,
                    ),
                ],
              ),
              if (widget.machines.isNotEmpty &&
                  _machinesAllowed(
                    modules:
                        (ref.watch(farmModulesProvider).value ?? FarmModules.defaults).machines,
                    features: ref.watch(serverFeaturesProvider).value,
                  ))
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
                          onChanged: (v) => _edit(() => _machineId = v),
                        ),
                        MachineField(
                          label: l10n.workImplement,
                          machines: widget.machines,
                          value: _implementId,
                          onChanged: (v) => _edit(() => _implementId = v),
                        ),
                      ],
                    ),
                  ],
                ),
              FormSection(
                title: l10n.applStageWeather,
                children: [
                  BbchField(
                    controller: _bbch,
                    // Before a plot is chosen the choice above tells the scale.
                    crops: cropList.isEmpty
                        ? [
                            for (final c in _choice.codes)
                              (code: c, name: c, purpose: null, areaM2: 0),
                          ]
                        : cropList,
                    label: l10n.applBbch,
                    onChanged: () => _edit(() {}),
                  ),
                  if (_planned?.bbchStage case final planned?)
                    Text(l10n.bbchExpected(planned), style: theme.textTheme.bodySmall),
                  TextFormField(
                    controller: _weather,
                    decoration: InputDecoration(labelText: l10n.applWeather),
                    maxLength: 500,
                    buildCounter: counterNearLimit,
                  ),
                ],
              ),
              MoreFields(
                contents: l10n.applMoreContents,
                hasValue: [_height, _target, _notes].any((c) => c.text.isNotEmpty),
                children: [
                  TextFormField(
                    controller: _target,
                    decoration: InputDecoration(labelText: l10n.applTarget),
                    maxLength: 200,
                    buildCounter: counterNearLimit,
                  ),
                  if (ref
                          .watch(serverFeaturesProvider)
                          .value
                          ?.contains(ServerFeature.plantHeight) ??
                      false)
                    TextFormField(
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
                  TextFormField(
                    controller: _notes,
                    decoration: InputDecoration(labelText: l10n.sprayNotes),
                    minLines: 1,
                    maxLines: 4,
                  ),
                ],
              ),
              if (warnings.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    children: [
                      Icon(Icons.warning_amber, size: 20, color: error),
                      const SizedBox(width: 8),
                      Expanded(child: Text(l10n.applWarningsOpen(warnings.length))),
                    ],
                  ),
                ),
              SaveAtEnd(label: l10n.save, onPressed: save),
            ],
          ),
        ),
      ),
    );
  }

  Widget _addProductButton(AppLocalizations l10n, {required bool filled}) => AddPartButton(
    icon: Icons.add,
    label: l10n.sprayProductAdd,
    onPressed: _addProduct,
    empty: filled,
  );

  Widget _choosePlotsButton(AppLocalizations l10n, {required bool filled}) => AddPartButton(
    icon: Icons.checklist,
    label: l10n.sprayPlotsChoose,
    onPressed: _choosePlots,
    empty: filled,
  );

  Widget _plotList(AppLocalizations l10n, ThemeData theme, String locale) => Card(
    margin: EdgeInsets.zero,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final id in _plotIds)
          if (_plotById[id] case final plot?) ...[
            CheckboxListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              controlAffinity: ListTileControlAffinity.leading,
              shape: const RoundedRectangleBorder(),
              value: _checked.contains(id),
              title: Text(plot.name),
              subtitle: Text(
                [
                  Units.area(_areaM2(plot), locale),
                  ?cropNameOf(l10n, plot, _start, season: _cropSeasons[id]),
                  if (widget.recorded.contains(id)) l10n.applPlotRecorded,
                ].join(' · '),
              ),
              onChanged: (v) => _edit(() {
                v == true ? _checked.add(id) : _checked.remove(id);
                _recalculate();
              }),
            ),
            if (_checked.contains(id))
              ApplicationCropChoice(
                plot: plot,
                day: _start,
                season: _cropSeasons[id],
                onChanged: (season) => _edit(() => _cropSeasons[id] = season),
              ),
          ],
      ],
    ),
  );

  Widget _itemCard(
    _Item item,
    AppLocalizations l10n,
    ThemeData theme,
    List<CropArea> crops,
    SprayHistory? history,
    List<PlanWarning> warnings, {
    required bool noRegistration,
  }) {
    final unit = productUnitShort(l10n, item.product);
    final noArea = _totalAreaM2 <= 0;
    return TreatmentItemCard(
      key: ObjectKey(item),
      title: [item.product.name, ?item.product.registrationNumber].join(' · '),
      removeTooltip: l10n.sprayProductRemove(item.product.name),
      onRemove: () => _edit(() {
        _items.remove(item);
        item.dispose();
      }),
      warnings: warnings,
      children: [
        if (noRegistration)
          FieldCheck(always: true, error: l10n.applNoRegistration(item.product.name)),
        FieldRow(
          minWidth: 190,
          children: [
            TextFormField(
              controller: item.dose,
              decoration: InputDecoration(labelText: l10n.sprayDose(unit)),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              validator: _positive,
            ),
            TextFormField(
              controller: item.total,
              decoration: InputDecoration(
                labelText: l10n.applTotal(unit),
                helperText: item.totalEdited
                    ? null
                    : noArea
                    ? l10n.applTotalNoArea
                    : l10n.applTotalHint,
                suffixIcon: item.totalEdited
                    ? IconButton(
                        tooltip: l10n.applTotalReset,
                        icon: const Icon(Icons.calculate_outlined),
                        onPressed: () => _edit(() {
                          item.total.text = item.calculated;
                          _recalculate();
                        }),
                      )
                    : null,
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              // Without plots there is nothing to calculate yet; those are asked for below.
              validator: (v) => !item.totalEdited && noArea ? null : _positive(v),
            ),
          ],
        ),
        AuthorisedDoses(
          product: item.product,
          crops: _suggestionCrops,
          useIds: item.useIds,
          stage: _bbch.text.trim(),
          onChosen: (d) => _edit(() {
            item.dose.text = plainNumber(d);
            _recalculate();
          }),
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
          onChanged: (ids) => _edit(() => item.useIds = ids),
        ),
      ],
    );
  }
}
