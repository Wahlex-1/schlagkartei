import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/auth_controller.dart';
import '../../core/units.dart';
import '../../fertilising/fertilising.dart';
import '../../fertilising/fertilising_api.dart';
import '../../fertilising/fertilising_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../products/product.dart';
import '../products/product_texts.dart';
import '../products/products_screen.dart';
import '../stock/stock_section.dart';

/// Harvest year shown in the fertilising area; starts with the current one.
class FertSeason extends Notifier<int> {
  @override
  int build() => seasonOf(DateTime.now());

  void set(int season) => state = season;
}

final fertSeasonProvider = NotifierProvider<FertSeason, int>(FertSeason.new);

final fertilisingApiProvider = Provider<FertilisingApi?>((ref) {
  final api = ref.watch(servicesProvider)?.api;
  return api == null ? null : FertilisingApi(api);
});

final fertPlansProvider = StreamProvider<List<FertiliserPlanInfo>>((ref) {
  final repo = ref.watch(servicesProvider)?.fertilising;
  return repo?.watchPlans() ?? Stream.value(const []);
});

final fertRecordsProvider = StreamProvider.family<List<FertiliserRecordInfo>, int>((ref, season) {
  final repo = ref.watch(servicesProvider)?.fertilising;
  return repo?.watchRecords(season) ?? Stream.value(const []);
});

/// Plots with a record per fertiliser plan.
final fertRecordedPlotsProvider = StreamProvider<Map<String, Set<String>>>((ref) {
  final repo = ref.watch(servicesProvider)?.fertilising;
  return repo?.watchRecordedPlots() ?? Stream.value(const {});
});

/// Fertilisers of the product list (offline on mobile).
final fertiliserProductsProvider = Provider<List<ProductInfo>>((ref) {
  final all = ref.watch(productsProvider).value ?? const <ProductInfo>[];
  return [
    for (final p in all)
      if (p.kind == ProductKind.fertilizer) p,
  ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
});

/// Online data of the admin screens; invalidated after every change.
final fertCatalogProvider = FutureProvider.autoDispose<NeedCatalog>((ref) async {
  final api = ref.watch(fertilisingApiProvider);
  if (api == null) throw StateError('signed out');
  return api.catalog();
});

final fertNeedsProvider = FutureProvider.autoDispose.family<List<Need>, int>((ref, season) async {
  final api = ref.watch(fertilisingApiProvider);
  if (api == null) return const [];
  return api.needs(season);
});

final fertAdminPlansProvider = FutureProvider.autoDispose<List<PlanDetail>>((ref) async {
  final api = ref.watch(fertilisingApiProvider);
  if (api == null) return const [];
  return api.plans();
});

final fertEvaluationProvider = FutureProvider.autoDispose.family<Map<String, dynamic>, int>((
  ref,
  season,
) async {
  final api = ref.watch(fertilisingApiProvider);
  if (api == null) return const {};
  return api.evaluation(season);
});

final fertilisersProvider = FutureProvider.autoDispose<List<Fertiliser>>((ref) async {
  final api = ref.watch(fertilisingApiProvider);
  if (api == null) return const [];
  return api.fertilisers();
});

final fertZonesProvider = FutureProvider.autoDispose<List<Zone>>((ref) async {
  final api = ref.watch(fertilisingApiProvider);
  if (api == null) return const [];
  return api.zones();
});

/// After a change online: read everything of the area again.
void refreshFertilising(WidgetRef ref) {
  ref
    ..invalidate(fertNeedsProvider)
    ..invalidate(fertAdminPlansProvider)
    ..invalidate(fertEvaluationProvider)
    ..invalidate(fertilisersProvider)
    ..invalidate(fertZonesProvider)
    ..invalidate(fertRecordsProvider);
  // The web reads records from the server and does not see changes made there.
  if (ref.read(servicesProvider)?.fertilising case final RemoteFertilisingRepository r) {
    r.refresh();
    refreshStock(ref);
  }
}

const needKinds = ['vineyard', 'arable', 'grassland', 'field_forage', 'catch_crop'];

String needKindText(AppLocalizations l10n, String kind) => switch (kind) {
  'vineyard' => l10n.fertKindVineyard,
  'arable' => l10n.fertKindArable,
  'grassland' => l10n.fertKindGrassland,
  'field_forage' => l10n.fertKindFieldForage,
  'catch_crop' => l10n.fertKindCatchCrop,
  _ => kind,
};

String needFieldText(AppLocalizations l10n, String key) => switch (key) {
  'yield_class' => l10n.fertFieldYieldClass,
  'soil' => l10n.fertFieldSoil,
  'growth' => l10n.fertFieldGrowth,
  'soil_care' => l10n.fertFieldSoilCare,
  'alleys' => l10n.fertFieldAlleys,
  'organic_prev' => l10n.fertFieldOrganicPrev,
  'p2o5_removal' => l10n.fertFieldP2o5Removal,
  'crop' => l10n.fertFieldCrop,
  'target_yield_dt' || 'target_yield_dt_dm' => l10n.fertFieldTargetYield,
  'previous_crop' => l10n.fertFieldPreviousCrop,
  'catch_crop' => l10n.fertFieldCatchCrop,
  'nmin' => l10n.fertFieldNmin,
  'humus' => l10n.fertFieldHumus,
  'pasture_24h_pct' => l10n.fertFieldPasture24,
  'pasture_12h_pct' => l10n.fertFieldPasture12,
  'yield_dt_dm' => l10n.fertFieldYieldDm,
  'crude_protein_pct' => l10n.fertFieldProtein,
  'legumes' || 'legume_pct' => l10n.fertFieldLegumes,
  'soil_supply' => l10n.fertFieldSoilSupply,
  'pure_stand' => l10n.fertFieldPureStand,
  _ => key,
};

String needStepText(AppLocalizations l10n, String code) => switch (code) {
  'base' => l10n.fertStepBase,
  'yield' => l10n.fertStepYield,
  'soil' => l10n.fertFieldSoil,
  'growth' => l10n.fertFieldGrowth,
  'soil_care' => l10n.fertFieldSoilCare,
  'organic_prev' => l10n.fertFieldOrganicPrev,
  'nmin' => l10n.fertFieldNmin,
  'humus' => l10n.fertFieldHumus,
  'previous_crop' => l10n.fertFieldPreviousCrop,
  'catch_crop' => l10n.fertFieldCatchCrop,
  'soil_supply' => l10n.fertFieldSoilSupply,
  'legumes' => l10n.fertFieldLegumes,
  'cap' => l10n.fertStepCap,
  _ => code,
};

String planStatusText(AppLocalizations l10n, String status) => switch (status) {
  'released' => l10n.fertPlanReleased,
  'done' => l10n.fertPlanDone,
  _ => l10n.fertPlanDraft,
};

String _p(Map<String, dynamic> params, String key, String locale) => switch (params[key]) {
  final num n => Units.decimal(n.toDouble(), locale, digits: n == n.roundToDouble() ? 0 : 1),
  final List<dynamic> l => l.join(', '),
  final String s when RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(s) => formatDate(
    DateTime.parse(s),
    locale,
  ),
  // Month and day of a deadline: "10-01" is the 1st of October.
  final String s when RegExp(r'^\d{2}-\d{2}$').hasMatch(s) =>
    '${s.substring(3)}.${s.substring(0, 2)}.',
  final Object o => o.toString(),
  null => '',
};

/// Hints of plan preview and evaluation, by code.
String fertWarningText(AppLocalizations l10n, Warning w, String locale) {
  String p(String key) => _p(w.params, key, locale);
  return switch (w.code) {
    'no_need' => l10n.fertWarnNoNeed,
    'n_limit_exceeded' => l10n.fertWarnNLimit(p('applied'), p('limit')),
    'p2o5_exceeded' => l10n.fertWarnP2o5(p('applied'), p('limit')),
    'closed_period' => l10n.fertWarnClosed(p('start'), p('end')),
    'inputs_invalid' => l10n.fertWarnInputs,
    'unit_partly_red' => l10n.fertWarnPartlyRed,
    'need_undated' => l10n.fertWarnUndated,
    'need_after_deadline' => l10n.fertWarnAfterDeadline(p('deadline')),
    'need_after_first_dose' => l10n.fertWarnAfterFirstDose(p('first')),
    'need_missing_deadline' => l10n.fertWarnMissingDeadline(p('deadline')),
    'organic_plot_exceeded' => l10n.fertWarnOrganicPlot(p('plot'), p('applied'), p('limit')),
    'recorded_late' => l10n.fertWarnLate(p('days')),
    'records_without_need' => l10n.fertWarnRecordsWithoutNeed(p('plots')),
    'plots_without_need' => l10n.fertWarnPlotsWithoutNeed(p('plots')),
    'zones_unchecked' => l10n.fertWarnZonesUnchecked(p('count')),
    'plot_in_two_units' => l10n.fertWarnTwoUnits(p('plot'), p('units')),
    'red_exceeded' => l10n.fertWarnRed(p('applied'), p('allowed')),
    'organic_farm_exceeded' => l10n.fertWarnOrganicFarm(p('applied'), p('limit')),
    _ => w.code,
  };
}

String kg(double value, String locale, {int digits = 0}) =>
    '${Units.decimal(value, locale, digits: digits)} kg';

String kgHa(double value, String locale, {int digits = 0}) =>
    '${Units.decimal(value, locale, digits: digits)} kg/ha';

/// Asks before a change that cannot be taken back (a reversal stays).
Future<bool> fertConfirm(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async {
  final l10n = AppLocalizations.of(context);
  return await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(action)),
          ],
        ),
      ) ??
      false;
}

String skippedReasonText(AppLocalizations l10n, String reason) {
  if (reason == 'kind_changed') return l10n.fertSkippedKind;
  if (reason == 'catch_crop_yearly') return l10n.fertSkippedYearly;
  for (final field in const ['previous_crop', 'catch_crop', 'crop']) {
    if (!reason.startsWith('${field}_')) continue;
    final label = needFieldText(l10n, field);
    return switch (reason.substring(field.length + 1)) {
      'missing' || 'incomplete' => l10n.fertSkippedMissing(label),
      'different' => l10n.fertSkippedDifferent(label),
      _ => l10n.fertSkippedChoose(label),
    };
  }
  return reason;
}

/// Which units of last year must be entered anew, and why (ADR-109). Where only a
/// choice between fitting options is missing it is asked for here and [onCreate]
/// creates the unit (ADR-111).
Future<void> showSkippedNeeds(
  BuildContext context,
  List<SkippedNeed> skipped, {
  Future<bool> Function(SkippedNeed need, Map<String, String> values)? onCreate,
}) {
  final l10n = AppLocalizations.of(context);
  final choose = [
    for (final s in skipped)
      if (onCreate != null && s.canChoose) s,
  ];
  final rest = [
    for (final s in skipped)
      if (!choose.contains(s)) s,
  ];
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.fertSkippedTitle(skipped.length)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (choose.isNotEmpty) Text(l10n.fertSkippedAsk),
            for (final s in choose) _SkippedChoice(need: s, onCreate: onCreate!),
            if (rest.isNotEmpty) Text(l10n.fertSkippedHint),
            for (final s in rest)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(s.name),
                subtitle: Text([for (final r in s.reasons) skippedReasonText(l10n, r)].join('\n')),
              ),
          ],
        ),
      ),
      actions: [FilledButton(onPressed: () => Navigator.pop(context), child: Text(l10n.close))],
    ),
  );
}

/// The open choices of one unit. Last year's entry is preselected if it still fits;
/// nothing is created without the button.
class _SkippedChoice extends StatefulWidget {
  const _SkippedChoice({required this.need, required this.onCreate});

  final SkippedNeed need;
  final Future<bool> Function(SkippedNeed need, Map<String, String> values) onCreate;

  @override
  State<_SkippedChoice> createState() => _SkippedChoiceState();
}

class _SkippedChoiceState extends State<_SkippedChoice> {
  late final _values = <String, String>{
    for (final e in widget.need.fields.entries) e.key: ?e.value.previous,
  };
  var _busy = false;
  var _created = false;

  Future<void> _create() async {
    setState(() => _busy = true);
    final created = await widget.onCreate(widget.need, Map.of(_values));
    if (mounted) {
      setState(() {
        _busy = false;
        _created = created;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final fields = widget.need.fields;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.need.name, style: Theme.of(context).textTheme.titleSmall),
          for (final e in fields.entries)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: DropdownButtonFormField<String>(
                initialValue: _values[e.key],
                isExpanded: true,
                decoration: InputDecoration(labelText: needFieldText(l10n, e.key), isDense: true),
                items: [
                  for (final c in e.value.candidates)
                    DropdownMenuItem(
                      value: c,
                      child: Text(c, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: _busy || _created
                    ? null
                    : (v) => setState(() => v == null ? null : _values[e.key] = v),
              ),
            ),
          Align(
            alignment: Alignment.centerRight,
            child: _created
                ? Padding(padding: const EdgeInsets.all(8), child: Text(l10n.fertSkippedCreated))
                : TextButton(
                    onPressed: _busy || _values.length < fields.length ? null : _create,
                    child: Text(l10n.fertSkippedCreate),
                  ),
          ),
        ],
      ),
    );
  }
}
