import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart' show MapCamera;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/auth_controller.dart';
import '../../farm/farm_type.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/crop_purpose.dart';
import '../../plots/plot.dart';
import '../../plots/plot_description.dart';
import '../../plots/survey_change.dart';
import '../../sync/server_features.dart';
import '../messages.dart';
import '../widgets/app_page.dart';
import '../widgets/glass.dart';
import '../widgets/inset_group.dart';
import '../widgets/sheet.dart';
import 'crop_picker.dart';
import 'description_texts.dart';
import 'plot_choice.dart';
import 'plot_description_section.dart';
import 'plot_groups_screen.dart';
import 'plot_layers.dart';
import 'plots_screen.dart';
import 'purpose_texts.dart';

/// The yearly question (ADR-099, ADR-109), for vineyards and arable land apart. Every
/// vineyard with its values or last year's as a suggestion; every field with crop,
/// catch crop and tillage. Values can be set for a selection or taken over from last
/// year, the crop never. The selection is made in the list or on the map, one by one or
/// by group, and what is already entered is only replaced after asking (ADR-115).
class PlotSeasonSurveyScreen extends ConsumerStatefulWidget {
  const PlotSeasonSurveyScreen({super.key});

  @override
  ConsumerState<PlotSeasonSurveyScreen> createState() => _PlotSeasonSurveyScreenState();
}

class _PlotSeasonSurveyScreenState extends ConsumerState<PlotSeasonSurveyScreen> {
  Survey? _survey;
  Object? _error;
  int? _season;
  PlotKind? _kind;
  final _selected = <String>{};
  var _busy = false;
  var _onMap = false;

  /// The list shows only plots without an outline, which the map cannot offer.
  var _onlyUnmapped = false;

  /// Where the map was when it was left for the list.
  MapCamera? _camera;

  PlotDescriptionApi? get _api => ref.read(plotDescriptionApiProvider);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final survey = await _api?.survey(_season);
      if (!mounted) return;
      setState(() {
        _survey = survey;
        _season = survey?.season;
        _error = null;
      });
    } on Object catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _afterChange(Survey? survey) async {
    if (survey != null && mounted) setState(() => _survey = survey);
    final services = ref.read(servicesProvider);
    await services?.plots.refresh();
    // A new crop adds uses to the products (ADR-109).
    await services?.products.refresh();
    await services?.scheduler?.runNow();
  }

  Future<void> _run(Future<Survey?> Function(PlotDescriptionApi api) action) async {
    final api = _api;
    if (api == null) return;
    setState(() => _busy = true);
    try {
      await _afterChange(await action(api));
    } on Object catch (e) {
      if (mounted) showSnack(context, errorText(AppLocalizations.of(context), e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final survey = _survey;
    // Loaded before a sheet reads it.
    ref.watch(serverFeaturesProvider);
    final season = _season ?? currentWineYear(DateTime.now());
    return AppPage(
      title: l10n.surveyTitle(season),
      large: false,
      backTo: '/',
      actions: [
        IconButton(
          icon: const Icon(Icons.chevron_left),
          onPressed: () => _changeSeason(season - 1),
        ),
        IconButton(
          icon: const Icon(Icons.chevron_right),
          onPressed: survey != null && season >= survey.currentSeason
              ? null
              : () => _changeSeason(season + 1),
        ),
      ],
      body: switch ((survey, _error)) {
        (_, final Object error) when survey == null => Center(child: Text(errorText(l10n, error))),
        (null, _) => const Center(child: CircularProgressIndicator()),
        (final Survey s, _) => _body(context, s),
      },
    );
  }

  void _changeSeason(int season) {
    setState(() {
      _season = season;
      _survey = null;
      _selected.clear();
      _onlyUnmapped = false;
    });
    _load();
  }

  Widget _body(BuildContext context, Survey s) {
    final l10n = AppLocalizations.of(context);
    final farm = ref.watch(farmTypeProvider).value ?? FarmType.all;
    // Starts where something is open, then stays with what was chosen.
    final kind =
        farm.onlyKind ??
        (_kind ??= s.openOf(PlotKind.vineyard) == 0 && s.openOf(PlotKind.arable) > 0
            ? PlotKind.arable
            : PlotKind.vineyard);
    final arable = kind == PlotKind.arable;
    final plots = [
      for (final p in s.plots)
        if (p.kind == kind) p,
    ];
    final copyable = [
      for (final p in plots)
        if (canCopyPrevious(p)) p.plotId,
    ];
    // Outlines come from the plots on the device, the answers from the survey.
    final outlines = {
      for (final p in ref.watch(plotsProvider).value ?? const <PlotInfo>[])
        if (p.polygons.isNotEmpty) p.id: p,
    };
    final mapped = [for (final p in plots) ?outlines[p.plotId]];
    final unmapped = plots.length - mapped.length;
    final onMap = _onMap && mapped.isNotEmpty;
    final onlyUnmapped = _onlyUnmapped && unmapped > 0;
    String branch(PlotKind kind) {
      final name = kind == PlotKind.arable ? l10n.farmTypeArable : l10n.farmTypeVineyard;
      final open = s.openOf(kind);
      return open == 0 ? name : '$name ($open)';
    }

    final branches = farm.both
        ? SegmentedButton<PlotKind>(
            showSelectedIcon: false,
            segments: [
              for (final k in PlotKind.values) ButtonSegment(value: k, label: Text(branch(k))),
            ],
            selected: {kind},
            onSelectionChanged: (v) => setState(() {
              _kind = v.first;
              _selected.clear();
              _onlyUnmapped = false;
              _camera = null;
            }),
          )
        : null;
    final views = PlotViewSwitch(
      onMap: onMap,
      mapAvailable: mapped.isNotEmpty,
      onChanged: (v) => setState(() {
        _onMap = v;
        _onlyUnmapped = false;
      }),
    );
    final shortcuts = _shortcuts(l10n, plots);
    // A phone lying down: everything in one row above and below, or no map is left.
    final low = MediaQuery.sizeOf(context).height < 500;
    void choose(Set<String> ids, {required bool on}) =>
        setState(() => on ? _selected.addAll(ids) : _selected.removeAll(ids));
    void showUnmapped() => setState(() {
      _onMap = false;
      _onlyUnmapped = true;
    });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (low)
          PlotShortcuts(
            leading: [
              ?branches,
              views,
              if (onMap && unmapped > 0)
                ActionChip(
                  avatar: const Icon(Icons.location_off_outlined, size: 18),
                  label: Text(l10n.surveyNoOutline(unmapped)),
                  onPressed: showUnmapped,
                ),
            ],
            shortcuts: shortcuts,
            chosen: _selected,
            onChanged: choose,
          )
        else ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: branches == null
                ? views
                : LayoutBuilder(
                    builder: (context, c) => c.maxWidth >= 600
                        ? Row(
                            spacing: 16,
                            children: [
                              Expanded(child: branches),
                              Expanded(child: views),
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: 8,
                            children: [branches, views],
                          ),
                  ),
          ),
          if (shortcuts.isNotEmpty)
            PlotShortcuts(shortcuts: shortcuts, chosen: _selected, onChanged: choose),
          if (onMap && unmapped > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: InkWell(
                onTap: showUnmapped,
                child: Row(
                  spacing: 8,
                  children: [
                    const Icon(Icons.location_off_outlined, size: 20),
                    Expanded(child: Text(l10n.surveyNoOutline(unmapped))),
                    const Icon(Icons.chevron_right),
                  ],
                ),
              ),
            ),
        ],
        Expanded(
          // The bar below already keeps clear of the floating tab bar.
          child: MediaQuery.removePadding(
            context: context,
            removeBottom: _selected.isNotEmpty,
            child: onMap
                ? _map(l10n, plots, mapped)
                : ListView(
                    children: [
                      if (onlyUnmapped)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: InputChip(
                              label: Text(l10n.surveyNoOutlineFilter),
                              onDeleted: () => setState(() => _onlyUnmapped = false),
                            ),
                          ),
                        )
                      else
                        InsetGroup(
                          footer: arable
                              ? l10n.surveyIntroArable(s.season)
                              : l10n.surveyIntro(s.season),
                          children: [
                            ListTile(title: Text(l10n.surveyOpen(s.openOf(kind)))),
                            if (arable && !s.takesCrops)
                              ListTile(
                                leading: const Icon(Icons.info_outline),
                                title: Text(l10n.surveyCropsNeedUpdate),
                              ),
                            if (copyable.isNotEmpty)
                              InsetRow(
                                icon: Icons.copy_all_outlined,
                                title: arable ? l10n.surveyCopyTillage : l10n.surveyCopyAll,
                                onTap: _busy ? null : () => _copyAll(s, copyable),
                              ),
                          ],
                        ),
                      if (plots.isNotEmpty)
                        InsetGroup(
                          children: [
                            for (final p in plots)
                              if (!onlyUnmapped || !outlines.containsKey(p.plotId))
                                CheckboxListTile(
                                  controlAffinity: ListTileControlAffinity.leading,
                                  value: _selected.contains(p.plotId),
                                  onChanged: (_) => _toggle(p.plotId),
                                  title: Text(p.name),
                                  subtitle: Text(_subtitle(l10n, p)),
                                  secondary: IconButton(
                                    icon: Icon(
                                      p.open ? Icons.edit_outlined : Icons.check_circle,
                                      color: p.open ? null : Colors.green,
                                    ),
                                    onPressed: () => _editOne(s, p),
                                  ),
                                ),
                          ],
                        ),
                      const SizedBox(height: 24),
                    ],
                  ),
          ),
        ),
        if (_selected.isNotEmpty)
          _actions(
            l10n,
            s,
            arable: arable,
            low: low,
            copyable: copyable.where(_selected.contains).toList(),
          ),
      ],
    );
  }

  void _toggle(String id) =>
      setState(() => _selected.contains(id) ? _selected.remove(id) : _selected.add(id));

  /// What can be chosen with one tap: the open plots, the farm's groups, on fields the
  /// crop of the season and the one before, in vineyards variety and planting year.
  List<PlotShortcut> _shortcuts(AppLocalizations l10n, List<SurveyPlot> plots) {
    final byId = {for (final p in plots) p.plotId: p};
    final groups = ref.watch(allPlotGroupsProvider);
    PlotShortcut? shortcut(String name, Iterable<String> ids, {Color? color, IconData? icon}) {
      // Plots of the other branch and closed periods are left out.
      final members = {
        for (final id in ids)
          if (byId.containsKey(id)) id,
      };
      if (members.isEmpty) return null;
      final chosen = members.where(_selected.contains).length;
      final open = members.where((id) => byId[id]!.open).length;
      return PlotShortcut(
        label: open == 0
            ? l10n.surveyShortcut(name, chosen, members.length)
            : l10n.surveyShortcutWithOpen(name, chosen, members.length, open),
        plotIds: members,
        color: color,
        icon: icon,
        tooltip: '${l10n.surveyShortcutHint(chosen, members.length, open)}. ${l10n.plotGroupsHint}',
      );
    }

    Map<String, List<String>> crops(String? Function(SurveyPlot p) name) {
      final found = <String, List<String>>{};
      for (final p in plots) {
        if (name(p) case final n?) (found[n] ??= []).add(p.plotId);
      }
      return Map.fromEntries(
        found.entries.toList()..sort((a, b) => a.key.toLowerCase().compareTo(b.key.toLowerCase())),
      );
    }

    final open = [
      for (final p in plots)
        if (p.open) p.plotId,
    ];
    return [
      if (open.isNotEmpty)
        PlotShortcut(
          label: l10n.surveyShortcut(
            l10n.surveyShortcutOpen,
            open.where(_selected.contains).length,
            open.length,
          ),
          plotIds: open.toSet(),
          icon: Icons.edit_outlined,
        ),
      for (final g in groups)
        if (g.auto == null) ?shortcut(groupName(l10n, g), g.plotIds, color: g.displayColor),
      for (final MapEntry(key: name, value: ids) in crops((p) {
        if (p.kind != PlotKind.arable) return null;
        return p.crop == null ? p.cropName : cropInfoTitle(l10n, p.crop!);
      }).entries)
        ?shortcut(name, ids, icon: Icons.grass),
      for (final MapEntry(key: name, value: ids) in crops(
        (p) => p.previousCrop == null
            ? null
            : l10n.surveyPreviousCrop(p.previousCrop!.season, cropInfoTitle(l10n, p.previousCrop!)),
      ).entries)
        ?shortcut(name, ids, icon: Icons.history),
      for (final g in groups)
        if (g.auto != null) ?shortcut(groupName(l10n, g), g.plotIds, color: g.displayColor),
    ];
  }

  Widget _map(AppLocalizations l10n, List<SurveyPlot> plots, List<PlotInfo> mapped) {
    final open = {
      for (final p in plots)
        if (p.open) p.plotId,
    };
    return PlotChoiceMap(
      // The other branch lies elsewhere and gets its own view.
      key: ValueKey(plots.first.kind),
      plots: mapped,
      camera: _camera,
      onCamera: (c) => _camera = c,
      onToggle: _toggle,
      layers: (hits) => plotLayers(
        mapped,
        hits: hits,
        colorOf: (p) => open.contains(p.id) ? _openColor : _doneColor,
        dashedOf: (p) => open.contains(p.id) && !_selected.contains(p.id),
        chosenIds: _selected,
        markOf: (p) => _Mark(open: open.contains(p.id), chosen: _selected.contains(p.id)),
      ),
      overlays: const [
        Align(
          alignment: Alignment.topLeft,
          child: Padding(padding: EdgeInsets.fromLTRB(12, 12, 72, 12), child: _MapLegend()),
        ),
      ],
    );
  }

  /// The same for list and map, always as high whatever is in it.
  Widget _actions(
    AppLocalizations l10n,
    Survey s, {
    required bool arable,
    required bool low,
    required List<String> copyable,
  }) {
    final count = Text(
      l10n.surveySelected(_selected.length),
      style: Theme.of(context).textTheme.titleSmall,
    );
    final clear = IconButton(
      tooltip: l10n.surveyClear,
      icon: const Icon(Icons.close),
      onPressed: () => setState(_selected.clear),
    );
    // Narrow enough that on a phone the next one shows there is more to swipe to.
    const style = ButtonStyle(
      padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 14)),
    );
    final buttons = [
      if (arable && s.takesCrops)
        FilledButton.tonal(
          style: style,
          onPressed: _busy ? null : () => _setCrop(s),
          child: Text(l10n.surveySetCrop),
        ),
      for (final (field, text) in [
        if (arable) ...[
          (SurveyField.catchCrop, l10n.surveySetCatchCrop),
          (SurveyField.tillage, l10n.surveySetTillage),
        ] else ...[
          (SurveyField.training, l10n.surveySetTraining),
          (SurveyField.soil, l10n.surveySetSoil),
        ],
      ])
        FilledButton.tonal(
          style: style,
          onPressed: _busy ? null : () => _setForSelection(s, field),
          child: Text(text),
        ),
      if (copyable.isNotEmpty)
        OutlinedButton(
          style: style,
          // No message, it would lie over these buttons; the plots show the result.
          onPressed: _busy
              ? null
              : () => _run((api) => api.bulk(s.season, copyable, copyPrevious: true)),
          child: Text(arable ? l10n.surveyCopyTillage : l10n.surveyAsLastYear),
        ),
    ];
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: SafeArea(
        top: false,
        child: low
            ? SwipeRow(
                spacing: 8,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                children: [count, clear, ...buttons],
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 4, 0),
                    child: Row(
                      children: [
                        Expanded(child: count),
                        clear,
                      ],
                    ),
                  ),
                  SwipeRow(spacing: 8, children: buttons),
                ],
              ),
      ),
    );
  }

  String _subtitle(AppLocalizations l10n, SurveyPlot p) {
    if (p.kind == PlotKind.arable) {
      return [
        switch (p.crop) {
          final c? => cropInfoTitle(l10n, c),
          null => p.cropName ?? l10n.surveyCropMissing,
        },
        if (takesPurpose(ref))
          if (p.crop case final c?
              when c.grownFor == null && purposesOf(c.cropEppoCode, c.cropName).isNotEmpty)
            l10n.purposeMissing,
        catchCropText(l10n, p.entry?.catchCrop) ?? l10n.surveyCatchCropMissing,
        ?soilText(l10n, p.entry?.soil),
        if (p.previousCrop case final c?) l10n.surveyPreviousCrop(c.season, cropInfoTitle(l10n, c)),
      ].join(' · ');
    }
    if (p.entry != null) return seasonSummary(l10n, p.entry!);
    if (p.previous != null) {
      return l10n.surveyLastYear(p.previous!.season, seasonSummary(l10n, p.previous!));
    }
    return l10n.surveyNoPrevious;
  }

  Future<void> _copyAll(Survey s, List<String> plotIds) async {
    final l10n = AppLocalizations.of(context);
    var done = false;
    await _run((api) async {
      final survey = await api.bulk(s.season, plotIds, copyPrevious: true);
      done = true;
      return survey;
    });
    if (done && mounted) showSnack(context, l10n.surveyCopied(plotIds.length));
  }

  Future<void> _editOne(Survey s, SurveyPlot p) async {
    final saved = await showSeasonSheet(
      context,
      ref,
      plotId: p.plotId,
      kind: p.kind,
      season: s.season,
      entry: p.entry,
      suggestion: p.previous,
      ownTraining: s.ownTraining,
      ownSoil: p.kind == PlotKind.arable ? s.ownTillage : s.ownSoil,
      survey: p.kind == PlotKind.arable && s.takesCrops ? p : null,
    );
    if (saved ?? false) {
      await _load();
      await _afterChange(null);
    }
  }

  Future<void> _setCrop(Survey s) async {
    final crop = await pickCrop(context, searchBvl: ref.read(bvlCropSearchProvider));
    if (crop == null || !mounted) return;
    var chosen = crop;
    final (:code, :name, purpose: _) = crop;
    // Not asked where the name says it.
    if ((ref.read(serverFeaturesProvider).value?.contains(ServerFeature.cropPurpose) ?? false) &&
        purposeOfName(code, name) == null &&
        purposesOf(code, name).isNotEmpty) {
      final picked = await pickPurpose(context, crop);
      if (picked == null) return;
      chosen = (code: code, name: name, purpose: picked.purpose);
    }
    await _change(s, SurveyChange.crop(chosen));
  }

  Future<void> _setForSelection(Survey s, SurveyField field) async {
    final values = await showAppSheet<Map<String, Object?>>(
      context,
      builder: (context) => _BulkForm(
        field: field,
        own: switch (field) {
          SurveyField.training => s.ownTraining,
          SurveyField.soil => s.ownSoil,
          SurveyField.tillage => s.ownTillage,
          SurveyField.catchCrop || SurveyField.crop => const [],
        },
      ),
    );
    if (values == null) return;
    await _change(s, SurveyChange(field, values));
  }

  /// Sets one value for the selection. What is entered on the server by now counts, and
  /// where that is something else the farm manager decides.
  Future<void> _change(Survey s, SurveyChange change) async {
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    final selected = {..._selected};
    await _run((api) async {
      final fresh = await api.survey(s.season);
      if (!mounted) return null;
      final sorted = change.sort(fresh.plots.where((p) => selected.contains(p.plotId)));
      final (:empty, same: _, :other) = sorted;
      var ids = [for (final p in empty) p.plotId];
      if (other.isNotEmpty) {
        final overwrite = await showDialog<bool>(
          context: context,
          builder: (context) => _OverwriteDialog(
            total: empty.length + sorted.same.length + other.length,
            empty: empty.length,
            entered: [for (final p in other) (p.name, _entered(l10n, change.field, p))],
            value: _newValue(l10n, change),
          ),
        );
        if (overwrite == null) return fresh;
        if (overwrite) ids = [...ids, for (final p in other) p.plotId];
      }
      if (ids.isEmpty) {
        if (mounted) showSnack(context, l10n.surveyNothingToChange);
        return fresh;
      }
      return api.bulk(
        s.season,
        ids,
        // In vineyards the rest of last year's entry comes along; on fields nothing may
        // be filled in that was not asked for.
        copyPrevious: change.field == SurveyField.training || change.field == SurveyField.soil,
        values: change.values,
        crop: change.crop,
      );
    });
  }

  String _entered(AppLocalizations l10n, SurveyField field, SurveyPlot p) => switch (field) {
    SurveyField.crop => cropInfoTitle(l10n, p.crop!),
    SurveyField.catchCrop => catchCropText(l10n, p.entry?.catchCrop) ?? '',
    SurveyField.tillage || SurveyField.soil => soilText(l10n, p.entry?.soil) ?? '',
    SurveyField.training => trainingText(l10n, p.entry?.training, p.entry?.trainingCanes) ?? '',
  };

  String _newValue(AppLocalizations l10n, SurveyChange c) => switch (c.field) {
    SurveyField.crop => cropTitle(l10n, c.crop!),
    SurveyField.catchCrop => catchCropText(l10n, c.values['catch_crop'] as String?) ?? '',
    SurveyField.tillage || SurveyField.soil => soilText(l10n, c.values['soil'] as String?) ?? '',
    SurveyField.training =>
      trainingText(l10n, c.values['training'] as String?, c.values['training_canes'] as int?) ?? '',
  };
}

const _openColor = Color(0xFFE8710A);
const _doneColor = Color(0xFF1E8E3E);
const _chosenColor = Color(0xFF1A73E8);

/// The state of a plot on the map, as signs and not only as colours.
class _Mark extends StatelessWidget {
  const _Mark({required this.open, required this.chosen});

  final bool open;
  final bool chosen;

  @override
  Widget build(BuildContext context) => Container(
    height: 22,
    padding: const EdgeInsets.symmetric(horizontal: 3),
    decoration: BoxDecoration(
      color: chosen
          ? _chosenColor
          : open
          ? _openColor
          : _doneColor,
      borderRadius: BorderRadius.circular(11),
      border: Border.all(color: Colors.white, width: 1.5),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (chosen) const Icon(Icons.check_box, size: 16, color: Colors.white),
        Icon(open ? Icons.edit : Icons.done_all, size: 16, color: Colors.white),
      ],
    ),
  );
}

class _MapLegend extends StatelessWidget {
  const _MapLegend();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    Widget row(Color color, IconData icon, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        CircleAvatar(
          radius: 9,
          backgroundColor: color,
          child: Icon(icon, size: 13, color: Colors.white),
        ),
        Flexible(child: Text(text, style: Theme.of(context).textTheme.labelMedium)),
      ],
    );
    return Glass(
      radius: 12,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            row(_openColor, Icons.edit, l10n.surveyMarkOpen),
            row(_doneColor, Icons.done_all, l10n.surveyMarkDone),
            row(_chosenColor, Icons.check_box, l10n.surveyMarkChosen),
          ],
        ),
      ),
    );
  }
}

/// What is already entered for the selection: true overwrites it, false fills only
/// the empty plots, null changes nothing.
class _OverwriteDialog extends StatelessWidget {
  const _OverwriteDialog({
    required this.total,
    required this.empty,
    required this.entered,
    required this.value,
  });

  final int total;
  final int empty;
  final List<(String plot, String value)> entered;
  final String value;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final byValue = <String, List<String>>{};
    for (final (plot, value) in entered) {
      (byValue[value] ??= []).add(plot);
    }
    return AlertDialog(
      title: Text(l10n.surveyOverwriteTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.surveyOverwriteBody(entered.length, total, value)),
            for (final MapEntry(key: value, value: plots) in byValue.entries)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('$value (${plots.length})'),
                subtitle: Text(plots.join(', ')),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(l10n.surveyOverwrite),
        ),
        if (empty > 0)
          FilledButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.surveyOnlyEmpty(empty)),
          ),
      ],
    );
  }
}

/// One value for all selected plots.
class _BulkForm extends StatefulWidget {
  const _BulkForm({required this.field, required this.own});

  final SurveyField field;
  final List<String> own;

  @override
  State<_BulkForm> createState() => _BulkFormState();
}

class _BulkFormState extends State<_BulkForm> {
  String? _value;
  var _canes = 1;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (title, keys) = switch (widget.field) {
      SurveyField.training => (l10n.descTraining, trainingKeys),
      SurveyField.soil => (l10n.descSoil, soilKeys),
      SurveyField.tillage => (l10n.descTillage, tillageKeys),
      SurveyField.catchCrop => (l10n.descCatchCrop, catchCropKeys),
      // Chosen with [pickCrop].
      SurveyField.crop => throw StateError('crop'),
    };
    final canes = widget.field == SurveyField.training && caneTrainings.contains(_value);
    return SheetForm(
      title: Text(title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ChoiceField(
            label: title,
            value: _value,
            keys: keys,
            own: widget.own,
            text: (v) => switch (widget.field) {
              SurveyField.training => trainingText(l10n, v, null) ?? v,
              SurveyField.catchCrop => catchCropText(l10n, v) ?? v,
              _ => soilText(l10n, v) ?? v,
            },
            onChanged: (v) => setState(() => _value = v),
          ),
          if (canes) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Text(l10n.descCanes),
                const SizedBox(width: 16),
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 1, label: Text('1')),
                    ButtonSegment(value: 2, label: Text('2')),
                  ],
                  selected: {_canes},
                  onSelectionChanged: (s) => setState(() => _canes = s.first),
                ),
              ],
            ),
          ],
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(
          onPressed: _value == null
              ? null
              : () => Navigator.pop(context, switch (widget.field) {
                  SurveyField.training => {
                    'training': _value,
                    'training_canes': canes ? _canes : null,
                  },
                  SurveyField.catchCrop => {'catch_crop': _value},
                  _ => {'soil': _value},
                }),
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
