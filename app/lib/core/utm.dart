import 'dart:math' as math;

/// Easting and northing in metres.
typedef UtmPoint = ({double x, double y});

/// ETRS89 / UTM zone 32N (EPSG:25832), where distances are measured
/// (CLAUDE.md rule 7). Krüger series after Karney (2011), accurate to well
/// below a millimetre within the zone.
class Utm32 {
  Utm32._();

  static const _a = 6378137.0;
  static const _f = 1 / 298.257222101; // GRS80
  static const _k0 = 0.9996;
  static const _lon0 = 9.0;
  static const _falseEasting = 500000.0;

  static final _n = _f / (2 - _f);
  static final _bigA =
      _a / (1 + _n) * (1 + _n * _n / 4 + math.pow(_n, 4) / 64 + math.pow(_n, 6) / 256);
  static final _alpha = [
    _n / 2 - 2 * _n * _n / 3 + 5 * math.pow(_n, 3) / 16 + 41 * math.pow(_n, 4) / 180,
    13 * _n * _n / 48 - 3 * math.pow(_n, 3) / 5 + 557 * math.pow(_n, 4) / 1440,
    61 * math.pow(_n, 3) / 240 - 103 * math.pow(_n, 4) / 140,
    49561 * math.pow(_n, 4) / 161280,
  ];
  static final _e = math.sqrt(_f * (2 - _f));

  static double _atanh(double x) => 0.5 * math.log((1 + x) / (1 - x));

  static UtmPoint forward(double lat, double lon) {
    final phi = lat * math.pi / 180;
    final lambda = (lon - _lon0) * math.pi / 180;
    final sinPhi = math.sin(phi);
    final t = _sinh(_atanh(sinPhi) - _e * _atanh(_e * sinPhi));
    final xi = math.atan2(t, math.cos(lambda));
    final eta = _atanh(math.sin(lambda) / math.sqrt(1 + t * t));
    var x = eta;
    var y = xi;
    for (var j = 1; j <= _alpha.length; j++) {
      final a = _alpha[j - 1];
      x += a * math.cos(2 * j * xi) * _sinh(2 * j * eta);
      y += a * math.sin(2 * j * xi) * _cosh(2 * j * eta);
    }
    return (x: _falseEasting + _k0 * _bigA * x, y: _k0 * _bigA * y);
  }

  static double _sinh(double x) => (math.exp(x) - math.exp(-x)) / 2;

  static double _cosh(double x) => (math.exp(x) + math.exp(-x)) / 2;
}
