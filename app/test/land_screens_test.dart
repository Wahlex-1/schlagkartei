import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/auth/auth_controller.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/land/land.dart';
import 'package:schlagkartei/ui/land/land_detail_screens.dart';
import 'package:schlagkartei/ui/land/land_forms.dart';
import 'package:schlagkartei/ui/land/land_texts.dart';

final _data = LandData(
  parcels: const [
    LandParcel(
      id: 'own',
      districtNumber: '9001',
      district: 'Testdorf',
      parcelNumber: '100',
      tenure: Tenure.owned,
      areaM2: 2000,
      plots: ['Kreuz'],
      version: 1,
    ),
    LandParcel(
      id: 'leased',
      districtNumber: '9001',
      district: 'Testdorf',
      parcelNumber: '101/2',
      tenure: Tenure.leased,
      areaM2: 9157,
      version: 1,
    ),
    LandParcel(
      id: 'worked',
      districtNumber: '9001',
      district: 'Testdorf',
      parcelNumber: '103',
      tenure: Tenure.swappedIn,
      version: 1,
    ),
  ],
  lessors: const [Lessor(id: 'erika', name: 'Muster Erika', version: 1)],
  agreements: const [
    Agreement(
      id: 'contract',
      kind: AgreementKind.written,
      title: 'Pachtvertrag Muster',
      files: [
        AgreementFile(
          id: 'f',
          agreementId: 'contract',
          filename: 'Muster.pdf',
          contentType: 'application/pdf',
          sizeBytes: 2048,
        ),
      ],
      version: 1,
    ),
  ],
  leases: [
    Lease(
      id: 'lease',
      landParcelId: 'leased',
      lessorId: 'erika',
      agreementId: 'contract',
      status: LeaseStatus.renewed,
      endsOn: DateTime(2021, 11, 11),
      currentEnd: DateTime(2027, 11, 11),
      renewsYears: 1,
      rentPerA: 6,
      yearlyRent: 549.42,
      version: 1,
    ),
  ],
  swaps: const [
    PloughSwap(
      id: 'swap',
      givenParcelId: 'own',
      receivedParcelId: 'worked',
      partner: 'Nachbar Hans',
      compensationPerYear: 50,
      compensationPayer: CompensationPayer.farm,
      note: 'per Handschlag',
      version: 1,
    ),
  ],
);

Future<void> _pump(WidgetTester tester, Widget screen) async {
  tester.view.physicalSize = const Size(1000, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        servicesProvider.overrideWithValue(null),
        landDataProvider.overrideWith((ref) async => _data),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('de'),
        home: screen,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a parcel shows its lease with contract and the swap', (tester) async {
    await _pump(tester, const LandParcelScreen(parcelId: 'leased'));
    expect(find.text('Muster Erika'), findsOneWidget);
    expect(find.textContaining('stillschweigend verlängert'), findsOneWidget);
    expect(find.textContaining('549,42'), findsOneWidget);
    expect(find.text('Pachtvertrag Muster'), findsOneWidget);

    await _pump(tester, const LandParcelScreen(parcelId: 'own'));
    expect(find.textContaining('Testdorf 100'), findsOneWidget);
    expect(find.textContaining('mit Nachbar Hans'), findsOneWidget);
    expect(find.textContaining('wir zahlen 50,00'), findsOneWidget);
    // No agreement yet: both ways to add one.
    expect(find.text('Vertrag hochladen'), findsOneWidget);
    expect(find.text('Mündliche Vereinbarung'), findsOneWidget);
  });

  testWidgets('the forms open with their values', (tester) async {
    await _pump(tester, const LeaseFormScreen(leaseId: 'lease'));
    expect(find.text('Pacht bearbeiten'), findsOneWidget);
    expect(find.widgetWithText(TextField, '6'), findsOneWidget);

    await _pump(tester, const SwapFormScreen(swapId: 'swap'));
    expect(find.widgetWithText(TextField, 'Nachbar Hans'), findsOneWidget);

    await _pump(tester, const AgreementScreen(agreementId: 'contract'));
    expect(find.text('Muster.pdf'), findsOneWidget);

    await _pump(tester, const LessorScreen(lessorId: 'erika'));
    expect(find.text('Testdorf 101/2'), findsOneWidget);
  });
}
