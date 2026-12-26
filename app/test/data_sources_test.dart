import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/ui/shell/data_sources_screen.dart';

void main() {
  testWidgets('every source shows its notice with the current year', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('de'),
        home: const DataSourcesScreen(),
      ),
    );
    final year = DateTime.now().year;
    expect(
      find.text(
        '© GeoBasis-DE / LVermGeoRP $year, dl-de/by-2-0, www.lvermgeo.rlp.de [Daten bearbeitet]',
      ),
      findsOneWidget,
    );
    expect(find.text('basemap.de © GeoBasis-DE / BKG $year, CC BY 4.0'), findsOneWidget);
    expect(find.textContaining('doi:10.5073/20180906-075119'), findsOneWidget);
  });
}
