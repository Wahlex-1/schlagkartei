import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/auth_controller.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../../plots/plot_description.dart';
import '../messages.dart';
import '../widgets/app_page.dart';
import '../widgets/inset_group.dart';
import '../widgets/sheet.dart';
import 'description_texts.dart';
import 'plot_description_section.dart';

/// The yearly question from March on (ADR-099): every plot with this wine year's
/// values or last year's as a suggestion; all open ones as last year in one go,
/// or training and soil management for a selection.
class PlotSeasonSurveyScreen extends ConsumerStatefulWidget {
  const PlotSeasonSurveyScreen({super.key});

  @override
  ConsumerState<PlotSeasonSurveyScreen> createState() => _PlotSeasonSurveyScreenState();
}

class _PlotSeasonSurveyScreenState extends ConsumerState<PlotSeasonSurveyScreen> {
  Survey? _survey;
  Object? _error;
  int? _season;
  final _selected = <String>{};
  var _busy = false;

  PlotDescriptionApi? get _api {
    final services = ref.read(servicesProvider);
    return services == null ? null : PlotDescriptionApi(services.api);
  }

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
    final copyable = [
      for (final p in s.plots)
        if (p.entry == null && p.previous != null) p.plotId,
    ];
    final selectedKind = s.plots.where((p) => _selected.contains(p.plotId)).firstOrNull?.kind;
    return Column(
      children: [
        Expanded(
          child: ListView(
            children: [
              InsetGroup(
                footer: l10n.surveyIntro(s.season),
                children: [
                  ListTile(title: Text(l10n.surveyOpen(s.open))),
                  if (copyable.isNotEmpty)
                    InsetRow(
                      icon: Icons.copy_all_outlined,
                      title: l10n.surveyCopyAll,
                      onTap: _busy ? null : () => _copyAll(s, copyable),
                    ),
                ],
              ),
              InsetGroup(
                children: [
                  for (final p in s.plots)
                    CheckboxListTile(
                      controlAffinity: ListTileControlAffinity.leading,
                      value: _selected.contains(p.plotId),
                      onChanged: selectedKind != null && selectedKind != p.kind
                          ? null
                          : (v) => setState(
                              () =>
                                  v ?? false ? _selected.add(p.plotId) : _selected.remove(p.plotId),
                            ),
                      title: Text(p.name),
                      subtitle: Text(_subtitle(l10n, p)),
                      secondary: IconButton(
                        icon: Icon(
                          p.entry == null ? Icons.edit_outlined : Icons.check_circle,
                          color: p.entry == null ? null : Colors.green,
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
                  if (selectedKind == PlotKind.vineyard)
                    FilledButton.tonal(
                      onPressed: _busy ? null : () => _setForSelection(s, training: true),
                      child: Text(l10n.surveySetTraining),
                    ),
                  FilledButton.tonal(
                    onPressed: _busy ? null : () => _setForSelection(s, training: false),
                    child: Text(
                      selectedKind == PlotKind.arable ? l10n.descTillage : l10n.surveySetSoil,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  String _subtitle(AppLocalizations l10n, SurveyPlot p) {
    final parts = <String>[];
    if (p.entry != null) {
      parts.add(seasonSummary(l10n, p.entry!));
    } else if (p.previous != null) {
      parts.add(l10n.surveyLastYear(p.previous!.season, seasonSummary(l10n, p.previous!)));
    } else {
      parts.add(l10n.surveyNoPrevious);
    }
    if (p.kind == PlotKind.arable) parts.add(p.cropName ?? l10n.surveyCropMissing);
    return parts.join(' · ');
  }

  Future<void> _copyAll(Survey s, List<String> plotIds) async {
    final l10n = AppLocalizations.of(context);
    final before = s.open;
    await _run((api) => api.bulk(s.season, plotIds, copyPrevious: true));
    if (mounted && _survey != null) showSnack(context, l10n.surveyCopied(before - _survey!.open));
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
    );
    if (saved ?? false) {
      await _load();
      await _afterChange(null);
    }
  }

  Future<void> _setForSelection(Survey s, {required bool training}) async {
    final l10n = AppLocalizations.of(context);
    final vineyard =
        s.plots.firstWhere((p) => _selected.contains(p.plotId)).kind == PlotKind.vineyard;
    final values = await showAppSheet<Map<String, Object?>>(
      context,
      builder: (context) => _BulkForm(
        title: training ? l10n.descTraining : (vineyard ? l10n.descSoil : l10n.descTillage),
        training: training,
        keys: training ? trainingKeys : (vineyard ? soilKeys : tillageKeys),
        own: training ? s.ownTraining : (vineyard ? s.ownSoil : s.ownTillage),
      ),
    );
    if (values == null) return;
    final ids = _selected.toList();
    await _run((api) => api.bulk(s.season, ids, copyPrevious: true, values: values));
    if (mounted) setState(_selected.clear);
  }
}

/// One value for all selected plots.
class _BulkForm extends StatefulWidget {
  const _BulkForm({
    required this.title,
    required this.training,
    required this.keys,
    required this.own,
  });

  final String title;
  final bool training;
  final List<String> keys;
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
    return SheetForm(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ChoiceField(
            label: widget.title,
            value: _value,
            keys: widget.keys,
            own: widget.own,
            text: (v) => (widget.training ? trainingText(l10n, v, null) : soilText(l10n, v)) ?? v,
            onChanged: (v) => setState(() => _value = v),
          ),
          if (widget.training && caneTrainings.contains(_value)) ...[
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
          onPressed: () => Navigator.pop(
            context,
            widget.training
                ? {
                    'training': _value,
                    'training_canes': caneTrainings.contains(_value) ? _canes : null,
                  }
                : {'soil': _value},
          ),
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
