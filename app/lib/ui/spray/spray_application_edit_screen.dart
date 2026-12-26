import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/auth_controller.dart';
import '../../core/season.dart';
import '../../core/time.dart';
import '../../core/units.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../../products/product.dart';
import '../../spray/plan_checks.dart';
import '../../spray/spray_application.dart';
import '../../spray/spray_plan.dart';
import '../../stock/stock.dart';
import '../../sync/server_features.dart';
import '../../tasks/done_task.dart';
import '../../tasks/task.dart';
import '../messages.dart';
import '../plots/plot_groups_screen.dart';
import '../plots/plot_picker_dialog.dart';
import '../plots/plots_screen.dart';
import '../products/product_texts.dart';
import '../products/products_screen.dart';
import '../stock/material_need_view.dart';
import '../stock/stock_section.dart';
import '../tasks/done_task_save.dart';
import '../tasks/task_texts.dart';
import '../widgets/discard_guard.dart';
import '../widgets/readable.dart';
import '../widgets/sheet.dart';
import 'application_texts.dart';
import 'spray_form_loading.dart';
import 'spray_plan_edit_screen.dart';
import 'spray_texts.dart';

/// Records a plant protection application, prefilled from [planId] if given
/// (docs/SPEC.md §8, ADR-028). Writes locally on mobile (rule 1).
class SprayApplicationEditScreen extends ConsumerWidget {
  const SprayApplicationEditScreen({this.planId, this.taskId, this.draft, super.key});

  final String? planId;

  /// An open task that needs this record (ADR-112); its open plots are filled in.
  final String? taskId;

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
    final applicators = draft == null ? null : ref.watch(applicatorsProvider);
    final ready =
        plans.hasValue &&
        plots.hasValue &&
        products.hasValue &&
        applications.hasValue &&
        (tasks?.hasValue ?? true) &&
        (applicators?.hasValue ?? true);
    final plan = plans.value?.where((p) => p.id == planId).firstOrNull;
    final error = plans.error ?? plots.error ?? products.error ?? applications.error;

    if (!ready || (planId != null && plan == null)) {
      return SprayFormLoading(title: l10n.applAdd, ready: ready, error: error);
    }
    final task = tasks?.value?.where((t) => t.id == taskId).firstOrNull;
    final form = _ApplicationForm(
      plan: plan,
      task: task,
      taskPlotIds: [
        for (final id in task?.plotIds ?? const <String>[])
          if (ref.read(taskProgressProvider)[task!.id]?.plots[id] != PlotProgress.done) id,
      ],
      draft: draft,
      draftApplicatorId: draft?.crewIds
          .where((id) => applicators?.value?.any((a) => a.id == id) ?? false)
          .firstOrNull,
      recorded: plan == null ? const {} : recordedPlots(applications.value!, plan.id),
      plots: plots.value!,
      products: products.value!,
    );
    return draft == null ? form : DiscardGuard(dirty: true, child: form);
  }
}

class _Item {
  _Item(this.product, double? dose)
    : dose = TextEditingController(text: dose == null ? '' : plainNumber(dose));

  final ProductInfo product;
  final TextEditingController dose;
  final total = TextEditingController();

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
    this.taskPlotIds = const [],
    this.draft,
    this.draftApplicatorId,
  });

  final SprayPlanInfo? plan;
  final TaskInfo? task;
  final List<String> taskPlotIds;
  final DoneTaskDraft? draft;
  final String? draftApplicatorId;

  /// Plots of the plan that already have an application.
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
  DateTime? _end;

  /// The start of a finished task is never guessed: it is part of the record (§8).
  late var _startChosen = widget.draft == null || widget.draft!.time is DoneSpan;
  late final _plotIds = <String>[
    ...?widget.plan?.plotIds,
    ...widget.taskPlotIds,
    ...?widget.draft?.plotIds,
  ];
  late final _checked = <String>{
    for (final id in _plotIds)
      if (!widget.recorded.contains(id)) id,
  };
  late final _share = TextEditingController(text: plainNumber(widget.plan?.treatedSharePct ?? 100));
  late final _water = TextEditingController(
    text: widget.plan == null ? '' : plainNumber(widget.plan!.waterLPerHa),
  );

  /// Season of the crop chosen per plot, where the day fits two crops (ADR-109).
  final _cropSeasons = <String, int>{};
  final _bbch = TextEditingController();
  final _height = TextEditingController();
  final _target = TextEditingController();
  final _weather = TextEditingController();
  late final _notes = TextEditingController();
  late final List<_Item> _items = [
    for (final i in widget.plan?.items ?? const <SprayPlanItemInfo>[])
      if (_productById[i.productId] case final p?) _Item(p, i.dosePerHa),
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
    final t = switch (widget.plan) {
      final plan? => AppTime.onDay(plan.plannedDate),
      null => AppTime.nowUtc(),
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
      taskId: widget.draft?.taskId ?? widget.task?.id,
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
      await services.sprayApplications.record(record);
      // The server ticks the plots of the task; the web has to ask for it.
      if (widget.task != null) await services.tasks.refresh();
      if (!mounted) return;
      refreshStock(ref);
      showSnack(context, l10n.applSaved);
      context.pushReplacement('/spray-applications/${record.application.id}');
    } on Object catch (e) {
      if (mounted) showSnack(context, applicationErrorText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _choosePlots() async {
    final chosen = await showPlotPicker(
      context,
      plots: widget.plots,
      selected: _plotIds,
      groups: ref.read(allPlotGroupsProvider),
    );
    if (chosen == null) return;
    setState(() {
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
    final taken = {for (final i in _items) i.product.id};
    final product = await showAppSheet<ProductInfo>(
      context,
      builder: (context) => ProductPickerDialog(
        products: [
          for (final p in widget.products)
            if (!taken.contains(p.id)) p,
        ],
      ),
    );
    // From the search one already chosen may come back.
    if (product == null || taken.contains(product.id)) return;
    _productById[product.id] = product;
    final crops = {for (final p in _checkedPlots) ?cropOf(p, _start, season: _cropSeasons[p.id])};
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
    final warnings = checkApplication(
      day: _start,
      bbchStage: _bbch.text.trim(),
      plots: checkedPlots,
      items: [for (final i in _items) (i.product, Units.parse(i.dose.text) ?? 0)],
      totals: {for (final i in _items) i.product.id: Units.parse(i.total.text) ?? 0},
      stock: stock,
      cropSeasons: _cropSeasons,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.applAdd),
        actions: [TextButton(onPressed: _busy ? null : _save, child: Text(l10n.save))],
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
            Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                SizedBox(
                  width: 160,
                  child: TextFormField(
                    controller: _bbch,
                    decoration: InputDecoration(
                      labelText: l10n.applBbch,
                      helperText: l10n.applBbchHint,
                    ),
                    keyboardType: TextInputType.number,
                    maxLength: 2,
                    validator: (v) =>
                        RegExp(r'^\d{2}$').hasMatch((v ?? '').trim()) ? null : l10n.applBbchInvalid,
                  ),
                ),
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
                      ?cropOf(plot, _start, season: _cropSeasons[id]),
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
            for (final item in _items) _itemCard(item, l10n, theme),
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
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _itemCard(_Item item, AppLocalizations l10n, ThemeData theme) {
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
          ],
        ),
      ),
    );
  }
}

/// Asks which crop a treatment belongs to while the standing and the next crop are
/// both possible, and says so when only the next one is entered (ADR-109).
class ApplicationCropChoice extends StatelessWidget {
  const ApplicationCropChoice({
    required this.plot,
    required this.day,
    required this.season,
    required this.onChanged,
    super.key,
  });

  final PlotInfo plot;
  final DateTime day;

  /// The season chosen so far.
  final int? season;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final choices = cropChoices(plot, day);
    final l10n = AppLocalizations.of(context);
    final current = seasonOf(AppTime.toBerlin(day));
    if (choices.length == 1 && choices.single.season != current) {
      return Padding(
        padding: const EdgeInsets.only(left: 16, bottom: 8),
        child: Text(
          l10n.applCropNext(current, choices.single.cropName),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      );
    }
    if ({for (final c in choices) c.cropEppoCode}.length < 2) return const SizedBox.shrink();
    final chosen = choices.any((c) => c.season == season) ? season : choices.first.season;
    return Padding(
      padding: const EdgeInsets.only(left: 16, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.applCropChoice, style: Theme.of(context).textTheme.bodySmall),
          Wrap(
            spacing: 8,
            children: [
              for (final c in choices)
                ChoiceChip(
                  label: Text(l10n.applCropOption(c.cropName, c.season)),
                  selected: c.season == chosen,
                  onSelected: (_) => onChanged(c.season),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
