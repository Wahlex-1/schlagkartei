import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/ui/theme.dart';
import 'package:schlagkartei/ui/widgets/sheet.dart';

Future<BuildContext> _pump(WidgetTester tester, {Size size = const Size(400, 800)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  late BuildContext context;
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      locale: const Locale('de'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Builder(
          builder: (c) {
            context = c;
            return const SizedBox();
          },
        ),
      ),
    ),
  );
  return context;
}

Widget _form(BuildContext context, {VoidCallback? onDelete}) => SheetForm(
  title: const Text('Neue Arbeitsart'),
  content: const TextField(),
  actions: [
    if (onDelete != null) TextButton(onPressed: onDelete, child: const Text('Löschen')),
    TextButton(onPressed: () => Navigator.pop(context), child: const Text('Abbrechen')),
    FilledButton(onPressed: () => Navigator.pop(context, 'ok'), child: const Text('Speichern')),
  ],
);

void main() {
  testWidgets('a form opens from below with Cancel left and Save right', (tester) async {
    final context = await _pump(tester);
    var deleted = false;
    final result = showAppSheet<String>(
      context,
      builder: (c) => _form(c, onDelete: () => deleted = true),
    );
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
    final cancel = tester.getCenter(find.text('Abbrechen'));
    final save = tester.getCenter(find.text('Speichern'));
    final delete = tester.getCenter(find.text('Löschen'));
    expect(cancel.dx, lessThan(200));
    expect(save.dx, greaterThan(200));
    expect(cancel.dy, closeTo(save.dy, 1));
    expect(delete.dy, greaterThan(save.dy));

    await tester.tap(find.text('Löschen'));
    expect(deleted, isTrue);
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();
    expect(await result, 'ok');
  });

  testWidgets('on wide screens the form opens in the middle', (tester) async {
    final context = await _pump(tester, size: const Size(1200, 800));
    unawaited(showAppSheet<String>(context, builder: _form));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.byType(Dialog), findsOneWidget);
  });

  testWidgets('questions use Apple alerts on Apple devices only', (tester) async {
    Widget alert(BuildContext c) => AppAlert(
      destructive: true,
      content: const Text('Stornieren?'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Abbrechen')),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Stornieren')),
      ],
    );
    var context = await _pump(tester);
    unawaited(showDialog<bool>(context: context, builder: alert));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(find.text('Abbrechen'));
    await tester.pumpAndSettle();

    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      context = await _pump(tester);
      final answer = showDialog<bool>(context: context, builder: alert);
      await tester.pumpAndSettle();
      expect(find.byType(CupertinoAlertDialog), findsOneWidget);
      await tester.tap(find.text('Stornieren').last);
      await tester.pumpAndSettle();
      expect(await answer, isTrue);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('dates are picked on wheels on Apple devices', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      final context = await _pump(tester);
      final picked = pickDate(
        context: context,
        initialDate: DateTime(2026, 11, 2, 15, 30),
        firstDate: DateTime(2026),
        lastDate: DateTime(2026, 11, 2, 9),
      );
      await tester.pumpAndSettle();
      expect(find.byType(CupertinoDatePicker), findsOneWidget);
      await tester.tap(find.text('Fertig'));
      await tester.pumpAndSettle();
      expect(await picked, DateTime(2026, 11, 2));

      final time = pickTime(context: context, initialTime: const TimeOfDay(hour: 7, minute: 30));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Abbrechen'));
      await tester.pumpAndSettle();
      expect(await time, isNull);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}
