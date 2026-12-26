import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../api/api_exception.dart';
import '../../api/plot_admin_api.dart';
import '../../auth/auth_controller.dart';
import '../../core/units.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../../plots/plot_description.dart';
import '../../sync/server_features.dart';
import '../messages.dart';
import '../widgets/inset_group.dart';
import '../widgets/sheet.dart';
import 'crop_picker.dart';
import 'description_texts.dart';
import 'purpose_texts.dart';

/// The online API of the plot description; null when signed out.
final plotDescriptionApiProvider = Provider<PlotDescriptionApi?>((ref) {
  final services = ref.watch(servicesProvider);
  return services == null ? null : PlotDescriptionApi(services.api);
});

/// Search in the BVL crop list for what the built-in list lacks.
final bvlCropSearchProvider = Provider<Future<List<BvlCropHit>> Function(String query)>((ref) {
  final services = ref.watch(servicesProvider);
  return (query) async => await services?.plotAdmin.searchBvlCrops(query) ?? const [];
});

/// Rows estimated from the outline; admin only, online (ADR-099).
final plotShapeProvider = FutureProvider.autoDispose.family<PlotShape?, String>((
  ref,
  plotId,
) async {
  final services = ref.watch(servicesProvider);
  if (services == null || !services.session.isAdmin) return null;
  return PlotDescriptionApi(services.api).shape(plotId);
});

/// The plot description in the plot: this wine year, earlier years and, for the
/// farm management, the rows estimated from the map.
class PlotDescriptionSection extends ConsumerWidget {
  const PlotDescriptionSection({required this.plot, required this.isAdmin, super.key});

  final PlotInfo plot;
  final bool isAdmin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final year = currentWineYear(DateTime.now());
    final vineyard = plot.kind == PlotKind.vineyard;
    final current = plot.seasonIn(year);
    final earlier = [
      for (final s in plot.seasons)
        if (s.season < year) s,
    ];
    final facts = <(String, String)>[
      if (current != null) ...[
        if (vineyard) ...[
          (l10n.descTraining, trainingText(l10n, current.training, current.trainingCanes) ?? '–'),
          (l10n.descSoil, soilText(l10n, current.soil) ?? '–'),
        ] else ...[
          (l10n.descTillage, soilText(l10n, current.soil) ?? '–'),
          if (catchCropText(l10n, current.catchCrop) case final text?) (l10n.descCatchCrop, text),
        ],
        if (current.notes != null && current.notes!.isNotEmpty) (l10n.plotNotes, current.notes!),
      ],
    ];
    return Column(
      children: [
        InsetGroup(
          header: vineyard ? l10n.descWineYear(year) : l10n.descCropYear(year),
          children: [
            if (current == null) ListTile(title: Text(l10n.descNotEntered)),
            for (final (label, value) in facts) FactRow(label, value),
            if (isAdmin)
              InsetRow(
                icon: current == null ? Icons.add : Icons.edit_outlined,
                title: current == null ? l10n.descEnter : l10n.descChange,
                onTap: () => _edit(context, ref, year, current),
              ),
          ],
        ),
        if (earlier.isNotEmpty)
          InsetGroup(
            header: l10n.descEarlier,
            children: [
              for (final s in earlier)
                ListTile(
                  dense: true,
                  leading: Text('${s.season}'),
                  title: Text(seasonSummary(l10n, s)),
                  onTap: isAdmin ? () => _edit(context, ref, s.season, s) : null,
                ),
            ],
          ),
        if (isAdmin && vineyard) _ShapeGroup(plot: plot),
      ],
    );
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, int season, PlotSeasonInfo? entry) async {
    final saved = await showSeasonSheet(
      context,
      ref,
      plotId: plot.id,
      kind: plot.kind,
      season: season,
      entry: entry,
      suggestion: entry == null ? plot.latestSeason(season) : null,
    );
    if (saved ?? false) {
      final services = ref.read(servicesProvider);
      await services?.plots.refresh();
      await services?.scheduler?.runNow();
    }
  }
}

class _ShapeGroup extends ConsumerWidget {
  const _ShapeGroup({required this.plot});

  final PlotInfo plot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final shape = ref.watch(plotShapeProvider(plot.id));
    return switch (shape) {
      AsyncData(:final value?) => FactGroup(
        [
          ...shapeFacts(l10n, value, locale),
          if (value.rowsM.isEmpty) (l10n.shapeRowLength, l10n.shapeNoRows),
        ],
        header: l10n.shapeTitle,
        footer: l10n.shapeHint(Units.decimal(value.headlandM, locale, digits: 0)),
      ),
      AsyncError() => InsetGroup(
        header: l10n.shapeTitle,
        children: [ListTile(title: Text(l10n.shapeUnavailable))],
      ),
      _ => const SizedBox.shrink(),
    };
  }
}

/// Edits the values of [season]; an empty [entry] starts from [suggestion], on arable
/// plots from its tillage only: crop and catch crop follow the rotation (ADR-109).
/// With [survey] the season's crop is asked for as well.
Future<bool?> showSeasonSheet(
  BuildContext context,
  WidgetRef ref, {
  required String plotId,
  required PlotKind kind,
  required int season,
  PlotSeasonInfo? entry,
  PlotSeasonInfo? suggestion,
  List<String> ownTraining = const [],
  List<String> ownSoil = const [],
  SurveyPlot? survey,
}) {
  final api = ref.read(plotDescriptionApiProvider);
  if (api == null) return Future.value(false);
  final searchBvl = ref.read(bvlCropSearchProvider);
  final withPurpose =
      ref.read(serverFeaturesProvider).value?.contains(ServerFeature.cropPurpose) ?? false;
  return showAppSheet<bool>(
    context,
    builder: (context) => SeasonForm(
      kind: kind,
      season: season,
      initial: entry == null && kind == PlotKind.arable
          ? SeasonValues(soil: suggestion?.soil)
          : SeasonValues.of(entry ?? suggestion),
      searchBvl: survey == null ? null : searchBvl,
      withPurpose: withPurpose,
      crop: survey?.crop,
      previousCrop: survey?.previousCrop,
      ownTraining: ownTraining,
      ownSoil: ownSoil,
      onSave: (values, crop) => api.save(
        plotId,
        season,
        values,
        version: entry?.version,
        crop: crop,
        currentCrop: survey?.crop,
      ),
    ),
  );
}

/// The yearly values of one plot.
class SeasonForm extends StatefulWidget {
  const SeasonForm({
    required this.kind,
    required this.season,
    required this.initial,
    required this.ownTraining,
    required this.ownSoil,
    required this.onSave,
    this.searchBvl,
    this.withPurpose = false,
    this.crop,
    this.previousCrop,
    super.key,
  });

  final PlotKind kind;
  final int season;
  final SeasonValues initial;
  final List<String> ownTraining;
  final List<String> ownSoil;

  /// The crop is null unless it was changed.
  final Future<void> Function(SeasonValues values, PickedCrop? crop) onSave;

  /// Set where the crop is asked for too.
  final Future<List<BvlCropHit>> Function(String query)? searchBvl;

  /// The server keeps the intended use of a crop (ADR-113).
  final bool withPurpose;
  final PlotCropInfo? crop;
  final PlotCropInfo? previousCrop;

  @override
  State<SeasonForm> createState() => _SeasonFormState();
}

class _SeasonFormState extends State<SeasonForm> {
  late String? _training = widget.initial.training;
  late int? _canes = widget.initial.trainingCanes;
  late String? _soil = widget.initial.soil;
  late String? _catchCrop = widget.initial.catchCrop;
  PickedCrop? _crop;
  late final _notes = TextEditingController(text: widget.initial.notes);
  var _saving = false;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  bool get _vineyard => widget.kind == PlotKind.vineyard;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SheetForm(
      title: Text(_vineyard ? l10n.descWineYear(widget.season) : l10n.descCropYear(widget.season)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_vineyard) ...[
            ChoiceField(
              label: l10n.descTraining,
              value: _training,
              keys: trainingKeys,
              own: widget.ownTraining,
              text: (v) => trainingText(l10n, v, null) ?? v,
              onChanged: (v) => setState(() {
                _training = v;
                if (caneTrainings.contains(v)) {
                  _canes ??= 1;
                } else {
                  _canes = null;
                }
              }),
            ),
            if (caneTrainings.contains(_training)) ...[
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
                    selected: {_canes ?? 1},
                    onSelectionChanged: (s) => setState(() => _canes = s.first),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),
          ],
          if (!_vineyard) ...[
            if (widget.searchBvl case final search?) ...[
              CropField(
                value:
                    _crop ??
                    switch (widget.crop) {
                      final c? => (code: c.cropEppoCode, name: c.cropName, purpose: c.purpose),
                      null => null,
                    },
                searchBvl: search,
                withPurpose: widget.withPurpose,
                helper: switch (widget.previousCrop) {
                  final c? => l10n.surveyPreviousCrop(c.season, cropInfoTitle(l10n, c)),
                  null => null,
                },
                onChanged: (crop) => setState(() => _crop = crop),
              ),
              const SizedBox(height: 12),
            ],
            ChoiceField(
              label: l10n.descCatchCrop,
              value: _catchCrop,
              keys: catchCropKeys,
              text: (v) => catchCropText(l10n, v) ?? v,
              onChanged: (v) => setState(() => _catchCrop = v),
            ),
            const SizedBox(height: 12),
          ],
          ChoiceField(
            label: _vineyard ? l10n.descSoil : l10n.descTillage,
            value: _soil,
            keys: _vineyard ? soilKeys : tillageKeys,
            own: widget.ownSoil,
            text: (v) => soilText(l10n, v) ?? v,
            onChanged: (v) => setState(() => _soil = v),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _notes,
            decoration: InputDecoration(labelText: l10n.plotNotes),
            minLines: 1,
            maxLines: 3,
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
        FilledButton(onPressed: _saving ? null : _save, child: Text(l10n.save)),
      ],
    );
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    String? text(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
    setState(() => _saving = true);
    try {
      await widget.onSave(
        SeasonValues(
          training: _vineyard ? _training : null,
          trainingCanes: _canes,
          soil: _soil,
          catchCrop: _vineyard ? null : _catchCrop,
          notes: text(_notes),
        ),
        _crop,
      );
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) {
        showSheetError(
          context,
          e.code == 'version_conflict' ? l10n.versionConflict : errorText(l10n, e),
        );
      }
    } on Object catch (e) {
      if (mounted) showSheetError(context, errorText(l10n, e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

/// A choice from built-in [keys], the farm's [own] wording used before, or new
/// wording typed in ("Eigene Angabe …").
class ChoiceField extends StatelessWidget {
  const ChoiceField({
    required this.label,
    required this.value,
    required this.keys,
    required this.text,
    required this.onChanged,
    this.own = const [],
    super.key,
  });

  final String label;
  final String? value;
  final List<String> keys;
  final List<String> own;
  final String Function(String value) text;
  final ValueChanged<String?> onChanged;

  static const _ownMarker = '\u0000own';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final options = [
      ...keys,
      for (final o in own)
        if (!keys.contains(o)) o,
      if (value != null && !keys.contains(value) && !own.contains(value)) value!,
    ];
    return DropdownButtonFormField<String?>(
      // Rebuilt with the chosen value, also after own wording was typed in.
      key: ValueKey(value),
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        DropdownMenuItem(child: Text(l10n.descNone)),
        for (final o in options) DropdownMenuItem(value: o, child: Text(text(o))),
        DropdownMenuItem(value: _ownMarker, child: Text(l10n.descOwn)),
      ],
      onChanged: (v) async {
        if (v != _ownMarker) {
          onChanged(v);
          return;
        }
        final typed = await _askOwn(context, label);
        onChanged(typed ?? value);
      },
    );
  }

  static Future<String?> _askOwn(BuildContext context, String label) {
    final controller = TextEditingController();
    final l10n = AppLocalizations.of(context);
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(label),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 100,
          decoration: InputDecoration(labelText: l10n.descOwnLabel),
          onSubmitted: (v) => Navigator.pop(context, v.trim().isEmpty ? null : v.trim()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
          FilledButton(
            onPressed: () {
              final v = controller.text.trim();
              Navigator.pop(context, v.isEmpty ? null : v);
            },
            child: Text(l10n.save),
          ),
        ],
      ),
    ).whenComplete(controller.dispose);
  }
}

/// Opens the yearly question (admin, module on).
void openSurvey(BuildContext context) => context.push('/plots/seasons');
