import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/auth/app_services.dart';
import 'package:schlagkartei/auth/auth_controller.dart';
import 'package:schlagkartei/auth/farm_profiles.dart';
import 'package:schlagkartei/auth/session.dart';
import 'package:schlagkartei/auth/token_store.dart';
import 'package:schlagkartei/core/time.dart';
import 'package:schlagkartei/farm/farm_type.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/l10n/gen/app_localizations_de.dart';
import 'package:schlagkartei/plots/plot.dart';
import 'package:schlagkartei/spray/spray_application.dart';
import 'package:schlagkartei/tasks/task.dart';
import 'package:schlagkartei/ui/plots/plots_screen.dart';
import 'package:schlagkartei/ui/spray/application_texts.dart';
import 'package:schlagkartei/ui/tasks/task_texts.dart';
import 'package:schlagkartei/ui/widgets/form_parts.dart';
import 'package:schlagkartei/ui/work/work_session_edit_screen.dart';
import 'package:schlagkartei/ui/work/work_session_texts.dart';
import 'package:schlagkartei/ui/work/work_task_field.dart';
import 'package:schlagkartei/work/work_master.dart';
import 'package:schlagkartei/work/work_session.dart';

PlotInfo _plot(String id, String name, PlotKind kind) => PlotInfo(
  id: id,
  name: name,
  kind: kind,
  polygons: const [],
  areaM2Calc: 5000,
  status: PlotStatus.active,
  validFrom: DateTime.utc(2020),
  needsReview: false,
  version: 1,
);

WorkTypeInfo _type(String id, String name, WorkBranch? branch) => WorkTypeInfo(
  id: id,
  names: {'de': name},
  category: WorkCategory.manual,
  countsArea: true,
  active: true,
  version: 1,
  branch: branch,
);

const _draft = TaskInfo(
  id: 't0',
  title: 'Entwurf Nord',
  workTypeId: 'pruning',
  plotIds: ['v1'],
  released: false,
  active: true,
  version: 1,
);
const _pruning = TaskInfo(
  id: 't1',
  title: 'Schnitt Süd',
  workTypeId: 'pruning',
  plotIds: ['v1', 'v2', 'v3'],
  active: true,
  version: 1,
);
const _ploughing = TaskInfo(
  id: 't2',
  title: 'Pflügen Nord',
  workTypeId: 'ploughing',
  plotIds: ['a1'],
  active: true,
  version: 1,
);
final _everywhere = TaskInfo(
  id: 't5',
  title: 'Schnitt überall',
  workTypeId: 'pruning',
  plotIds: ['v2', 'v3', for (var i = 1; i <= 10; i++) 'x$i'],
  active: true,
  version: 1,
);
const _finished = TaskInfo(
  id: 't3',
  title: 'Längst fertig',
  workTypeId: 'pruning',
  plotIds: ['v1'],
  active: true,
  version: 1,
);

const _sprayPlan = TaskInfo(
  id: 't4',
  title: 'Spritzplan',
  workTypeId: 'pruning',
  plotIds: ['v2'],
  sprayPlanId: 'plan',
  active: true,
  version: 1,
);

/// Plot v1 is ticked already, for the finished task as well as for the open one.
final _events = [
  for (final (i, task) in ['t1', 't3'].indexed)
    TaskEventInfo(
      id: 'e$i',
      taskId: task,
      kind: TaskEventKind.plotDone,
      plotId: 'v1',
      ts: DateTime.utc(2026, 12),
      createdBy: 'u',
    ),
];

void main() {
  setUpAll(AppTime.init);
  final l10n = AppLocalizationsDe();

  Future<void> open(
    WidgetTester tester, {
    String? taskId,
    FarmType farm = FarmType.all,
    List<TaskInfo> tasks = const [_pruning, _ploughing, _finished, _sprayPlan, _draft],
    WorkSessionInfo? original,
  }) async {
    tester.view.physicalSize = const Size(700, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final services = await AppServices.create(
      profileId: legacyId,
      session: Session(
        server: Uri.parse('https://hof.invalid'),
        deviceId: 'd',
        user: const SessionUser(id: 'u', displayName: 'Anna', role: Role.admin, language: 'de'),
      ),
      tokens: SecureTokenStore(MemorySecretStorage(), legacyId),
      onRevoked: () async {},
      accessToken: 'a',
      expiresIn: 3600,
      remoteOnly: true,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          servicesProvider.overrideWithValue(services),
          farmTypeProvider.overrideWith((_) => Stream.value(farm)),
          workTypesProvider.overrideWith(
            (_) => Stream.value([
              _type('pruning', 'Rebschnitt', WorkBranch.vineyard),
              _type('ploughing', 'Pflügen', WorkBranch.arable),
              _type('repair', 'Reparatur', null),
            ]),
          ),
          plotsProvider.overrideWith(
            (_) => AsyncData([
              _plot('v1', 'Lotte', PlotKind.vineyard),
              _plot('v2', 'Kirchberg', PlotKind.vineyard),
              _plot('v3', 'Sonnenhang', PlotKind.vineyard),
              _plot('a1', 'Langer Acker', PlotKind.arable),
              for (var i = 1; i <= 10; i++) _plot('x$i', 'Lage $i', PlotKind.vineyard),
            ]),
          ),
          machinesProvider.overrideWith((_) => Stream.value(const <MachineInfo>[])),
          tasksProvider.overrideWith((_) => Stream.value(tasks)),
          taskEventsProvider.overrideWith((_) => Stream.value(_events)),
          sprayApplicationsProvider.overrideWith(
            (_) => Stream.value(const <SprayApplicationInfo>[]),
          ),
          workSessionsProvider.overrideWith((_) => Stream.value([?original])),
          crewCandidatesProvider.overrideWith((_) async => [(id: 'u', name: 'Anna')]),
        ],
        child: MaterialApp(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: WorkSessionEditScreen(taskId: taskId, correctsId: original?.id),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Finder taskField(String value) => find.descendant(
    of: find.byType(WorkTaskField),
    matching: find.widgetWithText(PickField, value),
  );
  bool chosen(WidgetTester tester, String branch) =>
      tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, branch)).selected;

  testWidgets('a planned task is chosen, with its work type and open plots', (tester) async {
    await open(tester);
    expect(chosen(tester, l10n.farmTypeBoth), isTrue);
    await tap(tester, taskField(l10n.workTask));
    expect(find.text('Schnitt Süd'), findsOneWidget);
    expect(find.text('Pflügen Nord'), findsOneWidget);
    expect(find.text('Längst fertig'), findsNothing);
    expect(find.text('Entwurf Nord'), findsNothing);
    // Plant protection is worked on like anything else (ADR-124).
    expect(find.text('Spritzplan'), findsOneWidget);
    // Leaving the list changes nothing.
    await tap(tester, find.text(l10n.cancel));
    expect(taskField('Schnitt Süd'), findsNothing);

    await tap(tester, taskField(l10n.workTask));
    await tap(tester, find.text('Schnitt Süd'));
    expect(taskField('Schnitt Süd'), findsOneWidget);
    expect(find.text('Rebschnitt'), findsOneWidget);
    expect(chosen(tester, l10n.farmTypeVineyard), isTrue);
    // No plot by itself: often only some were worked on. Lotte is done already.
    expect(find.text(l10n.workPlotsNone), findsOneWidget);
    await tap(tester, find.text(l10n.workTaskPlots(2)));
    expect(find.textContaining('Kirchberg · '), findsOneWidget);
    expect(find.textContaining('Sonnenhang · '), findsOneWidget);
    expect(find.textContaining('Lotte · '), findsNothing);
    expect(find.text(l10n.workTaskPlots(1)), findsNothing);

    // Taken back: the work type and the plots stay.
    await tap(tester, find.byTooltip(l10n.formClear(l10n.workTask)));
    expect(taskField('Schnitt Süd'), findsNothing);
    expect(find.text('Rebschnitt'), findsOneWidget);
    expect(find.textContaining('Kirchberg · '), findsOneWidget);
  });

  testWidgets('of many open plots of the task some are picked', (tester) async {
    await open(tester, taskId: 't5', tasks: [_everywhere]);
    expect(find.text(l10n.workPlotsNone), findsOneWidget);
    await tap(tester, find.text(l10n.workTaskPlotsPick(12)));
    expect(find.text('Lotte'), findsNothing);
    await tap(tester, find.text('Sonnenhang'));
    await tap(tester, find.text('Lage 2'));
    await tap(tester, find.text('${l10n.sprayDone} (2)'));
    expect(find.textContaining('Sonnenhang · '), findsOneWidget);
    expect(find.textContaining('Lage 2 · '), findsOneWidget);
    expect(find.textContaining('Kirchberg · '), findsNothing);
    expect(find.text(l10n.workTaskPlotsPick(10)), findsOneWidget);
  });

  testWidgets('the branch narrows tasks and takes back what does not fit', (tester) async {
    await open(tester, taskId: 't1');
    expect(taskField('Schnitt Süd'), findsOneWidget);
    expect(chosen(tester, l10n.farmTypeVineyard), isTrue);

    await tap(tester, find.widgetWithText(ChoiceChip, l10n.farmTypeArable));
    expect(taskField('Schnitt Süd'), findsNothing);
    expect(find.text('Rebschnitt'), findsNothing);
    await tap(tester, taskField(l10n.workTask));
    expect(find.text('Schnitt Süd'), findsNothing);
    expect(find.text('Pflügen Nord'), findsOneWidget);
  });

  testWidgets('one branch only and no open task: neither is asked', (tester) async {
    await open(
      tester,
      farm: const FarmType(vineyard: true, arable: false),
      tasks: const [_finished],
    );
    expect(find.byType(ChoiceChip), findsNothing);
    expect(find.text(l10n.workTask), findsNothing);
    expect(find.text(l10n.workType), findsOneWidget);
  });

  testWidgets('a changed entry shows its task, also when that is finished', (tester) async {
    final original = const WorkBookings(userId: 'u').create(
      crewUserIds: ['u'],
      workTypeId: 'pruning',
      taskId: 't3',
      segments: [
        WorkSegment(
          plotId: 'v1',
          plotAreaM2: 5000,
          startedAt: DateTime.utc(2026, 11, 11, 7),
          endedAt: DateTime.utc(2026, 11, 11, 9),
        ),
      ],
    );
    await open(tester, original: original);
    expect(taskField('Längst fertig'), findsOneWidget);
    expect(chosen(tester, l10n.farmTypeVineyard), isTrue);
  });
}
