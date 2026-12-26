import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/core/time.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/l10n/gen/app_localizations_de.dart';
import 'package:schlagkartei/ui/widgets/form_parts.dart';
import 'package:schlagkartei/ui/widgets/sideways_scroll.dart';

final l10n = AppLocalizationsDe();

Widget _app(Widget body, {double textScale = 1}) => MaterialApp(
  locale: const Locale('de'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
    child: child!,
  ),
  home: Scaffold(body: body),
);

/// A required field at the top, much below it and an optional number in the fold.
class _Form extends StatefulWidget {
  const _Form({this.notes = '', super.key});

  final String notes;

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  final form = GlobalKey<FormState>();
  final required = TextEditingController();
  late final height = TextEditingController(text: widget.notes);
  bool? ok;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      TextButton(
        onPressed: () => setState(() => ok = checkForm(context, form)),
        child: const Text('save'),
      ),
      Expanded(
        child: Form(
          key: form,
          child: FormBody(
            children: [
              TextFormField(
                controller: required,
                decoration: const InputDecoration(labelText: 'BBCH'),
                validator: (v) => (v ?? '').isEmpty ? 'fehlt' : null,
              ),
              const SizedBox(height: 3000),
              MoreDetails(
                filled: height.text.isNotEmpty,
                children: [
                  TextFormField(
                    controller: height,
                    decoration: const InputDecoration(labelText: 'height'),
                    validator: (v) =>
                        (v ?? '').isEmpty || double.tryParse(v!) != null ? null : 'keine Zahl',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

void main() {
  bool isOpen(WidgetTester tester) =>
      tester.state<MoreDetailsState>(find.byType(MoreDetails)).isOpen;
  ScrollPosition position(WidgetTester tester) =>
      tester.state<ScrollableState>(find.byType(Scrollable).first).position;

  testWidgets('a required field scrolled out of view is checked and scrolled to', (tester) async {
    await tester.pumpWidget(_app(const _Form()));
    position(tester).jumpTo(position(tester).maxScrollExtent);
    await tester.pump();
    await tester.tap(find.text('save'));
    await tester.pumpAndSettle();
    expect(tester.state<_FormState>(find.byType(_Form)).ok, isFalse);
    expect(position(tester).pixels, 0);
    expect(find.text('fehlt').hitTestable(), findsOneWidget);
    expect(find.text(l10n.formCheck(1)), findsOneWidget);
  });

  testWidgets('the fold opens for a value and for an error inside', (tester) async {
    await tester.pumpWidget(_app(const _Form()));
    expect(isOpen(tester), isFalse);

    await tester.pumpWidget(_app(const _Form(key: ValueKey('filled'), notes: 'abc')));
    expect(isOpen(tester), isTrue);

    // Folded by hand, an error inside opens it again and shows it.
    await tester.enterText(find.widgetWithText(TextFormField, 'BBCH'), '61');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(l10n.formMore));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.formMore));
    await tester.pump();
    expect(isOpen(tester), isFalse);
    position(tester).jumpTo(0);
    await tester.pump();
    await tester.tap(find.text('save'));
    await tester.pumpAndSettle();
    expect(isOpen(tester), isTrue);
    expect(find.text('keine Zahl').hitTestable(), findsOneWidget);
  });

  testWidgets('fields stand side by side only where they fit', (tester) async {
    Future<bool> beside(double textScale) async {
      await tester.pumpWidget(
        _app(
          textScale: textScale,
          const Center(
            child: SizedBox(
              width: 400,
              child: FieldRow(
                children: [
                  TextField(key: ValueKey('a')),
                  TextField(key: ValueKey('b')),
                ],
              ),
            ),
          ),
        ),
      );
      double top(String key) => tester.getTopLeft(find.byKey(ValueKey(key))).dy;
      return top('a') == top('b');
    }

    expect(await beside(1), isTrue);
    expect(await beside(1.6), isFalse);
  });

  testWidgets('what is wider than the page says so, what fits does not', (tester) async {
    for (final (width, hint) in [(2000.0, findsOneWidget), (300.0, findsNothing)]) {
      await tester.pumpWidget(
        _app(
          SidewaysScroll(
            key: ValueKey(width),
            hint: 'weiter',
            child: SizedBox(width: width, height: 50),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('weiter'), hint);
    }
  });

  testWidgets('near days are told in words', (tester) async {
    await tester.pumpWidget(_app(const SizedBox()));
    final today = DateTime.utc(2026, 12, 26);
    String text(int day) => nearDayText(l10n, DateTime.utc(2026, 12, day), 'de', today: today);
    expect(
      [
        for (final d in [24, 25, 26, 27]) text(d),
      ],
      ['24.12.2026', 'Gestern', 'Heute', 'Morgen'],
    );
    final now = AppTime.nowUtc();
    expect(momentText(l10n, now, 'de'), 'Heute, ${AppTime.formatDateTime(now, 'de')}');
  });
}
