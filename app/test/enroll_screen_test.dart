import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:schlagkartei/api/api_exception.dart';
import 'package:schlagkartei/auth/auth_controller.dart';
import 'package:schlagkartei/auth/enroll_link.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/l10n/gen/app_localizations_de.dart';
import 'package:schlagkartei/ui/enroll_screen.dart';
import 'package:schlagkartei/ui/theme.dart';

class _Auth extends AuthController {
  final links = <EnrollLink>[];

  @override
  AuthState build() => const SignedOut();

  @override
  Future<void> enroll(EnrollLink link) async {
    links.add(link);
    throw const ApiException(401, 'invalid_enrollment_token');
  }
}

void main() {
  final l10n = AppLocalizationsDe();
  const link =
      'schlagkartei://enroll?server=https%3A%2F%2Fhof.example'
      '&token=abcdefghijklmnopqrstuvwxyz012345';
  late _Auth auth;

  Future<void> open(
    WidgetTester tester, {
    Size size = const Size(360, 700),
    double text = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    auth = _Auth();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authControllerProvider.overrideWith(() => auth)],
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(text)),
            child: child!,
          ),
          home: const EnrollScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> paste(WidgetTester tester, String text) async {
    await tester.tap(find.text(l10n.enrollPasteLink));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), text);
    await tester.tap(find.text(l10n.enrollTitle).last);
    await tester.pumpAndSettle();
  }

  testWidgets('fits a small phone with large text; scanner and link are there', (tester) async {
    await open(tester, text: 1.6);
    expect(tester.takeException(), isNull);
    expect(find.byType(MobileScanner), findsOneWidget);
    expect(find.text(l10n.enrollPasteLink), findsOneWidget);
  });

  testWidgets('a wrong link says so and signs nobody in', (tester) async {
    await open(tester);
    await paste(tester, 'https://hof.example');
    expect(find.text(l10n.enrollInvalidCode), findsOneWidget);
    expect(auth.links, isEmpty);
  });

  testWidgets('the server is confirmed first; a used code is explained', (tester) async {
    await open(tester);
    await paste(tester, link);
    expect(find.text(l10n.enrollConfirmTitle), findsOneWidget);
    await tester.tap(find.text(l10n.cancel));
    await tester.pumpAndSettle();
    expect(auth.links, isEmpty);

    await paste(tester, link);
    await tester.tap(find.text(l10n.enrollConfirmAction));
    await tester.pumpAndSettle();
    expect(auth.links.single.token, 'abcdefghijklmnopqrstuvwxyz012345');
    expect(find.text(l10n.enrollFailed), findsOneWidget);
  });
}
