import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/auth_controller.dart';
import '../../core/units.dart';
import '../../farm/farm_type.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/crop_purpose.dart';
import '../../plots/plot.dart';
import '../../products/product.dart';
import '../../spray/plan_checks.dart';
import '../../spray/spray_plan.dart';
import '../../spray/treatment_choice.dart';
import '../../spray/use_rules.dart';
import '../../sync/server_features.dart';
import '../messages.dart';
import '../plots/plot_groups_screen.dart';
import '../plots/plot_picker_dialog.dart';
import '../plots/plots_screen.dart';
import '../plots/purpose_texts.dart';
import '../products/add_product.dart';
import '../products/product_texts.dart';
import '../products/products_screen.dart';
import '../widgets/app_page.dart';
import '../widgets/discard_guard.dart';
import '../widgets/form_parts.dart';
import '../widgets/sheet.dart';
import 'application_crop_choice.dart';
import 'application_texts.dart';
import 'bbch_field.dart';
import 'spray_form_loading.dart';
import 'spray_texts.dart';
import 'treatment_choice_view.dart';
import 'treatment_item_card.dart';
import 'use_rules_view.dart';

/// Creates ([planId] null) or edits a spray plan; online, admin only (ADR-026).
class SprayPlanEditScreen extends ConsumerWidget {
  const SprayPlanEditScreen({this.planId, super.key});

  final String? planId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final plans = ref.watch(sprayPlansProvider);
    final plots = ref.watch(plotsProvider);
    final products = ref.watch(productsProvider);
    final ready = plans.hasValue && plots.hasValue && products.hasValue;
    final plan = plans.value?.where((p) => p.id == planId).firstOrNull;
    final error = plans.error ?? plots.error ?? products.error;

    if (!ready || (planId != null && plan == null)) {
      return SprayFormLoading(title: l10n.sprayPlanAdd, ready: ready, error: error);
    }
    return _PlanForm(
      plan: plan,
      lastTankVolume: plans.value!.firstOrNull?.tankVolumeL,
      plots: plots.value!,
      products: products.value!,
    );
  }
}

class _Item {
  _Item(this.product, double? dose, [this.useIds = const []])
    : dose = TextEditingController(text: dose == null ? '' : plainNumber(dose));

  final ProductInfo product;
  final TextEditingController dose;

  /// Authorised uses chosen, at most one per crop.
  List<String> useIds;
}

class _PlanForm extends ConsumerStatefulWidget {
  const _PlanForm({
    required this.plan,
    required this.lastTankVolume,
    required this.plots,
    required this.products,
  });

  final SprayPlanInfo? plan;
  final double? lastTankVolume;
  final List<PlotInfo> plots;
  final List<ProductInfo> products;

  @override
  ConsumerState<_PlanForm> createState() => _PlanFormState();
}

class _PlanFormState extends ConsumerState<_PlanForm> {
  final _form = GlobalKey<FormState>();
  late DateTime _day = widget.plan?.plannedDate ?? berlinToday();
  late final _plotIds = <String>[...?widget.plan?.plotIds];
  late final _share = TextEditingController(text: plainNumber(widget.plan?.treatedSharePct ?? 100));
  late final _water = TextEditingController(
    text: widget.plan == null ? '' : plainNumber(widget.plan!.waterLPerHa),
  );
  late final _tank = TextEditingController(
    text: switch (widget.plan?.tankVolumeL ?? widget.lastTankVolume) {
      final v? => plainNumber(v),
      null => '',
    },
  );
  late final _notes = TextEditingController(text: widget.plan?.notes);
  late final _bbch = TextEditingController(text: widget.plan?.bbchStage);

  /// Harvest year of the crop per arable plot (ADR-111).
  late final _cropSeasons = <String, int>{
    for (final c in widget.plan?.plotCrops ?? const <PlanPlotCrop>[]) c.plotId: c.season,
  };
  late TreatmentChoice _choice = TreatmentChoice.of(
    _plots,
    _day,
    onlyKind: ref.read(farmTypeProvider).value?.onlyKind,
    cropSeasons: _cropSeasons,
  );
  late final List<_Item> _items = [
    for (final i in widget.plan?.items ?? const <SprayPlanItemInfo>[])
      if (_productById[i.productId] case final p?) _Item(p, i.dosePerHa, i.useIds),
  ];
  var _busy = false;
  var _submitted = false;

  /// Something was entered; leaving asks first.
  var _dirty = false;

  void _edit(VoidCallback change) => setState(() {
    _dirty = true;
    change();
  });

  late final _productById = {for (final p in widget.products) p.id: p};
  late final _plotById = {for (final p in widget.plots) p.id: p};

  @override
  void didUpdateWidget(_PlanForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Products added or changed while the form is open (ADR-110).
    for (final p in widget.products) {
      _productById[p.id] = p;
    }
  }

  @override
  void dispose() {
    for (final c in [_share, _water, _tank, _notes, _bbch, for (final i in _items) i.dose]) {
      c.dispose();
    }
    super.dispose();
  }

  /// The plan as entered; numbers not (yet) valid count as 0.
  SprayPlanDraft get _draft => SprayPlanDraft(
    plannedDate: _day,
    plotIds: List.of(_plotIds),
    treatedSharePct: Units.parse(_share.text) ?? 0,
    waterLPerHa: Units.parse(_water.text) ?? 0,
    tankVolumeL: Units.parse(_tank.text) ?? 0,
    items: [
      for (final i in _items)
        SprayPlanItemInfo(
          productId: i.product.id,
          dosePerHa: Units.parse(i.dose.text) ?? 0,
          useIds: i.useIds,
        ),
    ],
    plotCrops: [
      for (final p in _plots)
        if (cropInfoOf(p, _day, season: _cropSeasons[p.id]) case final c?
            when p.kind == PlotKind.arable)
          PlanPlotCrop(plotId: p.id, season: c.season, cropEppoCode: c.cropEppoCode),
    ],
    bbchStage: _bbch.text.trim().isEmpty ? null : _bbch.text.trim(),
    notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
  );

  List<PlotInfo> get _plots => [for (final id in _plotIds) ?_plotById[id]];

  Set<CropUse> get _crops => {
    for (final p in _plots) ?cropUseOf(p, _day, season: _cropSeasons[p.id]),
  };

  void _choose(TreatmentChoice choice) => _edit(() {
    // A new harvest year holds for the plots chosen already, too.
    if (choice.season != null && choice.season != _choice.season) {
      for (final p in _plots) {
        if (p.kind == PlotKind.arable) _cropSeasons[p.id] = choice.season!;
      }
    }
    _choice = choice;
  });

  /// Where the day fits the standing and the next crop of a plot.
  Future<void> _chooseCrop(PlotInfo plot) async {
    final season = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(plot.name),
        contentPadding: const EdgeInsets.all(16),
        children: [
          ApplicationCropChoice(
            plot: plot,
            day: _day,
            season: _cropSeasons[plot.id],
            onChanged: (season) => Navigator.pop(context, season),
          ),
        ],
      ),
    );
    if (season != null) _edit(() => _cropSeasons[plot.id] = season);
  }

  String? _positive(String? v) {
    final l10n = AppLocalizations.of(context);
    final value = Units.parse(v ?? '');
    if (value == null || value <= 0) return l10n.stockInvalidNumber;
    // Catches a slipped finger (99999999999 l); no tank, water or dose gets there.
    return value > sprayValueMax ? l10n.sprayValueTooLarge : null;
  }

  Future<void> _save() async {
    setState(() => _submitted = true);
    if (!checkForm(context, _form) || _plotIds.isEmpty || _items.isEmpty) return;
    final l10n = AppLocalizations.of(context);
    final services = ref.read(servicesProvider);
    if (services == null) return;
    setState(() => _busy = true);
    try {
      final plan = widget.plan;
      final saved = plan == null
          ? await services.sprayPlanAdmin.create(_draft)
          : await services.sprayPlanAdmin.update(plan.id, plan.version, _draft);
      await services.sprayPlans.refresh();
      await services.scheduler?.runNow();
      if (!mounted) return;
      showSnack(context, l10n.saved);
      if (plan == null) {
        context.pushReplacement('/spray-plans/${saved.id}');
      } else {
        context.pop();
      }
    } on Object catch (e) {
      if (mounted) showSnack(context, sprayErrorText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _choosePlots() async {
    final chosen = await showPlotPicker(
      context,
      // Plots chosen already stay, also where they do not match the choice.
      plots: [
        for (final p in widget.plots)
          if (_choice.fits(p, _day) || _plotIds.contains(p.id)) p,
      ],
      selected: _plotIds,
      groups: ref.read(allPlotGroupsProvider),
    );
    if (chosen != null) {
      _edit(() {
        for (final id in chosen) {
          if (_choice.season case final season? when !_plotIds.contains(id)) {
            _cropSeasons[id] = season;
          }
        }
        // The picker does not know plots that were cleared since.
        final gone = [
          for (final id in _plotIds)
            if (!_plotById.containsKey(id)) id,
        ];
        _plotIds
          ..clear()
          ..addAll({...gone, ...chosen});
      });
    }
  }

  /// Crops to look for products: the chosen ones, else those of the plots.
  Set<CropUse> get _wanted => _choice.uses.isEmpty ? _crops : _choice.uses;

  String get _wantedNames {
    final l10n = AppLocalizations.of(context);
    if (_choice.isArable && _choice.crops.isNotEmpty) {
      return _choice.crops.map((c) => cropTitle(l10n, c)).join(', ');
    }
    if (_choice.branch == PlotKind.vineyard) return l10n.bbchScaleVine;
    return cropsOfPlots(l10n, _plots, _day, _cropSeasons).map((c) => c.name).join(', ');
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
        crops: _wanted,
        grown: grownCodes(widget.plots, berlinToday()),
        cropNames: _wantedNames,
      ),
    );
    // From the search one already chosen may come back.
    if (product == null || taken.contains(product.id)) return;
    _productById[product.id] = product;
    final suggestions = doseSuggestions(product, _crops);
    _edit(() => _items.add(_Item(product, suggestions.length == 1 ? suggestions.single : null)));
  }

  /// Arable plots say which crop is meant; a tap changes it where two are possible.
  Widget _plotChip(String id, AppLocalizations l10n) {
    final plot = _plotById[id];
    final crop = plot == null ? null : cropInfoOf(plot, _day, season: _cropSeasons[id]);
    final choices = plot == null ? const <PlotCropInfo>[] : cropChoices(plot, _day);
    return InputChip(
      label: Text(
        [
          plot?.name ?? l10n.sprayUnknown,
          if (crop != null)
            choices.length > 1
                ? l10n.applCropOption(cropInfoTitle(l10n, crop), crop.season)
                : cropInfoTitle(l10n, crop),
        ].join(' · '),
      ),
      avatar: choices.length > 1 ? const Icon(Icons.swap_horiz, size: 18) : null,
      onPressed: choices.length > 1 ? () => _chooseCrop(plot!) : null,
      onDeleted: () => _edit(() => _plotIds.remove(id)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);
    final crops = _crops;
    final cropList = cropsOfPlots(l10n, _plots, _day, _cropSeasons);
    final misplaced = [
      for (final p in _plots)
        if (!_choice.fits(p, _day, own: _cropSeasons[p.id])) p,
    ];
    final grown = grownCodes(widget.plots, berlinToday());
    final unfit = [
      for (final i in _items)
        if (productFit(i.product, _choice.uses, grown) == ProductFit.none) i,
    ];
    final history = ref.watch(sprayHistoryProvider);
    final features = ref.watch(serverFeaturesProvider).value;
    final stage = _bbch.text.trim();

    final draft = _draft;
    final check = checkedPlan(
      draft,
      _plotById,
      _productById,
      ref.watch(sprayApplicationsProvider).value ?? const [],
      history,
      saved: widget.plan,
    );
    final save = _busy ? null : _save;

    return DiscardGuard(
      dirty: _dirty,
      child: Scaffold(
        appBar: PageBar(
          title: Text(widget.plan == null ? l10n.sprayPlanAdd : l10n.sprayEdit),
          actions: [SaveAction(label: l10n.save, onPressed: save)],
        ),
        body: Form(
          key: _form,
          autovalidateMode: _submitted ? AutovalidateMode.always : AutovalidateMode.disabled,
          onChanged: () => _edit(() {}),
          child: FormBody(
            children: [
              const SizedBox(height: 8),
              TreatmentChoiceView(
                plots: widget.plots,
                day: _day,
                choice: _choice,
                onChanged: _choose,
              ),
              if (features != null && !features.contains(ServerFeature.sprayPlanCrops))
                Text(l10n.treatNotStored, style: theme.textTheme.bodySmall),
              FormSection(
                title: l10n.sprayProducts,
                trailing: _items.isEmpty ? null : _addProductButton(l10n),
                children: [
                  FieldCheck(
                    error: _items.isEmpty ? l10n.sprayProductsRequired : null,
                    child: _items.isEmpty ? _addProductButton(l10n) : null,
                  ),
                  if (unfit.isNotEmpty)
                    MismatchNotice(
                      text: l10n.treatProductMismatch(unfit.map((i) => i.product.name).join(', ')),
                      onRemove: () => _edit(() {
                        for (final i in unfit) {
                          _items.remove(i);
                          i.dose.dispose();
                        }
                      }),
                    ),
                  for (final item in _items)
                    TreatmentItemCard(
                      key: ObjectKey(item),
                      title: item.product.name,
                      removeTooltip: l10n.sprayProductRemove(item.product.name),
                      onRemove: () => _edit(() {
                        _items.remove(item);
                        item.dose.dispose();
                      }),
                      warnings: [
                        for (final w in check.warnings)
                          if (w.product.id == item.product.id) w,
                      ],
                      children: [
                        TextFormField(
                          controller: item.dose,
                          decoration: InputDecoration(
                            labelText: l10n.sprayDose(productUnitShort(l10n, item.product)),
                          ),
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          validator: _positive,
                        ),
                        AuthorisedDoses(
                          product: item.product,
                          crops: crops.isEmpty ? _choice.uses : crops,
                          useIds: item.useIds,
                          stage: stage,
                          onChosen: (d) => _edit(() => item.dose.text = plainNumber(d)),
                        ),
                        UseRulesView(
                          product: item.product,
                          crops: cropList,
                          useIds: item.useIds,
                          unchecked: checkUses(
                            day: _day,
                            plots: _plots,
                            product: item.product,
                            dose: Units.parse(item.dose.text) ?? 0,
                            cropSeasons: _cropSeasons,
                            bbchStage: stage,
                            useIds: item.useIds,
                            history: history,
                            exceptPlanId: widget.plan?.id,
                          ).unchecked,
                          onChanged: (ids) => _edit(() => item.useIds = ids),
                        ),
                      ],
                    ),
                  if (_items.any((i) => i.product.kind == ProductKind.ppp)) const RulesFooter(),
                ],
              ),
              FormSection(
                title: l10n.sprayPlots,
                trailing: _plotIds.isEmpty ? null : _choosePlotsButton(l10n),
                children: [
                  FieldCheck(
                    error: _plotIds.isEmpty ? l10n.sprayPlotsRequired : null,
                    child: _plotIds.isEmpty
                        ? _choosePlotsButton(l10n)
                        : Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [for (final id in _plotIds) _plotChip(id, l10n)],
                          ),
                  ),
                  if (misplaced.isNotEmpty)
                    MismatchNotice(
                      text: l10n.treatPlotMismatch(misplaced.map((p) => p.name).join(', ')),
                      onRemove: () => _edit(
                        () => _plotIds.removeWhere((id) => misplaced.any((p) => p.id == id)),
                      ),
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
                ],
              ),
              FormSection(
                title: l10n.formWhen,
                children: [
                  PickField(
                    label: l10n.sprayDate,
                    value: fullDayText(l10n, _day, locale),
                    onTap: () async {
                      final picked = await pickDate(
                        context: context,
                        initialDate: _day,
                        firstDate: DateTime(_day.year - 1),
                        lastDate: DateTime(_day.year + 2),
                        locale: Locale(locale.split('-').first),
                      );
                      if (picked != null) {
                        _edit(() => _day = DateTime.utc(picked.year, picked.month, picked.day));
                      }
                    },
                  ),
                  BbchField(
                    controller: _bbch,
                    crops: cropList,
                    label: l10n.bbchPlanned,
                    required: false,
                    onChanged: () => _edit(() {}),
                  ),
                ],
              ),
              FormSection(
                title: l10n.sprayWaterTank,
                children: [
                  FieldRow(
                    children: [
                      TextFormField(
                        controller: _water,
                        decoration: InputDecoration(labelText: l10n.sprayWater),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        validator: _positive,
                      ),
                      TextFormField(
                        controller: _tank,
                        decoration: InputDecoration(labelText: l10n.sprayTank),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        validator: _positive,
                      ),
                    ],
                  ),
                ],
              ),
              MoreDetails(
                filled: _notes.text.isNotEmpty,
                children: [
                  TextFormField(
                    controller: _notes,
                    decoration: InputDecoration(labelText: l10n.sprayNotes),
                    minLines: 1,
                    maxLines: 4,
                  ),
                ],
              ),
              // Empty as long as there is nothing to calculate.
              if (_items.isNotEmpty && _plotIds.isNotEmpty) ...[
                const SizedBox(height: 8),
                PlanEvaluation(
                  plan: draft,
                  saved: widget.plan,
                  showWarnings: false,
                  plots: _plotById,
                  products: _productById,
                ),
              ],
              if (check.warnings.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    children: [
                      Icon(Icons.warning_amber, size: 20, color: theme.colorScheme.error),
                      const SizedBox(width: 8),
                      Expanded(child: Text(l10n.applWarningsOpen(check.warnings.length))),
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

  Widget _addProductButton(AppLocalizations l10n) => AddPartButton(
    icon: Icons.add,
    label: l10n.sprayProductAdd,
    onPressed: _addProduct,
    empty: _items.isEmpty,
  );

  Widget _choosePlotsButton(AppLocalizations l10n) => AddPartButton(
    icon: Icons.checklist,
    label: l10n.sprayPlotsChoose,
    onPressed: _choosePlots,
    empty: _plotIds.isEmpty,
  );
}

/// Picks one of [products] or, for `admin`, a new one (ADR-110); returns null if
/// cancelled. With [crops] those without an authorised use for them stay hidden
/// until asked for (ADR-111).
class ProductPickerDialog extends StatefulWidget {
  const ProductPickerDialog({
    required this.products,
    this.crops = const {},
    this.grown = const {},
    this.cropNames = '',
    super.key,
  });

  final List<ProductInfo> products;
  final Set<CropUse> crops;

  /// Crops this device has the authorised uses for.
  final Set<String> grown;

  /// [crops] in words.
  final String cropNames;

  @override
  State<ProductPickerDialog> createState() => _ProductPickerDialogState();
}

class _ProductPickerDialogState extends State<ProductPickerDialog> {
  var _query = '';
  var _onlyFitting = true;

  ProductFit _fit(ProductInfo p) => productFit(p, widget.crops, widget.grown);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final shown = [
      for (final p in widget.products)
        if (_query.isEmpty || p.name.toLowerCase().contains(_query))
          if (!_onlyFitting || _fit(p) != ProductFit.none) p,
    ];
    return SheetForm(
      title: Text(l10n.sprayPickProduct),
      content: SizedBox(
        width: 440,
        height: 480,
        child: Column(
          children: [
            TextField(
              autofocus: true,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: l10n.productsSearch,
                isDense: true,
              ),
              onChanged: (q) => setState(() => _query = q.trim().toLowerCase()),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: AddProductButton(onAdded: (p) => Navigator.pop(context, p)),
            ),
            if (widget.crops.isNotEmpty)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(l10n.pickFitting(widget.cropNames)),
                value: _onlyFitting,
                onChanged: (v) => setState(() => _onlyFitting = v),
              ),
            Expanded(
              child: shown.isEmpty
                  ? Center(child: Text(l10n.productsEmpty))
                  : ListView(
                      children: [
                        for (final p in shown)
                          ListTile(
                            title: Text(p.name),
                            subtitle: Text(
                              [
                                ?p.registrationNumber,
                                productKindText(l10n, p.kind),
                                ?switch (_fit(p)) {
                                  ProductFit.all => null,
                                  ProductFit.some => l10n.pickSome,
                                  ProductFit.none => l10n.pickNone,
                                  ProductFit.unknown => l10n.pickUnknown,
                                },
                              ].join(' · '),
                            ),
                            onTap: () => Navigator.pop(context, p),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel))],
    );
  }
}
