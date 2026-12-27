import 'package:flutter/widgets.dart';

import '../../core/units.dart';
import '../../plots/plot.dart';
import '../../products/product.dart';
import '../../spray/plan_checks.dart';
import '../../spray/plan_plot_crop.dart';
import '../../tasks/last_treatment.dart';
import '../../tasks/task.dart';
import '../../tasks/task_record.dart';

/// [value] as the server takes it: amounts with four decimals, water and tank with one.
double? _rounded(String text, int digits) {
  final value = Units.parse(text);
  return value == null ? null : double.parse(value.toStringAsFixed(digits));
}

/// One product of the task as entered.
class MaterialLine {
  MaterialLine(this.product, {double? amount, this.useIds = const []})
    : amount = TextEditingController(text: plainNumber(amount));

  /// Null for a fertiliser not chosen yet.
  ProductInfo? product;

  /// Per hectare, in the product's unit or for fertiliser in kg.
  final TextEditingController amount;

  /// Authorised uses chosen, at most one per crop (ADR-111).
  List<String> useIds;

  double get perHa => _rounded(amount.text, 4) ?? 0;
}

/// What the task form holds about products and treatment (ADR-124).
class TaskMaterialsInput {
  TaskMaterialsInput({TaskInfo? task, this.kind, Map<String, ProductInfo> products = const {}})
    : isNew = task == null {
    for (final m in task?.materials ?? const <TaskMaterial>[]) {
      lines.add(
        MaterialLine(
          products[m.productId] ?? _gone(m, kind),
          amount: m.amountPerHa,
          useIds: m.useIds,
        ),
      );
    }
    final t = task?.treatment;
    share.text = plainNumber(t?.treatedSharePct ?? 100);
    water.text = plainNumber(t?.waterLPerHa);
    tank.text = plainNumber(t?.tankVolumeL);
    bbch.text = t?.bbchStage ?? '';
    cropSeasons.addAll(t?.cropSeasons ?? const {});
  }

  /// A product of the task that was deactivated since; it stays until taken out.
  static ProductInfo _gone(TaskMaterial m, RecordKind? kind) => ProductInfo(
    id: m.productId,
    kind: kind == RecordKind.fertiliser ? ProductKind.fertilizer : ProductKind.ppp,
    name: m.productName ?? '–',
    unit: m.unit ?? ProductUnit.kg,
    isFromBvl: false,
    version: 0,
    active: false,
  );

  final bool isNew;

  /// The kind of work [lines] were entered for.
  RecordKind? kind;
  final lines = <MaterialLine>[];
  final share = TextEditingController();
  final water = TextEditingController();
  final tank = TextEditingController();

  /// Expected stage; the record asks for its own (rule 8).
  final bbch = TextEditingController();

  /// Harvest year of the crop per arable plot where the day fits two.
  final cropSeasons = <String, int>{};

  /// Products of the last time that are not active any more.
  List<String> skipped = const [];

  // Filled in from last time, nothing the person entered.
  var _suggestedWater = '';
  var _suggestedTank = '';

  Iterable<TextEditingController> get _all => [
    share,
    water,
    tank,
    bbch,
    for (final l in lines) l.amount,
  ];

  /// Changes whenever the person enters something; a suggestion is no input.
  String get fingerprint => [
    for (final l in lines) '${l.product?.id}=${l.amount.text.trim()}=${l.useIds.join('+')}',
    share.text.trim(),
    if (water.text != _suggestedWater) water.text.trim(),
    if (tank.text != _suggestedTank) tank.text.trim(),
    bbch.text.trim(),
    for (final e in cropSeasons.entries) '${e.key}=${e.value}',
  ].join(',');

  /// Water and tank of [last] for a new task, as long as nobody changed them. True
  /// when something was filled in; [dryRun] only says so.
  bool suggest(TaskTreatment? last, {bool dryRun = false}) {
    if (!isNew || last == null) return false;
    var changed = false;
    final newWater = plainNumber(last.waterLPerHa), newTank = plainNumber(last.tankVolumeL);
    if (water.text == _suggestedWater && newWater != _suggestedWater) {
      changed = true;
      if (!dryRun) water.text = _suggestedWater = newWater;
    }
    if (tank.text == _suggestedTank && newTank != _suggestedTank) {
      changed = true;
      if (!dryRun) tank.text = _suggestedTank = newTank;
    }
    return changed;
  }

  /// "Like last time": products that are still [active], share, water and tank. The
  /// others are named in [skipped].
  void takeOver(LastTreatment last, RecordKind kind, Map<String, ProductInfo> active) {
    clearLines();
    this.kind = kind;
    final missing = <String>[];
    for (final m in last.materials) {
      final product = active[m.productId];
      if (product == null) {
        missing.add(m.productName ?? '–');
      } else {
        lines.add(MaterialLine(product, amount: m.amountPerHa));
      }
    }
    skipped = missing;
    if (last.treatment case final t?) {
      share.text = plainNumber(t.treatedSharePct);
      if (t.waterLPerHa != null) water.text = plainNumber(t.waterLPerHa);
      if (t.tankVolumeL != null) tank.text = plainNumber(t.tankVolumeL);
    }
  }

  void add(RecordKind kind, MaterialLine line) {
    this.kind = kind;
    lines.add(line);
  }

  void remove(MaterialLine line) {
    lines.remove(line);
    // The field that shows it goes with the next frame.
    WidgetsBinding.instance.addPostFrameCallback((_) => line.amount.dispose());
  }

  void clearLines() {
    for (final l in [...lines]) {
      remove(l);
    }
    skipped = const [];
  }

  /// The complete lines, as they are saved.
  List<TaskMaterial> get materials => [
    for (final l in lines)
      if (l.product case final p? when l.perHa > 0)
        TaskMaterial(productId: p.id, amountPerHa: l.perHa, useIds: l.useIds),
  ];

  /// Null when nothing is entered about it. [withStage] is false for finished work,
  /// whose stage stands in the record.
  TaskTreatment? treatment(Iterable<PlotInfo> plots, DateTime day, {bool withStage = true}) {
    double? positive(TextEditingController c, String suggested) {
      // Without a product a suggestion alone says nothing.
      if (lines.isEmpty && c.text == suggested) return null;
      final value = _rounded(c.text, 1);
      return value == null || value <= 0 ? null : value;
    }

    final waterLPerHa = positive(water, _suggestedWater);
    final tankVolumeL = positive(tank, _suggestedTank);
    final sharePct = _rounded(share.text, 2) ?? 100;
    final stage = withStage && bbch.text.trim().isNotEmpty ? bbch.text.trim() : null;
    if (lines.isEmpty &&
        waterLPerHa == null &&
        tankVolumeL == null &&
        stage == null &&
        sharePct == 100) {
      return null;
    }
    return TaskTreatment(
      treatedSharePct: sharePct,
      waterLPerHa: waterLPerHa,
      tankVolumeL: tankVolumeL,
      bbchStage: stage,
      plotCrops: [
        for (final p in plots)
          if (p.kind == PlotKind.arable)
            if (cropInfoOf(p, day, season: cropSeasons[p.id]) case final c?)
              PlanPlotCrop(plotId: p.id, season: c.season, cropEppoCode: c.cropEppoCode),
      ],
    );
  }

  void addListener(VoidCallback listener) {
    for (final c in [share, water, tank, bbch]) {
      c.addListener(listener);
    }
  }

  void dispose() {
    for (final c in _all) {
      c.dispose();
    }
  }
}
