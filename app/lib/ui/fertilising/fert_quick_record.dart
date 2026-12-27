import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/auth_controller.dart';
import '../../core/ids.dart';
import '../../core/units.dart';
import '../../farm/modules.dart';
import '../../fertilising/fertilising.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../../sync/server_features.dart';
import '../../tasks/task.dart';
import '../../tasks/task_record.dart';
import '../../work/work_session.dart';
import '../messages.dart';
import '../plots/plots_screen.dart';
import '../products/product_texts.dart';
import '../spray/application_texts.dart';
import '../spray/spray_texts.dart';
import '../stock/material_need_view.dart';
import '../tasks/material_task.dart';
import '../tasks/record_flow.dart';
import '../tasks/record_tick.dart';
import '../tasks/task_texts.dart';
import '../widgets/form_parts.dart';
import '../widgets/sheet.dart';
import '../work/work_session_texts.dart';
import 'fert_texts.dart';

/// The way past the record: none after a request for it, ticking without it, or
/// later when the work is stored already.
enum FertWithout { none, tick, later }

/// What was chosen in the confirmation; [details] are the plots for the full form.
typedef FertQuickAnswer = ({bool without, List<String>? details});

/// Confirms the fertilising of [task] for [plotIds] (ADR-114, ADR-124): fertilisers,
/// amounts and day are known and can be changed. [more] are further open plots to add. Stores
/// the records and ticks the plots itself; null when it was closed.
Future<FertQuickAnswer?> showFertQuickRecord(
  BuildContext context, {
  required TaskInfo task,
  required List<String> plotIds,
  List<String> more = const [],
  FertWithout without = FertWithout.none,
}) => showAppSheet<FertQuickAnswer>(
  context,
  builder: (_) => _QuickRecord(task: task, plotIds: plotIds, more: more, without: without),
);

class _QuickRecord extends ConsumerStatefulWidget {
  const _QuickRecord({
    required this.task,
    required this.plotIds,
    required this.more,
    required this.without,
  });

  /// With its materials, as `materialTaskProvider` gives it.
  final TaskInfo task;
  final List<String> plotIds;
  final List<String> more;
  final FertWithout without;

  @override
  ConsumerState<_QuickRecord> createState() => _QuickRecordState();
}

class _QuickRecordState extends ConsumerState<_QuickRecord> {
  late final _work = taskWork(
    widget.task.id,
    ref.read(workSessionsProvider).value ?? const <WorkSessionInfo>[],
    widget.plotIds,
  );
  late var _day = _work?.day ?? berlinToday();
  late final _amounts = [
    for (final m in widget.task.materials)
      (material: m, kg: TextEditingController(text: plainNumber(m.amountPerHa, digits: 2))),
  ];
  late final _checked = {
    for (final id in widget.plotIds)
      // Plots of another day need a record of their own.
      if (!(_work?.otherDays.contains(id) ?? false)) id,
  };
  var _busy = false;

  @override
  void dispose() {
    for (final a in _amounts) {
      a.kg.dispose();
    }
    super.dispose();
  }

  Future<void> _save(List<PlotInfo> plots, String applicatorId) async {
    final l10n = AppLocalizations.of(context);
    final services = ref.read(servicesProvider);
    if (services == null) return;
    final me = services.session.user.id;
    final ids = [for (final p in plots) p.id];
    final ticks = recordTicks(ref, widget.task, ids, day: _day);
    setState(() => _busy = true);
    try {
      await services.fertilising.save([
        for (final a in _amounts)
          if (Units.parse(a.kg.text) case final amount?)
            for (final p in plots)
              FertiliserRecordInfo(
                id: newId(),
                plotId: p.id,
                productId: a.material.productId,
                appliedOn: _day,
                season: seasonOf(_day),
                amountKgPerHa: amount,
                areaM2: plotAreaM2(p),
                planId: planOfRecord(ref, widget.task),
                taskId: widget.task.id,
                applicatorUserId: applicatorId,
                createdBy: me,
              ),
      ]);
    } on Object catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        showSheetError(context, errorText(l10n, e));
      }
      return;
    }
    final failed = await storeTicks(services, ticks);
    if (!mounted) return;
    refreshFertilising(ref);
    showSnack(context, failed == null ? l10n.saved : taskErrorText(l10n, failed));
    Navigator.pop(context, (without: false, details: null));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);
    final session = ref.watch(servicesProvider)?.session;
    final byId = {for (final p in ref.watch(plotsProvider).value ?? const <PlotInfo>[]) p.id: p};
    final records = ref.watch(taskRecordsProvider)[widget.task.id];
    // Recorded by someone else meanwhile: not a second time.
    final plots = [
      for (final id in {...widget.plotIds, ...widget.more})
        if (byId[id] case final plot? when !(records?.recorded.contains(id) ?? false)) plot,
    ];
    final chosen = [
      for (final p in plots)
        if (_checked.contains(p.id)) p,
    ];
    final products = {for (final p in ref.watch(fertiliserProductsProvider)) p.id: p};
    final spread = [
      for (final (:material, kg: field) in _amounts)
        (
          field: field,
          product: products[material.productId],
          name: products[material.productId]?.name ?? material.productName ?? l10n.sprayUnknown,
          perHa: switch (Units.parse(field.text)) {
            final v? when v >= 0 => v,
            _ => null,
          },
        ),
    ];
    final valid = spread.every((s) => s.perHa != null);
    // "200 kg", with several fertilisers "KAS 200 kg · Kali 50 kg".
    String amounts(Iterable<PlotInfo> plots) => [
      for (final s in spread)
        [
          if (spread.length > 1) s.name,
          kg(
            plots.fold(0, (sum, p) => sum + (s.perHa ?? 0) * plotAreaM2(p) / Units.m2PerHa),
            locale,
          ),
        ].join(' '),
    ].join(' · ');
    final stockKnown =
        (ref.watch(farmModulesProvider).value ?? FarmModules.defaults).stock &&
        (ref.watch(serverFeaturesProvider).value?.contains(ServerFeature.materialCosts) ?? false);
    final applicators = ref.watch(applicatorsProvider);
    final me = session?.user;
    final crew = _work?.crewIds ?? const <String>[];
    // Others may only be entered by `admin`; whoever fills it in goes first.
    final other = !(session?.isAdmin ?? false) || crew.isEmpty || crew.contains(me?.id)
        ? null
        : applicators.value?.where((a) => crew.contains(a.id)).firstOrNull;
    final waiting = (session?.isAdmin ?? false) && crew.isNotEmpty && applicators.isLoading;
    final maybe = {
      ...?records?.maybeRecorded([for (final p in chosen) p.id], _day),
    };

    return SheetForm(
      title: Text(l10n.fertRecordAdd),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(
          onPressed: _busy || waiting || !valid || chosen.isEmpty || me == null
              ? null
              : () => _save(chosen, other?.id ?? me.id),
          child: Text(l10n.save),
        ),
      ],
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${l10n.fertApplicator}: ${other?.name ?? me?.displayName ?? ''}',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          DateField(
            label: l10n.fertDate,
            value: _day,
            first: DateTime(_day.year - 1),
            last: berlinToday(),
            onChanged: (day) => setState(() => _day = day),
          ),
          for (final s in spread) ...[
            const SizedBox(height: 12),
            Text(s.name, style: theme.textTheme.titleMedium),
            if (s.product case final product? when stockKnown && product.fromKg(1) == null)
              Text(
                unconvertibleText(l10n, product),
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
              ),
            const SizedBox(height: 6),
            TextField(
              controller: s.field,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: l10n.fertAmountPerHa,
                suffixText: 'kg/ha',
                errorText: s.perHa == null ? l10n.fertAmountRequired : null,
              ),
              onChanged: (_) => setState(() {}),
            ),
          ],
          const SizedBox(height: 8),
          for (final p in plots)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              value: _checked.contains(p.id),
              title: Text(p.name),
              subtitle: Text(amounts([p])),
              onChanged: (v) => setState(() => v! ? _checked.add(p.id) : _checked.remove(p.id)),
            ),
          if (chosen.length > 1)
            Text('${l10n.fertAmountTotal}: ${amounts(chosen)}', style: theme.textTheme.titleSmall),
          if (maybe.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                l10n.recordMaybeThere(
                  formatDate(_day, locale),
                  [
                    for (final p in chosen)
                      if (maybe.contains(p.id)) p.name,
                  ].join(', '),
                ),
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: _busy
                ? null
                : () => Navigator.pop(context, (
                    without: false,
                    details: [for (final p in chosen) p.id],
                  )),
            child: Text(l10n.recordMoreDetails),
          ),
          if (widget.without != FertWithout.none) ...[
            TextButton(
              onPressed: _busy
                  ? null
                  : () => Navigator.pop(context, (without: true, details: null)),
              child: Text(
                widget.without == FertWithout.later ? l10n.recordLater : l10n.recordWithout,
              ),
            ),
            if (widget.without == FertWithout.tick)
              Text(
                l10n.recordWithoutHint,
                style: theme.textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
          ],
        ],
      ),
    );
  }
}
