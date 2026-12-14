import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/research/benchmark.dart';

Map<String, dynamic> _row({double? own, Map<String, dynamic>? others}) => {
  'key': 'pruning',
  'name': {'de': 'Rebschnitt', 'en': 'Pruning'},
  'own_akh_ha': own,
  'own_hours': 12.5,
  'own_area_ha': 0.5,
  'others': others,
  'thesis': [13.38, 9.98],
  'ktbl_min': 25,
  'ktbl_max': 40,
  'ktbl_note': 'Anschneiden',
};

void main() {
  test('reads a row and places the own value against KTBL', () {
    final row = BenchmarkRow.fromJson(
      _row(own: 20, others: {'farms': 3, 'median': 20, 'p25': 15, 'p75': 25}),
    );
    expect(row.label('en'), 'Pruning');
    expect(row.label('ro'), 'Rebschnitt');
    expect(row.others!.farms, 3);
    expect(row.thesis, [13.38, 9.98]);
    expect(row.againstKtbl(), -1);
    expect(BenchmarkRow.fromJson(_row(own: 30)).againstKtbl(), 0);
    expect(BenchmarkRow.fromJson(_row(own: 41)).againstKtbl(), 1);
    expect(BenchmarkRow.fromJson(_row()).againstKtbl(), isNull);
  });

  test('reads the comparison of a season', () {
    final b = Benchmark.fromJson({
      'season': 2026,
      'joined': false,
      'others_reachable': false,
      'min_farms': null,
      'rows': [
        _row(),
        {
          ..._row(),
          'key': 'mulching',
          'thesis': [0.56, 0.71],
          'ktbl_min': null,
          'ktbl_max': null,
        },
      ],
    });
    expect(b.rows.map((r) => r.key), ['pruning', 'mulching']);
    expect(b.rows.last.ktblMin, isNull);
  });
  test('reads the values per training group, also from an older server', () {
    final row = BenchmarkRow.fromJson({
      ..._row(own: 20),
      'by_training': [
        {
          'training': 'minimal',
          'own_akh_ha': 6.5,
          'own_hours': 6.5,
          'own_area_ha': 1.0,
          'others': {'farms': 5, 'median': 7, 'p25': 6, 'p75': 8},
        },
      ],
    });
    expect(row.byTraining.single.training, 'minimal');
    expect(row.byTraining.single.own, 6.5);
    expect(row.byTraining.single.others!.median, 7);
    expect(BenchmarkRow.fromJson(_row()).byTraining, isEmpty);
  });
}
