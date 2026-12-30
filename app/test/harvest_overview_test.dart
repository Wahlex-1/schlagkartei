import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/auth/session.dart';
import 'package:schlagkartei/core/time.dart';
import 'package:schlagkartei/farm/modules.dart';
import 'package:schlagkartei/harvest/harvest.dart';
import 'package:schlagkartei/ui/products/product_texts.dart';

import 'support/overview_farm.dart';

/// The harvest on the start page (ADR-131).
void main() {
  setUpAll(AppTime.init);

  Future<void> show(
    WidgetTester tester, {
    Role role = Role.staff,
    FarmModules modules = const FarmModules(research: false),
    bool recorded = true,
  }) async {
    tester.view.physicalSize = const Size(400, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final today = berlinToday();
    final farm = OverviewFarm(
      role: role,
      modules: modules,
      plots: [plot('p1', 'Kirchberg')],
      harvest: [
        if (recorded)
          HarvestLoad(
            id: 'a',
            harvestedOn: today,
            season: harvestSeasonOf(today),
            netKg: 12000,
            parts: const [HarvestPart(plotId: 'p1', share: 1, areaM2: 8000, kg: 12000)],
            split: HarvestSplit.manual,
            createdBy: 'me',
          ),
      ],
    );
    await tester.pumpWidget(farm.app());
    await tester.pumpAndSettle();
  }

  testWidgets('shows the amount of the year and the way to a new load', (tester) async {
    await show(tester);
    expect(find.text('12,0 t'), findsOneWidget);
    expect(find.text('15.000 kg/ha · vorläufig'), findsOneWidget);
    expect(find.text('Fuhre eintragen'), findsOneWidget);
  });

  testWidgets('stays away without a load, without the module and for seasonal workers', (
    tester,
  ) async {
    await show(tester, recorded: false);
    expect(find.text('Alles zur Ernte'), findsNothing);
    expect(find.text('Fuhre eintragen'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await show(tester, modules: const FarmModules(research: false, harvest: false));
    expect(find.text('Alles zur Ernte'), findsNothing);
    expect(find.text('Fuhre eintragen'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await show(tester, role: Role.seasonal);
    expect(find.text('Alles zur Ernte'), findsNothing);
    expect(find.text('Fuhre eintragen'), findsNothing);
  });
}
