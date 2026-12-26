import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/ui/messages.dart';
import 'package:schlagkartei/ui/plots/plot_admin_dialogs.dart';
import 'package:schlagkartei/ui/widgets/sheet.dart';

void main() {
  Future<void> pumpButton(WidgetTester tester, void Function(BuildContext) onPressed) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('de'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) =>
                TextButton(onPressed: () => onPressed(context), child: const Text('los')),
          ),
        ),
      ),
    );
    await tester.tap(find.text('los'));
    await tester.pumpAndSettle();
  }

  testWidgets('an error from an open sheet lies above it', (tester) async {
    await pumpButton(
      tester,
      (context) => unawaited(
        showAppSheet<void>(
          context,
          builder: (context) => SheetForm(
            title: const Text('Formular'),
            actions: [
              FilledButton(
                onPressed: () => showSheetError(context, 'geht nicht'),
                child: const Text('Speichern'),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();
    expect(find.text('geht nicht').hitTestable(), findsOneWidget);

    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('geht nicht'), findsNothing);
    expect(find.text('Formular'), findsOneWidget, reason: 'what was filled in stays');
  });

  testWidgets('a crop year out of range is named at the field', (tester) async {
    var saved = false;
    await pumpButton(
      tester,
      (context) => unawaited(
        showAppSheet<bool>(
          context,
          builder: (_) =>
              AddCropForm(searchBvl: (_) async => const [], onSave: (_, _) async => saved = true),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField).first, '27');
    await tester.tap(find.text('Hinzufügen'));
    await tester.pumpAndSettle();
    expect(find.text('Bitte ein Jahr zwischen 1900 und 2100 eingeben.'), findsOneWidget);
    expect(saved, isFalse);
  });
}
