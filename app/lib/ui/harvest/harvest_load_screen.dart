import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/auth_controller.dart';
import '../../core/ids.dart';
import '../../core/units.dart';
import '../../data/database.dart' show RowSyncState;
import '../../harvest/harvest.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../fertilising/fert_texts.dart' show fertConfirm;
import '../messages.dart';
import '../plots/plot_groups_screen.dart';
import '../plots/plot_picker_dialog.dart';
import '../plots/plots_screen.dart';
import '../products/product_texts.dart';
import '../spray/spray_texts.dart';
import '../widgets/app_page.dart';
import '../widgets/discard_guard.dart';
import '../widgets/form_parts.dart';
import '../widgets/select_field.dart';
import 'harvest_parts.dart';

/// Records loads of the harvest, offline on mobile (ADR-131). With [loadId] a load
/// is changed: reversal plus the load as it should read (CLAUDE.md rule 2).
class HarvestLoadScreen extends ConsumerWidget {
  const HarvestLoadScreen({this.loadId, this.plotId, super.key});

  final String? loadId;

  /// Plot to start with.
  final String? plotId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final data = ref.watch(harvestProvider);
    final plots = ref.watch(plotsProvider);
    final title = Text(loadId == null ? l10n.harvestAdd : l10n.harvestEdit);
    if (!data.hasValue || !plots.hasValue) {
      final error = data.error ?? plots.error;
      return Scaffold(
        appBar: PageBar(title: title),
        body: Center(
          child: error == null ? const CircularProgressIndicator() : Text(errorText(l10n, error)),
        ),
      );
    }
    return _LoadGate(loadId: loadId, plotId: plotId, title: title);
  }
}

/// Keeps the load the form was opened with: saving replaces it while the form closes.
class _LoadGate extends ConsumerStatefulWidget {
  const _LoadGate({required this.loadId, required this.plotId, required this.title});

  final String? loadId;
  final String? plotId;
  final Widget title;

  @override
  ConsumerState<_LoadGate> createState() => _LoadGateState();
}

class _LoadGateState extends ConsumerState<_LoadGate> {
  late final load = ref
      .read(harvestProvider)
      .requireValue
      .loads
      .where((l) => l.id == widget.loadId)
      .firstOrNull;

  @override
  Widget build(BuildContext context) {
    if (widget.loadId != null && load == null) {
      return Scaffold(
        appBar: PageBar(title: widget.title),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(AppLocalizations.of(context).harvestGone),
          ),
        ),
      );
    }
    return _LoadForm(load: load, plotId: widget.plotId);
  }
}

enum _Extent { whole, percent, rows }

double _tenths(double v) => (v * 10).roundToDouble() / 10;

TextEditingController _field([String text = '']) => TextEditingController(text: text);

/// A chosen plot with the part of it that was harvested.
class _PlotChoice {
  _PlotChoice(this.plotId, int? rowCount)
    : extent = _Extent.whole,
      percent = _field(),
      rows = _field(),
      rowsTotal = _field('${rowCount ?? ''}'),
      kg = _field();

  _PlotChoice.of(HarvestPart part, int? rowCount)
    : plotId = part.plotId,
      extent = part.whole
          ? _Extent.whole
          : part.rows == null
          ? _Extent.percent
          : _Extent.rows,
      percent = _field(
        part.whole || part.rows != null ? '' : plainNumber(part.share * 100, digits: 2),
      ),
      rows = _field(plainNumber(part.rows, digits: 1)),
      rowsTotal = _field('${part.rowsTotal ?? rowCount ?? ''}'),
      kg = _field(plainNumber(part.kg, digits: 1));

  final String plotId;
  _Extent extent;
  final TextEditingController percent;
  final TextEditingController rows;
  final TextEditingController rowsTotal;

  /// What it gave, where the person shares out the weight.
  final TextEditingController kg;

  int? get total => switch (int.tryParse(rowsTotal.text.trim())) {
    final n? when n > 0 && n <= 10000 => n,
    _ => null,
  };

  double? get rowsValue => switch (Units.parse(rows.text)) {
    final n? when n >= 0.1 => _tenths(n),
    _ => null,
  };

  /// 0 to 1; null while what is entered makes no sense.
  double? get share => switch (extent) {
    _Extent.whole => 1,
    _Extent.percent => switch (Units.parse(percent.text)) {
      final p? when p >= 0.01 && p <= 100 => p / 100,
      _ => null,
    },
    _Extent.rows => switch ((rowsValue, total)) {
      (final r?, final t?) when r <= t => r / t,
      _ => null,
    },
  };

  void dispose() {
    for (final c in [percent, rows, rowsTotal, kg]) {
      c.dispose();
    }
  }
}

/// What is measured on a load, depending on the crop.
enum _Quality {
  oechsle,
  moisture,
  protein,
  sugar;

  String label(AppLocalizations l10n) => switch (this) {
    oechsle => l10n.harvestOechsle,
    moisture => l10n.harvestMoisture,
    protein => l10n.harvestProtein,
    sugar => l10n.harvestSugar,
  };

  double? of(HarvestLoad? l) => switch (this) {
    oechsle => l?.oechsle,
    moisture => l?.moisturePct,
    protein => l?.proteinPct,
    sugar => l?.sugarPct,
  };

  /// As the server takes it: °Oe up to 400, else percent.
  double get max => this == oechsle ? 400 : 100;
}

double? _weight(TextEditingController c) => switch (parseKg(c.text)) {
  final v? when v >= 0 && v < 1e8 => _tenths(v),
  _ => null,
};

/// The entries of one weighing.
class _Weighing {
  _Weighing([HarvestLoad? l])
    : net = _field(plainNumber(l?.netKg, digits: 1)),
      gross = _field(plainNumber(l?.grossKg, digits: 1)),
      tare = _field(plainNumber(l?.tareKg, digits: 1)),
      ticket = _field(l?.ticketNumber ?? ''),
      quality = {for (final q in _Quality.values) q: _field(plainNumber(q.of(l), digits: 1))};

  final TextEditingController net;
  final TextEditingController gross;
  final TextEditingController tare;
  final TextEditingController ticket;
  final Map<_Quality, TextEditingController> quality;
  final focus = FocusNode();

  /// Null while it is missing or not above zero.
  double? kg({required bool fullEmpty}) {
    final v = fullEmpty
        ? switch ((_weight(gross), _weight(tare))) {
            (final g?, final t?) => _tenths(g - t),
            _ => null,
          }
        : _weight(net);
    return v == null || v <= 0 ? null : v;
  }

  void dispose() {
    for (final c in [net, gross, tare, ticket, ...quality.values]) {
      c.dispose();
    }
    focus.dispose();
  }
}

class _LoadForm extends ConsumerStatefulWidget {
  const _LoadForm({this.load, this.plotId});

  final HarvestLoad? load;
  final String? plotId;

  @override
  ConsumerState<_LoadForm> createState() => _LoadFormState();
}

class _LoadFormState extends ConsumerState<_LoadForm> {
  final _form = GlobalKey<FormState>();
  final _choices = <_PlotChoice>[];
  late final _weighings = [_Weighing(widget.load)];
  late var _fullEmpty = widget.load?.grossKg != null;
  late var _split = widget.load?.split ?? HarvestSplit.area;
  late var _day = widget.load?.harvestedOn ?? berlinToday();
  late var _season = widget.load?.season ?? harvestSeasonOf(_day);
  late final _buyer = _field(widget.load?.buyer ?? '');
  late final _notes = _field(widget.load?.notes ?? '');

  /// Plots marked or opened here; the others stay as they are.
  final _finished = <String, bool>{};
  var _dirty = false;
  var _submitted = false;
  var _busy = false;

  Map<String, PlotInfo> get _plots => ref.read(knownPlotsProvider);

  /// The weight has to be shared out between plots.
  bool get _shared => _choices.length > 1;

  List<double?> get _nets => [for (final w in _weighings) w.kg(fullEmpty: _fullEmpty)];

  double get _total => _tenths(_nets.fold(0, (s, n) => s + (n ?? 0)));

  @override
  void initState() {
    super.initState();
    if (widget.load case final load?) {
      // Nothing was shared out with a single plot.
      if (load.parts.length == 1) _split = HarvestSplit.area;
      _choices.addAll([for (final p in load.parts) _PlotChoice.of(p, _rowCount(p.plotId))]);
    } else if (widget.plotId case final id? when _plots.containsKey(id)) {
      _choices.add(_PlotChoice(id, _rowCount(id)));
    }
  }

  @override
  void dispose() {
    for (final c in _choices) {
      c.dispose();
    }
    for (final w in _weighings) {
      w.dispose();
    }
    _buyer.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _edit(VoidCallback change) => setState(() {
    _dirty = true;
    change();
  });

  double _areaOf(String id) => switch (_plots[id]) {
    final plot? => plotAreaM2(plot),
    // A plot this device no longer knows keeps the area it was recorded with.
    null => switch (widget.load?.parts.where((p) => p.plotId == id).firstOrNull) {
      final p? => p.areaM2 / p.share,
      null => 0,
    },
  };

  /// Rows of the plot: as described, else as entered with an earlier load.
  int? _rowCount(String id) {
    if (_plots[id]?.rowCount case final rows?) return rows;
    for (final l in ref.read(harvestProvider).value?.loads ?? const <HarvestLoad>[]) {
      for (final p in l.parts) {
        if (p.plotId == id && p.rowsTotal != null) return p.rowsTotal;
      }
    }
    return null;
  }

  String _nameOf(String id) => _plots[id]?.name ?? AppLocalizations.of(context).sprayUnknown;

  Set<String> get _finishedNow =>
      ref.read(harvestProvider).value?.finishedIn(_season) ?? const <String>{};

  void _setPlots(List<String> ids) => _edit(() {
    for (final c in [..._choices]) {
      if (ids.contains(c.plotId)) continue;
      _choices.remove(c);
      c.dispose();
    }
    for (final id in ids) {
      if (_choices.any((c) => c.plotId == id)) continue;
      _choices.add(_PlotChoice(id, _rowCount(id)));
    }
  });

  Future<void> _choosePlots() async {
    final chosen = await showPlotPicker(
      context,
      plots: ref.read(plotsProvider).value ?? const [],
      selected: [for (final c in _choices) c.plotId],
      groups: ref.read(allPlotGroupsProvider),
      title: AppLocalizations.of(context).harvestFrom,
    );
    if (chosen != null && mounted) _setPlots(chosen);
  }

  void _setSeason(int season) {
    _season = season;
    // "Finished" was ticked for the other year.
    _finished.clear();
  }

  void _setDay(DateTime day) => _edit(() {
    final follows = _season == harvestSeasonOf(_day);
    _day = day;
    if (follows || _season > day.year || _season < day.year - 1) _setSeason(harvestSeasonOf(day));
  });

  List<HarvestLoad> _loads(String me) {
    final nets = [for (final n in _nets) n!];
    final manual = _shared && _split == HarvestSplit.manual;
    final parts = partsOfLoads(
      [
        for (final c in _choices)
          HarvestChoice(
            plotId: c.plotId,
            plotAreaM2: _areaOf(c.plotId),
            share: c.share!,
            rows: c.extent == _Extent.rows ? c.rowsValue : null,
            rowsTotal: c.extent == _Extent.rows ? c.total : null,
          ),
      ],
      nets,
      weights: manual ? [for (final c in _choices) _weight(c.kg)!] : null,
    );
    String? text(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
    // Only what the form shows for these plots is stored.
    final shown = _qualities;
    double? quality(_Weighing w, _Quality q) =>
        shown.contains(q) ? Units.parse(w.quality[q]!.text) : null;
    final old = widget.load;
    return [
      for (final (i, w) in _weighings.indexed)
        HarvestLoad(
          id: newId(),
          harvestedOn: _day,
          season: _season,
          netKg: nets[i],
          grossKg: _fullEmpty ? _weight(w.gross) : null,
          tareKg: _fullEmpty ? _weight(w.tare) : null,
          parts: parts[i],
          split: _shared ? _split : HarvestSplit.manual,
          oechsle: quality(w, _Quality.oechsle),
          moisturePct: quality(w, _Quality.moisture),
          proteinPct: quality(w, _Quality.protein),
          sugarPct: quality(w, _Quality.sugar),
          buyer: text(_buyer),
          ticketNumber: text(w.ticket),
          notes: text(_notes),
          // The server never got a refused load.
          correctsId: old?.syncState == RowSyncState.rejected ? null : old?.id,
          createdBy: me,
          syncState: RowSyncState.pending,
        ),
    ];
  }

  Future<void> _save({bool next = false}) async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    setState(() => _submitted = true);
    final services = ref.read(servicesProvider);
    if (!checkForm(context, _form) || services == null) return;
    final me = services.session.user.id;
    final finished = _finishedNow;
    setState(() => _busy = true);
    try {
      await services.harvest.save(
        loads: [
          if (widget.load case final old?) old.reversal(id: newId(), createdBy: me),
          ..._loads(me),
        ],
        marks: [
          for (final c in _choices)
            if (_finished[c.plotId] case final f? when f != finished.contains(c.plotId))
              HarvestMark(
                id: newId(),
                plotId: c.plotId,
                season: _season,
                finished: f,
                createdBy: me,
              ),
        ],
      );
      if (!mounted) return;
      if (next) {
        showSnack(context, l10n.harvestSavedNext(kgText(_total, locale)));
        _startNext();
      } else {
        showSnack(context, l10n.saved);
        context.pop();
      }
    } on Object catch (e) {
      if (mounted) showSnack(context, errorText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// The next load usually comes from the same plots on the same day. Rows and shares
  /// are asked again: they are others than those of the load before.
  void _startNext() {
    final old = [..._weighings];
    setState(() {
      _weighings
        ..clear()
        ..add(_Weighing());
      for (final c in _choices) {
        c.percent.clear();
        c.rows.clear();
        c.kg.clear();
      }
      _finished.clear();
      _submitted = false;
      _dirty = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Their fields are gone by now.
      for (final w in old) {
        w.dispose();
      }
      if (mounted) _weighings.first.focus.requestFocus();
    });
  }

  void _removeWeighing(_Weighing w) {
    _edit(() => _weighings.remove(w));
    WidgetsBinding.instance.addPostFrameCallback((_) => w.dispose());
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final services = ref.read(servicesProvider);
    final old = widget.load;
    if (old == null || services == null) return;
    final ok = await fertConfirm(
      context,
      title: l10n.harvestDelete,
      message: l10n.harvestDeleteHint,
      action: l10n.harvestDelete,
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      await services.harvest.save(
        loads: [old.reversal(id: newId(), createdBy: services.session.user.id)],
      );
      if (mounted) context.pop();
    } on Object catch (e) {
      if (mounted) showSnack(context, errorText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Oechsle for grapes, sugar for beets, moisture and protein for the rest.
  List<_Quality> get _qualities {
    final wanted = <_Quality>{
      // What was recorded stays visible, also where the crop was changed since.
      for (final q in _Quality.values)
        if (q.of(widget.load) != null) q,
    };
    for (final c in _choices) {
      final plot = _plots[c.plotId];
      if (plot == null || plot.kind == PlotKind.vineyard) {
        wanted.add(_Quality.oechsle);
      } else if (plot.cropIn(_season)?.cropEppoCode == 'BEAVA') {
        wanted.add(_Quality.sugar);
      } else {
        wanted.addAll([_Quality.moisture, _Quality.protein]);
      }
    }
    return [
      for (final q in _Quality.values)
        if (wanted.contains(q)) q,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    ref
      ..watch(knownPlotsProvider)
      ..watch(harvestProvider);
    final editing = widget.load != null;
    final several = _weighings.length > 1;
    final save = _busy ? null : _save;

    return DiscardGuard(
      dirty: _dirty,
      child: Scaffold(
        appBar: PageBar(
          title: Text(editing ? l10n.harvestEdit : l10n.harvestAdd),
          actions: [
            if (editing)
              IconButton(
                tooltip: l10n.harvestDelete,
                icon: const Icon(Icons.delete_outline),
                onPressed: _busy ? null : _delete,
              ),
            SaveAction(label: l10n.save, onPressed: save),
          ],
        ),
        body: Form(
          key: _form,
          autovalidateMode: _submitted ? AutovalidateMode.always : AutovalidateMode.disabled,
          onChanged: () => _edit(() {}),
          child: FormBody(
            children: [
              if (editing) ...[FieldNote(l10n.harvestEditHint), const SizedBox(height: 12)],
              FormSection(
                title: l10n.harvestFrom,
                trailing: _choices.isEmpty ? null : _chooseButton(l10n),
                children: [
                  FieldCheck(
                    error: _choices.isEmpty ? l10n.sprayPlotsRequired : null,
                    child: _choices.isEmpty ? _chooseButton(l10n) : null,
                  ),
                  if (_choices.isEmpty) ?_sameAsLast(l10n),
                  for (final c in _choices) _plotCard(c, l10n, locale),
                ],
              ),
              FormSection(
                title: l10n.harvestWeight,
                hint: several ? l10n.harvestMoreLoadsHint : null,
                children: [
                  ChoiceFilter<bool>(
                    choices: {false: l10n.harvestNetOnly, true: l10n.harvestFullEmpty},
                    current: _fullEmpty,
                    onChanged: (v) => _edit(() => _fullEmpty = v),
                  ),
                  for (final (i, w) in _weighings.indexed) _weighing(i, w, l10n, locale),
                  if (several)
                    Text(
                      l10n.harvestTotal(kgText(_total, locale)),
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  if (!editing)
                    OutlinedButton.icon(
                      icon: const Icon(Icons.add),
                      label: Text(l10n.harvestMoreLoads),
                      onPressed: () => _edit(() => _weighings.add(_Weighing())),
                    ),
                ],
              ),
              if (_shared) _splitSection(l10n, locale),
              FormSection(
                title: l10n.harvestWhen,
                children: [
                  FieldRow(
                    minWidth: 200,
                    children: [
                      DateField(
                        label: l10n.harvestDay,
                        value: _day,
                        first: DateTime(_day.year - 5),
                        last: berlinToday().isBefore(_day) ? _day : berlinToday(),
                        onChanged: _setDay,
                      ),
                      SelectField<int>(
                        label: l10n.fertSeasonLabel,
                        value: _season,
                        options: [
                          for (final y in [_day.year, _day.year - 1]) SelectOption(y, '$y'),
                        ],
                        onChanged: (v) => _edit(() => _setSeason(v ?? _season)),
                      ),
                    ],
                  ),
                ],
              ),
              MoreFields(
                contents: l10n.harvestMoreContents,
                hasValue: _buyer.text.isNotEmpty || _notes.text.isNotEmpty,
                children: [
                  TextFormField(
                    controller: _buyer,
                    maxLength: 200,
                    buildCounter: counterNearLimit,
                    decoration: InputDecoration(labelText: l10n.harvestBuyer),
                  ),
                  TextFormField(
                    controller: _notes,
                    minLines: 1,
                    maxLines: 4,
                    maxLength: 2000,
                    buildCounter: counterNearLimit,
                    decoration: InputDecoration(labelText: l10n.sprayNotes),
                  ),
                ],
              ),
              if (!editing)
                OutlinedButton.icon(
                  icon: const Icon(Icons.playlist_add),
                  label: Text(l10n.harvestSaveNext),
                  onPressed: _busy ? null : () => _save(next: true),
                ),
              SaveAtEnd(label: l10n.save, onPressed: save),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chooseButton(AppLocalizations l10n) => AddPartButton(
    icon: Icons.checklist,
    label: l10n.sprayPlotsChoose,
    onPressed: _choosePlots,
    empty: _choices.isEmpty,
  );

  /// One tap for the usual case: the next load from where the last one came from.
  Widget? _sameAsLast(AppLocalizations l10n) {
    final last = ref.read(harvestProvider).value?.loads.firstOrNull;
    if (last == null || last.season != _season) return null;
    final current = {for (final p in ref.read(plotsProvider).value ?? const <PlotInfo>[]) p.id};
    final ids = [
      for (final p in last.parts)
        if (current.contains(p.plotId)) p.plotId,
    ];
    if (ids.isEmpty) return null;
    return TextButton.icon(
      icon: const Icon(Icons.history),
      label: Text(l10n.harvestSameAsLast(ids.map(_nameOf).join(', '))),
      onPressed: () => _setPlots(ids),
    );
  }

  Widget _plotCard(_PlotChoice c, AppLocalizations l10n, String locale) {
    final theme = Theme.of(context);
    final name = _nameOf(c.plotId);
    final share = c.share;
    return Card(
      key: ValueKey('plot-${c.plotId}'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Text(name, style: theme.textTheme.titleSmall)),
                IconButton(
                  tooltip: l10n.fertPlotRemove(name),
                  icon: const Icon(Icons.close),
                  onPressed: () => _setPlots([
                    for (final o in _choices)
                      if (o != c) o.plotId,
                  ]),
                ),
              ],
            ),
            ChoiceFilter<_Extent>(
              choices: {
                _Extent.whole: l10n.harvestWhole,
                _Extent.percent: l10n.harvestPercent,
                _Extent.rows: l10n.harvestRows,
              },
              current: c.extent,
              onChanged: (v) => _edit(() => c.extent = v),
            ),
            if (c.extent == _Extent.percent)
              Padding(
                padding: const EdgeInsets.fromLTRB(0, 10, 8, 4),
                child: _number(
                  c.percent,
                  label: l10n.harvestPercentOfPlot,
                  suffix: '%',
                  error: () => c.share == null ? l10n.harvestPercentInvalid : null,
                ),
              ),
            if (c.extent == _Extent.rows)
              Padding(
                padding: const EdgeInsets.fromLTRB(0, 10, 8, 4),
                child: FieldRow(
                  minWidth: 120,
                  children: [
                    _number(
                      c.rows,
                      label: l10n.harvestRowsCount,
                      error: () => c.rowsValue == null || (c.total != null && c.share == null)
                          ? l10n.harvestRowsInvalid
                          : null,
                    ),
                    _number(
                      c.rowsTotal,
                      label: l10n.harvestRowsTotal,
                      whole: true,
                      error: () => c.total == null ? l10n.harvestRowsTotalInvalid : null,
                    ),
                  ],
                ),
              ),
            if (share != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  l10n.harvestPartArea(Units.area(_areaOf(c.plotId) * share, locale)),
                  style: theme.textTheme.bodySmall,
                ),
              ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(l10n.harvestFinished),
              value: _finished[c.plotId] ?? _finishedNow.contains(c.plotId),
              onChanged: (v) => _edit(() => _finished[c.plotId] = v ?? false),
            ),
          ],
        ),
      ),
    );
  }

  Widget _number(
    TextEditingController controller, {
    required String label,
    required String? Function() error,
    String? suffix,
    bool whole = false,
    FocusNode? focus,
  }) => TextFormField(
    controller: controller,
    focusNode: focus,
    keyboardType: TextInputType.numberWithOptions(decimal: !whole),
    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(whole ? r'\d' : r'[\d.,\s]'))],
    decoration: InputDecoration(labelText: label, suffixText: suffix, errorMaxLines: 3),
    validator: (_) => error(),
  );

  Widget _weighing(int i, _Weighing w, AppLocalizations l10n, String locale) {
    final kg = w.kg(fullEmpty: _fullEmpty);
    String? missing(TextEditingController c) =>
        _weight(c) == null ? l10n.harvestWeightInvalid : null;
    final several = _weighings.length > 1;
    final fields = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: spaced([
        if (several)
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.harvestLoadNumber(i + 1),
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              IconButton(
                tooltip: l10n.harvestLoadRemove(i + 1),
                icon: const Icon(Icons.close),
                onPressed: () => _removeWeighing(w),
              ),
            ],
          ),
        if (_fullEmpty)
          FieldRow(
            minWidth: 130,
            children: [
              _number(
                w.gross,
                label: l10n.harvestGross,
                suffix: 'kg',
                focus: w.focus,
                error: () => missing(w.gross),
              ),
              _number(
                w.tare,
                label: l10n.harvestTare,
                suffix: 'kg',
                error: () =>
                    missing(w.tare) ??
                    (_weight(w.gross) != null && w.kg(fullEmpty: true) == null
                        ? l10n.harvestTareInvalid
                        : null),
              ),
            ],
          )
        else
          _number(
            w.net,
            label: l10n.harvestNet,
            suffix: 'kg',
            focus: w.focus,
            error: () => w.kg(fullEmpty: false) == null ? l10n.harvestWeightInvalid : null,
          ),
        if (_fullEmpty && kg != null) Text(l10n.harvestNetIs(kgText(kg, locale))),
        FieldRow(
          minWidth: 130,
          children: [
            for (final q in _qualities)
              _number(
                w.quality[q]!,
                label: q.label(l10n),
                suffix: q == _Quality.oechsle ? '°Oe' : '%',
                error: () {
                  final text = w.quality[q]!.text;
                  if (text.trim().isEmpty) return null;
                  final n = Units.parse(text);
                  return n == null || n < 0 || n > q.max ? l10n.harvestValueInvalid : null;
                },
              ),
            TextFormField(
              controller: w.ticket,
              maxLength: 100,
              buildCounter: counterNearLimit,
              decoration: InputDecoration(labelText: l10n.harvestTicket),
            ),
          ],
        ),
      ]),
    );
    // The same widget around it either way, so that the fields keep their focus.
    return Card(
      key: ObjectKey(w),
      margin: EdgeInsets.zero,
      child: Padding(padding: const EdgeInsets.all(12), child: fields),
    );
  }

  Widget _splitSection(AppLocalizations l10n, String locale) {
    final theme = Theme.of(context);
    final total = _total;
    final byArea = splitWeight(total, [
      for (final c in _choices) _areaOf(c.plotId) * (c.share ?? 0),
    ]);
    final given = _choices.fold(0.0, (s, c) => s + (_weight(c.kg) ?? 0));
    final left = _tenths(total - given);
    return FormSection(
      title: l10n.harvestSplit,
      children: [
        ChoiceFilter<HarvestSplit>(
          choices: {
            HarvestSplit.area: l10n.harvestSplitArea,
            HarvestSplit.manual: l10n.harvestSplitManual,
          },
          current: _split,
          onChanged: (v) => _edit(() => _split = v),
        ),
        if (_split == HarvestSplit.manual) ...[
          for (final c in _choices)
            KeyedSubtree(
              key: ValueKey('kg-${c.plotId}'),
              child: _number(
                c.kg,
                label: _nameOf(c.plotId),
                suffix: 'kg',
                error: () => _weight(c.kg) == null ? l10n.harvestWeightInvalid : null,
              ),
            ),
          FieldCheck(
            always: true,
            error: left == 0
                ? null
                : left > 0
                ? l10n.harvestSplitLeft(kgText(left, locale))
                : l10n.harvestSplitOver(kgText(-left, locale)),
          ),
        ] else ...[
          if (total > 0)
            for (final (i, c) in _choices.indexed)
              Row(
                children: [
                  Expanded(child: Text(_nameOf(c.plotId))),
                  Text(kgText(byArea[i], locale), style: theme.textTheme.titleSmall),
                ],
              ),
          FieldNote(l10n.harvestSplitAreaHint),
        ],
      ],
    );
  }
}
