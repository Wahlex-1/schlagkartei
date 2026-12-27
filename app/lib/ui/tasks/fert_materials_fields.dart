import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/season.dart';
import '../../fertilising/fertilising_api.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../../products/product.dart';
import '../../tasks/last_treatment.dart';
import '../../tasks/task_record.dart';
import '../fertilising/fert_limits.dart';
import '../fertilising/fert_texts.dart';
import '../fertilising/fertiliser_line.dart';
import '../plots/plots_screen.dart';
import '../products/product_dialogs.dart';
import '../products/product_texts.dart';
import '../widgets/app_page.dart';
import '../widgets/form_parts.dart';
import 'task_materials_input.dart';
import 'task_materials_section.dart';

/// Fertilisers of a task in kg/ha with the limits of its plots (ADR-124).
class FertMaterialsFields extends ConsumerWidget {
  const FertMaterialsFields({required this.fields, super.key});

  final MaterialsContext fields;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final input = fields.input;
    final active = ref.watch(fertiliserProductsProvider);
    final content = {
      for (final f in ref.watch(fertilisersProvider).value ?? const <Fertiliser>[])
        f.id: f.hasContent,
    };
    final materials = input.materials;
    final last = lastFertilising(
      [
        for (final season in recentSeasons(berlinToday()))
          ...?ref.watch(fertRecordsProvider(season)).value,
      ],
      target: fields.target([
        for (final p in fields.plots)
          if (p.kind == PlotKind.arable) ?p.cropIn(seasonOf(fields.day))?.cropEppoCode,
      ]),
      plots: ref.watch(knownPlotsProvider),
    );
    void add() => fields.onChanged(() => input.add(RecordKind.fertiliser, MaterialLine(null)));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: spaced([
        for (final (i, line) in input.lines.indexed)
          FertiliserLine(
            key: ObjectKey(line),
            options: _options(active, line.product),
            value: line.product?.id,
            amount: line.amount,
            twice:
                line.product != null &&
                input.lines.take(i).any((l) => l.product?.id == line.product!.id),
            notices: [
              if (content[line.product?.id] == false) FieldNotice(l10n.fertNoContent),
              if (line.product case final p? when p.active && p.fromKg(1) == null)
                DensityNotice(product: p),
            ],
            onChanged: (p) => fields.onChanged(() => line.product = p),
            onRemove: () => fields.onChanged(() => input.remove(line)),
          ),
        AddPartButton(
          icon: Icons.add,
          label: input.lines.isEmpty ? l10n.materialsAddFertiliser : l10n.fertMore,
          onPressed: add,
          empty: input.lines.isEmpty,
        ),
        LikeLastTime(
          kind: RecordKind.fertiliser,
          last: last,
          active: {for (final p in active) p.id: p},
          fields: fields,
        ),
        FertLimits(
          day: fields.day,
          plotIds: [for (final p in fields.plots) p.id],
          // The server refuses the same fertiliser twice; the form says so itself.
          materials: {for (final m in materials) m.productId: m}.values.toList(),
          taskId: fields.task?.id,
        ),
      ]),
    );
  }

  /// A fertiliser deactivated since stays selectable where it is chosen.
  static List<ProductInfo> _options(List<ProductInfo> active, ProductInfo? own) => [
    ...active,
    if (own != null && !active.any((p) => p.id == own.id)) own,
  ];
}
