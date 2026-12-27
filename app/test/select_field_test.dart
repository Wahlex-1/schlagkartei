import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/core/search_text.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/ui/theme.dart';
import 'package:schlagkartei/ui/widgets/form_parts.dart';
import 'package:schlagkartei/ui/widgets/select_field.dart';
import 'package:schlagkartei/ui/widgets/sheet.dart';

/// As long as the farm's list of work types.
final _many = <SelectOption<String?>>[
  const SelectOption(null, 'Keine'),
  const SelectOption('fraesen', 'Fräsen', group: 'Bodenbearbeitung'),
  const SelectOption('grubbern', 'Grubbern', group: 'Bodenbearbeitung'),
  for (var i = 1; i <= 50; i++) SelectOption('$i', 'Arbeit $i', group: 'Laubarbeit'),
  const SelectOption('netze', 'Vogelnetze', group: 'Eigene'),
];

const _few = [SelectOption<String?>('a', 'Erste'), SelectOption<String?>('b', 'Zweite')];

Finder get _sheet => find.byType(SheetHeader);
Finder get _field => find.byType(SelectField<String>);

void main() {
  late List<String?> changes;
  final form = GlobalKey<FormState>();

  Future<void> pump(
    WidgetTester tester, {
    List<SelectOption<String?>>? options,
    String? value,
    String? valueText,
    bool enabled = true,
    String? Function(String?)? validator,
    Size size = const Size(360, 640),
    double textScale = 1,
    double above = 0,
  }) async {
    changes = [];
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('de'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Form(
            key: form,
            child: FormBody(
              children: [
                SizedBox(height: above),
                const TextField(key: Key('text')),
                SelectField<String>(
                  label: 'Arbeitsart',
                  value: value,
                  valueText: valueText,
                  options: options ?? _many,
                  validator: validator,
                  onChanged: enabled ? changes.add : null,
                ),
                const SizedBox(height: 1500),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> open(WidgetTester tester) async {
    await tester.tap(_field);
    await tester.pumpAndSettle();
    expect(_sheet, findsOneWidget);
  }

  String? shown(WidgetTester tester) => tester.widget<PickField>(find.byType(PickField)).value;

  group('every way out changes nothing', () {
    final ways = <String, Future<void> Function(WidgetTester)>{
      'cancel': (t) => t.tap(find.text('Abbrechen')),
      'a tap above the sheet': (t) => t.tapAt(const Offset(180, 20)),
      'a swipe down': (t) => t.fling(find.byType(SheetHeader), const Offset(0, 400), 1500),
      'Escape': (t) => t.sendKeyEvent(LogicalKeyboardKey.escape),
      'the back button of Android': (t) => t.binding.handlePopRoute(),
    };
    for (final MapEntry(key: name, value: leave) in ways.entries) {
      testWidgets(name, (tester) async {
        await pump(tester, value: 'grubbern');
        await open(tester);
        await leave(tester);
        await tester.pumpAndSettle();
        expect(_sheet, findsNothing);
        expect(changes, isEmpty);
        expect(shown(tester), 'Grubbern');
      });
    }

    testWidgets('Escape while searching, on a wide screen', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      await pump(tester, value: 'grubbern', size: const Size(1200, 800));
      await open(tester);
      // There the search is ready at once.
      expect(tester.testTextInput.isVisible, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(_sheet, findsNothing);
      expect(changes, isEmpty);
      debugDefaultTargetPlatformOverride = null;
    });
  });

  testWidgets('cancel stays while the list scrolls; one tap chooses and closes', (tester) async {
    await pump(tester);
    expect(shown(tester), 'Keine');
    await open(tester);
    await tester.drag(find.text('Arbeit 3'), const Offset(0, -3000));
    await tester.pumpAndSettle();
    expect(find.text('Abbrechen').hitTestable(), findsOneWidget);
    await tester.tap(find.text('Vogelnetze'));
    await tester.pumpAndSettle();
    expect(_sheet, findsNothing);
    expect(changes, ['netze']);
    expect(shown(tester), 'Vogelnetze');

    // None can be chosen again.
    await open(tester);
    await tester.enterText(find.byType(TextField).last, 'keine');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keine').last);
    await tester.pumpAndSettle();
    expect(changes, ['netze', null]);
  });

  testWidgets('the current choice is marked by a sign and scrolled into view', (tester) async {
    await pump(tester, value: '40');
    await open(tester);
    final row = find.widgetWithText(ListTile, 'Arbeit 40');
    expect(row.hitTestable(), findsOneWidget);
    expect(find.descendant(of: row, matching: find.byIcon(Icons.check)), findsOneWidget);
    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(tester.getSemantics(row), isSemantics(isSelected: true, isButton: true));
  });

  testWidgets('the search ignores case and umlauts and finds groups', (tester) async {
    await pump(tester);
    await open(tester);
    final search = find.byType(TextField).last;
    // The keyboard would hide the list on a phone.
    expect(tester.testTextInput.isVisible, isFalse);

    for (final query in ['FRÄS', 'fras', 'fraes']) {
      await tester.enterText(search, query);
      await tester.pumpAndSettle();
      expect(find.byType(ListTile), findsOneWidget, reason: query);
      expect(find.text('Fräsen'), findsOneWidget, reason: query);
    }
    await tester.enterText(search, 'boden');
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsNWidgets(2));
    expect(find.text('Bodenbearbeitung'), findsOneWidget);

    await tester.enterText(search, 'xyz');
    await tester.pumpAndSettle();
    expect(find.text('Nichts gefunden für „xyz“.'), findsOneWidget);
    expect(find.text('Abbrechen').hitTestable(), findsOneWidget);
    await tester.tap(find.byTooltip('Suchen: Eingabe leeren'));
    await tester.pumpAndSettle();
    expect(find.text('Fräsen'), findsOneWidget);
  });

  test('words are found in any order, with other accents too', () {
    expect(matchesSearch('  boden FRÄS ', ['Fräsen', 'Bodenbearbeitung']), isTrue);
    expect(matchesSearch('strasse', ['Straße']), isTrue);
    expect(matchesSearch('pielegnacja miedzyrzedzi', ['Pielęgnacja międzyrzędzi']), isTrue);
    expect(matchesSearch('intretinere', ['Întreținere']), isTrue);
    expect(matchesSearch('', ['x']), isTrue);
    expect(matchesSearch('fräsen mulchen', ['Fräsen', null]), isFalse);
  });

  testWidgets('a short list has no search', (tester) async {
    await pump(tester, options: _few);
    expect(shown(tester), isNull);
    await open(tester);
    expect(find.text('Suchen'), findsNothing);
    // Only as high as needed.
    expect(tester.getTopLeft(_sheet).dy, greaterThan(300));
  });

  testWidgets('a value that left the list stays shown and chosen', (tester) async {
    await pump(tester, options: _few, value: 'weg', valueText: 'Alter Schlepper');
    expect(shown(tester), 'Alter Schlepper');
    await open(tester);
    final row = find.widgetWithText(ListTile, 'Alter Schlepper');
    expect(find.descendant(of: row, matching: find.byIcon(Icons.check)), findsOneWidget);
    await tester.tap(find.text('Zweite'));
    await tester.pumpAndSettle();
    expect(changes, ['b']);
    expect(tester.takeException(), isNull);

    await pump(tester, options: _few, value: 'auch weg');
    expect(shown(tester), 'Nicht mehr in der Auswahl');
  });

  testWidgets('a value set from outside is taken over', (tester) async {
    await pump(tester, options: _few, value: 'a');
    await pump(tester, options: _few, value: 'b');
    expect(shown(tester), 'Zweite');
  });

  testWidgets('switched off it shows the value and does not open', (tester) async {
    await pump(tester, options: _few, value: 'a', enabled: false);
    expect(shown(tester), 'Erste');
    await tester.tap(_field);
    await tester.pumpAndSettle();
    expect(_sheet, findsNothing);
  });

  testWidgets('a missing choice is an error at the field, scrolled to', (tester) async {
    await pump(
      tester,
      options: _few,
      above: 1200,
      validator: (v) => v == null ? 'Bitte wählen' : null,
    );
    expect(_field.hitTestable(), findsNothing);
    expect(checkForm(form.currentContext!, form), isFalse);
    await tester.pumpAndSettle();
    expect(find.text('Bitte wählen').hitTestable(), findsOneWidget);
    await open(tester);
    await tester.tap(find.text('Erste'));
    await tester.pumpAndSettle();
    expect(checkForm(form.currentContext!, form), isTrue);
    await tester.pumpAndSettle();
    expect(find.text('Bitte wählen'), findsNothing);
  });

  testWidgets('the keyboard of the field before does not come back', (tester) async {
    await pump(tester, options: _few);
    await tester.showKeyboard(find.byKey(const Key('text')));
    expect(tester.testTextInput.isVisible, isTrue);
    await open(tester);
    await tester.tap(find.text('Erste'));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets('small phone, large text, keyboard open: room above, cancel in view', (tester) async {
    await pump(tester, textScale: 1.6);
    await open(tester);
    expect(tester.getTopLeft(_sheet).dy, greaterThanOrEqualTo(48));
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    await tester.enterText(find.byType(TextField).last, 'arbeit 12');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tester.getTopLeft(_sheet).dy, greaterThanOrEqualTo(48));
    expect(find.text('Arbeit 12').hitTestable(), findsOneWidget);
    await tester.tap(find.text('Abbrechen'));
    await tester.pumpAndSettle();
    expect(changes, isEmpty);
  });

  testWidgets('the button above a list opens the same sheet', (tester) async {
    await pump(tester);
    int? season;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('de'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SelectButton<int>(
            label: 'Saison',
            value: null,
            placeholder: '1.3. – 5.4.',
            options: const [SelectOption(2027, 'Saison 2027'), SelectOption(2026, 'Saison 2026')],
            onChanged: (v) => season = v,
          ),
        ),
      ),
    );
    await tester.tap(find.text('1.3. – 5.4.'));
    await tester.pumpAndSettle();
    expect(find.text('Saison'), findsOneWidget);
    expect(find.byIcon(Icons.check), findsNothing);
    await tester.tap(find.text('Saison 2026'));
    await tester.pumpAndSettle();
    expect(season, 2026);
  });

  test('lists are chosen from with the shared field only (ADR-121)', () {
    final banned = {
      RegExp(r'\bDropdown(Button|ButtonFormField|Menu|MenuItem|MenuEntry|MenuFormField)\b'):
          'opens a menu that covers a phone; use SelectField, SelectButton or pickOption '
          'from lib/ui/widgets/select_field.dart',
      RegExp(r'\bshowMenu(<.*>)?\('): 'use pickOption from lib/ui/widgets/select_field.dart',
      RegExp(r'\b(showModalBottomSheet|SimpleDialog)(<.*>)?\('):
          'has no way out by itself; use showAppSheet with SheetForm or SheetList '
          'from lib/ui/widgets/sheet.dart',
    };
    final found = [
      for (final file in Directory('lib').listSync(recursive: true).whereType<File>())
        if (file.path.endsWith('.dart') && !file.path.endsWith('ui/widgets/sheet.dart'))
          for (final (i, line) in file.readAsLinesSync().indexed)
            if (!line.trimLeft().startsWith('//'))
              for (final MapEntry(key: pattern, value: hint) in banned.entries)
                if (pattern.hasMatch(line)) '${file.path}:${i + 1}: ${line.trim()} – $hint',
    ];
    expect(found, isEmpty, reason: found.join('\n'));
  });
}
