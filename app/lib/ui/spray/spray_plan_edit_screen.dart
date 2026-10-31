import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/auth_controller.dart';
import '../../core/units.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../../products/product.dart';
import '../../spray/plan_checks.dart';
import '../../spray/spray_plan.dart';
import '../messages.dart';
import '../plots/plots_screen.dart';
import '../products/product_texts.dart';
import '../products/products_screen.dart';
import 'spray_texts.dart';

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
      return Scaffold(
        appBar: AppBar(title: Text(l10n.sprayPlanAdd)),
        body: Center(
          child: error != null
              ? Text(errorText(l10n, error))
              : ready
              ? Text(l10n.sprayPlansEmpty)
              : const CircularProgressIndicator(),
        ),
      );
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
  _Item(this.product, double? dose)
    : dose = TextEditingController(text: dose == null ? '' : _plain(dose));

  final ProductInfo product;
  final TextEditingController dose;
}

String _plain(double v) =>
    (v == v.roundToDouble() ? v.toInt().toString() : v.toString()).replaceAll('.', ',');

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
  late final _share = TextEditingController(text: _plain(widget.plan?.treatedSharePct ?? 100));
  late final _water = TextEditingController(
    text: widget.plan == null ? '' : _plain(widget.plan!.waterLPerHa),
  );
  late final _tank = TextEditingController(
    text: switch (widget.plan?.tankVolumeL ?? widget.lastTankVolume) {
      final v? => _plain(v),
      null => '',
    },
  );
  late final _notes = TextEditingController(text: widget.plan?.notes);
  late final List<_Item> _items = [
    for (final i in widget.plan?.items ?? const <SprayPlanItemInfo>[])
      if (_productById[i.productId] case final p?) _Item(p, i.dosePerHa),
  ];
  var _busy = false;
  var _submitted = false;

  late final _productById = {for (final p in widget.products) p.id: p};
  late final _plotById = {for (final p in widget.plots) p.id: p};

  @override
  void dispose() {
    for (final c in [_share, _water, _tank, _notes, for (final i in _items) i.dose]) {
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
        SprayPlanItemInfo(productId: i.product.id, dosePerHa: Units.parse(i.dose.text) ?? 0),
    ],
    notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
  );

  Set<String> get _crops => {
    for (final id in _plotIds)
      if (_plotById[id] case final plot?) ?cropOf(plot, _day),
  };

  String? _positive(String? v) {
    final value = Units.parse(v ?? '');
    return value == null || value <= 0 ? AppLocalizations.of(context).stockInvalidNumber : null;
  }

  Future<void> _save() async {
    setState(() => _submitted = true);
    final valid = _form.currentState?.validate() ?? false;
    if (!valid || _plotIds.isEmpty || _items.isEmpty) return;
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
    final chosen = await showDialog<List<String>>(
      context: context,
      builder: (context) => _PlotPicker(plots: widget.plots, selected: _plotIds),
    );
    if (chosen != null) {
      setState(() {
        _plotIds
          ..clear()
          ..addAll(chosen);
      });
    }
  }

  Future<void> _addProduct() async {
    final taken = {for (final i in _items) i.product.id};
    final product = await showDialog<ProductInfo>(
      context: context,
      builder: (context) => _ProductPicker(
        products: [
          for (final p in widget.products)
            if (!taken.contains(p.id)) p,
        ],
      ),
    );
    if (product == null) return;
    final suggestions = doseSuggestions(product, _crops);
    setState(() => _items.add(_Item(product, suggestions.length == 1 ? suggestions.single : null)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);
    final error = theme.colorScheme.error;
    final crops = _crops;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.plan == null ? l10n.sprayPlanAdd : l10n.sprayEdit),
        actions: [TextButton(onPressed: _busy ? null : _save, child: Text(l10n.save))],
      ),
      body: Form(
        key: _form,
        onChanged: () => setState(() {}),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.event),
                label: Text('${l10n.sprayDate}: ${formatDate(_day, locale)}'),
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _day,
                    firstDate: DateTime(_day.year - 1),
                    lastDate: DateTime(_day.year + 2),
                    locale: Locale(locale.split('-').first),
                  );
                  if (picked != null) {
                    setState(() => _day = DateTime.utc(picked.year, picked.month, picked.day));
                  }
                },
              ),
            ),
            const SizedBox(height: 16),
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
            if (_plotIds.isEmpty && _submitted)
              Text(l10n.sprayPlotsRequired, style: TextStyle(color: error)),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                for (final id in _plotIds)
                  InputChip(
                    label: Text(_plotById[id]?.name ?? l10n.sprayUnknown),
                    onDeleted: () => setState(() => _plotIds.remove(id)),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 16,
              runSpacing: 8,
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
                    validator: _positive,
                  ),
                ),
                SizedBox(
                  width: 160,
                  child: TextFormField(
                    controller: _tank,
                    decoration: InputDecoration(labelText: l10n.sprayTank),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    validator: _positive,
                  ),
                ),
              ],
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
            for (final item in _items)
              Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 4, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(item.product.name, style: theme.textTheme.titleSmall),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () => setState(() {
                              _items.remove(item);
                              item.dose.dispose();
                            }),
                          ),
                        ],
                      ),
                      SizedBox(
                        width: 200,
                        child: TextFormField(
                          controller: item.dose,
                          decoration: InputDecoration(
                            labelText: l10n.sprayDose(productUnitShort(l10n, item.product)),
                          ),
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          validator: _positive,
                        ),
                      ),
                      if (doseSuggestions(item.product, crops) case final doses
                          when doses.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(l10n.sprayAuthorisedDoses, style: theme.textTheme.bodySmall),
                            for (final d in doses)
                              ActionChip(
                                visualDensity: VisualDensity.compact,
                                label: Text(formatDose(item.product, d, l10n, locale)),
                                onPressed: () => setState(() => item.dose.text = _plain(d)),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _notes,
              decoration: InputDecoration(labelText: l10n.sprayNotes),
              minLines: 1,
              maxLines: 4,
            ),
            const SizedBox(height: 16),
            PlanEvaluation(plan: _draft, plots: _plotById, products: _productById),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _PlotPicker extends StatefulWidget {
  const _PlotPicker({required this.plots, required this.selected});

  final List<PlotInfo> plots;
  final List<String> selected;

  @override
  State<_PlotPicker> createState() => _PlotPickerState();
}

class _PlotPickerState extends State<_PlotPicker> {
  late final _chosen = <String>[...widget.selected];
  var _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final shown = [
      for (final p in widget.plots)
        if (_query.isEmpty || p.name.toLowerCase().contains(_query)) p,
    ];
    return AlertDialog(
      title: Text(l10n.sprayPlotsChoose),
      content: SizedBox(
        width: 480,
        height: 520,
        child: Column(
          children: [
            TextField(
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: l10n.sprayPlotsSearch,
                isDense: true,
              ),
              onChanged: (q) => setState(() => _query = q.trim().toLowerCase()),
            ),
            Expanded(
              child: ListView(
                children: [
                  for (final p in shown)
                    CheckboxListTile(
                      value: _chosen.contains(p.id),
                      title: Text(p.name),
                      subtitle: Text(
                        [?p.varietyName, Units.area(plotAreaM2(p), locale)].join(' · '),
                      ),
                      onChanged: (on) =>
                          setState(() => (on ?? false) ? _chosen.add(p.id) : _chosen.remove(p.id)),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(
          onPressed: () => Navigator.pop(context, _chosen),
          child: Text('${l10n.sprayDone} (${_chosen.length})'),
        ),
      ],
    );
  }
}

class _ProductPicker extends StatefulWidget {
  const _ProductPicker({required this.products});

  final List<ProductInfo> products;

  @override
  State<_ProductPicker> createState() => _ProductPickerState();
}

class _ProductPickerState extends State<_ProductPicker> {
  var _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final shown = [
      for (final p in widget.products)
        if (_query.isEmpty || p.name.toLowerCase().contains(_query)) p,
    ];
    return AlertDialog(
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
            Expanded(
              child: shown.isEmpty
                  ? Center(child: Text(l10n.productsEmpty))
                  : ListView(
                      children: [
                        for (final p in shown)
                          ListTile(
                            title: Text(p.name),
                            subtitle: Text(
                              [?p.registrationNumber, productKindText(l10n, p.kind)].join(' · '),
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
