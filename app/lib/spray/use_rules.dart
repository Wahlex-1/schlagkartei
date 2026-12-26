/// The authorised uses (BVL) of a product for a crop, and what the app can check of
/// them (ADR-111). Pure logic on local data; warnings only, never blocks.
library;

import '../core/season.dart';
import '../core/time.dart';
import '../data/database.dart';
import '../plots/crop_catalog.dart';
import '../plots/crop_purpose.dart';
import '../plots/plot.dart';
import '../products/product.dart';
import 'plan_checks.dart';
import 'spray_application.dart';

/// The uses of [product] that cover [crop] (EPPO code). With [useIds] only the chosen
/// one, if there is one for this crop.
List<ProductUse> usesFor(ProductInfo product, String crop, [Iterable<String> useIds = const []]) {
  final all = [
    for (final u in product.uses)
      if (u.farmCrops.contains(crop)) u,
  ];
  final chosen = [
    for (final u in all)
      if (useIds.contains(u.id)) u,
  ];
  return chosen.isEmpty ? all : chosen;
}

/// Like [usesFor], without the uses that are certainly not for [purpose] (ADR-113).
/// Those where that is open stay in, see [purposeFits].
List<ProductUse> fittingUses(
  ProductInfo product,
  String crop,
  String? purpose, [
  Iterable<String> useIds = const [],
]) {
  final all = [
    for (final u in usesFor(product, crop))
      if (purposeFits(u, purpose) != false) u,
  ];
  final chosen = [
    for (final u in all)
      if (useIds.contains(u.id)) u,
  ];
  return chosen.isEmpty ? all : chosen;
}

/// Whether [use] may be applied at [stage] (two digits). The BVL also gives principal
/// stages ("7" for all of 70 to 79) and ranges over winter ("91" to "53").
bool bbchAllows(ProductUse use, int stage) {
  int? bound(String? code, int fill) => code == null
      ? null
      : int.tryParse(code.trim().length == 1 ? '${code.trim()}$fill' : code.trim());
  final from = bound(use.bbchFrom, 0);
  final to = bound(use.bbchTo, 9);
  if (from != null && to != null && from > to) return stage >= from || stage <= to;
  return (from == null || stage >= from) && (to == null || stage <= to);
}

/// Lines of the BVL doses that are no dose per treatment and hectare of ground.
bool _isPerTreatment(UseDose d) {
  final c = (d.condition ?? '').toLowerCase();
  return !c.contains('kalenderjahr') && !c.contains('laubwand');
}

/// First stage a dose of the vine applies from: "ES 61:" or "ab BBCH 71:", 0 for the
/// "Basisaufwand:"; null for any other condition.
int? _doseFromStage(UseDose d) {
  final c = (d.condition ?? '').trim();
  if (c.startsWith('Basisaufwand')) return 0;
  final m = RegExp(r'^(?:ab )?(?:ES|BBCH) ?(\d{2}):?$').firstMatch(c);
  return m == null ? null : int.parse(m[1]!);
}

/// Doses of [use] in [unit] per hectare. In the vine they rise with the growth stage;
/// with [stage] only the one for it.
List<double> dosesOf(ProductUse use, ProductUnit unit, {int? stage}) {
  final comparable = [
    for (final d in use.doses)
      if (_isPerTreatment(d))
        if (doseInUnit(d, unit) case final amount?) (from: _doseFromStage(d), amount: amount),
  ];
  final staged = [
    for (final d in comparable)
      if (d.from != null) d,
  ]..sort((a, b) => a.from!.compareTo(b.from!));
  if (stage != null && staged.isNotEmpty) {
    final reached = staged.where((d) => d.from! <= stage).lastOrNull ?? staged.first;
    return [reached.amount];
  }
  return [for (final d in comparable) d.amount];
}

/// Earliest day the next treatment may follow after one on [day], from the minimum
/// interval of [use]; null without one or for an interval in hours.
DateTime? nextAllowed(ProductUse use, DateTime day) {
  final n = use.intervalFrom;
  final unit = use.intervalUnit ?? '';
  if (n == null) return null;
  if (unit.startsWith('Tag')) return DateTime.utc(day.year, day.month, day.day + n);
  if (unit.startsWith('Woche')) return DateTime.utc(day.year, day.month, day.day + 7 * n);
  if (unit.startsWith('Monat')) {
    final last = DateTime.utc(day.year, day.month + n + 1, 0).day;
    return DateTime.utc(day.year, day.month + n, day.day > last ? last : day.day);
  }
  return null;
}

/// A closed season written into a condition: from and to are (month, day).
typedef CalendarRule = ({(int, int) from, (int, int) to, bool conditional});

/// The conditions of use with a fixed period among those of authorised products (BVL
/// data of 01.12.2026). [CalendarRule.conditional] ones apply only on drained land or
/// where a species occurs, which the app does not know.
const calendarRules = <String, CalendarRule>{
  'NG316': (from: (9, 16), to: (12, 31), conditional: false),
  'NG317': (from: (10, 1), to: (3, 31), conditional: false),
  'NG403': (from: (11, 1), to: (3, 15), conditional: true),
  'NW800': (from: (11, 1), to: (3, 15), conditional: true),
  'NT820-1': (from: (3, 1), to: (10, 31), conditional: true),
  'NT820-2': (from: (3, 1), to: (10, 31), conditional: true),
  'NT820-3': (from: (3, 1), to: (10, 31), conditional: true),
  'NT820-4': (from: (3, 1), to: (10, 31), conditional: true),
};

/// Whether [day] (Berlin date) lies in the closed season.
bool isClosed(CalendarRule rule, DateTime day) {
  int number((int, int) d) => d.$1 * 100 + d.$2;
  final d = number((day.month, day.day));
  final from = number(rule.from);
  final to = number(rule.to);
  return from <= to ? d >= from && d <= to : d >= from || d <= to;
}

final _date = RegExp(
  r'\d{1,2}\. ?(Januar|Februar|März|April|Mai|Juni|Juli|August|September|Oktober|November|'
  'Dezember)',
);

/// Whether the text names a date the app does not know how to check.
bool hasUnknownDate(Restriction r) =>
    !calendarRules.containsKey(r.code) && _date.hasMatch(r.text ?? '');

/// The valid applications on this device and how to tell their products.
class SprayHistory {
  SprayHistory(Iterable<SprayApplicationInfo> all, this.products)
    : applications = _valid(all.toList());

  final List<SprayApplicationInfo> applications;
  final Map<String, ProductInfo> products;

  static List<SprayApplicationInfo> _valid(List<SprayApplicationInfo> all) {
    final reversed = reversedApplications(all);
    return [
      for (final a in all)
        if (!a.isReversal && !reversed.contains(a.id) && a.syncState != RowSyncState.rejected) a,
    ];
  }

  /// The registration number decides, also for a renewed authorisation under the same
  /// name (decision of the farm, ADR-111); the entry only where a number is missing.
  bool _isProduct(ApplicationItem item, ProductInfo product) {
    final number = _base(item.registrationNumber ?? products[item.productId]?.registrationNumber);
    final own = _base(product.registrationNumber);
    return number != null && own != null ? number == own : item.productId == product.id;
  }

  /// Applications of [product] on [plot] or the plot it came from, in [crop].
  /// [exceptPlanId] leaves out what was recorded for the plan being checked.
  List<SprayApplicationInfo> of(
    ProductInfo product,
    PlotInfo plot,
    String crop, {
    String? exceptPlanId,
  }) => [
    for (final a in applications)
      if ((exceptPlanId == null || a.planId != exceptPlanId) &&
          a.items.any((i) => _isProduct(i, product)) &&
          a.plots.any(
            (p) =>
                (p.plotId == plot.id || p.plotId == plot.predecessorId) && p.cropEppoCode == crop,
          ))
        a,
  ];
}

/// The digits after the hyphen only tell apart who sells the product.
String? _base(String? registration) {
  final n = (registration ?? '').trim();
  return n.length >= 6 ? n.substring(0, 6) : null;
}

/// Crops that stay for years: the BVL counts their treatments per calendar year.
const _perennial = {'VITVI', 'MEDSA', 'ONBVI', 'NNNFW', 'MISSS', 'SIPPE'};

/// How many of [before] count together with a treatment on [day] towards the highest
/// number: in the calendar year for perennial crops, else in the same crop of
/// [season]. Where it is not clear which of the two holds, the higher number.
int countedTogether(
  List<SprayApplicationInfo> before,
  PlotInfo plot,
  String crop,
  DateTime day,
  int season,
) {
  final date = AppTime.toBerlin(day);
  final sameYear = before.where((a) => AppTime.toBerlin(a.startedAt).year == date.year).length;
  if (plot.kind == PlotKind.vineyard || _perennial.contains(crop)) return sameYear;
  final sameCrop = before.where((a) => _seasonsOf(a, plot, crop).contains(season)).length;
  final annual = switch (cropGroupOf(crop)) {
    null || CropGroup.forage => false,
    _ => true,
  };
  return annual || sameCrop > sameYear ? sameCrop : sameYear;
}

/// Seasons an application in [crop] may belong to; the record keeps only the crop.
Set<int> _seasonsOf(SprayApplicationInfo a, PlotInfo plot, String crop) {
  final date = AppTime.toBerlin(a.startedAt);
  final season = seasonOf(date);
  if (date.month >= 11) return {season};
  final standing = plot.cropIn(season)?.cropEppoCode;
  final next = plot.cropIn(season + 1)?.cropEppoCode;
  return {
    if (standing == null || standing == crop || next != crop) season,
    // The same crop twice, or the standing one not entered: until the summer it can
    // only be the standing one.
    if (next == crop && ((standing != null && standing != crop) || date.month >= 7)) season + 1,
  };
}

/// What the app cannot check for a product; shown, so that no warning does not look
/// like everything being fine.
enum Unchecked {
  /// Own product, or no uses in the data although the authorisation has ended.
  uses,

  /// A plot has no crop for the season.
  crop,

  /// A use is limited to a purpose, and the plot does not say what the crop is for.
  purpose,

  /// The BVL's wording leaves open whether the use covers the purpose.
  purposeUnclear,

  /// The data of the product are from before the server read the purposes.
  purposeData,
  dose,

  /// The stage is not known yet, but the use is limited to some.
  stage,

  /// The BVL gives no highest number.
  count,

  /// This device does not have the farm's applications.
  history,
  interval,
  perInfestation,
  perYear,

  /// A condition with a date the app does not know.
  date,
}

enum UseAspect { dose, stage, count, interval, calendar }

typedef UseCheck = ({List<PlanWarning> warnings, Set<Unchecked> unchecked});

/// Judges the uses that may be meant: all of them no is a violation, only some a
/// question of which use it is.
class _Verdict {
  _Verdict(Iterable<bool?> results) {
    for (final r in results) {
      r == null ? unknown++ : (r ? ok++ : bad++);
    }
  }

  var ok = 0;
  var bad = 0;
  var unknown = 0;

  bool get violated => bad > 0 && ok == 0 && unknown == 0;
  bool get depends => bad > 0 && !violated;
}

/// Checks one product at [dose] against its authorised uses on [plots].
UseCheck checkUses({
  required DateTime day,
  required List<PlotInfo> plots,
  required ProductInfo product,
  required double dose,
  Map<String, int> cropSeasons = const {},
  String? bbchStage,
  Iterable<String> useIds = const [],
  SprayHistory? history,
  String? exceptPlanId,
}) {
  final warnings = <PlanWarning>[];
  final unchecked = <Unchecked>{};
  if (product.kind != ProductKind.ppp) return (warnings: warnings, unchecked: unchecked);
  if (!product.isFromBvl) return (warnings: warnings, unchecked: {Unchecked.uses});
  if (!product.usableOn(day)) warnings.add(NotUsableWarning(product));
  // The BVL lists no uses any more once the authorisation has ended.
  if (product.uses.isEmpty && product.approvalStatus != ApprovalStatus.authorized) {
    return (warnings: warnings, unchecked: {Unchecked.uses});
  }

  final date = AppTime.toBerlin(day);
  final stage = RegExp(r'^\d{2}$').hasMatch(bbchStage ?? '') ? int.parse(bbchStage!) : null;
  final byCrop = <CropUse, List<PlotInfo>>{};
  for (final p in plots) {
    final crop = cropUseOf(p, day, season: cropSeasons[p.id]);
    crop == null ? unchecked.add(Unchecked.crop) : (byCrop[crop] ??= []).add(p);
  }

  final uncovered = <PlotInfo>[];
  final otherPurpose = <PlotInfo>[];
  final limits = <String>{};
  final depends = <UseAspect>{};
  double? maxDose;
  final ranges = <String>{};
  final crowded = <PlotInfo>[];
  int? maxCount;
  var reachedCount = 0;
  final tooSoon = <PlotInfo>[];
  ProductUse? intervalUse;
  final closed = <String, Restriction>{};
  final hints = <String, Restriction>{};

  for (final MapEntry(key: (code: crop, :purpose), value: cropPlots) in byCrop.entries) {
    final uses = fittingUses(product, crop, purpose, useIds);
    if (uses.isEmpty) {
      final others = usesFor(product, crop);
      (others.isEmpty ? uncovered : otherPurpose).addAll(cropPlots);
      limits.addAll([for (final u in others) ...?u.purposes?.map((p) => p.name)]);
      continue;
    }
    // Uses whose purpose is open never make something fine by themselves.
    final sure = [for (final u in uses) purposeFits(u, purpose) ?? false];
    void needsPurpose(List<bool?> results) {
      if ([for (final (i, r) in results.indexed) sure[i] && r != false].contains(true)) return;
      for (final (i, r) in results.indexed) {
        if (sure[i] || r == false) continue;
        unchecked.add(
          uses[i].purposes == null
              ? Unchecked.purposeData
              : purpose == null && purposesOf(crop, '').isNotEmpty
              ? Unchecked.purpose
              : Unchecked.purposeUnclear,
        );
      }
    }

    final maxDoses = [
      for (final u in uses)
        dosesOf(
          u,
          product.unit,
          stage: stage,
        ).fold<double?>(null, (max, d) => max == null || d > max ? d : max),
    ];
    final doseResults = [for (final max in maxDoses) max == null ? null : dose <= max + 1e-9];
    needsPurpose(doseResults);
    final doses = _Verdict(doseResults);
    if (doses.unknown > 0) unchecked.add(Unchecked.dose);
    if (doses.depends) depends.add(UseAspect.dose);
    if (doses.violated) {
      final max = maxDoses.nonNulls.reduce((a, b) => a > b ? a : b);
      if (maxDose == null || max < maxDose) maxDose = max;
    }

    if (stage == null) {
      if (uses.any((u) => u.bbchFrom != null || u.bbchTo != null)) unchecked.add(Unchecked.stage);
    } else {
      final stageResults = [for (final u in uses) bbchAllows(u, stage)];
      needsPurpose(stageResults);
      final stages = _Verdict(stageResults);
      if (stages.depends) depends.add(UseAspect.stage);
      if (stages.violated) {
        ranges.addAll([for (final u in uses) '${u.bbchFrom ?? ''}–${u.bbchTo ?? ''}']);
      }
    }

    if (uses.any((u) => u.applicationsMax == null)) unchecked.add(Unchecked.count);
    if (uses.any((u) => u.applicationsPerInfestation != null)) {
      unchecked.add(Unchecked.perInfestation);
    }
    if (uses.any((u) => u.maxPerYear != null)) unchecked.add(Unchecked.perYear);
    if (uses.any((u) => u.intervalFrom != null && nextAllowed(u, date) == null)) {
      unchecked.add(Unchecked.interval);
    }
    final countable = uses.any((u) => u.applicationsMax != null || u.intervalFrom != null);
    if (history == null) {
      if (countable) unchecked.add(Unchecked.history);
    } else if (countable) {
      for (final plot in cropPlots) {
        final before = history.of(product, plot, crop, exceptPlanId: exceptPlanId);
        final season =
            cropInfoOf(plot, day, season: cropSeasons[plot.id])?.season ?? seasonOf(date);
        final count = 1 + countedTogether(before, plot, crop, day, season);
        final countResults = [
          for (final u in uses) u.applicationsMax == null ? null : count <= u.applicationsMax!,
        ];
        needsPurpose(countResults);
        final counts = _Verdict(countResults);
        if (counts.depends) depends.add(UseAspect.count);
        if (counts.violated) {
          crowded.add(plot);
          final max = uses.map((u) => u.applicationsMax!).reduce((a, b) => a > b ? a : b);
          if (maxCount == null || max < maxCount) maxCount = max;
          if (count > reachedCount) reachedCount = count;
        }
        final days = [for (final a in before) AppTime.toBerlin(a.startedAt)];
        final intervalResults = [
          for (final u in uses)
            u.intervalFrom != null && nextAllowed(u, date) == null
                ? null
                : days.every((other) => _farEnough(u, date, other)),
        ];
        needsPurpose(intervalResults);
        final intervals = _Verdict(intervalResults);
        if (intervals.depends) depends.add(UseAspect.interval);
        if (intervals.violated) {
          tooSoon.add(plot);
          intervalUse ??= uses.reduce(
            (a, b) => nextAllowed(a, date)!.isAfter(nextAllowed(b, date)!) ? b : a,
          );
        }
      }
    }

    final codes = <String, Restriction>{
      for (final u in uses)
        for (final r in u.restrictions) r.code: r,
      for (final r in product.restrictions) r.code: r,
    };
    for (final r in codes.values) {
      final rule = calendarRules[r.code];
      if (rule == null) {
        if (hasUnknownDate(r)) unchecked.add(Unchecked.date);
        continue;
      }
      if (!isClosed(rule, date)) continue;
      if (rule.conditional) {
        hints[r.code] = r;
      } else if (product.restrictions.any((p) => p.code == r.code) ||
          uses.every((u) => u.restrictions.any((x) => x.code == r.code))) {
        closed[r.code] = r;
      } else {
        depends.add(UseAspect.calendar);
      }
    }
  }

  if (uncovered.isNotEmpty) warnings.add(NoUseForCropWarning(product, plots: uncovered));
  if (otherPurpose.isNotEmpty) {
    warnings.add(NoUseForPurposeWarning(product, plots: otherPurpose, limits: limits.toList()));
  }
  if (maxDose != null) warnings.add(DoseTooHighWarning(product, dose: dose, maxDose: maxDose));
  if (ranges.isNotEmpty) {
    warnings.add(BbchOutsideWarning(product, stage: bbchStage!, ranges: ranges.toList()));
  }
  if (maxCount != null) {
    warnings.add(
      TooManyApplicationsWarning(product, plots: crowded, count: reachedCount, max: maxCount),
    );
  }
  if (intervalUse != null) {
    warnings.add(IntervalWarning(product, plots: tooSoon, use: intervalUse));
  }
  for (final r in closed.values) {
    warnings.add(ClosedSeasonWarning(product, r));
  }
  if (depends.isNotEmpty) warnings.add(UseDependsWarning(product, aspects: depends));
  for (final r in hints.values) {
    warnings.add(ConditionalSeasonHint(product, r));
  }
  return (warnings: warnings, unchecked: unchecked);
}

/// Whether the treatments on [a] and [b] keep the minimum interval of [use].
bool _farEnough(ProductUse use, DateTime a, DateTime b) {
  final (first, second) = a.isBefore(b) ? (a, b) : (b, a);
  final next = nextAllowed(use, first);
  return next == null || !DateTime.utc(second.year, second.month, second.day).isBefore(next);
}
