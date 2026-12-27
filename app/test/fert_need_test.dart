import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/api/api_client.dart';
import 'package:schlagkartei/api/api_exception.dart';
import 'package:schlagkartei/auth/auth_controller.dart';
import 'package:schlagkartei/fertilising/fertilising_api.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/plots/plot.dart';
import 'package:schlagkartei/ui/fertilising/fert_need_screen.dart';
import 'package:schlagkartei/ui/fertilising/fert_texts.dart';
import 'package:schlagkartei/ui/plots/plot_groups_screen.dart';
import 'package:schlagkartei/ui/plots/plots_screen.dart';
import 'package:schlagkartei/ui/widgets/select_field.dart';

Map<String, Object?> _choice(String key, List<String> options, String? fallback) => {
  'key': key,
  'type': 'choice',
  'options': [
    for (final o in options) {'label': o, 'value': 0},
  ],
  'default': fallback,
};

final _catalog = NeedCatalog.fromJson({
  'needs': {
    'vineyard': [
      _choice('alleys', ['jede zweite', 'jede'], 'jede zweite'),
    ],
    'arable': [
      _choice('crop', ['Hafer', 'Winterweizen A,B', 'Winterweizen C'], null),
      _choice('previous_crop', ['Getreide, Mais', 'Raps, Körnerlegumin.'], 'Getreide, Mais'),
      _choice('catch_crop', ['keine', 'abgefrorene Leguminose'], 'keine'),
    ],
  },
  'fertilisers': <Object>[],
});

class _Api implements FertilisingApi {
  _Api(this.suggestion);

  /// Null like a server before ADR-109.
  final NeedSuggestion? suggestion;
  final asked = <List<String>>[];
  final previews = <Map<String, Object?>>[];
  Map<String, Object?>? saved;

  @override
  Future<NeedCatalog> catalog() async => _catalog;

  @override
  Future<List<Need>> needs(int season) async => const [];

  @override
  Future<NeedSuggestion> suggestNeed(int season, List<String> plotIds) async {
    asked.add(plotIds);
    return suggestion ?? (throw const ApiException(404, 'not_found'));
  }

  @override
  Future<NeedPreview> previewNeed(int season, String kind, Map<String, Object?> inputs) async {
    previews.add(inputs);
    return NeedPreview.fromJson(const {
      'n_limit': 200,
      'p2o5': 60,
      'steps': <Object>[],
      'nmin_depth_cm': null,
    });
  }

  @override
  Future<void> saveNeed(String? id, Map<String, Object?> body) async => saved = body;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final _field = PlotInfo(
  id: 'f',
  name: 'Langgewann',
  kind: PlotKind.arable,
  polygons: const [],
  areaM2Calc: 10000,
  status: PlotStatus.active,
  validFrom: DateTime.utc(2020),
  needsReview: false,
  version: 1,
);

class _Client implements ApiClient {
  _Client(this.answer);

  final Object answer;
  Object? sent;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName != #post) return super.noSuchMethod(invocation);
    sent = invocation.namedArguments[#body];
    return Future<dynamic>.value(answer);
  }
}

Future<void> _open(WidgetTester tester, _Api api) async {
  tester.view.physicalSize = const Size(700, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        servicesProvider.overrideWithValue(null),
        fertilisingApiProvider.overrideWithValue(api),
        plotsProvider.overrideWithValue(AsyncData([_field])),
        allPlotGroupsProvider.overrideWithValue(const []),
      ],
      child: MaterialApp(
        locale: const Locale('de'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const FertNeedScreen(season: 2027),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byIcon(Icons.checklist));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Langgewann').last);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Fertig (1)'));
  await tester.pumpAndSettle();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the plot data fill a new need and are marked; unclear ones are asked', (
    tester,
  ) async {
    final api = _Api(
      const NeedSuggestion(
        kind: 'arable',
        fields: {
          'crop': FieldSuggestion(
            status: SuggestionStatus.choose,
            candidates: ['Winterweizen A,B', 'Winterweizen C'],
            found: ['Winterweichweizen'],
          ),
          'previous_crop': FieldSuggestion(
            status: SuggestionStatus.value,
            value: 'Raps, Körnerlegumin.',
            found: ['Winterraps'],
          ),
          'catch_crop': FieldSuggestion(status: SuggestionStatus.choose, found: ['Senf']),
        },
      ),
    );
    await _open(tester, api);

    expect(api.asked, [
      ['f'],
    ]);
    expect(find.text('Ackerbau'), findsOneWidget);
    expect(find.text('Raps, Körnerlegumin.'), findsOneWidget);
    expect(find.text('Vom Schlag übernommen: Winterraps'), findsOneWidget);
    expect(find.textContaining('Am Schlag steht „Winterweichweizen“'), findsOneWidget);
    expect(find.text('Zuerst die markierten Angaben auswählen.'), findsOneWidget);

    // Not saved with the default "keine" while the catch crop is unclear.
    await tester.tap(find.text('Speichern').first);
    await tester.pumpAndSettle();
    expect(api.saved, isNull);
    expect(find.text('Pflichtfeld'), findsNWidgets(2));

    Future<void> choose(int field, String option) async {
      await tester.tap(find.byType(SelectField<String>).at(field));
      await tester.pumpAndSettle();
      await tester.tap(find.text(option).last);
      await tester.pumpAndSettle();
    }

    await choose(1, 'Winterweizen C');
    await choose(3, 'keine');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(api.previews.last, {
      'crop': 'Winterweizen C',
      'previous_crop': 'Raps, Körnerlegumin.',
      'catch_crop': 'keine',
    });
    await tester.tap(find.text('Speichern').first);
    await tester.pump();
    expect(api.saved!['kind'], 'arable');
    expect((api.saved!['inputs']! as Map)['crop'], 'Winterweizen C');
  });

  testWidgets('different crops are named and nothing is filled in', (tester) async {
    final api = _Api(
      const NeedSuggestion(
        kind: 'arable',
        fields: {
          'crop': FieldSuggestion(
            status: SuggestionStatus.different,
            found: ['Winterweichweizen', 'Zuckerrübe'],
          ),
        },
      ),
    );
    await _open(tester, api);
    expect(
      find.textContaining('Die Schläge unterscheiden sich: Winterweichweizen, Zuckerrübe.'),
      findsOneWidget,
    );
  });

  testWidgets('with an older server the form works as before', (tester) async {
    final api = _Api(null);
    await _open(tester, api);
    expect(find.text('jede zweite'), findsOneWidget);
    expect(api.previews.last, {'alleys': 'jede zweite'});
  });

  testWidgets('units not taken over from last year are named with the reason', (tester) async {
    final client = _Client({
      'needs': <Object>[],
      'skipped': [
        {
          'name': 'Weizen Süd',
          'reasons': ['crop_choose', 'catch_crop_missing'],
        },
        {
          'name': 'Hinten',
          'reasons': ['kind_changed'],
        },
      ],
    });
    final skipped = await FertilisingApi(client).copyNeeds(2026, 2027);
    expect(client.sent, {'from_season': 2026, 'to_season': 2027, 'report': true});

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('de'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showSkippedNeeds(context, skipped),
            child: const Text('los'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('los'));
    await tester.pumpAndSettle();
    expect(find.text('2 Einheiten neu eintragen'), findsOneWidget);
    expect(find.text('Weizen Süd'), findsOneWidget);
    expect(
      find.text(
        'Kultur: bitte genauer auswählen\n'
        'Zwischenfrucht: nicht bei allen Schlägen eingetragen',
      ),
      findsOneWidget,
    );
    expect(find.text('Die Schläge gehören jetzt in eine andere Ermittlung'), findsOneWidget);
  });

  testWidgets('a missing choice is asked for, and only the button creates the unit', (
    tester,
  ) async {
    final client = _Client({
      'needs': <Object>[],
      'skipped': [
        {
          'name': 'Weizen Süd',
          'reasons': ['crop_choose', 'previous_crop_choose'],
          'need_id': 'n1',
          'fields': {
            'crop': {
              'candidates': ['Winterweizen A,B', 'Winterweizen C'],
              'found': ['Winterweichweizen'],
              'previous': 'Winterweizen C',
            },
            'previous_crop': {
              'candidates': ['mit Blatternte', 'ohne Blatternte'],
              'found': ['Zuckerrübe'],
              'previous': null,
            },
          },
        },
      ],
    });
    final skipped = await FertilisingApi(client).copyNeeds(2026, 2027);
    final created = <Map<String, String>>[];
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('de'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showSkippedNeeds(
              context,
              skipped,
              onCreate: (need, values) async {
                created.add(values);
                return true;
              },
            ),
            child: const Text('los'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('los'));
    await tester.pumpAndSettle();
    // Last year's quality is preselected, the previous crop was never answered.
    expect(find.text('Winterweizen C'), findsOneWidget);
    await tester.tap(find.text('Anlegen'));
    expect(created, isEmpty);

    await tester.tap(find.byType(SelectField<String>).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('ohne Blatternte').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Anlegen'));
    await tester.pumpAndSettle();
    expect(created, [
      {'crop': 'Winterweizen C', 'previous_crop': 'ohne Blatternte'},
    ]);
    expect(find.text('Angelegt'), findsOneWidget);

    await FertilisingApi(client).copyNeeds(2026, 2027, choices: {'n1': created.single});
    expect(client.sent, {
      'from_season': 2026,
      'to_season': 2027,
      'report': true,
      'choices': {'n1': created.single},
    });
  });

  test('an older server answers a copy with the plain list', () async {
    expect(await FertilisingApi(_Client(<Object>[])).copyNeeds(2026, 2027), isEmpty);
  });
}
