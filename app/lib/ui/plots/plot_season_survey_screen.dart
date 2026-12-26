import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/auth_controller.dart';
import '../../farm/farm_type.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/crop_purpose.dart';
import '../../plots/plot.dart';
import '../../plots/plot_description.dart';
import '../../sync/server_features.dart';
import '../messages.dart';
import '../widgets/app_page.dart';
import '../widgets/inset_group.dart';
import '../widgets/sheet.dart';
import 'crop_picker.dart';
import 'description_texts.dart';
import 'plot_description_section.dart';
import 'purpose_texts.dart';

/// The yearly question (ADR-099, ADR-109), for vineyards and arable land apart. Every
/// vineyard with its values or last year's as a suggestion; every field with crop,
/// catch crop and tillage. Values can be set for a selection or taken over from last
/// year, the crop never.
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
        if (arable
            ? p.entry?.soil == null && p.previous?.soil != null
            : p.entry == null && p.previous != null)
          p.plotId,
    ];
    String branch(PlotKind kind) {
      final name = kind == PlotKind.arable ? l10n.farmTypeArable : l10n.farmTypeVineyard;
      final open = s.openOf(kind);
      return open == 0 ? name : '$name ($open)';
    }

    return Column(
      children: [
        Expanded(
          child: ListView(
            children: [
              if (farm.both)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: SegmentedButton<PlotKind>(
                    segments: [
                      for (final k in PlotKind.values)
                        ButtonSegment(value: k, label: Text(branch(k))),
                    ],
                    selected: {kind},
                    onSelectionChanged: (v) => setState(() {
                      _kind = v.first;
                      _selected.clear();
                    }),
                  ),
                ),
              InsetGroup(
                footer: arable ? l10n.surveyIntroArable(s.season) : l10n.surveyIntro(s.season),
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
                      CheckboxListTile(
                        controlAffinity: ListTileControlAffinity.leading,
                        value: _selected.contains(p.plotId),
                        onChanged: (v) => setState(
                          () => v ?? false ? _selected.add(p.plotId) : _selected.remove(p.plotId),
                        ),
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
        if (_selected.isNotEmpty)
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(l10n.surveySelected(_selected.length)),
                  if (arable && s.takesCrops)
                    FilledButton.tonal(
                      onPressed: _busy ? null : () => _setCrop(s),
                      child: Text(l10n.surveySetCrop),
                    ),
                  for (final (field, text) in [
                    if (arable) ...[
                      (_BulkField.catchCrop, l10n.surveySetCatchCrop),
                      (_BulkField.tillage, l10n.surveySetTillage),
                    ] else ...[
                      (_BulkField.training, l10n.surveySetTraining),
                      (_BulkField.soil, l10n.surveySetSoil),
                    ],
                  ])
                    FilledButton.tonal(
                      onPressed: _busy ? null : () => _setForSelection(s, field),
                      child: Text(text),
                    ),
                ],
              ),
            ),
          ),
      ],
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
    final ids = _selected.toList();
    await _run((api) => api.bulk(s.season, ids, crop: chosen));
  }

  Future<void> _setForSelection(Survey s, _BulkField field) async {
    final values = await showAppSheet<Map<String, Object?>>(
      context,
      builder: (context) => _BulkForm(
        field: field,
        own: switch (field) {
          _BulkField.training => s.ownTraining,
          _BulkField.soil => s.ownSoil,
          _BulkField.tillage => s.ownTillage,
          _BulkField.catchCrop => const [],
        },
      ),
    );
    if (values == null) return;
    final ids = _selected.toList();
    // In vineyards the rest of last year's entry comes along; on fields nothing may
    // be filled in that was not asked for.
    final copy = field == _BulkField.training || field == _BulkField.soil;
    await _run((api) => api.bulk(s.season, ids, copyPrevious: copy, values: values));
    // Fields keep their selection: crop, catch crop and tillage follow one another.
    if (copy && mounted) setState(_selected.clear);
  }
}

enum _BulkField { training, soil, tillage, catchCrop }

/// One value for all selected plots.
class _BulkForm extends StatefulWidget {
  const _BulkForm({required this.field, required this.own});

  final _BulkField field;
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
      _BulkField.training => (l10n.descTraining, trainingKeys),
      _BulkField.soil => (l10n.descSoil, soilKeys),
      _BulkField.tillage => (l10n.descTillage, tillageKeys),
      _BulkField.catchCrop => (l10n.descCatchCrop, catchCropKeys),
    };
    final canes = widget.field == _BulkField.training && caneTrainings.contains(_value);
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
              _BulkField.training => trainingText(l10n, v, null) ?? v,
              _BulkField.catchCrop => catchCropText(l10n, v) ?? v,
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
                  _BulkField.training => {
                    'training': _value,
                    'training_canes': canes ? _canes : null,
                  },
                  _BulkField.catchCrop => {'catch_crop': _value},
                  _ => {'soil': _value},
                }),
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
