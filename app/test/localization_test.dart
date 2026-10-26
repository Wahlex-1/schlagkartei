import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// German is the reference language (CLAUDE.md rule 5): every other ARB file may
/// only contain keys that exist in German, and placeholders must match.
void main() {
  Map<String, dynamic> arb(String locale) =>
      jsonDecode(File('lib/l10n/app_$locale.arb').readAsStringSync()) as Map<String, dynamic>;

  Iterable<String> messageKeys(Map<String, dynamic> m) => m.keys.where((k) => !k.startsWith('@'));

  Set<String> placeholders(String message) =>
      RegExp(r'\{(\w+)[,}]').allMatches(message).map((m) => m.group(1)!).toSet();

  final de = arb('de');
  final others = Directory('lib/l10n')
      .listSync()
      .map((f) => RegExp(r'app_(\w+)\.arb$').firstMatch(f.path)?.group(1))
      .whereType<String>()
      .where((l) => l != 'de');

  for (final locale in others) {
    test('$locale has no keys unknown to German and matching placeholders', () {
      final other = arb(locale);
      for (final key in messageKeys(other)) {
        expect(de.containsKey(key), isTrue, reason: '$locale: unknown key $key');
        expect(
          placeholders(other[key] as String),
          placeholders(de[key] as String),
          reason: '$locale: placeholders of $key',
        );
      }
    });
  }
}
