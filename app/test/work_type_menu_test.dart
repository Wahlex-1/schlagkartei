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

  testWidgets('a long work type fits a small phone with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final long = _type('Pielęgnacja międzyrzędzi mechaniczna z obsypywaniem', WorkGroup.soil);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('de'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.6)),
          child: child!,
        ),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: Builder(
              builder: (context) {
                final menu = WorkTypeMenu(context, [long], (t) => t.id);
                return DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: long.id,
                  decoration: const InputDecoration(labelText: 'Arbeitsart'),
                  items: menu.items,
                  selectedItemBuilder: (_) => menu.selected,
                  onChanged: (_) {},
                );
              },
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
