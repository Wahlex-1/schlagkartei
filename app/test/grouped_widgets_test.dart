import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/ui/theme.dart';
import 'package:schlagkartei/ui/widgets/app_page.dart';
import 'package:schlagkartei/ui/widgets/grouped_list.dart';
import 'package:schlagkartei/ui/widgets/inset_group.dart';
import 'package:schlagkartei/ui/widgets/readable.dart';

Widget _app(Widget home) => MaterialApp(
  theme: AppTheme.light(),
  locale: const Locale('de'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: home,
);

void main() {
  testWidgets('swiping a row asks to reverse it and keeps the row', (tester) async {
    var asked = 0;
    await tester.pumpWidget(
      _app(
        Scaffold(
          body: GroupedList(
            itemCount: 2,
            itemBuilder: (context, i) => SwipeToReverse(
              key: ValueKey('reverse-$i'),
              enabled: i == 0,
              onReverse: () async => asked++,
              child: ListTile(title: Text('Eintrag $i')),
            ),
          ),
        ),
      ),
    );
    expect(find.byType(Dismissible), findsOneWidget);

    await tester.drag(find.text('Eintrag 0'), const Offset(-600, 0));
    await tester.pumpAndSettle();
    expect(asked, 1);
    expect(find.text('Eintrag 0'), findsOneWidget);

    await tester.drag(find.text('Eintrag 1'), const Offset(-600, 0));
    await tester.pumpAndSettle();
    expect(asked, 1);
  });

  testWidgets('a page has a large title and its "New" button top right', (tester) async {
    var added = false;
    await tester.pumpWidget(
      _app(
        AppPage(
          title: 'Schläge',
          actions: [AddAction(tooltip: 'Neu', onPressed: () => added = true)],
          body: GroupedList(
            header: '3 Schläge',
            itemCount: 30,
            itemBuilder: (context, i) => ListTile(title: Text('Schlag $i')),
          ),
        ),
      ),
    );
    expect(find.byType(SliverAppBar), findsOneWidget);
    expect(find.text('3 SCHLÄGE'), findsOneWidget);
    await tester.tap(find.byTooltip('Neu'));
    expect(added, isTrue);
    expect(find.byType(FloatingActionButton), findsNothing);
  });

  testWidgets('long facts go below their label', (tester) async {
    await tester.pumpWidget(
      _app(
        const Scaffold(
          body: FactGroup([
            ('Sorte', 'Riesling'),
            ('Notiz', 'Untere Zeilen bei Nässe nicht befahrbar, Zufahrt über den Feldweg'),
          ]),
        ),
      ),
    );
    final label = tester.getTopLeft(find.text('Sorte'));
    final value = tester.getTopLeft(find.text('Riesling'));
    expect(value.dy, closeTo(label.dy, 2));
    final noteLabel = tester.getTopLeft(find.text('Notiz'));
    final note = tester.getTopLeft(find.textContaining('Untere Zeilen'));
    expect(note.dy, greaterThan(noteLabel.dy + 10));
  });

  for (final (width, left) in [(390.0, 16.0), (1190.0, 251.0)]) {
    testWidgets('lists stay readable at $width points', (tester) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Readable(
            child: Scaffold(
              body: GroupedList(
                itemCount: 3,
                itemBuilder: (_, i) => ListTile(title: Text('Zeile $i')),
              ),
            ),
          ),
        ),
      );
      final row = tester.getRect(
        find.descendant(of: find.byType(GroupedCell), matching: find.byType(Material)).first,
      );
      // At most 720 wide in the middle, the usual margin on phones.
      expect(row.left, left);
      expect(row.width, width - 2 * left);
    });
  }
}
