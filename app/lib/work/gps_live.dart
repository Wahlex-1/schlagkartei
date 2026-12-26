import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';

import '../core/ids.dart';
import '../data/database.dart';
import '../plots/plot.dart';
import 'gps_assignment.dart';
import 'live_work.dart';
import 'motion.dart';

/// Whether the device may record the position for a session.
enum LocationAccess { granted, denied, serviceOff }

/// The device position while a session runs (rule 6); a platform package
/// behind it, so the logic is tested without a device.
abstract class LocationSource {
  /// Asks for permission if needed.
  Future<LocationAccess> ensureAccess();

  /// Points until the subscription is cancelled; Android shows a notification.
  Stream<TrackPoint> positions(GpsParams params);

  /// Only while the app is in front, without notification, e.g. for "Where
  /// am I?" on the map (ADR-044). Nothing of it is stored.
  Stream<TrackPoint> foregroundPositions();
}

/// The raw points of the running session on this device (ADR-035).
class TrackStore {
  TrackStore(this.db);

  final AppDatabase db;

  /// Points per chunk pushed to the server (the server takes up to 2000).
  static const chunkSize = 1000;

  Future<void> add(String sessionId, TrackPoint p) => db
      .into(db.localTrackPoints)
      .insert(
        LocalTrackPointsCompanion.insert(
          sessionId: sessionId,
          ts: p.ts.toUtc(),
          lat: p.lat,
          lon: p.lon,
          accuracyM: p.accuracyM,
          speedMps: Value(p.speedMps),
          headingDeg: Value(p.headingDeg),
          yawRateDps: Value(p.yawRateDps),
          vibrationMps2: Value(p.vibrationMps2),
          study: Value(p.study),
        ),
      );

  Stream<List<TrackPoint>> watch(String sessionId) =>
      (db.select(db.localTrackPoints)
            ..where((t) => t.sessionId.equals(sessionId))
            ..orderBy([(t) => OrderingTerm.asc(t.ts), (t) => OrderingTerm.asc(t.id)]))
          .watch()
          .map((rows) => [for (final r in rows) _point(r)]);

  Future<List<TrackPoint>> points(String sessionId) => watch(sessionId).first;

  Future<void> delete(String sessionId) =>
      (db.delete(db.localTrackPoints)..where((t) => t.sessionId.equals(sessionId))).go();

  /// After the entry is in the outbox: the points follow it in chunks and are
  /// deleted here; only points within [from]–[to] are sent. When the crew
  /// changed, the work became several entries: each of [more] gets the points
  /// of its own time (ADR-083).
  Future<void> handOver(
    String sessionId, {
    required DateTime from,
    required DateTime to,
    List<({String sessionId, DateTime from, DateTime to})> more = const [],
  }) async {
    final points = await this.points(sessionId);
    await db.transaction(() async {
      for (final target in [(sessionId: sessionId, from: from, to: to), ...more]) {
        final all = [
          for (final p in points)
            if (!p.ts.isBefore(target.from) && !p.ts.isAfter(target.to)) p,
        ];
        for (var i = 0; i < all.length; i += chunkSize) {
          final chunk = all.sublist(i, i + chunkSize > all.length ? all.length : i + chunkSize);
          await db
              .into(db.outbox)
              .insert(
                OutboxCompanion.insert(
                  targetTable: 'track_chunks',
                  rowId: newId(),
                  payload: jsonEncode(trackChunkPayload(target.sessionId, chunk)),
                  createdAt: DateTime.now().toUtc(),
                  status: OutboxStatus.pending,
                ),
              );
        }
      }
      await delete(sessionId);
    });
  }

  static TrackPoint _point(LocalTrackPoint r) => TrackPoint(
    ts: r.ts.toUtc(),
    lat: r.lat,
    lon: r.lon,
    accuracyM: r.accuracyM,
    speedMps: r.speedMps,
    headingDeg: r.headingDeg,
    yawRateDps: r.yawRateDps,
    vibrationMps2: r.vibrationMps2,
    study: r.study,
  );
}

/// The study fields go only to a server that asked for the study recording, so
/// servers without them never see unknown fields (ADR-108).
Map<String, Object?> trackChunkPayload(String sessionId, List<TrackPoint> points) {
  final study = points.any((p) => p.study);
  return {
    'session_id': sessionId,
    'started_at': points.first.ts.toUtc().toIso8601String(),
    'ended_at': points.last.ts.toUtc().toIso8601String(),
    'points': [
      for (final p in points)
        {
          'ts': p.ts.toUtc().toIso8601String(),
          'lat': p.lat,
          'lon': p.lon,
          'accuracy_m': p.accuracyM,
          'speed_mps': p.speedMps,
          if (study && p.headingDeg != null) 'heading_deg': p.headingDeg,
          if (study && p.yawRateDps != null) 'yaw_rate_dps': p.yawRateDps,
          if (study && p.vibrationMps2 != null) 'vibration_mps2': p.vibrationMps2,
        },
    ],
    if (study) 'study': true,
  };
}

/// The GPS parameters of the farm, or the defaults (ADR-035).
Future<GpsParams> loadGpsParams(AppDatabase db) async {
  final json = await db.keyValue(AppDatabase.gpsParamsKey);
  return json == null
      ? const GpsParams()
      : GpsParams.fromJson(jsonDecode(json) as Map<String, dynamic>);
}

PlotIndex plotIndex(Iterable<PlotInfo> plots, GpsParams params) => PlotIndex([
  for (final p in plots)
    if (p.polygons.isNotEmpty) PlotShape(p.id, p.polygons),
], bufferM: params.bufferM);

/// The state of a GPS session from its points: plots worked right now and the
/// visits so far, split into field and transit time (docs/SPEC.md §7).
class GpsLiveState {
  const GpsLiveState({required this.activePlots, required this.visits, required this.last});

  final Set<String> activePlots;
  final List<AllocatedVisit> visits;
  final TrackPoint? last;
}

/// Replays all points; at [now] when finished, otherwise up to the last point.
GpsLiveState gpsState({
  required LiveWork work,
  required List<TrackPoint> points,
  required PlotIndex index,
  required GpsParams params,
  required DateTime now,
  bool finished = false,
}) {
  final assigner = GpsAssigner(index: index, params: params);
  for (final p in points) {
    assigner.add(p);
  }
  final active = assigner.activePlots;
  final visits = finished ? assigner.finish() : [...assigner.visits, ...assigner.openVisits];
  return GpsLiveState(
    activePlots: active,
    visits: allocateTime(
      [...visits]..sort((a, b) => a.start.compareTo(b.start)),
      sessionStart: work.startedAt,
      paused: work.pauses(now),
    ),
    last: points.isEmpty ? null : points.last,
  );
}

/// Records points while GPS live work is running and stops otherwise (rule 6).
///
/// In the study recording the motion sensors run alongside, and each point gets
/// the turn rate and shaking since the previous one (ADR-108).
class GpsRecorder {
  GpsRecorder({
    required this.liveWork,
    required this.tracks,
    required this.source,
    this.motion,
  });

  final LiveWorkStore liveWork;
  final TrackStore tracks;
  final LocationSource source;
  final MotionSource? motion;

  StreamSubscription<LiveWork?>? _work;
  StreamSubscription<TrackPoint>? _positions;
  Future<void> Function()? _stopMotion;
  String? _recording;

  void start() => _work ??= liveWork.watch().listen(_follow);

  Future<void> _follow(LiveWork? work) async {
    final wanted = work != null && work.gps && work.running ? work.sessionId : null;
    if (wanted == _recording) return;
    await _stop();
    _recording = wanted;
    if (wanted == null || work == null) return;
    final params = await loadGpsParams(tracks.db);
    final motion = params.study ? this.motion : null;
    final window = MotionWindow();
    _stopMotion = motion?.feed(window);
    _positions = source.positions(params).listen((p) {
      final point = params.study ? p.withMotion(window.take()) : p;
      unawaited(tracks.add(wanted, point));
    });
  }

  Future<void> _stop() async {
    await _positions?.cancel();
    _positions = null;
    await _stopMotion?.call();
    _stopMotion = null;
  }

  Future<void> dispose() async {
    await _work?.cancel();
    await _stop();
  }
}
