import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:schlagkartei/core/app_update.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/ui/overview/update_notice.dart';

const _info =
    '{"version": "0.1.0", "build": 261202100, '
    '"page": "https://open-schlagkartei.de/android"}';

void main() {
  test('only a higher build number on the website is an update', () {
    final update = newerUpdate(_info, 261201232)!;
    expect(update.version, '0.1.0');
    expect(update.build, 261202100);
    expect(update.page.toString(), 'https://open-schlagkartei.de/android');
    expect(newerUpdate(_info, 261202100), isNull);
    expect(newerUpdate(_info, 261203000), isNull);
  });

  test('anything unreadable or not https is no update', () {
    expect(newerUpdate('<html>', 1), isNull);
    expect(newerUpdate('[1, 2]', 1), isNull);
    expect(newerUpdate('{"version": "0.1.0", "build": "9"}', 1), isNull);
    expect(
      newerUpdate('{"version": "0.1.0", "build": 9, "page": "http://example.org"}', 1),
      isNull,
    );
  });

  test('only Android apps from the website ask, and errors stay quiet', () async {
    var asked = 0;
    final ok = MockClient((_) async {
      asked++;
      return http.Response(_info, 200);
    });
    expect(await checkForUpdate(current: 0, android: true, client: ok), isNull);
    expect(await checkForUpdate(current: 1, android: false, client: ok), isNull);
    expect(asked, 0);

    expect((await checkForUpdate(current: 1, android: true, client: ok))?.build, 261202100);
    final offline = MockClient((_) async => throw const SocketException('offline'));
    expect(await checkForUpdate(current: 1, android: true, client: offline), isNull);
    final missing = MockClient((_) async => http.Response('', 404));
    expect(await checkForUpdate(current: 1, android: true, client: missing), isNull);
  });

  Widget app(AppUpdate? update) => ProviderScope(
    key: UniqueKey(),
    overrides: [appUpdateProvider.overrideWith((ref) async => update)],
    child: MaterialApp(
      locale: const Locale('de'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const Scaffold(body: UpdateNotice()),
    ),
  );

  testWidgets('the overview names a newer version until it is put off', (tester) async {
    await tester.pumpWidget(app(null));
    await tester.pump();
    expect(find.text('Neue Version verfügbar'), findsNothing);

    await tester.pumpWidget(app(newerUpdate(_info, 1)));
    await tester.pump();
    expect(find.text('Neue Version verfügbar'), findsOneWidget);
    expect(find.textContaining('0.1.0 (261202100)'), findsOneWidget);
    expect(find.text('Herunterladen'), findsOneWidget);

    await tester.tap(find.text('Später'));
    await tester.pump();
    expect(find.text('Neue Version verfügbar'), findsNothing);
  });
}
