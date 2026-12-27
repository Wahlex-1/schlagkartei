import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/units.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/crop_purpose.dart';
import '../../plots/plot.dart';
import '../../products/product.dart';
import '../../spray/plan_checks.dart';
import '../../spray/tank_calculator.dart';
import '../../spray/treatment_choice.dart';
import '../../spray/use_rules.dart';
import '../../tasks/last_treatment.dart';
import '../../tasks/task_record.dart';
import '../plots/plots_screen.dart';
import '../plots/purpose_texts.dart';
import '../products/product_texts.dart';
import '../products/products_screen.dart';
import '../spray/application_crop_choice.dart';
import '../spray/application_texts.dart';
import '../spray/bbch_field.dart';
import '../spray/product_picker.dart';
import '../spray/spray_texts.dart';
import '../spray/treatment_choice_view.dart';
import '../spray/treatment_item_card.dart';
import '../spray/use_rules_view.dart';
import '../widgets/app_page.dart';
import '../widgets/form_parts.dart';
import '../widgets/sheet.dart';
import 'record_flow.dart';
import 'task_materials_input.dart';
import 'task_materials_section.dart';
import 'task_texts.dart';

String? _amountError(AppLocalizations l10n, String? text) {
  final value = Units.parse(text ?? '');
  // Less than the server keeps would be saved as nothing.
  if (value == null || value < 0.0001) return l10n.stockInvalidNumber;
  return value > sprayValueMax ? l10n.sprayValueTooLarge : null;
}

String? _optionalError(AppLocalizations l10n, String? text) {
  if ((text ?? '').trim().isEmpty) return null;
  final value = Units.parse(text!);
  if (value == null || value < 0.1) return l10n.stockInvalidNumber;
  return value > sprayValueMax ? l10n.sprayValueTooLarge : null;
}

/// Products of a plant protection task with the checks of the BVL data, water and
/// tank (ADR-124). The crops are those of the plots.
class SprayMaterialsFields extends ConsumerWidget {
  const SprayMaterialsFields({required this.fields, super.key});

  final MaterialsContext fields;

  Future<void> _add(BuildContext context, WidgetRef ref, TreatmentChoice choice) async {
    final l10n = AppLocalizations.of(context);
    final input = fields.input;
    final taken = {for (final l in input.lines) l.product?.id};
    final product = await showAppSheet<ProductInfo>(
      context,
      builder: (context) => ProductPickerDialog(
        products: [
          for (final p in ref.read(productsProvider).value ?? const <ProductInfo>[])
            if (!taken.contains(p.id)) p,
        ],
        crops: choice.uses,
        grown: grownCodes(fields.allPlots, berlinToday()),
        cropNames: choice.branch == PlotKind.vineyard
            ? l10n.bbchScaleVine
            : choice.crops.map((c) => cropTitle(l10n, c)).join(', '),
      ),
    );
    // From the search one already chosen may come back.
    if (product == null || taken.contains(product.id)) return;
    final doses = doseSuggestions(product, choice.uses);
    fields.onChanged(
      () => input.add(
        RecordKind.spray,
        MaterialLine(product, amount: doses.length == 1 ? doses.single : null),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final input = fields.input;
    final (:plots, :day) = (plots: fields.plots, day: fields.day);
    final choice = TreatmentChoice.of(
      plots,
      day,
      onlyKind: fields.onlyKind,
      cropSeasons: input.cropSeasons,
    );
    final crops = cropsOfPlots(l10n, plots, day, input.cropSeasons);
    final history = ref.watch(sprayHistoryProvider);
    final applications = ref.watch(sprayApplicationsProvider).value ?? const [];
    final active = {
      for (final p in ref.watch(productsProvider).value ?? const <ProductInfo>[]) p.id: p,
    };
    // Recorded plots are past; the checks are about those still to come.
    final recorded = ref.watch(taskRecordsProvider)[fields.task?.id]?.recorded ?? const <String>{};
    final open = [
      for (final p in plots)
        if (!recorded.contains(p.id)) p,
    ];
    final stage = input.bbch.text.trim();
    final treatment = input.treatment(plots, day);
    final tank = calculateTank(
      plotAreasM2: {for (final p in open) p.id: plotAreaM2(p)},
      sharePct: treatment?.treatedSharePct ?? 100,
      waterPerHa: treatment?.waterLPerHa ?? 0,
      tankVolumeL: treatment?.tankVolumeL ?? 0,
      doses: {for (final m in input.materials) m.productId: m.amountPerHa},
    );
    final warnings = checkPlan(
      day: day,
      plots: open,
      cropSeasons: input.cropSeasons,
      bbchStage: stage.isEmpty ? null : stage,
      useIds: {for (final l in input.lines) ?l.product?.id: l.useIds},
      history: history,
      exceptPlanId: fields.task?.sprayPlanId,
      items: [
        for (final l in input.lines)
          if (l.product case final p?) (p, l.perHa),
      ],
      totals: tank.products,
      // The table of the material need shows what is missing.
      stock: null,
    );
    final grown = grownCodes(fields.allPlots, berlinToday());
    final unfit = [
      for (final l in input.lines)
        if (l.product case final p? when productFit(p, choice.uses, grown) == ProductFit.none) l,
    ];
    final noCrop = [
      for (final p in plots)
        if (p.kind == PlotKind.arable && cropInfoOf(p, day) == null) p.name,
    ];
    final last = lastSpray(
      applications,
      target: fields.target([
        for (final p in plots) ?cropUseOf(p, day, season: input.cropSeasons[p.id])?.code,
      ]),
      plots: ref.watch(knownPlotsProvider),
      tasks: ref.watch(tasksProvider).value ?? const [],
    );
    if (input.suggest(last?.treatment, dryRun: true)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) fields.onChanged(() => input.suggest(last?.treatment));
      });
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: spaced([
        for (final line in input.lines)
          if (line.product case final product?)
            TreatmentItemCard(
              key: ObjectKey(line),
              title: product.name,
              removeTooltip: l10n.sprayProductRemove(product.name),
              onRemove: () => fields.onChanged(() => input.remove(line)),
              warnings: [
                for (final w in warnings)
                  if (w.product.id == product.id) w,
              ],
              children: [
                TextFormField(
                  controller: line.amount,
                  decoration: InputDecoration(
                    labelText: l10n.sprayDose(productUnitShort(l10n, product)),
                  ),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  validator: (v) => _amountError(l10n, v),
                ),
                AuthorisedDoses(
                  product: product,
                  crops: choice.uses,
                  useIds: line.useIds,
                  stage: stage,
                  onChosen: (d) => fields.onChanged(() => line.amount.text = plainNumber(d)),
                ),
                if (product.active)
                  UseRulesView(
                    product: product,
                    crops: crops,
                    useIds: line.useIds,
                    unchecked: checkUses(
                      day: day,
                      plots: open,
                      product: product,
                      dose: line.perHa,
                      cropSeasons: input.cropSeasons,
                      bbchStage: stage,
                      useIds: line.useIds,
                      history: history,
                      exceptPlanId: fields.task?.sprayPlanId,
                    ).unchecked,
                    onChanged: (ids) => fields.onChanged(() => line.useIds = ids),
                  )
                else
                  FieldNotice(l10n.materialsInactive),
              ],
            ),
        if (unfit.isNotEmpty)
          MismatchNotice(
            text: l10n.treatProductMismatch(unfit.map((l) => l.product!.name).join(', ')),
            onRemove: () => fields.onChanged(() => unfit.forEach(input.remove)),
          ),
        AddPartButton(
          icon: Icons.add,
          label: l10n.sprayProductAdd,
          onPressed: () => _add(context, ref, choice),
          empty: input.lines.isEmpty,
        ),
        LikeLastTime(kind: RecordKind.spray, last: last, active: active, fields: fields),
        if (noCrop.isNotEmpty) FieldNotice(l10n.materialsNoCrop(noCrop.join(', '))),
        if (_twoCrops(plots, day) case final several when several.isNotEmpty)
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final p in several)
                if (cropInfoOf(p, day, season: input.cropSeasons[p.id]) case final crop?)
                  ActionChip(
                    avatar: const Icon(Icons.swap_horiz, size: 18),
                    label: Text(
                      '${p.name} · ${l10n.applCropOption(cropInfoTitle(l10n, crop), crop.season)}',
                    ),
                    onPressed: () async {
                      final season = await pickCropSeason(context, p, day, input.cropSeasons[p.id]);
                      if (season != null) {
                        fields.onChanged(() => input.cropSeasons[p.id] = season);
                      }
                    },
                  ),
            ],
          ),
        FieldRow(
          children: [
            TextFormField(
              controller: input.water,
              decoration: InputDecoration(labelText: l10n.sprayWater),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              validator: (v) => _optionalError(l10n, v),
            ),
            TextFormField(
              controller: input.tank,
              decoration: InputDecoration(labelText: l10n.sprayTank),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              validator: (v) => _optionalError(l10n, v),
            ),
          ],
        ),
        if (tank.waterL > 0)
          FieldNote(
            [
              l10n.sprayWaterTotal(litres(tank.waterL, locale)),
              if (tank.fills.isNotEmpty) l10n.sprayFills(tank.fills.length),
            ].join(' · '),
          ),
        if (input.lines.any((l) => l.product?.kind == ProductKind.ppp)) const RulesFooter(),
      ]),
    );
  }

  /// Plots where the day fits the standing and the next crop.
  static List<PlotInfo> _twoCrops(List<PlotInfo> plots, DateTime day) => [
    for (final p in plots)
      if (<CropUse>{
            for (final c in cropChoices(p, day)) (code: c.cropEppoCode, purpose: c.grownFor),
          }.length >
          1)
        p,
  ];
}

/// The rarely changed part of a plant protection task, for the fold at the end.
List<Widget> sprayMoreFields(BuildContext context, MaterialsContext fields, {required bool stage}) {
  final l10n = AppLocalizations.of(context);
  final input = fields.input;
  return [
    TextFormField(
      controller: input.share,
      decoration: InputDecoration(labelText: l10n.sprayShare, helperText: l10n.sprayShareHint),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      validator: (v) {
        final value = Units.parse(v ?? '');
        return value == null || value < 0.01 || value > 100 ? l10n.sprayShareInvalid : null;
      },
    ),
    if (stage)
      BbchField(
        controller: input.bbch,
        crops: cropsOfPlots(l10n, fields.plots, fields.day, input.cropSeasons),
        label: l10n.bbchPlanned,
        required: false,
        onChanged: () => fields.onChanged(() {}),
      ),
  ];
}
