import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/units.dart';
import '../../fertilising/fertilising_api.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../products/product.dart';
import '../../sync/server_features.dart';
import '../messages.dart';
import '../products/add_product.dart';
import '../products/product_dialogs.dart';
import '../products/product_texts.dart';
import '../widgets/app_page.dart';
import '../widgets/form_parts.dart';
import '../widgets/inset_group.dart';
import '../widgets/sheet.dart';
import 'fert_texts.dart';

// --- fertilisers ---------------------------------------------------------------------

/// Fertilisers with their content; own ones or from the RLP list (ADR-091).
class FertilisersScreen extends ConsumerWidget {
  const FertilisersScreen({super.key});

  Future<void> _fromCatalog(BuildContext context, WidgetRef ref, List<Fertiliser> have) async {
    final l10n = AppLocalizations.of(context);
    final api = ref.read(fertilisingApiProvider);
    if (api == null) return;
    try {
      final catalog = await ref.read(fertCatalogProvider.future);
      if (!context.mounted) return;
      final names = {for (final f in have) f.name};
      final chosen = await showAppSheet<List<String>>(
        context,
        builder: (_) => CatalogPicker(
          fertilisers: [
            for (final f in catalog.fertilisers)
              if (!names.contains(f.name)) f,
          ],
        ),
      );
      if (chosen == null || chosen.isEmpty) return;
      await api.addFromCatalog(chosen);
      refreshFertilising(ref);
    } on Object catch (e) {
      if (context.mounted) showSnack(context, errorText(l10n, e));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final fertilisers = ref.watch(fertilisersProvider);
    String c(double? v) => v == null ? '–' : Units.decimal(v, locale, digits: v % 1 == 0 ? 0 : 2);
    return Scaffold(
      appBar: PageBar(
        title: Text(l10n.fertFertilisers),
        actions: [
          PageAction(
            label: l10n.fertFromCatalog,
            icon: Icons.library_add_outlined,
            onPressed: () => _fromCatalog(context, ref, fertilisers.value ?? const []),
          ),
          AddAction(
            tooltip: l10n.fertFertiliserAdd,
            onPressed: () => showAppSheet<Fertiliser>(
              context,
              builder: (_) => const FertiliserForm(fertiliser: null),
            ),
          ),
        ],
      ),
      body: switch (fertilisers) {
        AsyncData(:final value) when value.isEmpty => Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Text(l10n.fertFertilisersEmpty, textAlign: TextAlign.center),
          ),
        ),
        AsyncData(:final value) => ListView(
          padding: const EdgeInsets.only(top: 8, bottom: 96),
          children: [
            InsetGroup(
              footer: l10n.fertContentHint,
              dividerIndent: 16,
              children: [
                for (final f in value)
                  ListTile(
                    title: Text(f.name),
                    subtitle: Text(
                      f.hasContent
                          ? l10n.fertContentLine(c(f.n), c(f.effect), c(f.p2o5), c(f.k2o))
                          : l10n.fertNoContent,
                    ),
                    enabled: f.active,
                    trailing: f.solidOrganic ? const Icon(Icons.compost_outlined) : null,
                    onTap: () => showAppSheet<Fertiliser>(
                      context,
                      builder: (_) => FertiliserForm(fertiliser: f),
                    ),
                  ),
              ],
            ),
          ],
        ),
        AsyncError(:final error) => Center(child: Text(errorText(l10n, error))),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

/// Fertilisers of the RLP list; returns the chosen names.
class CatalogPicker extends StatefulWidget {
  const CatalogPicker({required this.fertilisers, this.single = false, super.key});

  final List<CatalogFertiliser> fertilisers;

  /// One tap chooses one, for a form that needs a single fertiliser (ADR-110).
  final bool single;

  @override
  State<CatalogPicker> createState() => _CatalogPickerState();
}

class _CatalogPickerState extends State<CatalogPicker> {
  final _chosen = <String>{};
  var _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    String c(double v) => Units.decimal(v, locale, digits: v % 1 == 0 ? 0 : 2);
    final shown = [
      for (final f in widget.fertilisers)
        if (_query.isEmpty || f.name.toLowerCase().contains(_query)) f,
    ];
    return Scaffold(
      appBar: PageBar(
        title: Text(l10n.fertFromCatalog),
        actions: [
          if (!widget.single)
            TextButton(
              onPressed: _chosen.isEmpty ? null : () => Navigator.pop(context, _chosen.toList()),
              child: Text(l10n.fertAddCount(_chosen.length)),
            ),
        ],
      ),
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: l10n.productsSearch,
                isDense: true,
              ),
              onChanged: (q) => setState(() => _query = q.trim().toLowerCase()),
            ),
          ),
          for (final f in shown)
            if (widget.single)
              ListTile(
                title: Text(f.name),
                subtitle: Text(l10n.fertContentLine(c(f.n), c(f.effect), c(f.p2o5), c(f.k2o))),
                onTap: () => Navigator.pop(context, [f.name]),
              )
            else
              CheckboxListTile(
                value: _chosen.contains(f.name),
                title: Text(f.name),
                subtitle: Text(l10n.fertContentLine(c(f.n), c(f.effect), c(f.p2o5), c(f.k2o))),
                onChanged: (v) =>
                    setState(() => v == true ? _chosen.add(f.name) : _chosen.remove(f.name)),
              ),
        ],
      ),
    );
  }
}

/// Creates ([fertiliser] null) or changes a fertiliser; returns the saved one.
class FertiliserForm extends ConsumerStatefulWidget {
  const FertiliserForm({required this.fertiliser, super.key});

  final Fertiliser? fertiliser;

  @override
  ConsumerState<FertiliserForm> createState() => _FertiliserFormState();
}

class _FertiliserFormState extends ConsumerState<FertiliserForm> {
  final _form = GlobalKey<FormState>();
  late final f = widget.fertiliser;
  late final _name = TextEditingController(text: f?.name ?? '');
  late final _n = TextEditingController(text: plainNumber(f?.n));
  late final _effect = TextEditingController(text: plainNumber(f?.effect ?? 100));
  late final _p = TextEditingController(text: plainNumber(f?.p2o5 ?? 0));
  late final _k = TextEditingController(text: plainNumber(f?.k2o ?? 0));
  late final _notes = TextEditingController(text: f?.notes ?? '');
  late var _unit = f?.unit ?? ProductUnit.kg;
  late final _package = TextEditingController(text: plainNumber(f?.packageSize, digits: 3));
  late final _density = TextEditingController(text: plainNumber(f?.densityKgPerL, digits: 3));
  late var _solid = f?.solidOrganic ?? false;
  late var _active = f?.active ?? true;
  var _apply = false;
  var _busy = false;
  var _submitted = false;

  @override
  void dispose() {
    for (final c in [_name, _n, _effect, _p, _k, _notes, _package, _density]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _contentChanged =>
      f != null &&
      f!.n != null &&
      (Units.parse(_n.text) != f!.n ||
          Units.parse(_effect.text) != f!.effect ||
          Units.parse(_p.text) != f!.p2o5 ||
          Units.parse(_k.text) != f!.k2o);

  /// Whether the server knows unit, package and density here (ADR-110).
  bool get _stocked =>
      ref.read(serverFeaturesProvider).value?.contains(ServerFeature.materialCosts) ?? false;

  /// Records can follow a new content, and one in litres also its density: that also
  /// books what could not be converted before.
  bool get _canApply =>
      _contentChanged || (f != null && _stocked && (_unit == ProductUnit.l || _unit != f!.unit));

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final api = ref.read(fertilisingApiProvider);
    setState(() => _submitted = true);
    if (!checkForm(context, _form) || api == null) return;
    final body = <String, Object?>{
      'name': _name.text.trim(),
      'n_per_dt': Units.parse(_n.text),
      'n_effect_pct': Units.parse(_effect.text),
      'p2o5_per_dt': Units.parse(_p.text) ?? 0,
      'k2o_per_dt': Units.parse(_k.text) ?? 0,
      'solid_organic': _solid,
      'notes': _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      if (_stocked) ...{
        'unit': _unit.name,
        'package_size': Units.parse(_package.text),
        // Kept when the unit is changed for a moment and back.
        if (_unit == ProductUnit.l) 'density_kg_per_l': Units.parse(_density.text),
      },
    };
    setState(() => _busy = true);
    try {
      final Fertiliser saved;
      if (f == null) {
        saved = await api.createFertiliser(body);
      } else {
        saved = await api.updateFertiliser(f!.id, {
          ...body,
          'version': f!.version,
          'active': _active,
          if (_apply && _canApply) 'apply_to_season': ref.read(fertSeasonProvider),
        });
        if (saved.corrected > 0 && mounted) {
          showSnack(context, l10n.fertCorrected(saved.corrected));
        }
      }
      refreshFertilising(ref);
      refreshProducts(ref);
      if (mounted) Navigator.pop(context, saved);
    } on Object catch (e) {
      if (mounted) showSnack(context, errorText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    String? number(String? v, {bool required = false, double max = 100}) {
      final x = Units.parse(v ?? '');
      if (x == null) return required ? l10n.fertRequired : null;
      return x < 0 || x > max ? l10n.fertNumber : null;
    }

    Widget field(TextEditingController c, String label, {bool required = false}) => TextFormField(
      controller: c,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: label, suffixText: '%'),
      validator: (v) => number(v, required: required),
    );

    return Scaffold(
      appBar: PageBar(
        title: Text(f == null ? l10n.fertFertiliserAdd : f!.name),
        actions: [SaveAction(label: l10n.save, onPressed: _busy ? null : _save)],
      ),
      body: Form(
        key: _form,
        onChanged: () => setState(() {}),
        autovalidateMode: _submitted ? AutovalidateMode.always : AutovalidateMode.disabled,
        child: FormBody(
          children: [
            const SizedBox(height: 8),
            TextFormField(
              controller: _name,
              decoration: InputDecoration(labelText: l10n.fertName),
              validator: (v) => (v ?? '').trim().isEmpty ? l10n.fertRequired : null,
            ),
            FormSection(
              title: l10n.fertContent,
              children: [
                FieldRow(
                  minWidth: 140,
                  children: [
                    field(_n, l10n.fertN, required: true),
                    field(_effect, l10n.fertEffect, required: true),
                  ],
                ),
                FieldRow(
                  minWidth: 140,
                  children: [field(_p, l10n.fertP2o5), field(_k, l10n.fertK2o)],
                ),
                Text(l10n.fertContentHint, style: Theme.of(context).textTheme.bodySmall),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.fertSolid),
                  subtitle: Text(l10n.fertSolidHint),
                  value: _solid,
                  onChanged: (v) => setState(() => _solid = v),
                ),
              ],
            ),
            if (ref.watch(serverFeaturesProvider).value?.contains(ServerFeature.materialCosts) ??
                false)
              FormSection(
                title: l10n.fertStockUnit,
                children: [
                  SegmentedButton<ProductUnit>(
                    segments: [
                      for (final u in ProductUnit.values)
                        ButtonSegment(value: u, label: Text(productUnitText(l10n, u))),
                    ],
                    selected: {_unit},
                    onSelectionChanged: (v) => setState(() => _unit = v.single),
                  ),
                  if (_unit == ProductUnit.l) DensityField(controller: _density),
                  TextFormField(
                    controller: _package,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: l10n.productPackageSize(productUnitText(l10n, _unit)),
                    ),
                    validator: (v) {
                      if ((v ?? '').trim().isEmpty) return null;
                      final size = Units.parse(v!);
                      return size == null || size <= 0 ? l10n.stockInvalidNumber : null;
                    },
                  ),
                ],
              ),
            if (_canApply)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.fertApplyToSeason(ref.watch(fertSeasonProvider))),
                subtitle: Text(l10n.fertApplyToSeasonHint),
                value: _apply,
                onChanged: (v) => setState(() => _apply = v ?? false),
              ),
            MoreFields(
              contents: f == null ? l10n.noteLabel : l10n.fertFertiliserMoreContents,
              hasValue: _notes.text.isNotEmpty || !_active,
              children: [
                if (f != null)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.fertActive),
                    value: _active,
                    onChanged: (v) => setState(() => _active = v),
                  ),
                TextFormField(
                  controller: _notes,
                  minLines: 1,
                  maxLines: 4,
                  decoration: InputDecoration(labelText: l10n.sprayNotes),
                ),
              ],
            ),
            SaveAtEnd(label: l10n.save, onPressed: _busy ? null : _save),
          ],
        ),
      ),
    );
  }
}

// --- nitrate and phosphate areas ------------------------------------------------------

/// Which plots lie in the red and yellow areas; measured against the state's
/// map, overridable per plot (ADR-091).
class FertZonesScreen extends ConsumerStatefulWidget {
  const FertZonesScreen({super.key});

  @override
  ConsumerState<FertZonesScreen> createState() => _FertZonesScreenState();
}

class _FertZonesScreenState extends ConsumerState<FertZonesScreen> {
  var _busy = false;

  Future<void> _run(Future<void> Function(FertilisingApi api) action) async {
    final l10n = AppLocalizations.of(context);
    final api = ref.read(fertilisingApiProvider);
    if (api == null) return;
    setState(() => _busy = true);
    try {
      await action(api);
      refreshFertilising(ref);
    } on Object catch (e) {
      if (mounted) showSnack(context, errorText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _override(Zone z) async {
    final l10n = AppLocalizations.of(context);
    final choice = await showDialog<(bool?, bool?)>(
      context: context,
      builder: (context) => _ZoneDialog(zone: z),
    );
    if (choice == null) return;
    await _run((api) => api.overrideZone(z.plotId, nitrate: choice.$1, phosphate: choice.$2));
    if (mounted) showSnack(context, l10n.saved);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final zones = ref.watch(fertZonesProvider);
    String share(double? v) => v == null ? '–' : '${Units.decimal(v * 100, locale, digits: 0)} %';
    final checked = zones.value
        ?.map((z) => z.checkedAt)
        .whereType<DateTime>()
        .fold<DateTime?>(null, (a, b) => a == null || b.isAfter(a) ? b : a);
    return Scaffold(
      appBar: PageBar(
        title: Text(l10n.fertZones),
        actions: [
          PageAction(
            label: l10n.fertZonesRefresh,
            icon: Icons.sync,
            onPressed: _busy ? null : () => _run((api) => api.refreshZones()),
          ),
        ],
      ),
      body: switch (zones) {
        AsyncData(:final value) => ListView(
          padding: const EdgeInsets.only(top: 8, bottom: 32),
          children: [
            if (_busy) const LinearProgressIndicator(),
            InsetGroup(
              header: checked == null
                  ? l10n.fertZonesNever
                  : l10n.fertZonesChecked(formatDate(checked.toLocal(), locale)),
              footer: l10n.fertZonesHint,
              dividerIndent: 16,
              children: [
                for (final z in value)
                  ListTile(
                    title: Text(z.plotName),
                    subtitle: Text(
                      '${l10n.fertRed}: ${share(z.nitrateShare)}'
                      '${z.nitrateOverride == null ? '' : ' · ${l10n.fertByHand}'}\n'
                      '${l10n.fertYellow}: ${share(z.phosphateShare)}'
                      '${z.phosphateOverride == null ? '' : ' · ${l10n.fertByHand}'}',
                    ),
                    isThreeLine: true,
                    trailing: Wrap(
                      spacing: 4,
                      children: [
                        if (z.nitrate)
                          Chip(
                            label: Text(
                              l10n.fertRed,
                              style: const TextStyle(color: Colors.black87),
                            ),
                            backgroundColor: Colors.red.shade100,
                          ),
                        if (z.phosphate)
                          Chip(
                            label: Text(
                              l10n.fertYellow,
                              style: const TextStyle(color: Colors.black87),
                            ),
                            backgroundColor: Colors.yellow.shade200,
                          ),
                      ],
                    ),
                    onTap: _busy ? null : () => _override(z),
                  ),
              ],
            ),
          ],
        ),
        AsyncError(:final error) => Center(child: Text(errorText(l10n, error))),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _ZoneDialog extends StatefulWidget {
  const _ZoneDialog({required this.zone});

  final Zone zone;

  @override
  State<_ZoneDialog> createState() => _ZoneDialogState();
}

class _ZoneDialogState extends State<_ZoneDialog> {
  late bool? _nitrate = widget.zone.nitrateOverride;
  late bool? _phosphate = widget.zone.phosphateOverride;

  Widget _choice(String label, bool? value, ValueChanged<bool?> onChanged) {
    final l10n = AppLocalizations.of(context);
    return DropdownButtonFormField<int>(
      initialValue: value == null ? 0 : (value ? 1 : 2),
      decoration: InputDecoration(labelText: label),
      items: [
        DropdownMenuItem(value: 0, child: Text(l10n.fertZoneAuto)),
        DropdownMenuItem(value: 1, child: Text(l10n.fertZoneInside)),
        DropdownMenuItem(value: 2, child: Text(l10n.fertZoneOutside)),
      ],
      onChanged: (v) => onChanged(switch (v) {
        1 => true,
        2 => false,
        _ => null,
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.zone.plotName),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _choice(l10n.fertRed, _nitrate, (v) => setState(() => _nitrate = v)),
          const SizedBox(height: 12),
          _choice(l10n.fertYellow, _phosphate, (v) => setState(() => _phosphate = v)),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(
          onPressed: () => Navigator.pop(context, (_nitrate, _phosphate)),
          child: Text(l10n.save),
        ),
      ],
    );
  }
}

// --- rules and deadlines --------------------------------------------------------------

/// Limits and deadlines of the DüV/LDüV RLP per harvest year; every value can be
/// overridden, and the evaluation always uses the values in force now (ADR-091).
class FertRulesScreen extends ConsumerStatefulWidget {
  const FertRulesScreen({super.key});

  @override
  ConsumerState<FertRulesScreen> createState() => _FertRulesScreenState();
}

class _FertRulesScreenState extends ConsumerState<FertRulesScreen> {
  final _form = GlobalKey<FormState>();
  var _submitted = false;
  RulesState? _state;
  Object? _error;
  final _fields = <String, TextEditingController>{};
  var _busy = false;
  int? _season;

  static const _numbers = [
    'vine_n_cap',
    'red_reduction_pct',
    'red_alt_mineral_max',
    'red_alt_total_max',
    'organic_n_max',
    'record_days',
  ];
  static const _days = ['need_deadline_red', 'summary_deadline'];
  static const _periods = [
    'closed_arable',
    'closed_vineyard',
    'closed_grassland',
    'closed_grassland_red',
    'closed_solid',
  ];

  @override
  void dispose() {
    for (final c in _fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load(int season) async {
    _season = season;
    final api = ref.read(fertilisingApiProvider);
    if (api == null) return;
    try {
      final state = await api.rules(season);
      if (!mounted) return;
      setState(() {
        _state = state;
        _error = null;
        for (final key in [..._numbers, ..._days]) {
          _controller(key).text = _show(state.rules[key]);
        }
        for (final key in _periods) {
          final p = state.rules[key] as Map<String, dynamic>;
          _controller('$key.start').text = _show(p['start']);
          _controller('$key.end').text = _show(p['end']);
        }
      });
    } on Object catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  TextEditingController _controller(String key) =>
      _fields.putIfAbsent(key, TextEditingController.new);

  /// Month-days as "31.03.", numbers with a decimal comma.
  static String _show(Object? v) => switch (v) {
    final String s when s.length == 5 => '${s.substring(3)}.${s.substring(0, 2)}.',
    final num n => plainNumber(n),
    _ => '',
  };

  static String? _monthDay(String text) {
    final m = RegExp(r'^\s*(\d{1,2})\.(\d{1,2})\.?\s*$').firstMatch(text);
    if (m == null) return null;
    final day = int.parse(m[1]!);
    final month = int.parse(m[2]!);
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    return '${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';
  }

  Future<void> _save({bool reset = false}) async {
    final l10n = AppLocalizations.of(context);
    final api = ref.read(fertilisingApiProvider);
    final state = _state;
    final season = _season;
    if (api == null || state == null || season == null) return;
    final overrides = <String, Object?>{};
    if (!reset) {
      setState(() => _submitted = true);
      if (!checkForm(context, _form)) return;
      for (final key in _numbers) {
        final v = Units.parse(_controller(key).text);
        if (v == null) return;
        if (v != (state.defaults[key] as num).toDouble()) {
          overrides[key] = key == 'record_days' ? v.round() : v;
        }
      }
      for (final key in _days) {
        final v = _monthDay(_controller(key).text);
        if (v == null) return;
        if (v != state.defaults[key]) overrides[key] = v;
      }
      for (final key in _periods) {
        final start = _monthDay(_controller('$key.start').text);
        final end = _monthDay(_controller('$key.end').text);
        if (start == null || end == null) return;
        final d = state.defaults[key] as Map<String, dynamic>;
        if (start != d['start'] || end != d['end']) overrides[key] = {'start': start, 'end': end};
      }
    }
    setState(() => _busy = true);
    try {
      await api.saveRules(season, state.version, overrides);
      refreshFertilising(ref);
      await _load(season);
      if (mounted) showSnack(context, l10n.saved);
    } on Object catch (e) {
      if (mounted) showSnack(context, errorText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _ruleText(AppLocalizations l10n, String key) => switch (key) {
    'vine_n_cap' => l10n.fertRuleVineCap,
    'red_reduction_pct' => l10n.fertRuleRedReduction,
    'red_alt_mineral_max' => l10n.fertRuleRedMineral,
    'red_alt_total_max' => l10n.fertRuleRedTotal,
    'organic_n_max' => l10n.fertRuleOrganic,
    'record_days' => l10n.fertRuleRecordDays,
    'need_deadline_red' => l10n.fertRuleNeedDeadline,
    'summary_deadline' => l10n.fertRuleSummary,
    'closed_arable' => l10n.fertRuleClosedArable,
    'closed_vineyard' => l10n.fertRuleClosedVineyard,
    'closed_grassland' => l10n.fertRuleClosedGrassland,
    'closed_grassland_red' => l10n.fertRuleClosedGrasslandRed,
    'closed_solid' => l10n.fertRuleClosedSolid,
    _ => key,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final season = ref.watch(fertSeasonProvider);
    if (season != _season) Future.microtask(() => _load(season));
    final state = _state;
    String unit(String key) => switch (key) {
      'red_reduction_pct' => '%',
      'record_days' => l10n.fertDays,
      _ => 'kg N/ha',
    };
    Widget hint(String key) {
      final d = state?.defaults[key];
      final text = d is Map ? '${_show(d['start'])} – ${_show(d['end'])}' : _show(d);
      final changed = state?.overrides.containsKey(key) ?? false;
      return Text(
        changed ? l10n.fertRuleChanged(text) : l10n.fertRuleDefault(text),
        style: TextStyle(
          fontSize: 12,
          color: changed ? Theme.of(context).colorScheme.tertiary : null,
        ),
      );
    }

    Widget withHint(String key, Widget field) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [field, const SizedBox(height: 4), hint(key)],
    );
    Widget day(String key, String label) => TextFormField(
      controller: _controller(key),
      decoration: InputDecoration(labelText: label, hintText: 'TT.MM.'),
      validator: (v) => _monthDay(v ?? '') == null ? l10n.fertMonthDay : null,
    );

    return Scaffold(
      appBar: PageBar(
        title: Text('${l10n.fertRules} · ${l10n.fertSeasonShort(season)}'),
        actions: [
          PopupMenuButton<String>(
            enabled: !_busy,
            onSelected: (_) => _save(reset: true),
            itemBuilder: (_) => [PopupMenuItem(value: 'reset', child: Text(l10n.fertRulesReset))],
          ),
          SaveAction(label: l10n.save, onPressed: _busy || state == null ? null : _save),
        ],
      ),
      body: _error != null
          ? Center(child: Text(errorText(l10n, _error!)))
          : state == null
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _form,
              autovalidateMode: _submitted ? AutovalidateMode.always : AutovalidateMode.disabled,
              child: FormBody(
                children: [
                  Text(l10n.fertRulesHint, style: Theme.of(context).textTheme.bodySmall),
                  FormSection(
                    title: l10n.fertLimits,
                    children: [
                      for (final key in _numbers)
                        withHint(
                          key,
                          TextFormField(
                            controller: _controller(key),
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: InputDecoration(
                              labelText: _ruleText(l10n, key),
                              suffixText: unit(key),
                            ),
                            validator: (v) => Units.parse(v ?? '') == null ? l10n.fertNumber : null,
                          ),
                        ),
                    ],
                  ),
                  FormSection(
                    title: l10n.fertDeadlines,
                    children: [
                      for (final key in _days) withHint(key, day(key, _ruleText(l10n, key))),
                    ],
                  ),
                  FormSection(
                    title: l10n.fertClosedPeriods,
                    children: [
                      for (final key in _periods)
                        withHint(
                          key,
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(_ruleText(l10n, key)),
                              const SizedBox(height: 8),
                              FieldRow(
                                minWidth: 120,
                                children: [
                                  day('$key.start', l10n.fertFrom),
                                  day('$key.end', l10n.fertTo),
                                ],
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  SaveAtEnd(label: l10n.save, onPressed: _busy ? null : _save),
                ],
              ),
            ),
    );
  }
}
