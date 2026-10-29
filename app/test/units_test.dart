import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:schlagkartei/core/units.dart';

void main() {
  setUpAll(() => initializeDateFormatting('de'));

  test('small areas are shown in ares, large ones in hectares', () {
    expect(Units.area(3864, 'de'), '38,6 a');
    expect(Units.area(16220, 'de'), '1,62 ha');
    expect(Units.area(123456, 'de'), '12,35 ha');
  });

  test('hectares and square metres use German separators', () {
    expect(Units.hectares(3864, 'de'), '0,39 ha');
    expect(Units.squareMetres(11740, 'de'), '11.740 m²');
  });
}
