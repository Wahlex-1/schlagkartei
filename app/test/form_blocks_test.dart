import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/core/time.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/l10n/gen/app_localizations_de.dart';
import 'package:schlagkartei/ui/day_text.dart';
import 'package:schlagkartei/ui/widgets/form_blocks.dart';

/// The shared parts of a form (ADR-118).
void main() {
  setUpAll(AppTime.init);
  final l10n = AppLocalizationsDe();

  Future<void> show(WidgetTester tester, Widget body) async {
    tester.view.physicalSize = const Size(430, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('de'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: body),
      ),
    );
    await tester.pumpAndSettle();
  }

  Widget folded(TextEditingController value, {FormFieldValidator<String>? validator}) => MoreFields(
    contents: 'Notiz',
    hasValue: value.text.isNotEmpty,
    children: [TextFormField(key: const Key('note'), controller: value, validator: validator)],
  );
  final note = find.byKey(const Key('note')).hitTestable();

  testWidgets('rare fields are folded and open when one holds a value', (tester) async {
    await show(tester, FormBody(children: [folded(TextEditingController())]));
    expect(note, findsNothing);
    expect(find.text('Notiz'), findsOneWidget);
    await tester.tap(find.text(l10n.formMoreDetails));
    await tester.pumpAndSettle();
    expect(note, findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await show(tester, FormBody(children: [folded(TextEditingController(text: 'Hang'))]));
    expect(note, findsOneWidget);
  });

  testWidgets('saving opens the folded part of an error and scrolls to it', (tester) async {
    final form = GlobalKey<FormState>();
    final value = TextEditingController();
    await show(
      tester,
      Form(
        key: form,
        child: FormBody(
          children: [
            const SizedBox(height: 1200),
            folded(value, validator: (v) => v!.isEmpty ? null : 'falsch'),
            const SizedBox(height: 1200),
          ],
        ),
      ),
    );
    expect(checkForm(form), isTrue);
    value.text = 'x';
    expect(checkForm(form), isFalse);
    await tester.pumpAndSettle();
    expect(note, findsOneWidget);
    expect(find.text('falsch').hitTestable(), findsOneWidget);
  });

  testWidgets('of several errors the first one in the form is shown', (tester) async {
    final first = GlobalKey();
    final second = GlobalKey();
    await show(
      tester,
      FormBody(
        children: [
          const SizedBox(height: 900),
          Text('eins', key: first),
          const SizedBox(height: 1500),
          Text('zwei', key: second),
        ],
      ),
    );
    expect(showFirstError({first: false, second: false}), isFalse);
    expect(showFirstError({first: true, second: true}), isTrue);
    await tester.pumpAndSettle();
    expect(find.text('eins').hitTestable(), findsOneWidget);
    expect(find.text('zwei').hitTestable(), findsNothing);
  });

  test('near days are words, others show weekday and date', () {
    final today = DateTime.utc(2026, 12, 26);
    String words(DateTime day) => dayWords(l10n, day, 'de', today: today);
    expect(words(today), 'Heute');
    expect(words(DateTime.utc(2026, 12, 25)), 'Gestern');
    expect(words(DateTime.utc(2026, 12, 27)), 'Morgen');
    expect(words(DateTime.utc(2026, 12, 16)), contains('16.12.2026'));
    expect(longDay(l10n, today, 'de', today: today), 'Heute, 26.12.2026');
  });
}
