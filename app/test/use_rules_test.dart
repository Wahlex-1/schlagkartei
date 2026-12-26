import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/plots/plot.dart';
import 'package:schlagkartei/products/product.dart';
import 'package:schlagkartei/spray/plan_checks.dart';
import 'package:schlagkartei/spray/spray_application.dart';
import 'package:schlagkartei/spray/treatment_choice.dart';
import 'package:schlagkartei/spray/use_rules.dart';

PlotCropInfo _crop(int season, String code, String name, [String? purpose]) => PlotCropInfo(
  purpose: purpose,
  id: '$season$code',
  season: season,
  cropEppoCode: code,
  cropName: name,
  version: 1,
);

PlotInfo _field(String id, [List<PlotCropInfo> crops = const [], String? predecessor]) => PlotInfo(
  id: id,
  name: 'Acker $id',
  kind: PlotKind.arable,
  polygons: const [],
  areaM2Calc: 10000,
  status: PlotStatus.active,
  validFrom: DateTime.utc(2020),
  needsReview: false,
  version: 1,
  predecessorId: predecessor,
  crops: crops,
);

final _vineyard = PlotInfo(
  id: 'v',
  name: 'Kirchberg',
  kind: PlotKind.vineyard,
  polygons: const [],
  areaM2Calc: 10000,
  status: PlotStatus.active,
  validFrom: DateTime.utc(2020),
  needsReview: false,
  version: 1,
);

ProductUse _use(
  String id, {
  List<String> crops = const ['TRZAW'],
  List<UseDose> doses = const [UseDose(amount: 1, unit: 'l/ha')],
  String? from,
  String? to,
  int? max,
  int? interval,
  String unit = 'Tag(e)',
  List<Restriction> restrictions = const [],
  List<String>? purposes = const [],
}) => ProductUse(
  id: id,
  purposes: purposes == null ? null : [for (final p in purposes) (code: p, name: 'Zweck $p')],
  crops: const [],
  pests: [(id, false)],
  doses: doses,
  waitingPeriods: const [],
  restrictions: restrictions,
  farmCrops: crops,
  bbchFrom: from,
  bbchTo: to,
  applicationsMax: max,
  intervalFrom: interval,
  intervalUnit: interval == null ? null : unit,
);

ProductInfo _product(
  List<ProductUse> uses, {
  String id = 'p',
  String name = 'Mittel',
  String number = '024613-00',
  ApprovalStatus status = ApprovalStatus.authorized,
  bool bvl = true,
}) => ProductInfo(
  id: id,
  kind: ProductKind.ppp,
  name: name,
  unit: ProductUnit.l,
  isFromBvl: bvl,
  registrationNumber: number,
  version: 1,
  active: true,
  approvalStatus: status,
  authorizedUntil: DateTime.utc(2030),
  useBy: DateTime.utc(2030),
  uses: uses,
);

SprayApplicationInfo _applied(
  String id,
  DateTime at, {
  String plot = 'a',
  String crop = 'TRZAW',
  String product = 'p',
  String? planId,
  String? corrects,
}) => SprayApplicationInfo(
  id: id,
  planId: planId,
  applicatorUserId: 'u',
  startedAt: at,
  bbchStage: '31',
  createdBy: 'u',
  isReversal: corrects != null,
  correctsId: corrects,
  plots: [ApplicationPlot(id: id, plotId: plot, treatedAreaM2: 1, cropEppoCode: crop)],
  items: [ApplicationItem(id: id, productId: product, dosePerHa: 1, totalQuantity: 1)],
);

final _wheat = _field('a', [_crop(2027, 'TRZAW', 'Winterweichweizen')]);
final _day = DateTime.utc(2027, 4, 20);

UseCheck _check(
  ProductInfo product, {
  List<PlotInfo>? plots,
  DateTime? day,
  double dose = 1,
  String? stage,
  List<String> useIds = const [],
  List<SprayApplicationInfo>? history = const [],
  List<ProductInfo> products = const [],
  String? plan,
  Map<String, int> seasons = const {},
}) => checkUses(
  day: day ?? _day,
  plots: plots ?? [_wheat],
  product: product,
  dose: dose,
  bbchStage: stage,
  useIds: useIds,
  cropSeasons: seasons,
  exceptPlanId: plan,
  history: history == null
      ? null
      : SprayHistory(history, {
          for (final p in [product, ...products]) p.id: p,
        }),
);

void main() {
  group('BBCH', () {
    test('principal stages and ranges over winter', () {
      expect(bbchAllows(_use('u', from: '0', to: '7'), 79), isTrue);
      expect(bbchAllows(_use('u', from: '0', to: '7'), 80), isFalse);
      final winter = _use('u', from: '91', to: '53');
      expect(
        [
          for (final s in [95, 0, 53, 65]) bbchAllows(winter, s),
        ],
        [true, true, true, false],
      );
      expect(bbchAllows(_use('u', from: '13'), 12), isFalse);
      expect(bbchAllows(_use('u'), 12), isTrue);
    });

    test('is judged per crop, not over all crops together', () {
      final beet = _field('b', [_crop(2027, 'BEAVA', 'Zuckerrübe')]);
      final product = _product([
        _use('w', from: '13', to: '29'),
        _use('b', crops: ['BEAVA'], from: '31', to: '39'),
      ]);
      final w = _check(product, plots: [_wheat, beet], stage: '31').warnings;
      expect((w.single as BbchOutsideWarning).ranges, ['13–29']);
    });

    test('a range without a stage is not checked, and says so', () {
      final product = _product([_use('u', from: '13', to: '29')]);
      expect(_check(product).unchecked, contains(Unchecked.stage));
      expect(_check(product, stage: '25').unchecked, isNot(contains(Unchecked.stage)));
    });
  });

  group('several uses', () {
    final product = _product([
      _use('Mehltau', from: '13', to: '29', max: 1),
      _use('Rost', from: '31', to: '69', max: 2),
    ]);

    test('only some fitting asks for the use instead of a blended rule', () {
      final w = _check(product, stage: '31').warnings.single as UseDependsWarning;
      expect(w.aspects, {UseAspect.stage});
      expect(_check(product, stage: '31', useIds: ['Rost']).warnings, isEmpty);
      expect(
        _check(product, stage: '31', useIds: ['Mehltau']).warnings.single,
        isA<BbchOutsideWarning>(),
      );
      // Outside both it needs no choice.
      expect(_check(product, stage: '85').warnings.single, isA<BbchOutsideWarning>());
    });

    test('a choice for another crop does not count', () {
      expect(usesFor(product, 'TRZAW', ['x']), hasLength(2));
      expect(usesFor(product, 'BEAVA', ['Rost']), isEmpty);
    });
  });

  group('dose', () {
    final vine = _use(
      'Oidium',
      crops: ['VITVI'],
      doses: const [
        UseDose(condition: 'Basisaufwand:', amount: 0.4, unit: 'l/ha'),
        UseDose(condition: 'ES 61:', amount: 0.8, unit: 'l/ha'),
        UseDose(condition: 'ES 71:', amount: 1.2, unit: 'l/ha'),
        UseDose(condition: 'ES 75:', amount: 1.6, unit: 'l/ha'),
        UseDose(
          condition: 'max. Aufwandmenge für die Kultur bzw. das Kalenderjahr:',
          amount: 9,
          unit: 'l/ha',
        ),
        UseDose(
          condition: 'max. laubwandflächenbezogene Aufwandmenge:',
          amount: 1,
          unit: 'l/10.000 m² Laubwandfläche',
        ),
      ],
    );

    test('in the vine follows the stage; yearly and leaf wall amounts are left out', () {
      expect(dosesOf(vine, ProductUnit.l), [0.4, 0.8, 1.2, 1.6]);
      expect(dosesOf(vine, ProductUnit.l, stage: 55), [0.4]);
      expect(dosesOf(vine, ProductUnit.l, stage: 61), [0.8]);
      expect(dosesOf(vine, ProductUnit.l, stage: 81), [1.6]);
      final w = _check(_product([vine]), plots: [_vineyard], dose: 1.6, stage: '65').warnings;
      expect((w.single as DoseTooHighWarning).maxDose, 0.8);
    });

    test('in another unit is not checked', () {
      final product = _product([
        _use('u', doses: const [UseDose(amount: 0.1, unit: '%')]),
      ]);
      final check = _check(product, dose: 99);
      expect(check.warnings, isEmpty);
      expect(check.unchecked, contains(Unchecked.dose));
    });
  });

  group('number of applications', () {
    final product = _product([_use('u', max: 1)]);

    test('this one counts, reversed ones do not', () {
      final first = _applied('1', DateTime.utc(2027, 3, 10));
      final w = _check(product, history: [first]).warnings.single as TooManyApplicationsWarning;
      expect((w.count, w.max), (2, 1));
      expect(w.plots, [_wheat]);
      final reversal = _applied('2', DateTime.utc(2027, 3, 10), corrects: '1');
      expect(_check(product, history: [first, reversal]).warnings, isEmpty);
    });

    test('a plan does not count what was recorded for it', () {
      final own = [_applied('1', _day, planId: 'plan')];
      expect(_check(product, history: own, plan: 'plan').warnings, isEmpty);
      expect(_check(product, history: own).warnings, hasLength(1));
    });

    test('the registration number decides, and the previous plot counts', () {
      List<PlanWarning> after(ProductInfo other, {PlotInfo? plot, String on = 'a'}) => _check(
        product,
        plots: [plot ?? _wheat],
        products: [other],
        history: [_applied('1', DateTime.utc(2027, 3, 1), product: other.id, plot: on)],
      ).warnings;
      expect(after(_product([], id: 'q', name: 'Anders', number: '024613-60')), hasLength(1));
      expect(after(_product([], id: 'q', name: 'MITTEL', number: '034613-00')), isEmpty);
      expect(after(_product([], id: 'q', name: 'Anders', number: '034613-00')), isEmpty);
      // The entry got the number of a renewed authorisation since.
      expect(after(_product([], number: '034613-00')), isEmpty);
      expect(after(product, plot: _field('n', _wheat.crops, 'a')), hasLength(1));
      expect(after(product, on: 'other'), isEmpty);
    });

    test('annual crops count per crop, also over the turn of the year', () {
      final autumn = _applied('1', DateTime.utc(2026, 10, 12));
      expect(_check(product, history: [autumn]).warnings, hasLength(1));
      final lastYear = _applied('1', DateTime.utc(2026, 4, 12));
      final twice = _field('a', [
        _crop(2026, 'TRZAW', 'Winterweichweizen'),
        _crop(2027, 'TRZAW', 'Winterweichweizen'),
      ]);
      expect(_check(product, plots: [twice], history: [lastYear]).warnings, isEmpty);
      // In autumn the record does not say which of the two it was.
      expect(_check(product, plots: [twice], history: [autumn]).warnings, hasLength(1));
    });

    test('spring belongs to the standing crop, also where that is not entered', () {
      final onlyNext = _field('a', [_crop(2027, 'TRZAW', 'Winterweichweizen')]);
      List<PlanWarning> after(DateTime at) =>
          _check(product, plots: [onlyNext], history: [_applied('1', at)]).warnings;
      expect(after(DateTime.utc(2026, 5, 4)), isEmpty);
      expect(after(DateTime.utc(2026, 10, 12)), hasLength(1));
    });

    test('the vine counts per calendar year', () {
      final vine = _product([
        _use('u', crops: ['VITVI'], max: 1),
      ]);
      List<PlanWarning> after(DateTime at) => _check(
        vine,
        plots: [_vineyard],
        day: DateTime.utc(2026, 11, 20),
        history: [_applied('1', at, plot: 'v', crop: 'VITVI')],
      ).warnings;
      expect(after(DateTime.utc(2026, 5, 20)), hasLength(1));
      expect(after(DateTime.utc(2025, 11, 20)), isEmpty);
    });

    test('without records or a highest number it is not checked', () {
      expect(_check(product, history: null).unchecked, contains(Unchecked.history));
      expect(_check(_product([_use('u')])).unchecked, contains(Unchecked.count));
    });
  });

  group('interval', () {
    test('holds to earlier and later applications', () {
      final product = _product([_use('u', max: 5, interval: 14)]);
      List<PlanWarning> at(DateTime other) =>
          _check(product, history: [_applied('1', other)]).warnings;
      expect(at(DateTime.utc(2027, 4, 7)).single, isA<IntervalWarning>());
      expect(at(DateTime.utc(2027, 4, 6)), isEmpty);
      expect(at(DateTime.utc(2027, 5, 3)).single, isA<IntervalWarning>());
      expect(at(DateTime.utc(2027, 5, 4)), isEmpty);
    });

    test('weeks and months count, hours are not checked', () {
      final day = DateTime.utc(2027, 1, 31);
      expect(nextAllowed(_use('u', interval: 2, unit: 'Woche(n)'), day), DateTime.utc(2027, 2, 14));
      expect(nextAllowed(_use('u', interval: 1, unit: 'Monat(e)'), day), DateTime.utc(2027, 2, 28));
      final hours = _product([_use('u', max: 9, interval: 6, unit: 'Stunde(n)')]);
      final check = _check(hours, history: [_applied('1', _day)]);
      expect(check.warnings, isEmpty);
      expect(check.unchecked, contains(Unchecked.interval));
    });
  });

  group('fixed periods', () {
    ProductInfo with_(String code, [String text = 'Text']) => _product([
      _use(
        'u',
        restrictions: [Restriction(code: code, text: text, condition: true)],
      ),
    ]);

    test('NG316 and NG317 warn inside their period only', () {
      final october = _field('a', [_crop(2026, 'TRZAW', 'Winterweichweizen')]);
      bool closed(String code, int month, int day) => _check(
        with_(code),
        plots: [october],
        day: DateTime.utc(2026, month, day),
      ).warnings.any((w) => w is ClosedSeasonWarning);
      expect(closed('NG316', 9, 15), isFalse);
      expect(closed('NG316', 9, 16), isTrue);
      expect(closed('NG317', 9, 30), isFalse);
      expect(closed('NG317', 10, 1), isTrue);
      expect(closed('NG317', 3, 31), isTrue);
      expect(closed('NG317', 4, 1), isFalse);
    });

    test('drained land and protected species are hints, never violations', () {
      for (final (code, day) in [
        ('NW800', DateTime.utc(2027, 3, 15)),
        ('NG403', DateTime.utc(2026, 11, 1)),
        ('NT820-1', DateTime.utc(2027, 3, 1)),
        ('NT820-4', DateTime.utc(2027, 10, 31)),
      ]) {
        expect(_check(with_(code), day: day).warnings.single, isA<ConditionalSeasonHint>());
      }
      expect(_check(with_('NW800'), day: DateTime.utc(2027, 3, 16)).warnings, isEmpty);
    });

    test('a date in an unknown condition is not checked', () {
      final check = _check(with_('XX999', 'Keine Anwendung nach dem 1. Mai.'));
      expect(check.warnings, isEmpty);
      expect(check.unchecked, contains(Unchecked.date));
    });

    test('a period of only one use asks for the use', () {
      final product = _product([
        _use('a'),
        _use('b', restrictions: const [Restriction(code: 'NG317', condition: true)]),
      ]);
      final w = _check(product, day: DateTime.utc(2027, 2, 1)).warnings.single;
      expect((w as UseDependsWarning).aspects, {UseAspect.calendar});
    });
  });

  test('own and ended products without uses are not checked rather than wrong', () {
    expect(_check(_product([], bvl: false)).unchecked, {Unchecked.uses});
    final ended = _check(_product([], status: ApprovalStatus.expired));
    expect(ended.warnings, isEmpty);
    expect(ended.unchecked, {Unchecked.uses});
    expect(_check(_product([])).warnings.single, isA<NoUseForCropWarning>());
    expect(_check(_product([_use('u')]), plots: [_field('x')]).unchecked, {Unchecked.crop});
  });

  group('treatment choice', () {
    final october = DateTime.utc(2026, 10, 5);
    final both = _field('b', [
      _crop(2026, 'BEAVA', 'Zuckerrübe'),
      _crop(2027, 'TRZAW', 'Winterweichweizen'),
    ]);
    final grain = _field('g', [_crop(2026, 'ZEAMX', 'Körnermais')]);
    final silage = _field('s', [_crop(2026, 'ZEAMX', 'Silomais')]);
    final own = _field('o', [_crop(2026, 'ZEAMX', 'Mais')]);
    final none = _field('n');

    test('the harvest year decides on the crop until November', () {
      final plots = [both, grain, none, _vineyard];
      expect(treatmentSeasons(plots, october), [2026, 2027]);
      expect(treatmentSeasons(plots, DateTime.utc(2026, 11, 5)), [2027]);
      expect(cropsGrown(plots, 2026).map((c) => c.name), ['Körnermais', 'Zuckerrübe']);
      expect(withoutCrop(plots, 2027), [grain, none]);
      const wheat = TreatmentChoice(
        branch: PlotKind.arable,
        season: 2027,
        crops: {(code: 'TRZAW', name: 'Winterweichweizen', purpose: null)},
      );
      expect(
        [
          for (final p in plots)
            if (wheat.fits(p, october)) p,
        ],
        [both],
      );
    });

    test('grain and silage maize differ by name, an own name fits both', () {
      const choice = TreatmentChoice(
        branch: PlotKind.arable,
        crops: {(code: 'ZEAMX', name: 'Silomais', purpose: 'silage')},
      );
      expect(
        [
          for (final p in [grain, silage, own])
            if (choice.fits(p, october)) p,
        ],
        [silage, own],
      );
    });

    test('starts from the plots of the plan, with their stored crop', () {
      final choice = TreatmentChoice.of([both], october, cropSeasons: const {'b': 2027});
      expect((choice.branch, choice.season), (PlotKind.arable, 2027));
      expect(choice.codes, {'TRZAW'});
      expect(TreatmentChoice.of([both, _vineyard], october).branch, isNull);
      expect(TreatmentChoice.of([], october, onlyKind: PlotKind.vineyard).codes, {'VITVI'});
    });

    test('products: authorised, partly, not, or not known', () {
      const grown = {'VITVI', 'TRZAW', 'BEAVA'};
      const wheat = (code: 'TRZAW', purpose: null);
      const beet = (code: 'BEAVA', purpose: null);
      const sunflower = (code: 'HELAN', purpose: null);
      final product = _product([_use('u')]);
      expect(productFit(product, {wheat}, grown), ProductFit.all);
      expect(productFit(product, {wheat, beet}, grown), ProductFit.some);
      expect(productFit(product, {beet}, grown), ProductFit.none);
      // The device has no uses for a crop the farm does not grow.
      expect(productFit(product, {sunflower}, grown), ProductFit.unknown);
      expect(productFit(_product([], bvl: false), {beet}, grown), ProductFit.unknown);
      expect(productFit(product, const {}, grown), ProductFit.all);
      expect(grownCodes([both, _vineyard], DateTime.utc(2026, 12, 1)), {'VITVI', 'TRZAW'});
    });
  });
}
