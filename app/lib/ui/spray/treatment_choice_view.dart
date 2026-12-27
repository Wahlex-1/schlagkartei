import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/auth_controller.dart';
import '../../farm/farm_type.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/crop_catalog.dart';
import '../../plots/crop_purpose.dart';
import '../../plots/plot.dart';
import '../../plots/plot_description.dart';
import '../../spray/plan_checks.dart';
import '../../spray/treatment_choice.dart';
import '../plots/crop_picker.dart';
import '../plots/plot_description_section.dart';
import '../plots/purpose_texts.dart';
import '../products/product_texts.dart';

/// Asks what a plan or an application is for: vineyard or arable land, there the
/// harvest year and the crops the farm grows (ADR-111).
class TreatmentChoiceView extends ConsumerWidget {
  const TreatmentChoiceView({
    required this.plots,
    required this.day,
    required this.choice,
    required this.onChanged,
    super.key,
  });

  /// All plots of the farm that can be chosen.
  final List<PlotInfo> plots;
  final DateTime day;
  final TreatmentChoice choice;
  final ValueChanged<TreatmentChoice> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final farm = ref.watch(farmTypeProvider).value ?? FarmType.all;
    if (!farm.both && !choice.isArable) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (farm.both) ...[
          Text(l10n.treatBranch, style: theme.textTheme.titleSmall),
          const SizedBox(height: 4),
          SegmentedButton<PlotKind>(
            showSelectedIcon: false,
            emptySelectionAllowed: true,
            segments: [
              ButtonSegment(value: PlotKind.vineyard, label: Text(l10n.farmTypeVineyard)),
              ButtonSegment(value: PlotKind.arable, label: Text(l10n.farmTypeArable)),
            ],
            selected: {?choice.branch},
            onSelectionChanged: (v) => onChanged(TreatmentChoice(branch: v.firstOrNull)),
          ),
          const SizedBox(height: 20),
        ],
        if (choice.isArable) ..._arable(context, ref, l10n, theme),
      ],
    );
  }

  List<Widget> _arable(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    ThemeData theme,
  ) {
    final seasons = treatmentSeasons(plots, day);
    final season = seasons.contains(choice.season) ? choice.season! : seasons.first;
    final grown = cropsGrown(plots, season);
    final others = [
      for (final c in choice.crops)
        if (!grown.contains(c)) c,
    ];
    final missing = withoutCrop(plots, season);
    void choose(Set<CropKey> crops) =>
        onChanged(TreatmentChoice(branch: choice.branch, season: season, crops: crops));
    Widget chip(CropKey c) => FilterChip(
      label: Text(cropTitle(l10n, c)),
      selected: choice.crops.contains(c),
      onSelected: (on) => choose(on ? {...choice.crops, c} : ({...choice.crops}..remove(c))),
    );
    return [
      if (seasons.length > 1) ...[
        SegmentedButton<int>(
          showSelectedIcon: false,
          segments: [
            for (final s in seasons) ButtonSegment(value: s, label: Text(l10n.treatHarvest(s))),
          ],
          selected: {season},
          // Crops of the other year would leave nothing to choose from.
          onSelectionChanged: (v) =>
              onChanged(TreatmentChoice(branch: choice.branch, season: v.single)),
        ),
        const SizedBox(height: 8),
      ],
      if (grown.isEmpty) Text(l10n.treatNoneGrown(season), style: theme.textTheme.bodySmall),
      Wrap(
        spacing: 6,
        runSpacing: 4,
        children: [
          for (final group in CropGroup.values)
            if ([
                  for (final c in grown)
                    if ((cropGroupOf(c.code) ?? CropGroup.other) == group) c,
                ]
                case final crops when crops.isNotEmpty) ...[
              // A group of one is the crop itself.
              if (crops.length > 1)
                FilterChip(
                  avatar: const Icon(Icons.category_outlined, size: 18),
                  label: Text(cropGroupText(l10n, group)),
                  selected: choice.crops.containsAll(crops),
                  onSelected: (on) => choose(
                    on ? {...choice.crops, ...crops} : ({...choice.crops}..removeAll(crops)),
                  ),
                ),
              for (final c in crops) chip(c),
            ],
          for (final c in others) chip(c),
          ActionChip(
            label: Text(l10n.treatMoreCrops),
            onPressed: () async {
              final picked = await pickCrop(
                context,
                // The search on the server is for `admin`; the list works for everyone.
                searchBvl: ref.read(servicesProvider)?.session.isAdmin ?? false
                    ? ref.read(bvlCropSearchProvider)
                    : (_) async => const [],
              );
              if (picked != null) {
                choose({
                  ...choice.crops,
                  (
                    code: picked.code,
                    name: picked.name,
                    purpose: picked.purpose ?? purposeOfName(picked.code, picked.name),
                  ),
                });
              }
            },
          ),
        ],
      ),
      if (missing.isNotEmpty) ...[
        const SizedBox(height: 4),
        Text(
          l10n.treatNoCrop(season, missing.map((p) => p.name).join(', ')),
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
        ),
        if (ref.watch(servicesProvider)?.session.isAdmin ?? false)
          // The yearly survey ends with the running harvest year; the next one is entered
          // at the plot.
          if (missing.length > 1 && season <= currentWineYear(berlinToday()))
            TextButton.icon(
              icon: const Icon(Icons.edit_note),
              label: Text(l10n.treatEnterCrops),
              onPressed: () => context.push('/plots/seasons'),
            )
          else
            Wrap(
              spacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('${l10n.treatEnterCrops}:', style: theme.textTheme.bodySmall),
                for (final p in missing)
                  ActionChip(
                    avatar: const Icon(Icons.edit_note, size: 18),
                    label: Text(p.name),
                    onPressed: () => context.push('/plots/${p.id}'),
                  ),
              ],
            ),
      ],
      const SizedBox(height: 8),
    ];
  }
}

/// Names what is already entered and does not match the choice; it goes only when the
/// user says so.
class MismatchNotice extends StatelessWidget {
  const MismatchNotice({required this.text, required this.onRemove, super.key});

  final String text;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(Icons.info_outline, size: 18, color: scheme.error),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
          TextButton(onPressed: onRemove, child: Text(AppLocalizations.of(context).treatRemove)),
        ],
      ),
    );
  }
}

/// A crop of the plots with its purpose; [name] names both.
typedef CropArea = ({String code, String name, String? purpose, double areaM2});

/// The crops of [plots] for the checks: code with name, largest area first. Grain and
/// silage maize are two of them (ADR-113).
List<CropArea> cropsOfPlots(
  AppLocalizations l10n,
  Iterable<PlotInfo> plots,
  DateTime day,
  Map<String, int> cropSeasons,
) {
  final areas = <CropUse, double>{};
  final names = <CropUse, String>{};
  for (final p in plots) {
    final crop = cropUseOf(p, day, season: cropSeasons[p.id]);
    if (crop == null) continue;
    areas[crop] = (areas[crop] ?? 0) + (p.areaM2Official ?? p.areaM2Calc);
    names[crop] ??= cropNameOf(l10n, p, day, season: cropSeasons[p.id]) ?? crop.code;
  }
  return [
    for (final MapEntry(key: c, value: area) in areas.entries)
      (code: c.code, name: names[c]!, purpose: c.purpose, areaM2: area),
  ]..sort((a, b) => b.areaM2.compareTo(a.areaM2));
}

/// The catalogue's name for an EPPO [code], as far as it has one.
String cropLabel(String code) =>
    arableCrops.where((c) => c.code == code).firstOrNull?.bvlName ?? code;

/// Name of the crop [cropOf] finds, with its purpose.
String? cropNameOf(AppLocalizations l10n, PlotInfo plot, DateTime day, {int? season}) =>
    plot.kind == PlotKind.arable
    ? switch (cropInfoOf(plot, day, season: season)) {
        final c? => cropInfoTitle(l10n, c),
        null => null,
      }
    : switch (plot.cropEppoCode) {
        null || 'VITVI' => l10n.bbchScaleVine,
        final code => code,
      };
