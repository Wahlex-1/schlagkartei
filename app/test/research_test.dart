import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/auth/session.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/research/research.dart';
import 'package:schlagkartei/ui/research/research_consent.dart';
import 'package:schlagkartei/ui/shell/destinations.dart';

Map<String, dynamic> _state({String? status, Map<String, dynamic>? researcher}) => {
  'available': true,
  'researcher':
      researcher ??
      {'researcher': 'Dr. Test', 'institution': 'Weincampus', 'contact': '', 'purpose': ''},
  'consent_version': '2026-11-29',
  'status': status,
  'decided_at': status == null ? null : '2026-11-29T10:00:00Z',
  'decided_by': status == null ? null : 'Chefin',
  'participant_id': status == 'joined' ? 'a1b2' : null,
  'next_send': status == 'joined' ? '2027-01-12T02:13:00+01:00' : null,
  'last_attempt_at': null,
  'last_error': null,
  'delete_pending': false,
  'exports': [
    if (status == 'joined')
      {
        'quarter': '2026-Q3',
        'sent_at': '2026-10-05T01:30:00Z',
        'rows': {'work.csv': 412, 'plots.csv': 98},
      },
  ],
};

void main() {
  test('asks only while undecided and the researcher is known', () {
    expect(ResearchState.fromJson(_state()).shouldAsk, isTrue);
    expect(ResearchState.fromJson(_state(status: 'declined')).shouldAsk, isFalse);
    expect(ResearchState.fromJson(_state(researcher: {'researcher': ' '})).shouldAsk, isFalse);
    expect(ResearchState.fromJson({..._state(), 'researcher': null}).shouldAsk, isFalse);
    expect(ResearchState.fromJson({..._state(), 'available': false}).shouldAsk, isFalse);
  });

  test('reads what was sent', () {
    final state = ResearchState.fromJson(_state(status: 'joined'));
    expect(state.joined, isTrue);
    expect(state.nextSend, isNotNull);
    expect(state.exports.single.quarter, '2026-Q3');
    expect(state.exports.single.rows['work.csv'], 412);
    expect(state.exports.single.isDeletion, isFalse);
  });

  test('the research page is not offered in the mobile app', () {
    // Tests run outside the web, like the mobile app.
    expect(Area.research.visibleTo(Role.admin), isFalse);
    expect(Area.research.visibleTo(Role.staff), isFalse);
    expect(Area.of('/admin/research'), Area.research);
  });

  testWidgets('the question names the researcher and has two equal answers', (tester) async {
    final researcher = Researcher.fromJson(_state()['researcher'] as Map<String, dynamic>);
    bool? answer;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('de'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => answer = await askToJoin(context, researcher),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('ohne Namen an den Vergleichsdienst von Dr. Test, Weincampus'),
      findsOneWidget,
    );
    expect(find.textContaining('Dr. Test, Weincampus bewahrt'), findsOneWidget);
    expect(find.textContaining('(pseudonymisiert)'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Ja, mitmachen'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Nein, danke'), findsOneWidget);

    await tester.tap(find.text('Nein, danke'));
    await tester.pumpAndSettle();
    expect(answer, isFalse);
  });
}
