import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/core/languages.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';

Map<String, dynamic> _arb(String language) =>
    jsonDecode(File('lib/l10n/app_$language.arb').readAsStringSync()) as Map<String, dynamic>;

Set<String> _keys(Map<String, dynamic> arb) => arb.keys.where((k) => !k.startsWith('@')).toSet();

void main() {
  test('every language of the selection has its ARB file and all German texts', () {
    final german = _keys(_arb('de'));
    expect(
      AppLocalizations.supportedLocales.map((l) => l.languageCode).toSet(),
      uiLanguages.keys.toSet(),
    );
    for (final language in translatedLanguages) {
      final keys = _keys(_arb(language));
      expect(german.difference(keys), isEmpty, reason: '$language is missing texts');
      expect(keys.difference(german), isEmpty, reason: '$language has unknown texts');
    }
  });

  test('Polish and Romanian plurals follow their own rules', () {
    final pl = lookupAppLocalizations(const Locale('pl'));
    expect(pl.plotsSummary(1, '1 ha'), '1 działka · 1 ha');
    expect(pl.plotsSummary(3, '1 ha'), '3 działki · 1 ha');
    expect(pl.plotsSummary(5, '1 ha'), '5 działek · 1 ha');
    final ro = lookupAppLocalizations(const Locale('ro'));
    expect(ro.maintenanceDays(1), '1 zi');
    expect(ro.maintenanceDays(5), '5 zile');
    expect(ro.maintenanceDays(25), '25 de zile');
  });
}
