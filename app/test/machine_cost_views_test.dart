import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/reports/machine_costs.dart';
import 'package:schlagkartei/reports/report.dart';
import 'package:schlagkartei/ui/reports/machine_rate_view.dart';
import 'package:schlagkartei/ui/reports/machine_usage.dart';

Widget _app(Widget child) => ProviderScope(
  overrides: [machineHoursProvider.overrideWith((ref) async => const <MachineHoursInfo>[])],
  child: MaterialApp(
    locale: const Locale('de'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: SingleChildScrollView(child: child)),
  ),
);

void main() {
  testWidgets('the rate is shown as in the course scheme', (tester) async {
    final rate = MachineRateInfo.fromJson({
      'machine_id': 'T',
      'entered_rate': null,
      'depreciation': 5500,
      'interest': 2625,
      'housing': 800,
      'insurance': 400,
      'fixed_per_year': 9325,
      'annual_hours': 400,
      'repair_per_h': 4,
      'fuel_l_per_h': 6,
      'fuel_per_h': 10.98,
      'running_per_h': 14.98,
      'rate': 38.29,
    });
    await tester.pumpWidget(_app(MachineRateView(rate: rate)));
    expect(find.text('Abschreibung'), findsOneWidget);
    expect(find.text('9.325,00 €'), findsOneWidget);
    expect(find.text('Feste Kosten je Stunde (bei 400 h/Jahr)'), findsOneWidget);
    expect(find.text('23,31 €/h'), findsOneWidget);
    expect(find.text('Diesel und Öl je Stunde (6 l/h)'), findsOneWidget);
    expect(find.text('38,29 €/h'), findsOneWidget);
  });

  testWidgets('use per machine with an under-recovery and the meter gap', (tester) async {
    final data = ReportData.fromJson({
      'first_day': '2025-11-01',
      'last_day': '2026-10-31',
      'include_transit': true,
      'labour': const <Object>[],
      'machines': const <Object>[],
      'machine_years': [
        {
          'machine_id': 'T',
          'recorded_hours': 100,
          'added_hours': 0,
          'added_cost': 0,
          'added_hours_without_rate': 0,
          'meter_hours': 130,
          'planned_hours': 400,
          'rate': 35.29,
          'rate_entered': false,
          'fixed_cost': 9325,
          'running_per_h': 11.98,
          'charged': 3529,
          'actual_cost': 10523,
        },
      ],
      'material': const <Object>[],
      'plots': const <Object>[],
      'varieties': const <String, String>{},
      'work_types': const <String, Object>{},
      'machine_names': {'T': 'Fendt 209'},
      'products': const <String, Object>{},
    });
    await tester.pumpWidget(_app(MachineUsageSection(data: data, onChanged: () {})));
    await tester.pump();
    expect(find.text('Fendt 209'), findsOneWidget);
    expect(find.textContaining('Geplant 400,0 h'), findsOneWidget);
    expect(find.textContaining('tatsächlich 105,23 €/h'), findsOneWidget);
    expect(find.textContaining('Unterdeckung 6.994,00 €'), findsOneWidget);
    expect(find.text('30,0 h laut Zähler nachtragen'), findsOneWidget);
  });
}
