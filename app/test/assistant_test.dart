import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:schlagkartei/alerts/alert.dart';
import 'package:schlagkartei/api/api_exception.dart';
import 'package:schlagkartei/assistant/assistant.dart';
import 'package:schlagkartei/assistant/prefill.dart';
import 'package:schlagkartei/farm/modules.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/l10n/gen/app_localizations_de.dart';
import 'package:schlagkartei/tasks/task.dart';
import 'package:schlagkartei/ui/assistant/assistant_chat.dart';

const _work = Proposal('work_entry', {
  'work_type': {'id': 'wt1', 'name': 'Mulchen'},
  'plots': [
    {'id': 'p1', 'name': 'Bannäcker'},
    {'id': 'p2', 'name': 'Kirchberg'},
  ],
  'date': '2026-12-01',
  'start_time': '08:30',
  'hours': 3,
  'machine': {'id': 'm1', 'name': 'Deutz'},
  'people': [
    {'id': 'u1', 'name': 'Hans Müller'},
  ],
  'note': 'mit Hans Müller',
});

class _Chat extends AssistantChat {
  @override
  List<ChatTurn> build() => const [
    ChatTurn(fromUser: true, text: 'Hans hat 3 Stunden gemulcht'),
    ChatTurn(fromUser: false, text: 'Ich habe den Eintrag vorbereitet.', proposals: [_work]),
  ];
}

void main() {
  test('the module is off unless the farm switched it on', () {
    expect(FarmModules.defaults.assistant, isFalse);
    expect(FarmModules.fromJson({'spray': true}).assistant, isFalse);
    final on = FarmModules.fromJson({'assistant': true});
    expect(on.assistant, isTrue);
    expect(on.toJson()['assistant'], isTrue);
  });

  test('a work suggestion fills the form fields', () {
    final p = WorkPrefill.fromProposal(_work);
    expect(p.workTypeId, 'wt1');
    expect(p.plotIds, ['p1', 'p2']);
    expect(p.day, DateTime.utc(2026, 12, 1));
    expect(p.start, const TimeOfDay(hour: 8, minute: 30));
    expect(p.hours, 3);
    expect(p.machineId, 'm1');
    expect(p.crewIds, ['u1']);
    expect(p.note, 'mit Hans Müller');
  });

  test('task and alert suggestions, and what is missing stays empty', () {
    const task = Proposal('task', {
      'work_type': {'id': 'wt1', 'name': 'Rebschnitt'},
      'plots': [
        {'id': 'p1', 'name': 'Bannäcker'},
      ],
      'due_date': '2027-01-15',
      'priority': 'high',
      'assigned': <Object>[],
      'title': null,
    });
    final t = TaskPrefill.fromProposal(task);
    expect(t.due, DateTime.utc(2027, 1, 15));
    expect(t.priority, TaskPriority.high);
    expect(t.title, isNull);
    expect(t.assignedIds, isEmpty);

    const alert = Proposal('alert', {
      'category': 'disease',
      'plot': {'id': 'p1', 'name': 'Bannäcker'},
      'severity': 3,
      'description': 'Peronospora am Blatt',
    });
    final a = AlertPrefill.fromProposal(alert);
    expect(a.category, AlertCategory.disease);
    expect(a.plotId, 'p1');
    expect(a.severity, 3);

    final broken = WorkPrefill.fromProposal(
      const Proposal('work_entry', {'date': 'gestern', 'start_time': '25:00'}),
    );
    expect(broken.day, isNull);
    expect(broken.start, isNull);
    expect(broken.plotIds, isEmpty);
  });

  test('error codes have their own texts', () {
    final l10n = AppLocalizationsDe();
    expect(
      assistantErrorText(l10n, const ApiException(429, 'limit_reached')),
      l10n.assistantLimitReached,
    );
    expect(assistantCodeText(l10n, 'assistant_key_invalid'), l10n.assistantKeyInvalid);
    expect(assistantCodeText(l10n, 'key_unreadable'), l10n.assistantNotConfigured);
  });

  testWidgets('a suggestion is shown as unsaved and opens the form with its data', (tester) async {
    Object? opened;
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => openAssistant(context, const {'page': 'overview'}),
                child: const Text('open'),
              ),
            ),
          ),
          routes: [
            GoRoute(
              path: 'work/new',
              builder: (_, state) {
                opened = state.extra;
                return const Scaffold(body: Text('form'));
              },
            ),
          ],
        ),
      ],
    );
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          assistantChatProvider.overrideWith(_Chat.new),
          assistantStatusProvider.overrideWith(
            (_) async => const AssistantStatus(available: true, remaining: 42),
          ),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('Vorschlag: Arbeitseintrag'), findsOneWidget);
    expect(find.text('Noch nicht gespeichert.'), findsOneWidget);
    expect(find.text('Bannäcker, Kirchberg'), findsOneWidget);
    expect(find.textContaining('Noch 42 Anfragen'), findsOneWidget);

    await tester.tap(find.text('Im Formular öffnen'));
    await tester.pumpAndSettle();
    expect(find.text('form'), findsOneWidget);
    expect(opened, isA<WorkPrefill>());
    expect((opened! as WorkPrefill).plotIds, ['p1', 'p2']);
  });
}
