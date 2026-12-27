import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/season.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../../products/product.dart';
import '../../stock/material_need.dart';
import '../../tasks/last_treatment.dart';
import '../../tasks/task.dart';
import '../../tasks/task_record.dart';
import '../products/product_texts.dart';
import '../spray/spray_texts.dart';
import '../stock/material_need_view.dart';
import '../widgets/form_parts.dart';
import 'fert_materials_fields.dart';
import 'record_flow.dart';
import 'spray_materials_fields.dart';
import 'task_materials_input.dart';

/// What the fields for plant protection and for fertilising both work with.
class MaterialsContext {
  const MaterialsContext({
    required this.input,
    required this.plots,
    required this.allPlots,
    required this.day,
    required this.onChanged,
    this.onlyKind,
    this.task,
  });

  final TaskMaterialsInput input;

  /// The chosen ones.
  final List<PlotInfo> plots;
  final List<PlotInfo> allPlots;

  /// Due day, or the day the work was done; today while there is none.
  final DateTime day;

  /// Branch the form is limited to, until there are plots.
  final PlotKind? onlyKind;

  /// Null for a new one.
  final TaskInfo? task;

  /// Runs a change of [input] and draws the form again.
  final void Function(VoidCallback change) onChanged;

  TreatedCrops target(Iterable<String> crops) => TreatedCrops(
    branch: switch ({for (final p in plots) p.kind}) {
      final kinds when kinds.length == 1 => kinds.single,
      final kinds when kinds.isEmpty => onlyKind,
      _ => null,
    },
    crops: crops.toSet(),
  );
}

/// "Products and amounts" of a plant protection or fertilising task (ADR-124); all of
/// it may stay empty.
class TaskMaterialsSection extends ConsumerWidget {
  const TaskMaterialsSection({required this.kind, required this.fields, super.key});

  final RecordKind kind;
  final MaterialsContext fields;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final input = fields.input;
    final task = fields.task;
    final need = taskNeed(
      TaskInfo(
        id: task?.id ?? '',
        workTypeId: '',
        plotIds: [for (final p in fields.plots) p.id],
        materials: input.materials,
        treatment: kind == RecordKind.spray ? input.treatment(fields.plots, fields.day) : null,
        active: true,
        version: 1,
      ),
      kind: kind,
      areasM2: {for (final p in fields.plots) p.id: plotAreaM2(p)},
      products: {for (final l in input.lines) ?l.product?.id: ?l.product},
      recorded: ref.watch(taskRecordsProvider)[task?.id]?.recorded ?? const {},
    );
    return FormSection(
      title: l10n.materialsTitle,
      hint: input.lines.isEmpty ? l10n.materialsHint : null,
      children: [
        if (kind == RecordKind.spray)
          SprayMaterialsFields(fields: fields)
        else
          FertMaterialsFields(fields: fields),
        if (need.quantities.values.any((v) => v > 0) || need.unknownKg.values.any((v) => v > 0))
          MaterialNeedCard(
            need: need,
            products: {for (final l in input.lines) ?l.product?.id: ?l.product},
          ),
      ],
    );
  }
}

/// The button that fills in what was used last, and what it had to leave out.
class LikeLastTime extends StatelessWidget {
  const LikeLastTime({
    required this.kind,
    required this.last,
    required this.active,
    required this.fields,
    super.key,
  });

  final RecordKind kind;

  /// Null while there is none.
  final LastTreatment? last;
  final Map<String, ProductInfo> active;
  final MaterialsContext fields;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final last = this.last;
    final input = fields.input;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Never over something entered already.
        if (last != null && input.lines.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: OutlinedButton.icon(
              icon: const Icon(Icons.history),
              label: Text(l10n.materialsLikeLast(formatDate(last.day, locale))),
              onPressed: () => fields.onChanged(() => input.takeOver(last, kind, active)),
            ),
          ),
        if (input.skipped.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: FieldNotice(l10n.materialsSkipped(input.skipped.join(', '))),
          ),
      ],
    );
  }
}

/// Harvest years whose records may hold the last fertilising before or on [day].
List<int> recentSeasons(DateTime day) {
  final season = seasonOf(day);
  return [season - 1, season, season + 1];
}
