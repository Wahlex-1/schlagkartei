import '../core/season.dart';
import '../core/time.dart';
import '../plots/crop_catalog.dart';
import '../plots/crop_purpose.dart';
import '../plots/plot.dart';
import '../products/product.dart';
import 'plan_checks.dart';

/// A crop as grown, with what it is grown for.
CropKey cropKey(PlotCropInfo c) => (code: c.cropEppoCode, name: c.cropName, purpose: c.grownFor);

/// What a treatment is for: vineyard or arable land, there a harvest year and crops
/// (ADR-111). Only narrows down what is offered; nothing already entered goes away.
class TreatmentChoice {
  const TreatmentChoice({this.branch, this.season, this.crops = const {}});

  /// The choice that fits what [plots] of a plan or form already hold.
  factory TreatmentChoice.of(
    Iterable<PlotInfo> plots,
    DateTime day, {
    PlotKind? onlyKind,
    Map<String, int> cropSeasons = const {},
  }) {
    final kinds = {for (final p in plots) p.kind};
    final branch = kinds.length == 1 ? kinds.single : (kinds.isEmpty ? onlyKind : null);
    if (branch != PlotKind.arable) return TreatmentChoice(branch: branch);
    final infos = [for (final p in plots) ?cropInfoOf(p, day, season: cropSeasons[p.id])];
    final seasons = {for (final c in infos) c.season};
    return TreatmentChoice(
      branch: branch,
      season: seasons.length == 1 ? seasons.single : null,
      crops: {for (final c in infos) cropKey(c)},
    );
  }

  /// Null shows everything.
  final PlotKind? branch;

  /// Harvest year of the arable crop; null for the one [cropOf] takes by itself.
  final int? season;

  /// Empty for all crops.
  final Set<CropKey> crops;

  bool get isArable => branch == PlotKind.arable;

  /// EPPO codes to look for authorised uses; empty while nothing is chosen.
  Set<String> get codes => switch (branch) {
    PlotKind.vineyard => const {'VITVI'},
    PlotKind.arable => {for (final c in crops) c.code},
    null => const {},
  };

  /// [codes] with what the crops are grown for.
  Set<CropUse> get uses => switch (branch) {
    PlotKind.vineyard => const {(code: 'VITVI', purpose: CropPurpose.wine)},
    PlotKind.arable => {for (final c in crops) (code: c.code, purpose: c.purpose)},
    null => const {},
  };

  bool _has(PlotCropInfo crop) => crops.any((c) {
    if (c.code != crop.cropEppoCode) return false;
    // Without a purpose on one side nothing is left out unseen.
    final grownFor = crop.grownFor;
    if (c.purpose != null && grownFor != null && c.purpose != grownFor) return false;
    final names = {
      for (final a in arableCrops)
        if (a.code == c.code) a.name,
    };
    // A name of the farm's own could be any of the crops with this code.
    return names.length < 2 || !names.contains(crop.cropName) || c.name == crop.cropName;
  });

  /// Whether [plot] is offered for a treatment on [day]; [own] is the season chosen for
  /// this plot, which counts while the choice names none.
  bool fits(PlotInfo plot, DateTime day, {int? own}) {
    if (branch == null) return true;
    if (plot.kind != branch) return false;
    if (!isArable || (crops.isEmpty && season == null)) return true;
    final info = cropInfoOf(plot, day, season: season ?? own);
    // Without crop: not left out unseen, the form says so.
    if (info == null || (season != null && info.season != season)) return false;
    return crops.isEmpty || _has(info);
  }
}

/// Harvest years a treatment on [day] may be for: the running one and, before
/// November, the next where a plot has a crop for it.
List<int> treatmentSeasons(Iterable<PlotInfo> plots, DateTime day) {
  final date = AppTime.toBerlin(day);
  final season = seasonOf(date);
  return [
    season,
    if (date.month < 11 && plots.any((p) => p.cropIn(season + 1) != null)) season + 1,
  ];
}

/// The crops [plots] have in [season], in the order of the crop list.
List<CropKey> cropsGrown(Iterable<PlotInfo> plots, int season) {
  int position(CropKey k) {
    final i = arableCrops.indexWhere((c) => c.code == k.code && c.name == k.name);
    final j = i >= 0 ? i : arableCrops.indexWhere((c) => c.code == k.code);
    return j < 0 ? arableCrops.length : j;
  }

  return {
    for (final p in plots)
      if (p.kind == PlotKind.arable)
        if (p.cropIn(season) case final c?) cropKey(c),
  }.toList()..sort((a, b) {
    final byList = position(a).compareTo(position(b));
    return byList != 0 ? byList : a.name.compareTo(b.name);
  });
}

/// Arable plots without a crop for [season].
List<PlotInfo> withoutCrop(Iterable<PlotInfo> plots, int season) => [
  for (final p in plots)
    if (p.kind == PlotKind.arable && p.cropIn(season) == null) p,
];

/// How a product fits the chosen crops.
enum ProductFit {
  /// Authorised for every chosen crop, or nothing is chosen.
  all,
  some,
  none,

  /// Cannot be told: own product, no uses in the data, a crop the farm does not grow
  /// and the device has no uses for, or an open purpose (ADR-113).
  unknown,
}

/// [grown] are the EPPO codes the server keeps the uses for.
ProductFit productFit(ProductInfo product, Set<CropUse> crops, Set<String> grown) {
  if (crops.isEmpty || product.kind != ProductKind.ppp) return ProductFit.all;
  if (!product.isFromBvl ||
      (product.uses.isEmpty && product.approvalStatus != ApprovalStatus.authorized)) {
    return ProductFit.unknown;
  }
  bool? covers(CropUse crop) {
    final fits = [
      for (final u in product.uses)
        if (u.farmCrops.contains(crop.code)) purposeFits(u, crop.purpose),
    ];
    if (fits.contains(true)) return true;
    if (fits.contains(null) || (fits.isEmpty && !grown.contains(crop.code))) return null;
    return false;
  }

  final results = {for (final c in crops) covers(c)};
  if (results.contains(null)) return ProductFit.unknown;
  if (!results.contains(false)) return ProductFit.all;
  return results.contains(true) ? ProductFit.some : ProductFit.none;
}

/// EPPO codes the server keeps authorised uses for: vine and the crops of the plots
/// from the current season on.
Set<String> grownCodes(Iterable<PlotInfo> plots, DateTime today) {
  final season = seasonOf(AppTime.toBerlin(today));
  return {
    'VITVI',
    for (final p in plots)
      if (p.kind == PlotKind.vineyard)
        ?p.cropEppoCode
      else
        for (final c in p.crops)
          if (c.season >= season) c.cropEppoCode,
  };
}
