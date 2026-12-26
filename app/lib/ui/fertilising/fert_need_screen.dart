import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/units.dart';
import '../../fertilising/fertilising_api.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../messages.dart';
import '../plots/plot_groups_screen.dart';
import '../plots/plot_picker_dialog.dart';
import '../plots/plots_screen.dart';
import '../widgets/app_page.dart';
import '../widgets/discard_guard.dart';
import '../widgets/form_parts.dart';
import '../widgets/sheet.dart' show pickDate;
import 'fert_texts.dart';

/// Düngebedarfsermittlung of one unit (Bewirtschaftungseinheit) or plot, after
/// the sheets of the N-Düngeplaner RLP (ADR-091). Online, `admin` only.
class FertNeedScreen extends ConsumerWidget {
  const FertNeedScreen({required this.season, this.needId, super.key});

  final int season;
  final String? needId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final catalog = ref.watch(fertCatalogProvider);
    final needs = ref.watch(fertNeedsProvider(season));
    final plots = ref.watch(plotsProvider);
    final error = catalog.error ?? needs.error ?? plots.error;
    if (!catalog.hasValue || !needs.hasValue || !plots.hasValue) {
      return Scaffold(
        appBar: PageBar(title: Text(l10n.fertNeedAdd)),
        body: Center(
          child: error == null ? const CircularProgressIndicator() : Text(errorText(l10n, error)),
        ),
      );
    }
    final need = needs.value!.where((n) => n.id == needId).firstOrNull;
    return _NeedForm(
      season: need?.season ?? season,
      catalog: catalog.value!,
      need: need,
      plots: plots.value!,
      others: [
        for (final n in needs.value!)
          if (n.id != needId) n,
      ],
    );
  }
}

class _NeedForm extends ConsumerStatefulWidget {
  const _NeedForm({
    required this.season,
    required this.catalog,
    required this.plots,
    required this.others,
    this.need,
  });

  final int season;
  final NeedCatalog catalog;
  final List<PlotInfo> plots;
  final List<Need> others;
  final Need? need;

  @override
  ConsumerState<_NeedForm> createState() => _NeedFormState();
}

class _NeedFormState extends ConsumerState<_NeedForm> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.need?.name ?? '');
  late var _kind = widget.need?.kind ?? 'vineyard';
  late final _plotIds = <String>[...?widget.need?.plotIds];
  late final _inputs = <String, Object?>{...?widget.need?.inputs};
  final _numbers = <String, TextEditingController>{};
  late final _nOverride = TextEditingController(text: plainNumber(widget.need?.nLimitOverride));
  late final _pOverride = TextEditingController(text: plainNumber(widget.need?.p2o5Override));
  late final _notes = TextEditingController(text: widget.need?.notes ?? '');
  late DateTime? _determinedOn = widget.need?.determinedOn;
  late final _plotById = {for (final p in widget.plots) p.id: p};
  NeedPreview? _preview;
  Object? _previewError;
  Timer? _debounce;
  var _busy = false;
  var _submitted = false;

  /// Something was entered; leaving asks first.
  var _dirty = false;

  void _edit(VoidCallback change) => setState(() {
    _dirty = true;
    change();
  });

  /// What the chosen plots say, only for a new need (ADR-109).
  NeedSuggestion? _suggestion;
  var _suggestRun = 0;
  var _kindChosen = false;

  /// Fields changed by hand: a suggestion never overwrites them.
  final _touched = <String>{};

  List<NeedField> get _fields => widget.catalog.fields[_kind] ?? const [];

  @override
  void initState() {
    super.initState();
    _fillDefaults();
    _schedulePreview();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    for (final c in [_name, _nOverride, _pOverride, _notes, ..._numbers.values]) {
      c.dispose();
    }
    super.dispose();
  }

  /// The suggestion for [key] as long as nobody chose something else.
  FieldSuggestion? _suggested(String key) =>
      _touched.contains(key) || _suggestion?.kind != _kind ? null : _suggestion?.fields[key];

  bool _mustChoose(String key) => _suggested(key)?.mustChoose ?? false;

  Future<void> _suggest() async {
    if (widget.need != null) return;
    final run = ++_suggestRun;
    NeedSuggestion? suggestion;
    if (_plotIds.isNotEmpty) {
      try {
        suggestion = await ref
            .read(fertilisingApiProvider)
            ?.suggestNeed(widget.season, List.of(_plotIds));
      } on Object {
        // Offline or a server before ADR-109: the form works without suggestions.
      }
    }
    if (!mounted || run != _suggestRun) return;
    setState(() {
      // Fields filled by the last suggestion go back to their default first.
      final before = _suggestion?.kind == _kind ? _suggestion!.fields.keys : const <String>[];
      _inputs.removeWhere((key, _) => before.contains(key) && !_touched.contains(key));
      _suggestion = suggestion;
      final kind = suggestion?.kind;
      if (kind != null && kind != _kind && !_kindChosen) {
        _switchKind(kind);
      } else {
        _fillDefaults();
        _applySuggestion();
      }
    });
    _schedulePreview();
  }

  void _applySuggestion() {
    if (_suggestion?.kind != _kind) return;
    for (final MapEntry(:key, value: s) in _suggestion!.fields.entries) {
      if (_touched.contains(key)) continue;
      if (s.status == SuggestionStatus.value) {
        _inputs[key] = s.value;
      } else if (s.mustChoose) {
        _inputs.remove(key);
      }
    }
  }

  void _switchKind(String kind) {
    _kind = kind;
    _inputs.clear();
    _touched.clear();
    for (final c in _numbers.values) {
      c.dispose();
    }
    _numbers.clear();
    _fillDefaults();
    _applySuggestion();
  }

  String? _helper(String key, AppLocalizations l10n) {
    final s = _suggested(key);
    if (s == null) return null;
    final found = s.found.join(', ');
    return switch (s.status) {
      SuggestionStatus.value => l10n.fertSuggestValue(s.found.isEmpty ? s.value ?? '' : found),
      SuggestionStatus.choose => l10n.fertSuggestChoose(found),
      SuggestionStatus.different => l10n.fertSuggestDifferent(found),
      SuggestionStatus.incomplete => l10n.fertSuggestIncomplete(found),
      SuggestionStatus.missing => l10n.fertSuggestMissing,
    };
  }

  void _fillDefaults() {
    for (final f in _fields) {
      if (f.type == 'number') {
        _numbers.putIfAbsent(
          f.key,
          () => TextEditingController(
            text: plainNumber(_inputs[f.key] as num? ?? f.defaultValue as num?),
          ),
        );
      } else if (!_inputs.containsKey(f.key) && f.defaultValue != null) {
        _inputs[f.key] = f.defaultValue;
      }
    }
  }

  Map<String, Object?> _collect() => {
    for (final f in _fields)
      if (f.type == 'number')
        if (Units.parse(_numbers[f.key]?.text ?? '') case final v?) f.key: v else ...{}
      else if (_inputs[f.key] != null)
        f.key: _inputs[f.key],
  };

  void _schedulePreview() {
    _debounce?.cancel();
    // Without the value the server would take the default and show a wrong limit.
    if (_fields.any((f) => _mustChoose(f.key))) {
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      final api = ref.read(fertilisingApiProvider);
      if (api == null) return;
      try {
        final preview = await api.previewNeed(widget.season, _kind, _collect());
        if (mounted) {
          setState(() {
            _preview = preview;
            _previewError = null;
          });
        }
      } on Object catch (e) {
        if (mounted) {
          setState(() {
            _preview = null;
            _previewError = e;
          });
        }
      }
    });
  }

  Future<void> _choosePlots() async {
    final taken = {for (final n in widget.others) ...n.plotIds};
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
      if (_name.text.trim().isEmpty && chosen.length == 1) {
        _name.text = _plotById[chosen.single]?.name ?? '';
      }
    });
    unawaited(_suggest());
    final twice = [
      for (final id in chosen)
        if (taken.contains(id)) _plotById[id]?.name ?? id,
    ];
    if (twice.isNotEmpty && mounted) {
      showSnack(context, AppLocalizations.of(context).fertPlotsInOtherUnit(twice.join(', ')));
    }
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final api = ref.read(fertilisingApiProvider);
    setState(() => _submitted = true);
    if (!checkForm(context, _form) || _plotIds.isEmpty || api == null) return;
    final need = widget.need;
    String? day(DateTime? d) => d?.toIso8601String().substring(0, 10);
    setState(() => _busy = true);
    try {
      await api.saveNeed(need?.id, {
        'season': widget.season,
        'name': _name.text.trim(),
        'kind': _kind,
        'plot_ids': _plotIds,
        'inputs': _collect(),
        'n_limit_override': Units.parse(_nOverride.text),
        'p2o5_override': Units.parse(_pOverride.text),
        'determined_on': day(_determinedOn),
        'notes': _notes.text.trim().isEmpty ? null : _notes.text.trim(),
        'version': ?need?.version,
      });
      refreshFertilising(ref);
      if (mounted) context.pop();
    } on Object catch (e) {
      if (mounted) showSnack(context, errorText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final need = widget.need;
    if (need == null) return;
    final ok = await fertConfirm(
      context,
      title: l10n.fertNeedDelete,
      message: l10n.fertNeedDeleteHint(need.name),
      action: l10n.fertNeedDelete,
    );
    if (!ok) return;
    try {
      await ref.read(fertilisingApiProvider)?.deleteNeed(need.id);
      refreshFertilising(ref);
      if (mounted) context.pop();
    } on Object catch (e) {
      if (mounted) showSnack(context, errorText(l10n, e));
    }
  }

  Widget _field(NeedField f, AppLocalizations l10n) {
    final label = needFieldText(l10n, f.key);
    switch (f.type) {
      case 'choice':
        final value = _inputs[f.key] as String?;
        final fitting = _suggested(f.key)?.candidates ?? const <String>[];
        final options = [
          // What fits the plots comes first.
          for (final o in f.options)
            if (fitting.contains(o.label)) o,
          for (final o in f.options)
            if (!fitting.contains(o.label)) o,
        ];
        return DropdownButtonFormField<String>(
          key: ValueKey('$_kind/${f.key}/$_suggestRun'),
          initialValue: f.options.any((o) => o.label == value) ? value : null,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: label,
            helperText: _helper(f.key, l10n),
            helperMaxLines: 4,
          ),
          items: [
            for (final o in options)
              DropdownMenuItem(
                value: o.label,
                child: Text(o.label, overflow: TextOverflow.ellipsis),
              ),
          ],
          validator: (v) => (f.defaultValue == null || _mustChoose(f.key)) && v == null
              ? l10n.fertRequired
              : null,
          onChanged: (v) {
            _edit(() {
              _inputs[f.key] = v;
              _touched.add(f.key);
            });
            _schedulePreview();
          },
        );
      case 'bool':
        return SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(label),
          value: _inputs[f.key] as bool? ?? false,
          onChanged: (v) {
            _edit(() => _inputs[f.key] = v);
            _schedulePreview();
          },
        );
      default:
        String? hint;
        // An empty target yield takes the base yield of the crop.
        final crop = f.defaultValue == null ? _inputs['crop'] : null;
        if (crop is String) {
          final options = _fields.where((x) => x.key == 'crop').firstOrNull?.options ?? const [];
          final base = options.where((o) => o.label == crop).firstOrNull?.baseYield;
          if (base != null) hint = plainNumber(base);
        }
        return TextFormField(
          controller: _numbers[f.key],
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: label, suffixText: f.unit, hintText: hint),
          validator: (v) =>
              v != null && v.trim().isNotEmpty && Units.parse(v) == null ? l10n.fertNumber : null,
          onChanged: (_) => _schedulePreview(),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);
    final chooseFirst = _fields.any((f) => _mustChoose(f.key));
    final preview = chooseFirst ? null : _preview;
    final area = _plotIds.fold(0.0, (s, id) {
      final p = _plotById[id];
      return s + (p == null ? 0 : (p.areaM2Official ?? p.areaM2Calc));
    });
    final nOverride = Units.parse(_nOverride.text);

    return DiscardGuard(
      dirty: _dirty,
      child: Scaffold(
        appBar: PageBar(
          title: Text(widget.need == null ? l10n.fertNeedAdd : widget.need!.name),
          actions: [
            if (widget.need != null)
              IconButton(
                tooltip: l10n.fertNeedDelete,
                icon: const Icon(Icons.delete_outline),
                onPressed: _busy ? null : _delete,
              ),
            SaveAction(label: l10n.save, onPressed: _busy ? null : _save),
          ],
        ),
        body: Form(
          key: _form,
          autovalidateMode: _submitted ? AutovalidateMode.always : AutovalidateMode.disabled,
          onChanged: () => _edit(() {}),
          child: FormBody(
            children: [
              Text(l10n.fertSeasonShort(widget.season), style: theme.textTheme.titleSmall),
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
                            children: [
                              for (final id in _plotIds)
                                InputChip(
                                  label: Text(_plotById[id]?.name ?? l10n.sprayUnknown),
                                  onDeleted: () {
                                    _edit(() => _plotIds.remove(id));
                                    unawaited(_suggest());
                                  },
                                ),
                            ],
                          ),
                  ),
                  if (area > 0)
                    Text(
                      '${l10n.reportAreaHa}: ${Units.hectares(area, locale)}',
                      style: theme.textTheme.titleSmall,
                    ),
                  TextFormField(
                    controller: _name,
                    decoration: InputDecoration(labelText: l10n.fertUnitName),
                    validator: (v) => (v ?? '').trim().isEmpty ? l10n.fertRequired : null,
                  ),
                  DropdownButtonFormField<String>(
                    key: ValueKey('kind/$_suggestRun'),
                    initialValue: _kind,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: l10n.fertKind,
                      helperText: !_kindChosen && _suggestion?.kind == _kind
                          ? l10n.fertSuggestKind
                          : null,
                    ),
                    items: [
                      for (final k in needKinds)
                        DropdownMenuItem(value: k, child: Text(needKindText(l10n, k))),
                    ],
                    onChanged: (v) {
                      if (v == null || v == _kind) return;
                      _edit(() {
                        _kindChosen = true;
                        _switchKind(v);
                      });
                      _schedulePreview();
                    },
                  ),
                  if (_suggestion != null && _suggestion!.kind == null) Text(l10n.fertSuggestMixed),
                ],
              ),
              FormSection(
                title: l10n.fertNeedInputs,
                children: [for (final f in _fields) _field(f, l10n)],
              ),
              FormSection(
                title: l10n.fertNeedResult,
                children: [
                  Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: preview == null
                          ? Text(
                              chooseFirst
                                  ? l10n.fertChooseFirst
                                  : _previewError == null
                                  ? '…'
                                  : l10n.fertWarnInputs,
                              style: theme.textTheme.bodySmall,
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                for (final (code, value) in preview.steps)
                                  Row(
                                    children: [
                                      Expanded(child: Text(needStepText(l10n, code))),
                                      Text(kgHa(value, locale, digits: 1)),
                                    ],
                                  ),
                                const Divider(),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        l10n.fertNLimit,
                                        style: theme.textTheme.titleSmall,
                                      ),
                                    ),
                                    Text(
                                      kgHa(preview.nLimit, locale, digits: 1),
                                      style: theme.textTheme.titleSmall,
                                    ),
                                  ],
                                ),
                                Row(
                                  children: [
                                    Expanded(child: Text(l10n.fertP2o5Removal)),
                                    Text(kgHa(preview.p2o5, locale, digits: 1)),
                                  ],
                                ),
                                if (preview.depth case final depth?)
                                  Text(l10n.fertNminDepth(depth), style: theme.textTheme.bodySmall),
                                if (area > 0)
                                  Text(
                                    l10n.fertForArea(
                                      kg((nOverride ?? preview.nLimit) * area / 10000, locale),
                                    ),
                                    style: theme.textTheme.bodySmall,
                                  ),
                              ],
                            ),
                    ),
                  ),
                ],
              ),
              MoreDetails(
                filled:
                    _determinedOn != null ||
                    [_nOverride, _pOverride, _notes].any((c) => c.text.isNotEmpty),
                children: [
                  PickField(
                    label: l10n.fertDeterminedLabel,
                    value: _determinedOn == null ? null : fullDayText(l10n, _determinedOn!, locale),
                    onTap: () async {
                      final initial = _determinedOn ?? DateTime.now();
                      final picked = await pickDate(
                        context: context,
                        initialDate: initial,
                        firstDate: DateTime(widget.season - 1),
                        lastDate: DateTime(widget.season, 12, 31),
                        locale: Locale(locale.split('-').first),
                      );
                      if (picked != null) {
                        _edit(
                          () => _determinedOn = DateTime.utc(picked.year, picked.month, picked.day),
                        );
                      }
                    },
                  ),
                  Text(l10n.fertOverrides, style: theme.textTheme.titleSmall),
                  Text(l10n.fertOverridesHint, style: theme.textTheme.bodySmall),
                  FieldRow(
                    children: [
                      TextFormField(
                        controller: _nOverride,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(
                          labelText: l10n.fertNLimit,
                          suffixText: 'kg/ha',
                        ),
                        validator: _optionalNumber,
                      ),
                      TextFormField(
                        controller: _pOverride,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(
                          labelText: l10n.fertP2o5Removal,
                          suffixText: 'kg/ha',
                        ),
                        validator: _optionalNumber,
                      ),
                    ],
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
      ),
    );
  }

  /// Something unreadable must not silently count as "calculated value".
  String? _optionalNumber(String? v) => v != null && v.trim().isNotEmpty && Units.parse(v) == null
      ? AppLocalizations.of(context).fertNumber
      : null;

  Widget _choosePlotsButton(AppLocalizations l10n) => AddPartButton(
    icon: Icons.checklist,
    label: l10n.sprayPlotsChoose,
    onPressed: _choosePlots,
    empty: _plotIds.isEmpty,
  );
}
