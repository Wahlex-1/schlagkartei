import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/api/api_exception.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/l10n/gen/app_localizations_de.dart';
import 'package:schlagkartei/ui/messages.dart';
import 'package:schlagkartei/ui/shell/demo_notice.dart';

void main() {
  Future<void> show(WidgetTester tester, {required bool demo}) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [publicDemoProvider.overrideWith((ref) async => demo)],
        child: const MaterialApp(
          locale: Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: DemoFrame(child: Scaffold(body: TextField())),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'bleibt');
    await tester.pumpAndSettle();
  }

  testWidgets('a public demo asks for no real data, the page stays as it is', (tester) async {
    await show(tester, demo: true);
    expect(find.textContaining('keine echten Daten'), findsOneWidget);
    expect(find.text('bleibt'), findsOneWidget);
  });

  testWidgets('any other server shows no notice', (tester) async {
    await show(tester, demo: false);
    expect(find.textContaining('keine echten Daten'), findsNothing);
  });

  test('locked actions are explained', () {
    final l10n = AppLocalizationsDe();
    expect(errorText(l10n, const ApiException(403, 'demo_locked')), l10n.errorDemoLocked);
    expect(errorText(l10n, const ApiException(503, 'demo_full')), l10n.errorDemoFull);
  });
}
