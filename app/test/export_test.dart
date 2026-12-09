import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/auth/auth_controller.dart';
import 'package:schlagkartei/data/database.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/plots/plot.dart';
import 'package:schlagkartei/spray/spray_application.dart';
import 'package:schlagkartei/ui/plots/plots_screen.dart';
import 'package:schlagkartei/ui/spray/application_texts.dart';
import 'package:schlagkartei/ui/spray/export_applications_picker.dart';
import 'package:schlagkartei/ui/spray/export_dialog.dart';
import 'package:schlagkartei/ui/widgets/sheet.dart';

SprayApplicationInfo _appl(
  String id,
  DateTime start, {
  String plot = 'a',
  bool reversal = false,
  String? corrects,
  RowSyncState state = RowSyncState.synced,
}) => SprayApplicationInfo(
  id: id,
  applicatorUserId: 'u',
  startedAt: start,
  bbchStage: '61',
  createdBy: 'u',
  isReversal: reversal,
  correctsId: corrects,
  syncState: state,
  plots: [ApplicationPlot(id: '$id-p', plotId: plot, treatedAreaM2: 1000, cropEppoCode: 'VITVI')],
  items: const [],
);

void main() {
  test('the export query has calendar days and repeats plot ids', () {
    final query = exportQuery(
      from: DateTime.utc(2026),
      to: DateTime.utc(2026, 6, 30),
      format: ExportFormat.csv,
      order: ExportOrder.plot,
      plotIds: const ['a', 'b'],
    );

    expect(query, {
      'from': '2026-01-01',
      'to': '2026-06-30',
      'format': 'csv',
      'order': 'plot',
      'plot_ids': ['a', 'b'],
    });
    final uri = Uri.parse('https://x/export').replace(queryParameters: query);
    expect(uri.query, 'from=2026-01-01&to=2026-06-30&format=csv&order=plot&plot_ids=a&plot_ids=b');
  });

  test('without plots all are exported; the file is named after the period', () {
    final query = exportQuery(
      from: DateTime.utc(2025),
      to: DateTime.utc(2025, 12, 31),
      format: ExportFormat.pdf,
      order: ExportOrder.date,
    );

    expect(query.containsKey('plot_ids'), isFalse);
    expect(
      exportFileName(DateTime.utc(2025), DateTime.utc(2025, 12, 31), ExportFormat.pdf),
      'pflanzenschutz_2025-01-01_2025-12-31.pdf',
    );
  });

  test('chosen applications go into the query', () {
    final query = exportQuery(
      from: DateTime.utc(2026),
      to: DateTime.utc(2026, 6, 30),
      format: ExportFormat.json,
      order: ExportOrder.date,
      applicationIds: const ['x', 'y'],
    );
    expect(query['application_ids'], ['x', 'y']);
  });

  test('only valid applications of the period and plots can be chosen, newest first', () {
    final all = [
      _appl('may', DateTime.utc(2026, 5, 31, 21, 30)), // 31.05. 23:30 in Berlin
      _appl('june', DateTime.utc(2026, 6, 1, 6)),
      _appl('late', DateTime.utc(2026, 6, 30, 21, 30)), // still 30.06. in Berlin
      _appl('july', DateTime.utc(2026, 6, 30, 22, 30)), // 01.07. 00:30 in Berlin
      _appl('other-plot', DateTime.utc(2026, 6, 2), plot: 'b'),
      _appl('gone', DateTime.utc(2026, 6, 3)),
      _appl('undo', DateTime.utc(2026, 6, 3), reversal: true, corrects: 'gone'),
      _appl('bad', DateTime.utc(2026, 6, 4), state: RowSyncState.rejected),
    ];

    final june = exportableApplications(
      all,
      from: DateTime.utc(2026, 6),
      to: DateTime.utc(2026, 6, 30),
    );
    expect(june.map((a) => a.id), ['late', 'other-plot', 'june']);
    final onA = exportableApplications(
      all,
      from: DateTime.utc(2026, 6),
      to: DateTime.utc(2026, 6, 30),
      plotIds: const ['a'],
    );
    expect(onA.map((a) => a.id), ['late', 'june']);
  });

  testWidgets('the picker ticks and unticks applications on a small phone', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final applications = [
      _appl('a1', DateTime.utc(2026, 6, 2, 6)),
      _appl('a2', DateTime.utc(2026, 6, 9, 6)),
    ];
    Set<String>? result;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('de'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => result = await showExportApplicationsPicker(
              context,
              applications: applications,
              selected: const {'a1', 'a2'},
              plots: const {},
              products: const {},
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('2 ausgewählt'), findsOneWidget);

    await tester.tap(find.byType(CheckboxListTile).first);
    await tester.pump();
    expect(find.text('1 ausgewählt'), findsOneWidget);
    await tester.tap(find.text('Übernehmen'));
    await tester.pumpAndSettle();
    expect(result, hasLength(1));
  });

  testWidgets('the export form sits on its own card in the web, not on the page', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          servicesProvider.overrideWithValue(null),
          plotsProvider.overrideWith((_) => const AsyncData(<PlotInfo>[])),
          sprayApplicationsProvider.overrideWith(
            (_) => Stream.value(const <SprayApplicationInfo>[]),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) =>
                TextButton(onPressed: () => showExportDialog(context), child: const Text('open')),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(SheetForm), findsOneWidget);
    expect(
      find.ancestor(of: find.byType(SheetForm), matching: find.byType(Dialog)),
      findsOneWidget,
    );
  });
}
