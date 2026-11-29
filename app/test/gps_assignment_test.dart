import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:schlagkartei/core/utm.dart';
import 'package:schlagkartei/plots/geometry.dart';
import 'package:schlagkartei/work/gps_assignment.dart';

// A local metre grid in the Palatinate; small plots near the origin keep the
// difference to UTM (scale, grid convergence) well below the buffer.
const _lat0 = 49.15;
const _lon0 = 8.05;
const _mPerDegLat = 111200.0;
final _mPerDegLon = 111320.0 * math.cos(_lat0 * math.pi / 180);

LatLng _at(double x, double y) => LatLng(_lat0 + y / _mPerDegLat, _lon0 + x / _mPerDegLon);

List<LatLng> _rect(double x0, double y0, double x1, double y1) => [
  _at(x0, y0),
  _at(x1, y0),
  _at(x1, y1),
  _at(x0, y1),
  _at(x0, y0),
];

final _t0 = DateTime.utc(2026, 6, 1, 6);

DateTime _ts(int s) => _t0.add(Duration(seconds: s));

TrackPoint _point(int s, double x, double y, {double accuracy = 4}) {
  final p = _at(x, y);
  return TrackPoint(ts: _ts(s), lat: p.latitude, lon: p.longitude, accuracyM: accuracy);
}

// A: 0..50 × 0..30, B right next to it: 50..100 × 0..30 (border at x = 50),
// C: 0..50 × 200..250 with a hole 20..30 × 220..230.
final _shapes = [
  PlotShape('A', [PolygonRings(_rect(0, 0, 50, 30))]),
  PlotShape('B', [PolygonRings(_rect(50, 0, 100, 30))]),
  PlotShape('C', [
    PolygonRings(_rect(0, 200, 50, 250), [_rect(20, 220, 30, 230)]),
  ]),
];

GpsAssigner _assigner([GpsParams params = const GpsParams()]) => GpsAssigner(
  index: PlotIndex(_shapes, bufferM: params.bufferM),
  params: params,
);

/// Feeds a point every 5 s from [from] to [to] (inclusive) at (x, y).
void _drive(GpsAssigner a, int from, int to, double x, double y) {
  for (var s = from; s <= to; s += 5) {
    a.add(_point(s, x, y));
  }
}

void main() {
  group('PlotShape', () {
    test('inside, buffer and hole', () {
      final a = _shapes[0], c = _shapes[2];
      UtmPoint utm(double x, double y) {
        final p = _at(x, y);
        return Utm32.forward(p.latitude, p.longitude);
      }

      expect(a.contains(utm(25, 15), 3), isTrue);
      expect(a.contains(utm(-1.5, 15), 3), isTrue, reason: 'headland within the buffer');
      expect(a.contains(utm(-1.5, 15), 0), isFalse);
      expect(a.contains(utm(-6, 15), 3), isFalse);
      expect(c.contains(utm(10, 210), 3), isTrue);
      expect(c.contains(utm(25, 225), 3), isFalse, reason: 'in the hole, far from its edge');
      expect(c.contains(utm(21.5, 225), 3), isTrue, reason: 'near the edge of the hole');
    });

    test('index finds only nearby plots', () {
      final index = PlotIndex(_shapes, bufferM: 3);
      final p = _at(50, 15);
      expect(index.plotsAt(Utm32.forward(p.latitude, p.longitude), 3), {'A', 'B'});
      final far = _at(500, 500);
      expect(index.plotsAt(Utm32.forward(far.latitude, far.longitude), 3), isEmpty);
    });
  });

  group('GpsAssigner', () {
    test('a short pass does not count', () {
      final a = _assigner();
      _drive(a, 0, 10, 25, 15); // 10 s in A
      _drive(a, 15, 60, 25, 100); // outside
      expect(a.finish(), isEmpty);
    });

    test('entering counts back to the first point', () {
      final a = _assigner();
      _drive(a, 0, 10, 25, 15);
      expect(a.activePlots, isEmpty);
      a.add(_point(15, 25, 15));
      expect(a.activePlots, {'A'});
      _drive(a, 20, 120, 25, 15);
      final visits = a.finish();
      expect(visits, hasLength(1));
      expect(visits.single.start, _ts(0));
      expect(visits.single.end, _ts(120));
    });

    test('three points are needed even over a long time', () {
      final a = _assigner();
      a
        ..add(_point(0, 25, 15))
        ..add(_point(20, 25, 15));
      expect(a.activePlots, isEmpty);
      a.add(_point(25, 25, 15));
      expect(a.activePlots, {'A'});
    });

    test('leaving after 30 s without a point in the plot', () {
      final a = _assigner();
      _drive(a, 0, 120, 25, 15);
      _drive(a, 125, 150, 25, 100);
      expect(a.activePlots, {'A'}, reason: 'only 30 s since the last point');
      a.add(_point(155, 25, 100));
      expect(a.activePlots, isEmpty);
      expect(a.visits.single.end, _ts(120));
    });

    test('one valid point outside resets a candidate', () {
      final a = _assigner();
      _drive(a, 0, 10, 25, 15);
      a.add(_point(12, 25, 100));
      _drive(a, 15, 25, 25, 15);
      expect(a.activePlots, isEmpty);
      a.add(_point(30, 25, 15));
      expect(a.activePlots, {'A'});
      expect(a.finish().single.start, _ts(15));
    });

    test('inaccurate points are ignored', () {
      final a = _assigner();
      _drive(a, 0, 10, 25, 15);
      a
        ..add(_point(12, 25, 100, accuracy: 40)) // would reset the candidate
        ..add(_point(15, 25, 15, accuracy: 40)); // would complete it
      expect(a.activePlots, isEmpty);
      a.add(_point(20, 25, 15));
      expect(a.activePlots, {'A'});
      expect(a.finish().single.start, _ts(0));
    });

    test('a long signal gap splits the visit, a short one does not', () {
      final long = _assigner();
      _drive(long, 0, 60, 25, 15);
      _drive(long, 200, 260, 25, 15);
      expect(long.finish().map((v) => (v.start, v.end)), [(_ts(0), _ts(60)), (_ts(200), _ts(260))]);

      final short = _assigner();
      _drive(short, 0, 60, 25, 15);
      _drive(short, 80, 140, 25, 15);
      expect(short.finish().map((v) => (v.start, v.end)), [(_ts(0), _ts(140))]);
    });

    test('the border row counts for both plots', () {
      final a = _assigner();
      _drive(a, 0, 60, 50, 15);
      expect(a.activePlots, {'A', 'B'});
      _drive(a, 65, 120, 75, 15); // on into B
      final visits = a.finish();
      final byPlot = {for (final v in visits) v.plotId: v};
      expect(byPlot['A']!.end, _ts(60));
      expect(byPlot['B']!.start, _ts(0));
      expect(byPlot['B']!.end, _ts(120));
    });

    test('points out of order are dropped', () {
      final a = _assigner();
      _drive(a, 0, 30, 25, 15);
      a.add(_point(10, 25, 100));
      expect(a.activePlots, {'A'});
    });

    test('parameters round-trip as JSON', () {
      const p = GpsParams(bufferM: 5, enterPoints: 4, exitAfter: Duration(seconds: 45));
      final back = GpsParams.fromJson(p.toJson());
      expect(back.bufferM, 5);
      expect(back.enterPoints, 4);
      expect(back.exitAfter, const Duration(seconds: 45));
      expect(back.enterDwell, const Duration(seconds: 15));
    });
  });

  group('allocateTime', () {
    PlotVisit visit(String id, int from, int to) =>
        PlotVisit(plotId: id, start: _ts(from), end: _ts(to));

    test('the way between plots belongs to the next plot', () {
      final out = allocateTime([visit('A', 0, 100), visit('B', 130, 200)], sessionStart: _ts(-20));
      expect(out.map((v) => (v.plotId, v.fieldTime.inSeconds, v.transitTime.inSeconds)), [
        ('A', 100, 20),
        ('B', 70, 30),
      ]);
    });

    test('shared time is split equally and adds up to the real time', () {
      final out = allocateTime([visit('A', 0, 100), visit('B', 50, 150)]);
      expect(out.map((v) => v.fieldTime.inSeconds), [75, 75]);
      final total = out.fold(Duration.zero, (s, v) => s + v.fieldTime + v.transitTime);
      expect(total, const Duration(seconds: 150));
    });

    test('a way to plots starting together is split as well', () {
      final out = allocateTime([visit('A', 0, 60), visit('B', 100, 160), visit('C', 100, 130)]);
      expect(out.map((v) => (v.plotId, v.fieldTime.inSeconds, v.transitTime.inSeconds)), [
        ('A', 60, 0),
        ('B', 45, 20),
        ('C', 15, 20),
      ]);
    });

    test('from track to booking', () {
      final a = _assigner();
      _drive(a, 0, 120, 25, 15); // A
      _drive(a, 125, 175, 25, 100); // headland, way over
      _drive(a, 180, 300, 75, 15); // B
      final out = allocateTime(a.finish(), sessionStart: _ts(0));
      expect(out.map((v) => (v.plotId, v.fieldTime.inSeconds, v.transitTime.inSeconds)), [
        ('A', 120, 0),
        ('B', 120, 60),
      ]);
    });
  });

  test('track point from the server is read in UTC', () {
    final p = TrackPoint.fromJson({
      'ts': '2026-11-01T09:30:00+01:00',
      'lat': 49.1,
      'lon': 8.0,
      'accuracy_m': 4,
      'speed_mps': null,
    });
    expect(p.ts, DateTime.utc(2026, 11, 1, 8, 30));
    expect(p.ts.isUtc, isTrue);
    expect(p.accuracyM, 4.0);
    expect(p.speedMps, isNull);
  });
}
