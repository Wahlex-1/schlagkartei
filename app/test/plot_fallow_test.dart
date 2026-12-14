import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/plots/plot.dart';
import 'package:schlagkartei/ui/plots/plot_fields_form.dart';
import 'package:schlagkartei/ui/plots/plot_texts.dart';

PlotInfo _plot({PlotStatus status = PlotStatus.active}) => PlotInfo(
  id: 'p1',
  name: 'Rosenstall Riesling',
  kind: PlotKind.vineyard,
  polygons: const [],
  areaM2Calc: 6467,
  status: status,
  validFrom: DateTime.utc(2020),
  needsReview: false,
  version: 1,
  varietyName: 'Riesling',
  plantingYear: 1997,
);

Future<GlobalKey<PlotFieldsFormState>> _form(
  WidgetTester tester, {
  required PlotInfo plot,
  required bool statusEditable,
}) async {
  final key = GlobalKey<PlotFieldsFormState>();
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('de'),
        home: Scaffold(
          body: SingleChildScrollView(
            child: PlotFieldsForm(
              key: key,
              varieties: const [],
              initial: plot,
              kindEditable: false,
              statusEditable: statusEditable,
            ),
          ),
        ),
      ),
    ),
  );
  return key;
}

void main() {
  testWidgets('editing a plot marks it fallow and back', (tester) async {
    final key = await _form(tester, plot: _plot(), statusEditable: true);
    expect(key.currentState!.values()['status'], 'active');

    await tester.ensureVisible(find.text('Brache'));
    await tester.tap(find.text('Brache'));
    await tester.pump();
    expect(key.currentState!.values()['status'], 'cleared');
  });

  testWidgets('a new period never inherits the fallow mark', (tester) async {
    final key = await _form(tester, plot: _plot(status: PlotStatus.cleared), statusEditable: false);
    expect(find.text('Brache'), findsNothing);
    expect(key.currentState!.values().containsKey('status'), isFalse);
  });

  testWidgets('a fallow plot says so in the lists', (tester) async {
    late AppLocalizations l10n;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('de'),
        home: Builder(
          builder: (c) {
            l10n = AppLocalizations.of(c);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(
      plotSubtitle(l10n, _plot(status: PlotStatus.cleared), 'de'),
      endsWith('Brache (gerodet)'),
    );
  });
}
