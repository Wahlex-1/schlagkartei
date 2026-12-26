import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/l10n/gen/app_localizations_de.dart';
import 'package:schlagkartei/plots/crop_purpose.dart';
import 'package:schlagkartei/plots/plot.dart';
import 'package:schlagkartei/products/product.dart';
import 'package:schlagkartei/spray/plan_checks.dart';
import 'package:schlagkartei/spray/spray_application.dart';
import 'package:schlagkartei/spray/treatment_choice.dart';
import 'package:schlagkartei/spray/use_rules.dart';
import 'package:schlagkartei/ui/plots/purpose_texts.dart';

ProductUse _use(
  List<String>? purposes, {
  String id = 'u',
  String crop = 'ZEAMX',
  double dose = 1,
}) => ProductUse(
  id: id,
  crops: const [],
  pests: const [],
  doses: [UseDose(amount: dose, unit: 'l/ha')],
  waitingPeriods: const [],
  restrictions: const [],
  farmCrops: [crop],
  purposes: purposes == null ? null : [for (final p in purposes) (code: p, name: 'Text $p')],
  applicationsMax: 1,
);

ProductInfo _product(List<ProductUse> uses) => ProductInfo(
  id: 'p',
  kind: ProductKind.ppp,
  name: 'Mittel',
  unit: ProductUnit.l,
  isFromBvl: true,
  registrationNumber: '024613-00',
  version: 1,
  active: true,
  approvalStatus: ApprovalStatus.authorized,
  authorizedUntil: DateTime.utc(2030),
  uses: uses,
);

PlotInfo _plot(String id, {String? crop, String code = 'ZEAMX', String? purpose}) => PlotInfo(
  id: id,
  name: id,
  kind: crop == null ? PlotKind.vineyard : PlotKind.arable,
  polygons: const [],
  areaM2Calc: 10000,
  status: PlotStatus.active,
  validFrom: DateTime.utc(2020),
  needsReview: false,
  version: 1,
  crops: [
    if (crop != null)
      PlotCropInfo(
        id: 'c$id',
        season: 2027,
        cropEppoCode: code,
        cropName: crop,
        purpose: purpose,
        version: 1,
      ),
  ],
);

final _day = DateTime.utc(2027, 5, 20);
final _grain = _plot('Korn', crop: 'Körnermais');
final _silage = _plot('Silo', crop: 'Silomais');
final _open = _plot('Offen', crop: 'Mais');
const _purposeFlags = {Unchecked.purpose, Unchecked.purposeUnclear, Unchecked.purposeData};

UseCheck _check(
  List<ProductUse> uses,
  List<PlotInfo> plots, {
  double dose = 1,
  List<String> useIds = const [],
}) => checkUses(
  day: _day,
  plots: plots,
  product: _product(uses),
  dose: dose,
  bbchStage: '15',
  useIds: useIds,
  history: SprayHistory(const [], const {}),
);

void main() {
  test('keys and names are those of the server', () {
    final source = File('../backend/app/plots/purposes.py').readAsStringSync();
    String part(String name) => source.split('$name = {')[1].split('\n}')[0];
    final l10n = AppLocalizationsDe();
    final names = RegExp(r'\("(\w+)", "([^"]+)"\): "(\w+)"').allMatches(part('_BY_NAME')).toList();
    expect(names, isNotEmpty);
    for (final m in names) {
      expect(purposeOfName(m[1]!, m[2]!), m[3], reason: m[2]);
    }
    final labels = RegExp(r'"(\w+)": "').allMatches(part('LABELS')).map((m) => m[1]!).toSet();
    for (final key in labels) {
      expect(purposeText(l10n, 'XXXXX', key), isNot(key));
    }
    for (final code in ['ZEAMX', 'SOLTU', 'TRZAW', 'LIUUT', 'LOLPE', 'SORSS', 'HORVS']) {
      expect(labels, containsAll(purposesOf(code, '')));
    }
  });

  test('what the name says is known, and its counterpart is not offered', () {
    expect(_grain.crops.single.grownFor, 'grain');
    expect(_open.crops.single.grownFor, isNull);
    expect(_plot('x', crop: 'Körnermais', purpose: 'ccm').crops.single.grownFor, 'ccm');
    expect(purposesOf('ZEAMX', 'Körnermais'), isNot(contains('silage')));
    expect(purposesOf('ZEAMX', 'Körnermais').first, 'grain');
    expect(purposesOf('ZEAMX', 'Mais'), containsAll(['grain', 'silage', 'ccm', 'biofuel']));
    expect(purposesOf('TRZAW', 'Winterweichweizen'), contains('quality_e'));
    expect(purposesOf('BEAVA', 'Zuckerrübe'), isEmpty);
  });

  group('a use fits the purpose', () {
    bool? fits(List<String>? codes, String? purpose) => purposeFits(_use(codes), purpose);

    test('no limit fits, data without the purposes are not known', () {
      expect(fits([], null), isTrue);
      expect(fits(null, 'grain'), isNull);
    });

    test('several purposes are alternatives', () {
      const maize = ['KO002', 'KO003', 'KO005', 'NPBKP'];
      expect([
        for (final p in ['grain', 'silage', 'feed', 'biofuel']) fits(maize, p),
      ], everyElement(isTrue));
      expect(fits(['KO002'], 'silage'), isFalse);
      expect(fits(['KO003'], 'grain'), isFalse);
      expect(fits(['NPSKA', 'NPPKA'], 'starch'), isFalse);
      expect(fits(['NPPKA', 'NPSKA', 'NPTKA'], 'processing'), isNull);
    });

    test('an unknown purpose or an open wording never fits', () {
      expect(fits(['KO002', 'KO003'], null), isNull);
      expect(fits(['NNESX'], null), isNull);
      expect(fits(['KO001'], 'grain'), isTrue);
      expect(fits(['KO001'], 'silage'), isNull);
      expect(fits(['KO005'], 'silage'), isNull);
      expect(fits(['ZZZZZ'], 'grain'), isNull);
      // For oil, but not for food: the app does not know the latter.
      expect(fits(['NPLOX', 'NPNNX'], 'oil'), isNull);
      // For seed, and for fibre flax: either, or both at once?
      expect(fits(['NESXX', 'NPLFX'], 'fibre'), isNull);
    });

    test('exclusions exclude and nothing more', () {
      expect(fits(['NNESX'], 'seed'), isFalse);
      expect(fits(['NNESX'], 'silage'), isTrue);
      expect(fits(['NNESB'], 'brewing'), isFalse);
      expect(fits(['NNESB'], 'quality_ab'), isTrue);
      expect(fits(['NPAPK'], 'seed'), isFalse);
      // Together with a purpose it still holds.
      expect(fits(['KO002', 'NNESX'], 'seed'), isFalse);
      expect(fits(['NESZS'], 'grain'), isFalse);
      expect(fits(['NESZS'], 'seed'), isTrue);
    });

    test('vineyards count as wine grapes', () {
      final use = cropUseOf(_plot('Reben'), _day);
      expect(use, (code: 'VITVI', purpose: 'wine'));
      expect(fits(['NPAWK'], use!.purpose), isTrue);
      expect(fits(['KO0160'], use.purpose), isTrue);
      expect(fits(['NPAWT'], use.purpose), isFalse);
      expect(fits(['NEPEX'], use.purpose), isFalse);
      expect(fits(['KO0055'], use.purpose), isNull);
    });
  });

  group('checks', () {
    test('a use for another purpose is none for the plot', () {
      final result = _check(
        [
          _use(['KO003']),
        ],
        [_grain, _silage],
      );
      final warning = result.warnings.single as NoUseForPurposeWarning;
      expect(warning.plots, [_grain]);
      expect(warning.limits, ['Text KO003']);
      expect(result.unchecked.intersection(_purposeFlags), isEmpty);
    });

    test('the dose is that of the uses for the purpose', () {
      final uses = [
        _use(['KO002'], id: 'g', dose: 1),
        _use(['KO003'], id: 's', dose: 2),
      ];
      expect(_check(uses, [_silage], dose: 2).warnings, isEmpty);
      expect(_check(uses, [_grain], dose: 2).warnings.single, isA<DoseTooHighWarning>());
      // Chosen for silage maize it does not make the dose fine for grain maize.
      expect(
        _check(uses, [_grain], dose: 2, useIds: ['s']).warnings.single,
        isA<DoseTooHighWarning>(),
      );
    });

    test('an unknown purpose is said, not taken for fine', () {
      Set<Unchecked> flags(List<ProductUse> uses, PlotInfo plot, {double dose = 1}) =>
          _check(uses, [plot], dose: dose).unchecked.intersection(_purposeFlags);
      expect(
        flags([
          _use(['KO003']),
        ], _open),
        {Unchecked.purpose},
      );
      expect(
        flags([
          _use(['KO005']),
        ], _silage),
        {Unchecked.purposeUnclear},
      );
      expect(flags([_use(null)], _silage), {Unchecked.purposeData});
      // A use without limit covers it already.
      expect(
        flags([
          _use(['KO003']),
          _use([], id: 'free'),
        ], _open),
        isEmpty,
      );
      // Not with this dose, which only the limited use allows.
      expect(
        flags(
          [
            _use(['KO003'], dose: 2),
            _use([], id: 'free'),
          ],
          _open,
          dose: 2,
        ),
        {Unchecked.purpose},
      );
      // Too much for every use, whatever the maize is for.
      expect(
        _check(
          [
            _use(['KO003']),
          ],
          [_open],
          dose: 3,
        ).warnings.single,
        isA<DoseTooHighWarning>(),
      );
    });

    test('products are offered by purpose', () {
      final silageOnly = _product([
        _use(['KO003']),
      ]);
      ProductFit fit(ProductInfo p, List<PlotInfo> plots) =>
          productFit(p, TreatmentChoice.of(plots, _day).uses, {'ZEAMX'});
      expect(fit(silageOnly, [_silage]), ProductFit.all);
      expect(fit(silageOnly, [_grain]), ProductFit.none);
      expect(fit(silageOnly, [_grain, _silage]), ProductFit.some);
      expect(fit(silageOnly, [_open]), ProductFit.unknown);
      expect(fit(_product([_use(null)]), [_grain]), ProductFit.unknown);
    });
  });

  test('crops are chosen by purpose, unknown ones stay in sight', () {
    final ware = _plot('w', code: 'SOLTU', crop: 'Kartoffel', purpose: 'ware');
    final starch = _plot('s', code: 'SOLTU', crop: 'Kartoffel', purpose: 'starch');
    final open = _plot('o', code: 'SOLTU', crop: 'Kartoffel');
    final grown = cropsGrown([ware, starch, open], 2027);
    expect(grown.map((c) => c.purpose), unorderedEquals(['ware', 'starch', null]));
    final choice = TreatmentChoice(
      branch: PlotKind.arable,
      season: 2027,
      crops: {grown.firstWhere((c) => c.purpose == 'ware')},
    );
    expect(
      [
        for (final p in [ware, starch, open]) choice.fits(p, _day),
      ],
      [true, false, true],
    );
  });

  test('a record keeps the purpose, its reversal too; without one nothing is sent', () {
    const bookings = ApplicationBookings(userId: 'u');
    final record = bookings.create(
      applicatorUserId: 'u',
      startedAt: _day,
      bbchStage: '15',
      plots: [(plotId: 'a', areaM2: 100, crop: 'ZEAMX'), (plotId: 'b', areaM2: 100, crop: 'VITVI')],
      cropPurposes: {'a': 'grain'},
      items: [(productId: 'p', dosePerHa: 1, total: 1)],
    );
    for (final a in [
      record.application,
      bookings.reversal(record.application, record.stock).application,
    ]) {
      final [field, vines] = (a.toPayload()['plots']! as List).cast<Map<String, Object?>>();
      expect(field['crop_purpose'], 'grain');
      expect(vines.containsKey('crop_purpose'), isFalse);
      expect(ApplicationPlot.fromJson(field).cropPurpose, 'grain');
    }
    final l10n = AppLocalizationsDe();
    expect(recordedCropText(l10n, record.application.plots.first), 'Mais, Körnermais (ZEAMX)');
    expect(recordedCropText(l10n, record.application.plots.last), 'VITVI');
  });
}
