import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/ui/overview/backup_notice.dart';

void main() {
  test('only a failing backup that is set up gives a notice', () {
    expect(backupTroubleFromJson({'configured': false}), isNull);
    expect(
      backupTroubleFromJson({'configured': true, 'last_success': '2026-12-03T01:31:00Z'}),
      isNull,
    );
    final trouble = backupTroubleFromJson({
      'configured': true,
      'last_success': '2026-12-01T01:31:00Z',
      'failing_since': '2026-12-02T02:06:00Z',
    })!;
    expect(trouble.since, DateTime.utc(2026, 12, 2, 2, 6));
    expect(trouble.lastSuccess, DateTime.utc(2026, 12, 1, 1, 31));
  });

  Widget app({required bool web}) => ProviderScope(
    overrides: [
      backupTroubleProvider.overrideWith(
        (ref) async => BackupTrouble(
          since: DateTime.utc(2026, 12, 2, 2, 6),
          lastSuccess: DateTime.utc(2026, 12, 1, 1, 31),
        ),
      ),
    ],
    child: MaterialApp(
      locale: const Locale('de'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: BackupNotice(web: web)),
    ),
  );

  testWidgets('the web app names the day the trouble began', (tester) async {
    await tester.pumpWidget(app(web: true));
    await tester.pump();
    expect(find.text('Datensicherung schlägt fehl seit 2.12.2026'), findsOneWidget);
    expect(find.text('Letzte erfolgreiche Sicherung: 1.12.2026'), findsOneWidget);
  });

  testWidgets('the phones do not show it', (tester) async {
    await tester.pumpWidget(app(web: false));
    await tester.pump();
    expect(find.textContaining('Datensicherung'), findsNothing);
  });
}
