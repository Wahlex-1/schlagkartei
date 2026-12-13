import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/ui/work/work_type_menu.dart';
import 'package:schlagkartei/work/work_master.dart';

WorkTypeInfo _type(String de, WorkGroup? group) => WorkTypeInfo(
  id: de,
  names: {'de': de},
  category: WorkCategory.machine,
  countsArea: true,
  active: true,
  version: 1,
  group: group,
);

Future<WorkTypeMenu<String>> _menu(WidgetTester tester, List<WorkTypeInfo> types) async {
  late WorkTypeMenu<String> menu;
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('de'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) {
          menu = WorkTypeMenu(context, types, (t) => t.id);
          return const SizedBox();
        },
      ),
    ),
  );
  return menu;
}

String _label(DropdownMenuItem<String> item) {
  final child = item.child;
  final text = child is Padding ? child.child! as Text : child as Text;
  return item.enabled ? text.data! : '# ${text.data}';
}

void main() {
  testWidgets('work types come under their group, own ones last (ADR-097)', (tester) async {
    final menu = await _menu(tester, [
      _type('Vogelnetze', null),
      _type('Kreiseln', WorkGroup.soil),
      _type('Rebschnitt', WorkGroup.pruning),
      _type('Fräsen', WorkGroup.soil),
    ]);
    expect(menu.items.map(_label), [
      '# Rebschnitt & Holz',
      'Rebschnitt',
      '# Bodenbearbeitung',
      'Fräsen',
      'Kreiseln',
      '# Eigene',
      'Vogelnetze',
    ]);
    expect(menu.selected, hasLength(menu.items.length));
  });

  testWidgets('without groups (older server) a plain list', (tester) async {
    final menu = await _menu(tester, [_type('Mulchen', null), _type('Heften', null)]);
    expect(menu.items.map(_label), ['Heften', 'Mulchen']);
  });
}
