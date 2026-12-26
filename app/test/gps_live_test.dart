import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:schlagkartei/data/database.dart';
import 'package:schlagkartei/plots/geometry.dart';
import 'package:schlagkartei/work/gps_assignment.dart';
import 'package:schlagkartei/work/gps_live.dart';
import 'package:schlagkartei/work/live_work.dart';
import 'package:schlagkartei/work/motion.dart';
import 'package:schlagkartei/work/work_session.dart';

const _lat0 = 49.15;
const _lon0 = 8.05;
final _mPerDegLon = 111320.0 * math.cos(_lat0 * math.pi / 180);

LatLng _at(double x, double y) => LatLng(_lat0 + y / 111200.0, _lon0 + x / _mPerDegLon);

final _t0 = DateTime.utc(2026, 6, 1, 6);

TrackPoint _p(int s, double x, double y) {
  final p = _at(x, y);
  return TrackPoint(
    ts: _t0.add(Duration(seconds: s)),
    lat: p.latitude,
    lon: p.longitude,
    accuracyM: 4,
  );
}

final _index = PlotIndex([
  PlotShape('A', [
    PolygonRings([_at(0, 0), _at(50, 0), _at(50, 30), _at(0, 30), _at(0, 0)]),
  ]),
], bufferM: 3);

class _FakeMotion implements MotionSource {
  MotionWindow? window;
  var stopped = false;

  @override
  Future<void> Function() feed(MotionWindow window) {
    this.window = window;
    return () async => stopped = true;
  }
}

class _FakeSource implements LocationSource {
  GpsParams? params;

  final controller = StreamController<TrackPoint>.broadcast();
  var listening = 0;

  @override
  Future<LocationAccess> ensureAccess() async => LocationAccess.granted;

  @override
  Stream<TrackPoint> positions(GpsParams params) {
    this.params = params;
    listening++;
    return controller.stream;
  }

  @override
  Stream<TrackPoint> foregroundPositions() => controller.stream;
}

void main() {
  group('LiveWork with GPS', () {
    test('records without plot, keeps its id and knows its pauses', () {
      var work = LiveWork.start(
        crewUserIds: const ['u'],
        workTypeId: 'w',
        plotId: 'ignored',
        gps: true,
        now: _t0,
      );
      expect(work.current?.plotId, isNull);
      work = work.pause(_t0.add(const Duration(minutes: 10)));
      work = work.switchTo(null, _t0.add(const Duration(minutes: 15)));
      final back = LiveWork.fromJson(work.toJson());
      expect(back.sessionId, work.sessionId);
      expect(back.gps, isTrue);
      expect(back.pauses(_t0.add(const Duration(minutes: 20))), [
        (_t0.add(const Duration(minutes: 10)), _t0.add(const Duration(minutes: 15))),
      ]);
    });
  });

  test('tapped on the map: time without a plot is the way to the next plot', () {
    DateTime at(int min) => _t0.add(Duration(minutes: min));
    var work = LiveWork.start(crewUserIds: const ['u'], workTypeId: 'w', now: at(0));
    expect(work.current?.plotId, isNull);
    work = work.switchTo('A', at(10)).switchTo(null, at(40)).switchTo('B', at(45));
    work = work.switchTo(null, at(70));
    final booked = liveBookings(work, at(80), countsArea: true);
    expect(booked.map((b) => (b.part.plotId, b.transit.inMinutes)), [('A', 10), ('B', 5)]);
    expect(booked.last.part.endedAt, at(70), reason: 'the way home is dropped');

    final workshop = liveBookings(work, at(80), countsArea: false);
    expect(workshop.map((b) => b.part.plotId), [null, 'A', null, 'B', null]);
    expect(workshop.every((b) => b.transit == Duration.zero), isTrue);
  });

  test('a pause is no transit time', () {
    final out = allocateTime(
      [
        PlotVisit(plotId: 'A', start: _t0, end: _t0.add(const Duration(seconds: 100))),
        PlotVisit(
          plotId: 'B',
          start: _t0.add(const Duration(seconds: 400)),
          end: _t0.add(const Duration(seconds: 500)),
        ),
      ],
      paused: [(_t0.add(const Duration(seconds: 150)), _t0.add(const Duration(seconds: 350)))],
    );
    expect(out.last.transitTime, const Duration(seconds: 100));
  });

  test('state while running and at the end', () {
    final work = LiveWork.start(
      crewUserIds: const ['u'],
      workTypeId: 'w',
      gps: true,
      now: _t0.subtract(const Duration(seconds: 60)),
    );
    final points = [for (var s = 0; s <= 120; s += 5) _p(s, 25, 15)];
    final running = gpsState(
      work: work,
      points: points,
      index: _index,
      params: const GpsParams(),
      now: _t0.add(const Duration(seconds: 125)),
    );
    expect(running.activePlots, {'A'});
    expect(running.visits.single.fieldTime, const Duration(seconds: 120));
    expect(running.visits.single.transitTime, const Duration(seconds: 60));
    final done = gpsState(
      work: work,
      points: points,
      index: _index,
      params: const GpsParams(),
      now: _t0.add(const Duration(seconds: 200)),
      finished: true,
    );
    expect(done.activePlots, {'A'}, reason: 'still in A at the last point');
    expect(done.visits.single.end, _t0.add(const Duration(seconds: 120)));
  });

  test('GPS entries carry their times, other entries leave them to the server', () {
    const bookings = WorkBookings(userId: 'u');
    final gps = bookings.create(
      crewUserIds: const ['u'],
      workTypeId: 'w',
      source: 'gps',
      id: 'fixed',
      startedAt: _t0,
      endedAt: _t0.add(const Duration(hours: 1)),
      segments: [
        WorkSegment(
          plotId: 'A',
          plotAreaM2: 1500,
          startedAt: _t0.add(const Duration(minutes: 5)),
          endedAt: _t0.add(const Duration(minutes: 50)),
          fieldTime: const Duration(minutes: 30),
          transitTime: const Duration(minutes: 5),
        ),
      ],
    );
    final payload = gps.toPayload();
    expect(gps.id, 'fixed');
    expect(payload['started_at'], _t0.toIso8601String());
    final record = (payload['records']! as List).single as Map<String, Object?>;
    expect(record['field_time_s'], 1800);
    expect(record['transit_time_s'], 300);
    expect(gps.fieldTime, const Duration(minutes: 30));
    expect(bookings.reversal(gps).records.single.fieldTimeS, 1800);

    final manual = bookings.create(
      crewUserIds: const ['u'],
      workTypeId: 'w',
      segments: [WorkSegment(startedAt: _t0, endedAt: _t0.add(const Duration(hours: 1)))],
    );
    final m = (manual.toPayload()['records']! as List).single as Map<String, Object?>;
    expect(m.containsKey('field_time_s'), isFalse);
    expect(m.containsKey('transit_time_s'), isFalse);
  });

  test('overlapping plots are fine from GPS only', () {
    final segments = [
      WorkSegment(plotId: 'A', startedAt: _t0, endedAt: _t0.add(const Duration(minutes: 10))),
      WorkSegment(
        plotId: 'B',
        startedAt: _t0.add(const Duration(minutes: 5)),
        endedAt: _t0.add(const Duration(minutes: 15)),
      ),
    ];
    expect(checkSegments(segments, countsArea: true), isNotEmpty);
    expect(checkSegments(segments, countsArea: true, mayOverlap: true), isEmpty);
  });

  group('on the device', () {
    late AppDatabase db;
    setUp(() => db = AppDatabase(NativeDatabase.memory()));
    tearDown(() => db.close());

    test('points are recorded only while GPS work runs', () async {
      final store = LiveWorkStore(db);
      final tracks = TrackStore(db);
      final source = _FakeSource();
      final recorder = GpsRecorder(liveWork: store, tracks: tracks, source: source)..start();
      var work = LiveWork.start(crewUserIds: const ['u'], workTypeId: 'w', gps: true, now: _t0);
      await store.save(work);
      await pumpEventQueue();
      source.controller.add(_p(0, 25, 15));
      await pumpEventQueue();
      work = work.pause(_t0.add(const Duration(seconds: 10)));
      await store.save(work);
      await pumpEventQueue();
      source.controller.add(_p(20, 25, 15)); // during the pause
      await pumpEventQueue();
      expect(await tracks.points(work.sessionId), hasLength(1));
      expect(source.listening, 1);
      await recorder.dispose();
    });

    test('the study records every second with the motion sensors (ADR-108)', () async {
      await db.setKeyValue(
        AppDatabase.gpsParamsKey,
        jsonEncode(const GpsParams(study: true).toJson()),
      );
      final store = LiveWorkStore(db);
      final tracks = TrackStore(db);
      final source = _FakeSource();
      final motion = _FakeMotion();
      final recorder = GpsRecorder(
        liveWork: store,
        tracks: tracks,
        source: source,
        motion: motion,
      )..start();
      final work = LiveWork.start(crewUserIds: const ['u'], workTypeId: 'w', gps: true, now: _t0);
      await store.save(work);
      await pumpEventQueue();
      expect(source.params?.recordInterval, const Duration(seconds: 1));
      expect(source.params?.recordDistanceM, 0);
      motion.window!
        ..addAcceleration(0, 0, 9.81)
        ..addRotation(0, 0, -math.pi / 9);
      source.controller.add(_p(0, 25, 15));
      await pumpEventQueue();
      final [point] = await tracks.points(work.sessionId);
      expect(point.study, isTrue);
      expect(point.yawRateDps, closeTo(-20, 1e-9));

      final payload = trackChunkPayload('S', [point]);
      expect(payload['study'], isTrue);
      expect((payload['points']! as List).single, containsPair('yaw_rate_dps', point.yawRateDps));
      await recorder.dispose();
      expect(motion.stopped, isTrue);
    });

    test('without the study nothing new goes to the server', () {
      final plain = TrackPoint(
        ts: _t0,
        lat: _lat0,
        lon: _lon0,
        accuracyM: 4,
        headingDeg: 90,
      );
      final payload = trackChunkPayload('S', [plain]);
      expect(payload.containsKey('study'), isFalse);
      expect((payload['points']! as List).single, isNot(contains('heading_deg')));
    });

    test('after a crew change each entry gets the points of its time', () async {
      final tracks = TrackStore(db);
      for (var s = 0; s < 10; s++) {
        await tracks.add('S', _p(s, 25, 15));
      }
      await tracks.handOver(
        'S',
        from: _t0,
        to: _t0.add(const Duration(seconds: 4)),
        more: [
          (
            sessionId: 'T',
            from: _t0.add(const Duration(seconds: 5)),
            to: _t0.add(const Duration(seconds: 9)),
          ),
        ],
      );
      final rows = await db.select(db.outbox).get();
      final chunks = [for (final r in rows) jsonDecode(r.payload) as Map<String, dynamic>];
      expect(
        [for (final c in chunks) (c['session_id'], (c['points'] as List).length)],
        [('S', 5), ('T', 5)],
      );
      expect(await tracks.points('S'), isEmpty);
    });

    test('saved points go to the outbox in chunks and are deleted', () async {
      final tracks = TrackStore(db);
      for (var s = 0; s < 1500; s++) {
        await tracks.add('S', _p(s, 25, 15));
      }
      await tracks.add('other', _p(0, 25, 15));
      await tracks.handOver(
        'S',
        from: _t0.add(const Duration(seconds: 1)),
        to: _t0.add(const Duration(seconds: 1400)),
      );
      final rows = await db.select(db.outbox).get();
      expect(rows.map((r) => r.targetTable), ['track_chunks', 'track_chunks']);
      final first = jsonDecode(rows.first.payload) as Map<String, dynamic>;
      expect(first['session_id'], 'S');
      expect((first['points'] as List).length, 1000);
      expect(first['started_at'], _t0.add(const Duration(seconds: 1)).toIso8601String());
      expect(((jsonDecode(rows.last.payload) as Map)['points'] as List).length, 400);
      expect(await tracks.points('S'), isEmpty);
      expect(await tracks.points('other'), hasLength(1));
    });

    test('an update from schema 10 adds the time columns and the point table', () async {
      await db.setPullCursor(42);
      final migrator = db.createMigrator();
      await migrator.deleteTable('local_track_points');
      await migrator.deleteTable('local_work_records');
      await db.customStatement(
        'CREATE TABLE local_work_records (id TEXT NOT NULL PRIMARY KEY, session_id TEXT NOT NULL, '
        'user_id TEXT NOT NULL, plot_id TEXT, started_at INTEGER NOT NULL, '
        'ended_at INTEGER NOT NULL, worked_area_m2 REAL, worked_rows INTEGER, '
        'worked_share_pct REAL)',
      );
      await db.migration.onUpgrade(migrator, 10, 11);

      expect(await db.pullCursor(), 0);
      expect(await db.select(db.localWorkRecords).get(), isEmpty);
      expect(await db.select(db.localTrackPoints).get(), isEmpty);
    });

    test('GPS parameters from the server, else the defaults', () async {
      expect((await loadGpsParams(db)).exitAfter, const Duration(seconds: 30));
      await db.setKeyValue(AppDatabase.gpsParamsKey, jsonEncode({'exit_after_s': 45}));
      final p = await loadGpsParams(db);
      expect(p.exitAfter, const Duration(seconds: 45));
      expect(p.bufferM, 3);
    });
  });
}
