import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/core/utm.dart';

void main() {
  test('matches PostGIS ST_Transform to EPSG:25832 within a centimetre', () {
    // Reference values from PostGIS 3 (ST_Transform 4326 -> 25832).
    const cases = [
      (49.0, 8.0, 426857.988, 5427937.523),
      (49.1801, 8.1234, 436115.117, 5447846.807),
      (48.0, 9.0, 500000.000, 5316300.224),
      (50.5, 6.5, 322708.034, 5597210.830),
    ];
    for (final (lat, lon, x, y) in cases) {
      final p = Utm32.forward(lat, lon);
      expect(p.x, closeTo(x, 0.01), reason: '$lat $lon');
      expect(p.y, closeTo(y, 0.01), reason: '$lat $lon');
    }
  });
}
