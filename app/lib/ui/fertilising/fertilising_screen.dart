import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../assistant/prefill.dart';
import '../../auth/auth_controller.dart';
import '../../core/units.dart';
import '../../data/database.dart';
import '../../export/file_saver.dart';
import '../../fertilising/fertilising.dart';
import '../../fertilising/fertilising_api.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../../sync/server_features.dart';
import '../messages.dart';
import '../plots/plots_screen.dart';
import '../products/product_texts.dart';
import '../widgets/inset_group.dart';
import '../work/work_session_texts.dart';
import 'fert_texts.dart';

enum _Tab { records, needs, plans, evaluation }

/// Fertilising after the DüV (ADR-091). Staff see and add records; the farm
/// manager also determines the need, plans, evaluates and exports.
class FertilisingScreen extends ConsumerStatefulWidget {
  const FertilisingScreen({super.key});

  @override
  ConsumerState<FertilisingScreen> createState() => _FertilisingScreenState();
}

class _FertilisingScreenState extends ConsumerState<FertilisingScreen> {
  var _tab = _Tab.records;
  var _busy = false;

  Future<void> _export(String format) async {
    final l10n = AppLocalizations.of(context);
    final api = ref.read(fertilisingApiProvider);
    final season = ref.read(fertSeasonProvider);
    if (api == null) return;
    final box = context.findRenderObject() as RenderBox?;
    final origin = box == null ? null : box.localToGlobal(Offset.zero) & box.size;
    setState(() => _busy = true);
    try {
      final bytes = await api.export(season, format);
      await saveFile(
        bytes,
        'duengung_$season.$format',
        format == 'pdf'
            ? 'application/pdf'
            : 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        origin: origin,
      );
    } on Object catch (e) {
      if (mounted) showSnack(context, errorText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isAdmin = ref.watch(servicesProvider)?.session.isAdmin ?? false;
    final season = ref.watch(fertSeasonProvider);
    ref.watch(serverFeaturesProvider);
    final now = seasonOf(DateTime.now());
    final tab = isAdmin ? _tab : _Tab.records;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.fertTitle),
        actions: [
          DropdownButton<int>(
            value: season,
            underline: const SizedBox.shrink(),
            items: [
              for (var y = now + 1; y >= now - 4; y--)
                DropdownMenuItem(value: y, child: Text(l10n.fertSeasonShort(y))),
            ],
            onChanged: (v) => ref.read(fertSeasonProvider.notifier).set(v ?? season),
          ),
          if (isAdmin)
            PopupMenuButton<String>(
              enabled: !_busy,
              onSelected: (v) => switch (v) {
                'pdf' || 'xlsx' => _export(v),
                'done' => context.push(
                  '/tasks/new',
                  extra: const TaskPrefill(done: true, workTypeKey: 'fertilising'),
                ),
                final path => context.push(path),
              },
              itemBuilder: (_) => [
                // A finished task with its records and working hours (ADR-112).
                if (ref.read(serverFeaturesProvider).value?.contains(ServerFeature.doneTasks) ??
                    false) ...[
                  PopupMenuItem(value: 'done', child: Text(l10n.taskAddDone)),
                  const PopupMenuDivider(),
                ],
                PopupMenuItem(value: '/fertilising/fertilisers', child: Text(l10n.fertFertilisers)),
                PopupMenuItem(value: '/fertilising/zones', child: Text(l10n.fertZones)),
                PopupMenuItem(value: '/fertilising/rules', child: Text(l10n.fertRules)),
                const PopupMenuDivider(),
                PopupMenuItem(value: 'pdf', child: Text(l10n.fertExportPdf)),
                PopupMenuItem(value: 'xlsx', child: Text(l10n.fertExportXlsx)),
              ],
            ),
        ],
        bottom: isAdmin
            ? PreferredSize(
                preferredSize: const Size.fromHeight(52),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SegmentedButton<_Tab>(
                      showSelectedIcon: false,
                      segments: [
                        ButtonSegment(value: _Tab.records, label: Text(l10n.fertRecords)),
                        ButtonSegment(value: _Tab.needs, label: Text(l10n.fertNeeds)),
                        ButtonSegment(value: _Tab.plans, label: Text(l10n.fertPlans)),
                        ButtonSegment(value: _Tab.evaluation, label: Text(l10n.fertEvaluation)),
                      ],
                      selected: {tab},
                      onSelectionChanged: (s) => setState(() => _tab = s.single),
                    ),
                  ),
                ),
              )
            : null,
      ),
      floatingActionButton: switch (tab) {
        _Tab.records => FloatingActionButton.extended(
          icon: const Icon(Icons.add),
          label: Text(l10n.fertRecordAdd),
          onPressed: () => context.push('/fertilising/records/new'),
        ),
        _Tab.needs => FloatingActionButton.extended(
          icon: const Icon(Icons.add),
          label: Text(l10n.fertNeedAdd),
          onPressed: () => context.push('/fertilising/needs/new'),
        ),
        _Tab.plans => FloatingActionButton.extended(
          icon: const Icon(Icons.add),
          label: Text(l10n.fertPlanAdd),
          onPressed: () => context.push('/fertilising/plans/new'),
        ),
        _Tab.evaluation => null,
      },
      body: switch (tab) {
        _Tab.records => _RecordsList(season: season),
        _Tab.needs => _NeedsList(season: season),
        _Tab.plans => const _PlansList(),
        _Tab.evaluation => _EvaluationView(season: season),
      },
    );
  }
}

Widget _loading<T>(AsyncValue<T> value, AppLocalizations l10n, Widget Function(T data) builder) =>
    switch (value) {
      AsyncData(:final value) => builder(value),
      AsyncError(:final error) => Center(
        child: Padding(padding: const EdgeInsets.all(24), child: Text(errorText(l10n, error))),
      ),
      _ => const Center(child: CircularProgressIndicator()),
    };

Widget _empty(String text) => Center(
  child: Padding(
    padding: const EdgeInsets.all(32),
    child: Text(text, textAlign: TextAlign.center),
  ),
);

class _RecordsList extends ConsumerWidget {
  const _RecordsList({required this.season});

  final int season;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final plots = {for (final p in ref.watch(plotsProvider).value ?? const <PlotInfo>[]) p.id: p};
    final products = {for (final p in ref.watch(fertiliserProductsProvider)) p.id: p.name};
    final names = ref.watch(personNamesProvider).value ?? const <String, String>{};
    return _loading(ref.watch(fertRecordsProvider(season)), l10n, (all) {
      final records = validFertiliserRecords(all);
      if (records.isEmpty) return _empty(l10n.fertRecordsEmpty);
      final total = records.fold(0.0, (s, r) => s + r.amountKg);
      return ListView(
        padding: const EdgeInsets.only(top: 8, bottom: 96),
        children: [
          InsetGroup(
            header: l10n.fertRecordsHeader(records.length, kg(total, locale)),
            dividerIndent: 16,
            children: [
              for (final r in records)
                ListTile(
                  title: Text(
                    '${plots[r.plotId]?.name ?? l10n.sprayUnknown} · '
                    '${r.productName ?? products[r.productId] ?? l10n.sprayUnknown}',
                  ),
                  subtitle: Text(
                    [
                      '${formatDate(r.appliedOn, locale)} · ${kgHa(r.amountKgPerHa, locale)} · '
                          '${kg(r.amountKg, locale)} · ${Units.area(r.areaM2, locale)}',
                      ?names[r.applicatorUserId],
                      ?r.notes,
                      ...r.warnings,
                      if (r.syncState == RowSyncState.rejected)
                        l10n.fertRejected(r.rejectReason ?? ''),
                    ].join('\n'),
                  ),
                  isThreeLine: true,
                  trailing: switch (r.syncState) {
                    RowSyncState.pending => const Icon(Icons.cloud_upload_outlined, size: 18),
                    RowSyncState.rejected => Icon(
                      Icons.error_outline,
                      size: 18,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    _ =>
                      r.warnings.isEmpty
                          ? null
                          : Icon(
                              Icons.warning_amber,
                              size: 18,
                              color: Theme.of(context).colorScheme.error,
                            ),
                  },
                  onTap: () => context.push('/fertilising/records/${r.id}?season=${r.season}'),
                ),
            ],
          ),
        ],
      );
    });
  }
}

class _NeedsList extends ConsumerWidget {
  const _NeedsList({required this.season});

  final int season;

  /// Copies what is not there yet; [missing] asks first, as the list already has units.
  Future<void> _copy(BuildContext context, WidgetRef ref, {List<String> missing = const []}) async {
    final l10n = AppLocalizations.of(context);
    if (missing.isNotEmpty) {
      final confirmed = await fertConfirm(
        context,
        title: l10n.fertNeedsCopy(season - 1),
        message: '${l10n.fertNeedsMissingConfirm}\n\n${missing.join('\n')}',
        action: l10n.fertSkippedCreate,
      );
      if (!confirmed || !context.mounted) return;
    }
    try {
      final api = ref.read(fertilisingApiProvider);
      final skipped = await api?.copyNeeds(season - 1, season);
      // Before the refresh: with the first need the list replaces this button.
      if (context.mounted && skipped != null && skipped.isNotEmpty) {
        await showSkippedNeeds(
          context,
          skipped,
          onCreate: (need, values) async {
            try {
              final open = await api!.copyNeeds(
                season - 1,
                season,
                choices: {need.needId!: values},
              );
              return open.isEmpty;
            } on Object catch (e) {
              if (context.mounted) showSnack(context, errorText(l10n, e));
              return false;
            }
          },
        );
      }
      refreshFertilising(ref);
    } on Object catch (e) {
      if (context.mounted) showSnack(context, errorText(l10n, e));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    return _loading(ref.watch(fertNeedsProvider(season)), l10n, (needs) {
      if (needs.isEmpty) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(l10n.fertNeedsEmpty, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  icon: const Icon(Icons.copy_all),
                  label: Text(l10n.fertNeedsCopy(season - 1)),
                  onPressed: () => _copy(context, ref),
                ),
              ],
            ),
          ),
        );
      }
      final area = needs.fold(0.0, (s, n) => s + n.areaM2);
      // Units skipped in an earlier copy stay within reach (ADR-111).
      final current = {for (final p in ref.watch(plotsProvider).value ?? const <PlotInfo>[]) p.id};
      final names = {for (final n in needs) n.name};
      final missing = [
        for (final n in ref.watch(fertNeedsProvider(season - 1)).value ?? const <Need>[])
          if (!names.contains(n.name) && n.plotIds.any(current.contains)) n.name,
      ];
      return ListView(
        padding: const EdgeInsets.only(top: 8, bottom: 96),
        children: [
          if (missing.isNotEmpty)
            InsetGroup(
              children: [
                ListTile(
                  leading: const Icon(Icons.copy_all),
                  title: Text(l10n.fertNeedsCopy(season - 1)),
                  subtitle: Text(l10n.fertNeedsMissing(missing.length, season - 1)),
                  onTap: () => _copy(context, ref, missing: missing),
                ),
              ],
            ),
          InsetGroup(
            header: l10n.fertNeedsHeader(needs.length, Units.hectares(area, locale)),
            footer: l10n.fertNeedsHint,
            dividerIndent: 16,
            children: [
              for (final n in needs)
                ListTile(
                  title: Text(n.name),
                  subtitle: Text(
                    [
                      '${needKindText(l10n, n.kind)} · ${Units.hectares(n.areaM2, locale)}',
                      if (n.determinedOn case final d?)
                        l10n.fertDeterminedOn(formatDate(d, locale)),
                    ].join('\n'),
                  ),
                  trailing: Text(
                    n.nLimit == null ? '–' : kgHa(n.nLimit!, locale),
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontStyle: n.nLimitOverride != null ? FontStyle.italic : null,
                    ),
                  ),
                  onTap: () => context.push('/fertilising/needs/${n.id}?season=$season'),
                ),
            ],
          ),
        ],
      );
    });
  }
}

class _PlansList extends ConsumerWidget {
  const _PlansList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    return _loading(ref.watch(fertAdminPlansProvider), l10n, (plans) {
      if (plans.isEmpty) return _empty(l10n.fertPlansEmpty);
      return ListView(
        padding: const EdgeInsets.only(top: 8, bottom: 96),
        children: [
          InsetGroup(
            dividerIndent: 16,
            children: [
              for (final p in plans)
                ListTile(
                  title: Text('${formatDate(p.plannedDate, locale)} · ${p.productName}'),
                  subtitle: Text(
                    '${kgHa(p.amountKgPerHa, locale)} · ${kg(p.totalKg, locale)} · '
                    '${l10n.fertPlotCount(p.plotIds.length)}\n${planStatusText(l10n, p.status)}',
                  ),
                  isThreeLine: true,
                  trailing: p.plots.any((x) => x.warnings.isNotEmpty)
                      ? Icon(Icons.warning_amber, color: Theme.of(context).colorScheme.error)
                      : null,
                  onTap: () => context.push('/fertilising/plans/${p.id}'),
                ),
            ],
          ),
        ],
      );
    });
  }
}

class _EvaluationView extends ConsumerWidget {
  const _EvaluationView({required this.season});

  final int season;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);
    return _loading(ref.watch(fertEvaluationProvider(season)), l10n, (ev) {
      double n(Object? v) => (v as num?)?.toDouble() ?? 0;
      final warnings = [
        for (final w in ev['warnings'] as List<dynamic>? ?? const [])
          Warning.fromJson(w as Map<String, dynamic>),
      ];
      final red = ev['red'] as Map<String, dynamic>? ?? const {};
      final farm = ev['farm'] as Map<String, dynamic>? ?? const {};
      final rules = ev['rules'] as Map<String, dynamic>? ?? const {};
      final units = ev['units'] as List<dynamic>? ?? const [];
      final redApplied = red['applied'] as Map<String, dynamic>? ?? const {};
      final summary = farm['summary_deadline'] as String?;
      return ListView(
        padding: const EdgeInsets.only(top: 8, bottom: 32),
        children: [
          if (warnings.isNotEmpty)
            InsetGroup(
              header: l10n.fertWarnings,
              dividerIndent: 16,
              children: [
                for (final w in warnings)
                  ListTile(
                    leading: Icon(Icons.warning_amber, color: theme.colorScheme.error),
                    title: Text(fertWarningText(l10n, w, locale)),
                  ),
              ],
            ),
          FactGroup(header: l10n.fertFarm, [
            (l10n.fertAreaWithNeed, Units.hectares(n(farm['area_ha']) * 10000, locale)),
            (
              l10n.fertOrganicAverage,
              '${kgHa(n(farm['organic_avg']), locale, digits: 1)} '
                  '(${l10n.fertAtMost(kgHa(n(rules['organic_n_max']), locale))})',
            ),
            if (summary != null)
              (l10n.fertSummaryDeadline, formatDate(DateTime.parse(summary), locale)),
          ]),
          if (n(red['area_ha']) > 0)
            FactGroup(header: l10n.fertRedAreas, [
              (l10n.fertArea, Units.hectares(n(red['area_ha']) * 10000, locale)),
              (l10n.fertLimitSum, kg(n(red['limit_kg']), locale)),
              (
                l10n.fertAllowed(Units.decimal(n(rules['red_reduction_pct']), locale, digits: 0)),
                kg(n(red['allowed_kg']), locale),
              ),
              (l10n.fertAppliedAvailable, kg(n(redApplied['n_available']), locale)),
              (
                l10n.fertAlternative(
                  Units.decimal(n(rules['red_alt_mineral_max']), locale, digits: 0),
                  Units.decimal(n(rules['red_alt_total_max']), locale, digits: 0),
                ),
                '${kgHa(n(red['mineral_avg']), locale, digits: 1)} / '
                    '${kgHa(n(red['total_avg']), locale, digits: 1)}',
              ),
              (l10n.fertResult, red['ok'] == true ? l10n.fertResultOk : l10n.fertResultExceeded),
            ]),
          InsetGroup(
            header: l10n.fertUnits,
            dividerIndent: 16,
            children: [
              for (final u in units.cast<Map<String, dynamic>>())
                () {
                  final applied = u['applied'] as Map<String, dynamic>? ?? const {};
                  final unitWarnings = [
                    for (final w in u['warnings'] as List<dynamic>? ?? const [])
                      Warning.fromJson(w as Map<String, dynamic>),
                  ];
                  final limit = u['n_limit'] as num?;
                  return ListTile(
                    title: Text(u['name'] as String),
                    subtitle: Text(
                      [
                        '${Units.hectares(n(u['area_m2']), locale)} · '
                            '${l10n.fertNAvailable}: ${kgHa(n(applied['n_available']), locale)} '
                            '/ ${limit == null ? '–' : kgHa(limit.toDouble(), locale)}',
                        '${l10n.fertP2o5}: ${kgHa(n(applied['p2o5']), locale)}'
                            ' / ${kgHa(n(u['p2o5_limit']), locale)}',
                        for (final w in unitWarnings) fertWarningText(l10n, w, locale),
                      ].join('\n'),
                    ),
                    isThreeLine: true,
                    trailing: unitWarnings.isEmpty
                        ? const Icon(Icons.check_circle_outline)
                        : Icon(Icons.warning_amber, color: theme.colorScheme.error),
                  );
                }(),
            ],
          ),
        ],
      );
    });
  }
}

/// Used by the task screen and the work map: what to spread where (ADR-091).
class FertiliserPlanCard extends ConsumerWidget {
  const FertiliserPlanCard({required this.planId, required this.plotIds, super.key});

  final String planId;
  final List<String> plotIds;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final plan = ref.watch(fertPlansProvider).value?.where((p) => p.id == planId).firstOrNull;
    if (plan == null) return const SizedBox.shrink();
    final plots = {for (final p in ref.watch(plotsProvider).value ?? const <PlotInfo>[]) p.id: p};
    final product = ref
        .watch(fertiliserProductsProvider)
        .where((p) => p.id == plan.productId)
        .firstOrNull;
    final rows = [
      for (final id in plotIds)
        if (plots[id] case final plot?)
          (plot.name, plan.kgFor(plot.areaM2Official ?? plot.areaM2Calc)),
    ];
    final total = rows.fold(0.0, (s, r) => s + r.$2);
    return FactGroup(header: l10n.fertTaskHeader, [
      (l10n.fertFertiliser, product?.name ?? l10n.sprayUnknown),
      (l10n.fertAmountPerHa, kgHa(plan.amountKgPerHa, locale, digits: 1)),
      (l10n.fertAmountTotal, kg(total, locale)),
      for (final (name, amount) in rows) (name, kg(amount, locale)),
      if (plan.notes case final notes?) (l10n.sprayNotes, notes),
    ]);
  }
}

/// Starts recording a plan's dose from its task.
void recordFromTask(BuildContext context, {required String planId, required String taskId}) =>
    unawaited(context.push('/fertilising/records/new?plan=$planId&task=$taskId'));
