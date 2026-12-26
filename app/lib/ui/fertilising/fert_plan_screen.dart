import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/auth_controller.dart';
import '../../core/units.dart';
import '../../fertilising/fertilising_api.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../../products/product.dart';
import '../messages.dart';
import '../plots/plot_groups_screen.dart';
import '../plots/plot_picker_dialog.dart';
import '../plots/plots_screen.dart';
import '../stock/material_need_view.dart';
import '../widgets/app_page.dart';
import '../widgets/discard_guard.dart';
import '../widgets/form_parts.dart';
import '../widgets/sheet.dart' show pickDate;
import 'fert_texts.dart';
import 'fertiliser_field.dart';

/// Fertiliser plan: one fertiliser at one amount on chosen plots, checked
/// against need and records; released it becomes a task (ADR-091).
class FertPlanScreen extends ConsumerWidget {
  const FertPlanScreen({this.planId, super.key});

  final String? planId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final plans = ref.watch(fertAdminPlansProvider);
    final fertilisers = ref.watch(fertilisersProvider);
    final plots = ref.watch(plotsProvider);
    final error = plans.error ?? fertilisers.error ?? plots.error;
    if (!plans.hasValue || !fertilisers.hasValue || !plots.hasValue) {
      return Scaffold(
        appBar: PageBar(title: Text(l10n.fertPlanAdd)),
        body: Center(
          child: error == null ? const CircularProgressIndicator() : Text(errorText(l10n, error)),
        ),
      );
    }
    return _PlanForm(
      plan: plans.value!.where((p) => p.id == planId).firstOrNull,
      fertilisers: [
        for (final f in fertilisers.value!)
          if (f.active) f,
      ],
      plots: plots.value!,
    );
  }
}

class _PlanForm extends ConsumerStatefulWidget {
  const _PlanForm({required this.fertilisers, required this.plots, this.plan});

  final PlanDetail? plan;
  final List<Fertiliser> fertilisers;
  final List<PlotInfo> plots;

  @override
  ConsumerState<_PlanForm> createState() => _PlanFormState();
}

class _PlanFormState extends ConsumerState<_PlanForm> {
  final _form = GlobalKey<FormState>();
  late PlanDetail? _plan = widget.plan;
  late var _day = widget.plan?.plannedDate ?? _today();
  late final _plotIds = <String>[...?widget.plan?.plotIds];

  /// Chosen in this form, perhaps just added and not in the lists yet.
  ProductInfo? _chosen;
  String? get _productId => _chosen?.id ?? widget.plan?.productId;
  late final _amount = TextEditingController(text: plainNumber(widget.plan?.amountKgPerHa));
  late final _notes = TextEditingController(text: widget.plan?.notes ?? '');
  late final _plotById = {for (final p in widget.plots) p.id: p};
  late List<PlanPlot> _preview = widget.plan?.plots ?? const [];
  Timer? _debounce;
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
  void dispose() {
    _debounce?.cancel();
    _amount.dispose();
    _notes.dispose();
    super.dispose();
  }

  String _wire(DateTime d) => d.toIso8601String().substring(0, 10);

  Map<String, Object?>? _body() {
    final amount = Units.parse(_amount.text);
    if (_plotIds.isEmpty || _productId == null || amount == null || amount <= 0) return null;
    return {
      'planned_date': _wire(_day),
      'plot_ids': _plotIds,
      'product_id': _productId,
      'amount_kg_per_ha': amount,
      'notes': _notes.text.trim().isEmpty ? null : _notes.text.trim(),
    };
  }

  void _schedulePreview() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      final body = _body();
      final api = ref.read(fertilisingApiProvider);
      if (body == null || api == null) return;
      try {
        final preview = await api.previewPlan(body);
        if (mounted) setState(() => _preview = preview);
      } on Object {
        // The preview is a help only; saving reports errors.
      }
    });
  }

  Future<void> _choosePlots() async {
    final chosen = await showPlotPicker(
      context,
      plots: widget.plots,
      selected: _plotIds,
      groups: ref.read(allPlotGroupsProvider),
      fertiliserAreas: true,
    );
    if (chosen == null) return;
    _edit(() {
      _plotIds
        ..clear()
        ..addAll(chosen);
    });
    _schedulePreview();
  }

  Future<void> _save({String? status}) async {
    final l10n = AppLocalizations.of(context);
    final api = ref.read(fertilisingApiProvider);
    setState(() => _submitted = true);
    final body = _body();
    if (!checkForm(context, _form) || body == null || api == null) return;
    setState(() => _busy = true);
    try {
      var plan = await api.savePlan(_plan?.id, {...body, 'version': ?_plan?.version});
      if (status != null && status != plan.status) {
        plan = await api.patchPlan(plan.id, plan.version, status: status);
      }
      refreshFertilising(ref);
      // This device's own overview and tasks read the synced plan.
      unawaited(ref.read(servicesProvider)?.scheduler?.runNow());
      if (!mounted) return;
      setState(() {
        _dirty = false;
        _plan = plan;
        _preview = plan.plots;
      });
      showSnack(context, status == 'released' ? l10n.fertPlanReleasedHint : l10n.saved);
      if (widget.plan == null) context.pop();
    } on Object catch (e) {
      if (mounted) showSnack(context, errorText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _patch({String? status, bool? active}) async {
    final l10n = AppLocalizations.of(context);
    final plan = _plan;
    final api = ref.read(fertilisingApiProvider);
    if (plan == null || api == null) return;
    if (active == false) {
      final ok = await fertConfirm(
        context,
        title: l10n.fertPlanDelete,
        message: l10n.fertPlanDeleteHint,
        action: l10n.fertPlanDelete,
      );
      if (!ok) return;
    }
    setState(() => _busy = true);
    try {
      final updated = await api.patchPlan(plan.id, plan.version, status: status, active: active);
      refreshFertilising(ref);
      // This device's own overview and tasks read the synced plan.
      unawaited(ref.read(servicesProvider)?.scheduler?.runNow());
      if (!mounted) return;
      if (active == false) {
        context.pop();
        return;
      }
      setState(() {
        _plan = updated;
        _preview = updated.plots;
      });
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
    final plan = _plan;
    final status = plan?.status ?? 'draft';
    final amount = Units.parse(_amount.text) ?? 0;
    final total = _plotIds.fold(0.0, (s, id) {
      final p = _plotById[id];
      return s + (p == null ? 0 : amount * (p.areaM2Official ?? p.areaM2Calc) / 10000);
    });
    final fertiliser = widget.fertilisers.where((f) => f.id == _productId).firstOrNull;
    final product = fertiliser?.toProduct() ?? _chosen;

    return DiscardGuard(
      dirty: _dirty,
      child: Scaffold(
        appBar: PageBar(
          title: Text(plan == null ? l10n.fertPlanAdd : l10n.fertPlan),
          actions: [
            if (plan != null)
              PopupMenuButton<String>(
                enabled: !_busy,
                onSelected: (v) => switch (v) {
                  'draft' => _patch(status: 'draft'),
                  'delete' => _patch(active: false),
                  _ => null,
                },
                itemBuilder: (_) => [
                  if (status != 'draft')
                    PopupMenuItem(value: 'draft', child: Text(l10n.fertPlanWithdraw)),
                  PopupMenuItem(value: 'delete', child: Text(l10n.fertPlanDelete)),
                ],
              ),
            SaveAction(label: l10n.save, onPressed: _busy ? null : _save),
          ],
        ),
        body: Form(
          key: _form,
          autovalidateMode: _submitted ? AutovalidateMode.always : AutovalidateMode.disabled,
          onChanged: () {
            _edit(() {});
            _schedulePreview();
          },
          child: FormBody(
            children: [
              if (plan != null)
                Text(planStatusText(l10n, status), style: theme.textTheme.titleSmall),
              FormSection(
                title: l10n.fertWhat,
                children: [
                  FertiliserField(
                    options: [for (final f in widget.fertilisers) f.toProduct()],
                    value: _productId,
                    onChanged: (p) {
                      _edit(() => _chosen = p);
                      _schedulePreview();
                    },
                  ),
                  if (fertiliser != null && !fertiliser.hasContent) FieldNotice(l10n.fertNoContent),
                  TextFormField(
                    controller: _amount,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: l10n.fertAmountPerHa,
                      suffixText: 'kg/ha',
                    ),
                    validator: (v) {
                      final x = Units.parse(v ?? '');
                      return x == null || x <= 0 ? l10n.fertAmountRequired : null;
                    },
                  ),
                ],
              ),
              FormSection(
                title: l10n.sprayPlots,
                trailing: _plotIds.isEmpty ? null : _choosePlotsButton(l10n),
                children: [
                  FieldCheck(
                    error: _plotIds.isEmpty ? l10n.sprayPlotsRequired : null,
                    child: _plotIds.isEmpty ? _choosePlotsButton(l10n) : null,
                  ),
                  for (final id in _plotIds)
                    () {
                      final row = _preview.where((p) => p.plotId == id).firstOrNull;
                      final plot = _plotById[id];
                      final area = plot == null ? 0.0 : (plot.areaM2Official ?? plot.areaM2Calc);
                      return Card(
                        margin: EdgeInsets.zero,
                        child: ListTile(
                          title: Text(
                            '${plot?.name ?? l10n.sprayUnknown} · ${kg(amount * area / 10000, locale)}',
                          ),
                          subtitle: row == null
                              ? null
                              : Text(
                                  [
                                    if (row.needName != null && row.nLimit != null)
                                      l10n.fertPlanNLine(
                                        kgHa(row.applied['n_available'] ?? 0, locale),
                                        kgHa(row.planned['n_available'] ?? 0, locale),
                                        kgHa(row.nLimit!, locale),
                                      ),
                                    if (row.remainingN case final r?)
                                      l10n.fertRemaining(kgHa(r, locale)),
                                    if (row.recorded) l10n.fertPlanPlotRecorded,
                                    for (final w in row.warnings) fertWarningText(l10n, w, locale),
                                  ].join('\n'),
                                  style: row.warnings.isEmpty
                                      ? null
                                      : TextStyle(color: theme.colorScheme.error),
                                ),
                          trailing: IconButton(
                            tooltip: l10n.fertPlotRemove(plot?.name ?? l10n.sprayUnknown),
                            icon: const Icon(Icons.close),
                            onPressed: () {
                              _edit(() => _plotIds.remove(id));
                              _schedulePreview();
                            },
                          ),
                        ),
                      );
                    }(),
                  if (total > 0)
                    Text(
                      '${l10n.fertAmountTotal}: ${kg(total, locale)}',
                      style: theme.textTheme.titleSmall,
                    ),
                  if (product != null && amount > 0 && status != 'done')
                    MaterialNeedCard(
                      need: fertiliserPlanNeed(
                        product: product,
                        amountKgPerHa: amount,
                        plotIds: _plotIds,
                        plots: _plotById,
                        planId: plan?.id,
                        recorded: {
                          ...?ref.watch(fertRecordedPlotsProvider).value?[plan?.id],
                          for (final p in _preview)
                            if (plan != null && p.recorded) p.plotId,
                        },
                      ),
                      products: {product.id: product},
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
                        _schedulePreview();
                      }
                    },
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
              const SizedBox(height: 16),
              if (status == 'draft') ...[
                FilledButton.icon(
                  icon: const Icon(Icons.task_alt),
                  label: Text(l10n.fertPlanRelease),
                  onPressed: _busy ? null : () => _save(status: 'released'),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(l10n.fertPlanReleaseHint, style: theme.textTheme.bodySmall),
                ),
              ],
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
}
