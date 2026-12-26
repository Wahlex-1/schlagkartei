import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/auth/auth_controller.dart';
import 'package:schlagkartei/core/time.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/plots/plot.dart';
import 'package:schlagkartei/tasks/task.dart';
import 'package:schlagkartei/ui/plots/plots_screen.dart';
import 'package:schlagkartei/ui/tasks/task_texts.dart';
import 'package:schlagkartei/ui/widgets/form_blocks.dart';
import 'package:schlagkartei/ui/work/work_session_edit_screen.dart';
import 'package:schlagkartei/ui/work/work_session_texts.dart';
import 'package:schlagkartei/work/work_master.dart';
import 'package:schlagkartei/work/work_session.dart';

PlotInfo _plot(String id, String name) => PlotInfo(
  id: id,
  name: name,
  kind: PlotKind.vineyard,
  polygons: const [],
  areaM2Calc: 5000,
  status: PlotStatus.active,
  validFrom: DateTime.utc(2020),
  needsReview: false,
  version: 1,
);

void main() {
  setUpAll(AppTime.init);

  testWidgets('changing an entry starts with its plots and times', (tester) async {
    // Wide, as the test font is wider than the real one.
    tester.view.physicalSize = const Size(700 * 3, 1400 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    // 11.11., 07:30–10:30 and 14:32–15:54 in Berlin.
    final original = const WorkBookings(userId: 'anna').create(
      crewUserIds: ['anna'],
      helpers: 2,
      workTypeId: 'pruning',
      note: 'Nachgeschnitten',
      segments: [
        WorkSegment(
          plotId: 'p1',
          plotAreaM2: 5000,
          startedAt: DateTime.utc(2026, 11, 11, 6, 30),
          endedAt: DateTime.utc(2026, 11, 11, 9, 30),
        ),
        WorkSegment(
          plotId: 'p2',
          plotAreaM2: 5000,
          startedAt: DateTime.utc(2026, 11, 11, 13, 32),
          endedAt: DateTime.utc(2026, 11, 11, 14, 54),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          servicesProvider.overrideWithValue(null),
          workTypesProvider.overrideWith(
            (_) => Stream.value(const [
              WorkTypeInfo(
                id: 'pruning',
                names: {'de': 'Rebschnitt'},
                category: WorkCategory.manual,
                countsArea: true,
                active: true,
                version: 1,
              ),
            ]),
          ),
          plotsProvider.overrideWith(
            (_) => AsyncData([_plot('p1', 'Lotte'), _plot('p2', 'Viele Sorten')]),
          ),
          machinesProvider.overrideWith((_) => Stream.value(const <MachineInfo>[])),
          tasksProvider.overrideWith((_) => Stream.value(const <TaskInfo>[])),
          workSessionsProvider.overrideWith((_) => Stream.value([original])),
          crewCandidatesProvider.overrideWith((_) async => [(id: 'anna', name: 'Anna')]),
        ],
        child: MaterialApp(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: WorkSessionEditScreen(correctsId: original.id),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Arbeit ändern'), findsOneWidget);
    expect(find.textContaining('storniert'), findsOneWidget);
    expect(find.text('Rebschnitt'), findsOneWidget);
    expect(find.textContaining('11.11.2026'), findsOneWidget);
    expect(find.textContaining('Lotte'), findsOneWidget);
    expect(find.textContaining('Viele Sorten'), findsOneWidget);
    for (final (label, time) in [
      ('Von', '07:30'),
      ('Bis', '10:30'),
      ('Von', '14:32'),
      ('Bis', '15:54'),
    ]) {
      expect(find.widgetWithText(PickField, time), findsOneWidget);
      expect(
        find.descendant(of: find.widgetWithText(PickField, time), matching: find.text(label)),
        findsOneWidget,
      );
    }
    expect(find.text('Nachgeschnitten'), findsOneWidget);
    // Anna and two helpers: 4:22 h each, 13:06 h together.
    expect(find.textContaining('13:06 h'), findsOneWidget);
  });

  testWidgets('leaving asks only after something was changed', (tester) async {
    tester.view.physicalSize = const Size(700 * 3, 1400 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    // 11.11., 07:30–10:30 and 14:32–15:54 in Berlin.
    final original = const WorkBookings(userId: 'anna').create(
      crewUserIds: ['anna'],
      helpers: 2,
      workTypeId: 'pruning',
      note: 'Nachgeschnitten',
      segments: [
        WorkSegment(
          plotId: 'p1',
          plotAreaM2: 5000,
          startedAt: DateTime.utc(2026, 11, 11, 6, 30),
          endedAt: DateTime.utc(2026, 11, 11, 9, 30),
        ),
        WorkSegment(
          plotId: 'p2',
          plotAreaM2: 5000,
          startedAt: DateTime.utc(2026, 11, 11, 13, 32),
          endedAt: DateTime.utc(2026, 11, 11, 14, 54),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          servicesProvider.overrideWithValue(null),
          workTypesProvider.overrideWith(
            (_) => Stream.value(const [
              WorkTypeInfo(
                id: 'pruning',
                names: {'de': 'Rebschnitt'},
                category: WorkCategory.manual,
                countsArea: true,
                active: true,
                version: 1,
              ),
            ]),
          ),
          plotsProvider.overrideWith(
            (_) => AsyncData([_plot('p1', 'Lotte'), _plot('p2', 'Viele Sorten')]),
          ),
          machinesProvider.overrideWith((_) => Stream.value(const <MachineInfo>[])),
          tasksProvider.overrideWith((_) => Stream.value(const <TaskInfo>[])),
          workSessionsProvider.overrideWith((_) => Stream.value([original])),
          crewCandidatesProvider.overrideWith((_) async => [(id: 'anna', name: 'Anna')]),
        ],
        child: MaterialApp(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => WorkSessionEditScreen(correctsId: original.id),
                  ),
                ),
                child: const Text('Öffnen'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Opened and left unchanged: no question.
    await tester.tap(find.text('Öffnen'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Eingaben verwerfen?'), findsNothing);
    expect(find.text('Arbeit ändern'), findsNothing);

    // The note changed: asks, and stays on "Weiter bearbeiten".
    await tester.tap(find.text('Öffnen'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Nachgeschnitten'), 'Doch anders');
    await tester.pump();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Eingaben verwerfen?'), findsOneWidget);
    await tester.tap(find.text('Weiter bearbeiten'));
    await tester.pumpAndSettle();
    expect(find.text('Arbeit ändern'), findsOneWidget);
  });
}
