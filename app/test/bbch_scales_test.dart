import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/spray/bbch_scales.dart';

/// BVL code list of each scale.
const _lists = {
  BbchScale.general: '150',
  BbchScale.cereals: '151',
  BbchScale.maize: '152',
  BbchScale.rape: '153',
  BbchScale.beet: '156',
  BbchScale.potato: '157',
  BbchScale.vine: '164',
};

void main() {
  final bvl =
      jsonDecode(File('test/fixtures/bvl_bbch.json').readAsStringSync()) as Map<String, dynamic>;

  test('the scales hold exactly the stages of the BVL code lists', () {
    for (final MapEntry(key: scale, value: list) in _lists.entries) {
      final official = (bvl[list] as Map<String, dynamic>).keys.toSet();
      final own = [for (final s in bbchStages(scale)) s.code];
      expect(own, [...own]..sort(), reason: '$scale is in order');
      expect(own.toSet().length, own.length, reason: '$scale has no stage twice');
      expect(own.toSet().difference(official), isEmpty, reason: '$scale');
      // The monograph has no stage 39 for the vine, only the BVL list.
      expect(
        official.difference(own.toSet()),
        scale == BbchScale.vine ? {'39'} : isEmpty,
        reason: '$scale',
      );
    }
  });

  test('numbers in a description are those of the official one', () {
    final number = RegExp(r'\d+(?= ?%)');
    for (final MapEntry(key: scale, value: list) in _lists.entries) {
      final official = bvl[list] as Map<String, dynamic>;
      for (final s in bbchStages(scale)) {
        final own = {for (final m in number.allMatches(s.text)) m[0]};
        final theirs = {for (final m in number.allMatches(official[s.code] as String)) m[0]};
        expect(theirs.containsAll(own), isTrue, reason: '$scale ${s.code}: ${s.text}');
      }
    }
  });

  test('every principal stage in use has a heading', () {
    for (final scale in BbchScale.values) {
      expect(bbchHeadings(scale).keys.toSet(), {for (final s in bbchStages(scale)) s.principal});
    }
  });

  test('a crop finds its scale, all others the general one', () {
    const expected = {
      'VITVI': BbchScale.vine,
      'TRZAW': BbchScale.cereals,
      '3SPWC': BbchScale.cereals,
      'TRZAX': BbchScale.cereals,
      'ZEAMX': BbchScale.maize,
      'BEAVA': BbchScale.beet,
      'BRSNW': BbchScale.rape,
      'SOLTU': BbchScale.potato,
      'HELAN': BbchScale.general,
      'XXXXX': BbchScale.general,
    };
    expect({for (final code in expected.keys) code: bbchScaleOf(code)}, expected);
    expect(bbchText(BbchScale.vine, '65'), startsWith('Vollblüte'));
    expect(bbchText(BbchScale.vine, '39'), isNull);
  });
}
