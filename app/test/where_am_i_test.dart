import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/work/gps_assignment.dart';
import 'package:schlagkartei/work/gps_live.dart';
import 'package:schlagkartei/work/where_am_i.dart';

class _Source implements LocationSource {
  _Source(this.access);

  final LocationAccess access;
  final controller = StreamController<TrackPoint>.broadcast();

  @override
  Future<LocationAccess> ensureAccess() async => access;

  @override
  Stream<TrackPoint> positions(GpsParams params) => throw StateError('no recording on the map');

  @override
  Stream<TrackPoint> foregroundPositions() => controller.stream;
}

TrackPoint _at(double lat) =>
    TrackPoint(ts: DateTime.utc(2026, 11, 3, 10), lat: lat, lon: 8.06, accuracyM: 5);

void main() {
  test('shows the position on request and forgets it when switched off', () async {
    final source = _Source(LocationAccess.granted);
    final me = WhereAmI(source);
    final fixes = <TrackPoint>[];
    me.onFirstFix = fixes.add;

    expect(me.on, isFalse);
    expect(source.controller.hasListener, isFalse);
    expect(await me.start(), LocationAccess.granted);
    expect(me.on, isTrue);

    source.controller
      ..add(_at(49.1))
      ..add(_at(49.2));
    await pumpEventQueue();
    expect(me.position?.lat, 49.2);
    // Centred once, then the map stays where the person moves it.
    expect(fixes.map((p) => p.lat), [49.1]);

    me.stop();
    expect(me.on, isFalse);
    expect(me.position, isNull);
    expect(source.controller.hasListener, isFalse);
    me.dispose();
  });

  test('stays off without permission or without location on the device', () async {
    final denied = WhereAmI(_Source(LocationAccess.denied));
    expect(await denied.start(), LocationAccess.denied);
    expect(denied.on, isFalse);

    final none = WhereAmI(null);
    expect(await none.start(), LocationAccess.denied);
    expect(none.on, isFalse);
  });
}
