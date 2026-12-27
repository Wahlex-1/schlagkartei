import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/api/plot_admin_api.dart';
import 'package:schlagkartei/ui/widgets/district_search.dart';

void main() {
  testWidgets('hits open below the field, which keeps the focus', (tester) async {
    District? chosen;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DistrictSearch(
            search: (text) async => [
              const District(number: '1', name: 'Testdorf', county: 'Kreis'),
              const District(number: '2', name: 'Testhausen', county: 'Kreis'),
            ],
            onSelected: (d) => chosen = d,
            decoration: const InputDecoration(),
          ),
        ),
      ),
    );
    final input = find.byType(EditableText);
    bool focused() => tester.widget<EditableText>(input).focusNode.hasFocus;
    await tester.enterText(find.byType(TextField), 'T');
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsNothing);
    await tester.enterText(find.byType(TextField), 'Te');
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsNWidgets(2));
    expect(focused(), isTrue);

    await tester.tap(find.text('Testhausen'));
    await tester.pumpAndSettle();
    expect((chosen!.number, find.byType(ListTile).evaluate().length), ('2', 0));
    expect(tester.widget<EditableText>(input).controller.text, 'Testhausen');
  });
}
