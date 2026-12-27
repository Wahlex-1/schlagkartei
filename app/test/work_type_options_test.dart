import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/ui/widgets/select_field.dart';
import 'package:schlagkartei/ui/work/work_type_options.dart';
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

Future<List<SelectOption<String?>>> _menu(WidgetTester tester, List<WorkTypeInfo> types) async {
  late List<SelectOption<String?>> menu;
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('de'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) {
          menu = workTypeOptions(context, types);
          return const SizedBox();
        },
      ),
    ),
  );
  return menu;
}

void main() {
  testWidgets('work types come under their group, own ones last (ADR-097)', (tester) async {
    final menu = await _menu(tester, [
      _type('Vogelnetze', null),
      _type('Kreiseln', WorkGroup.soil),
      _type('Rebschnitt', WorkGroup.pruning),
      _type('Fräsen', WorkGroup.soil),
    ]);
    expect(menu.map((o) => (o.group, o.label)), [
      ('Rebschnitt & Holz', 'Rebschnitt'),
      ('Bodenbearbeitung', 'Fräsen'),
      ('Bodenbearbeitung', 'Kreiseln'),
      ('Eigene', 'Vogelnetze'),
    ]);
  });

  testWidgets('without groups (older server) a plain list', (tester) async {
    final menu = await _menu(tester, [_type('Mulchen', null), _type('Heften', null)]);
    expect(menu.map((o) => (o.group, o.label)), [(null, 'Heften'), (null, 'Mulchen')]);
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
              builder: (context) => SelectField<String>(
                label: 'Arbeitsart',
                value: long.id,
                options: workTypeOptions(context, [long]),
                onChanged: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    await tester.tap(find.byType(SelectField<String>));
    await tester.pumpAndSettle();
    expect(find.text('Abbrechen').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
