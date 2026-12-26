import 'dart:math' as math;

import '../core/utm.dart';
import '../plots/geometry.dart';

/// Parameters of the assignment (docs/SPEC.md §7); configurable on the server
/// later, for the calibration against stopwatch measurements.
class GpsParams {
  const GpsParams({
    this.maxAccuracyM = 15,
    this.bufferM = 3,
    this.enterPoints = 3,
    this.enterDwell = const Duration(seconds: 15),
    this.exitAfter = const Duration(seconds: 30),
    this.interval = const Duration(seconds: 5),
    this.distanceM = 3,
    this.study = false,
  });

  factory GpsParams.fromJson(Map<String, dynamic> j) => GpsParams(
    maxAccuracyM: (j['max_accuracy_m'] as num?)?.toDouble() ?? 15,
    bufferM: (j['buffer_m'] as num?)?.toDouble() ?? 3,
    enterPoints: j['enter_points'] as int? ?? 3,
    enterDwell: Duration(seconds: j['enter_dwell_s'] as int? ?? 15),
    exitAfter: Duration(seconds: j['exit_after_s'] as int? ?? 30),
    interval: Duration(seconds: j['interval_s'] as int? ?? 5),
    distanceM: j['distance_m'] as int? ?? 3,
    study: j['study'] as bool? ?? false,
  );

  /// Points less accurate than this are dropped.
  final double maxAccuracyM;

  /// Plots count this far beyond their outline (headlands).
  final double bufferM;

  /// A plot is entered after this many consecutive valid points in it, spanning
  /// at least [enterDwell]; it then counts from the first of them.
  final int enterPoints;
  final Duration enterDwell;

  /// A plot is left when no point was in it for this long; it ends with the
  /// last point in it.
  final Duration exitAfter;

  /// Recording: a point every [interval] or [distanceM] metres of movement.
  final Duration interval;
  final int distanceM;

  /// Study recording (ADR-108): a point every second with the motion sensors;
  /// the server keeps these points beyond the retention period.
  final bool study;

  /// What the phone records: every second in the study, otherwise as set.
  Duration get recordInterval => study ? const Duration(seconds: 1) : interval;
  int get recordDistanceM => study ? 0 : distanceM;

  Map<String, Object> toJson() => {
    'max_accuracy_m': maxAccuracyM,
    'buffer_m': bufferM,
    'enter_points': enterPoints,
    'enter_dwell_s': enterDwell.inSeconds,
    'exit_after_s': exitAfter.inSeconds,
    'interval_s': interval.inSeconds,
    'distance_m': distanceM,
    'study': study,
  };
}

class TrackPoint {
  const TrackPoint({
    required this.ts,
    required this.lat,
    required this.lon,
    required this.accuracyM,
    this.speedMps,
    this.headingDeg,
    this.yawRateDps,
    this.vibrationMps2,
    this.study = false,
  });

  /// A point as the server returns it (`/admin/work-sessions/{id}/track`).
  factory TrackPoint.fromJson(Map<String, dynamic> j) => TrackPoint(
    ts: DateTime.parse(j['ts'] as String).toUtc(),
    lat: (j['lat'] as num).toDouble(),
    lon: (j['lon'] as num).toDouble(),
    accuracyM: (j['accuracy_m'] as num).toDouble(),
    speedMps: (j['speed_mps'] as num?)?.toDouble(),
    headingDeg: (j['heading_deg'] as num?)?.toDouble(),
    yawRateDps: (j['yaw_rate_dps'] as num?)?.toDouble(),
    vibrationMps2: (j['vibration_mps2'] as num?)?.toDouble(),
  );

  final DateTime ts;
  final double lat;
  final double lon;
  final double accuracyM;
  final double? speedMps;

  /// Direction of travel from the GPS, 0 = north, clockwise; null when standing.
  final double? headingDeg;

  /// Study recording (ADR-108): mean turn rate about the vertical axis since the
  /// previous point (positive = left) and the spread of the acceleration.
  final double? yawRateDps;
  final double? vibrationMps2;

  /// Recorded for the study, so the server keeps it (ADR-108).
  final bool study;

  TrackPoint withMotion(({double? yawRateDps, double? vibrationMps2}) m) => TrackPoint(
    ts: ts,
    lat: lat,
    lon: lon,
    accuracyM: accuracyM,
    speedMps: speedMps,
    headingDeg: headingDeg,
    yawRateDps: m.yawRateDps,
    vibrationMps2: m.vibrationMps2,
    study: true,
  );
}

/// A plot outline in UTM metres, for point tests with a buffer.
class PlotShape {
  PlotShape(this.plotId, List<PolygonRings> polygons)
    : _rings = [
        for (final p in polygons)
          (
            outer: [for (final c in p.outer) Utm32.forward(c.latitude, c.longitude)],
            holes: [
              for (final h in p.holes) [for (final c in h) Utm32.forward(c.latitude, c.longitude)],
            ],
          ),
      ] {
    var minX = double.infinity, minY = double.infinity;
    var maxX = -double.infinity, maxY = -double.infinity;
    for (final r in _rings) {
      for (final p in r.outer) {
        minX = math.min(minX, p.x);
        minY = math.min(minY, p.y);
        maxX = math.max(maxX, p.x);
        maxY = math.max(maxY, p.y);
      }
    }
    bounds = (minX: minX, minY: minY, maxX: maxX, maxY: maxY);
  }

  final String plotId;
  final List<({List<UtmPoint> outer, List<List<UtmPoint>> holes})> _rings;
  late final ({double minX, double minY, double maxX, double maxY}) bounds;

  /// Inside the outline or at most [buffer] metres from it.
  bool contains(UtmPoint p, double buffer) {
    final b = bounds;
    if (p.x < b.minX - buffer ||
        p.x > b.maxX + buffer ||
        p.y < b.minY - buffer ||
        p.y > b.maxY + buffer) {
      return false;
    }
    for (final r in _rings) {
      if (_inRing(p, r.outer) && !r.holes.any((h) => _inRing(p, h))) return true;
    }
    if (buffer <= 0) return false;
    for (final r in _rings) {
      for (final ring in [r.outer, ...r.holes]) {
        if (_distanceToRing(p, ring) <= buffer) return true;
      }
    }
    return false;
  }
}

bool _inRing(UtmPoint p, List<UtmPoint> ring) {
  var inside = false;
  for (var i = 0, j = ring.length - 1; i < ring.length; j = i++) {
    final a = ring[i], b = ring[j];
    if ((a.y > p.y) != (b.y > p.y) && p.x < (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x) {
      inside = !inside;
    }
  }
  return inside;
}

double _distanceToRing(UtmPoint p, List<UtmPoint> ring) {
  var best = double.infinity;
  for (var i = 0, j = ring.length - 1; i < ring.length; j = i++) {
    best = math.min(best, _distanceToSegment(p, ring[j], ring[i]));
  }
  return best;
}

double _distanceToSegment(UtmPoint p, UtmPoint a, UtmPoint b) {
  final dx = b.x - a.x, dy = b.y - a.y;
  final len2 = dx * dx + dy * dy;
  final t = len2 == 0 ? 0.0 : (((p.x - a.x) * dx + (p.y - a.y) * dy) / len2).clamp(0.0, 1.0);
  final cx = a.x + t * dx - p.x, cy = a.y + t * dy - p.y;
  return math.sqrt(cx * cx + cy * cy);
}

/// Plot outlines in a grid of [cellM] metre cells, so a point is only tested
/// against the plots near it.
class PlotIndex {
  PlotIndex(Iterable<PlotShape> shapes, {required double bufferM, this.cellM = 200}) {
    for (final s in shapes) {
      final b = s.bounds;
      for (var cx = _cell(b.minX - bufferM); cx <= _cell(b.maxX + bufferM); cx++) {
        for (var cy = _cell(b.minY - bufferM); cy <= _cell(b.maxY + bufferM); cy++) {
          _cells.putIfAbsent((cx, cy), () => []).add(s);
        }
      }
    }
  }

  final double cellM;
  final _cells = <(int, int), List<PlotShape>>{};

  int _cell(double v) => (v / cellM).floor();

  Set<String> plotsAt(UtmPoint p, double bufferM) => {
    for (final s in _cells[(_cell(p.x), _cell(p.y))] ?? const <PlotShape>[])
      if (s.contains(p, bufferM)) s.plotId,
  };
}

/// Time in one plot, from the first to the last point in it.
class PlotVisit {
  const PlotVisit({required this.plotId, required this.start, required this.end});

  final String plotId;
  final DateTime start;
  final DateTime end;

  @override
  String toString() => 'PlotVisit($plotId, $start, $end)';
}

class _Candidate {
  _Candidate(this.first);

  final DateTime first;
  DateTime last = DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
  var count = 0;
}

class _Inside {
  _Inside(this.start, this.last);

  final DateTime start;
  DateTime last;
}

/// Assigns track points to plots, one state machine per plot, so the machine
/// can be in several plots at once (e.g. the border row of two vineyards;
/// docs/SPEC.md §7, ADR-033). Feed points in time order.
class GpsAssigner {
  GpsAssigner({required this.index, this.params = const GpsParams()});

  final PlotIndex index;
  final GpsParams params;

  final _candidates = <String, _Candidate>{};
  final _inside = <String, _Inside>{};
  final _visits = <PlotVisit>[];
  DateTime? _lastTs;

  /// Plots currently being worked.
  Set<String> get activePlots => {..._inside.keys};

  /// Finished visits so far.
  List<PlotVisit> get visits => List.unmodifiable(_visits);

  /// Plots still being worked, as visits up to their last point.
  List<PlotVisit> get openVisits => [
    for (final e in _inside.entries)
      PlotVisit(plotId: e.key, start: e.value.start, end: e.value.last),
  ];

  void add(TrackPoint point) {
    final ts = point.ts.toUtc();
    final previous = _lastTs;
    if (previous != null && ts.isBefore(previous)) return;
    _lastTs = ts;
    _closeQuiet(ts);
    if (point.accuracyM > params.maxAccuracyM) return;

    final here = index.plotsAt(Utm32.forward(point.lat, point.lon), params.bufferM);
    // A candidate needs consecutive points: one valid point outside resets it.
    _candidates.removeWhere((id, _) => !here.contains(id));
    for (final id in here) {
      final inside = _inside[id];
      if (inside != null) {
        inside.last = ts;
        continue;
      }
      final c = _candidates.putIfAbsent(id, () => _Candidate(ts));
      c
        ..count += 1
        ..last = ts;
      if (c.count >= params.enterPoints && ts.difference(c.first) >= params.enterDwell) {
        _inside[id] = _Inside(c.first, ts);
        _candidates.remove(id);
      }
    }
  }

  /// Leaves plots without a point for [GpsParams.exitAfter] up to [now]; also
  /// drops candidates after such a gap (lost signal).
  void _closeQuiet(DateTime now) {
    final quiet = [
      for (final e in _inside.entries)
        if (now.difference(e.value.last) > params.exitAfter) e.key,
    ];
    for (final id in quiet) {
      final v = _inside.remove(id)!;
      _visits.add(PlotVisit(plotId: id, start: v.start, end: v.last));
    }
    _candidates.removeWhere((_, c) => now.difference(c.last) > params.exitAfter);
  }

  /// Ends the session: every plot still worked ends with its last point.
  List<PlotVisit> finish() {
    for (final e in _inside.entries) {
      _visits.add(PlotVisit(plotId: e.key, start: e.value.start, end: e.value.last));
    }
    _inside.clear();
    _candidates.clear();
    return [..._visits]..sort((a, b) => a.start.compareTo(b.start));
  }
}

/// A visit with its share of the time: field time split equally while plots
/// are worked at the same time; the time between plots is transit time of the
/// plot(s) that follow (docs/SPEC.md §7).
class AllocatedVisit {
  const AllocatedVisit({
    required this.plotId,
    required this.start,
    required this.end,
    required this.fieldTime,
    required this.transitTime,
  });

  final String plotId;
  final DateTime start;
  final DateTime end;
  final Duration fieldTime;
  final Duration transitTime;

  @override
  String toString() => 'AllocatedVisit($plotId, $fieldTime, transit $transitTime)';
}

/// Splits the time of [visits]; [sessionStart] adds the way to the first plot.
/// Time in [paused] intervals is no transit time.
List<AllocatedVisit> allocateTime(
  List<PlotVisit> visits, {
  DateTime? sessionStart,
  List<(DateTime, DateTime)> paused = const [],
}) {
  if (visits.isEmpty) return const [];
  final field = List<double>.filled(visits.length, 0);
  final transit = List<double>.filled(visits.length, 0);
  final bounds = <int>{
    for (final v in visits) ...[v.start.microsecondsSinceEpoch, v.end.microsecondsSinceEpoch],
    if (sessionStart != null) sessionStart.microsecondsSinceEpoch,
  }.toList()..sort();
  for (var i = 0; i + 1 < bounds.length; i++) {
    final from = bounds[i], to = bounds[i + 1];
    final active = [
      for (final (k, v) in visits.indexed)
        if (v.start.microsecondsSinceEpoch <= from && v.end.microsecondsSinceEpoch >= to) k,
    ];
    var length = (to - from).toDouble();
    if (active.isNotEmpty) {
      for (final k in active) {
        field[k] += length / active.length;
      }
      continue;
    }
    // Nobody is in a plot: the way belongs to the plots starting next.
    for (final (a, b) in paused) {
      final overlap =
          math.min(to, b.microsecondsSinceEpoch) - math.max(from, a.microsecondsSinceEpoch);
      if (overlap > 0) length -= overlap;
    }
    final next = [
      for (final (k, v) in visits.indexed)
        if (v.start.microsecondsSinceEpoch == to) k,
    ];
    for (final k in next) {
      transit[k] += length / next.length;
    }
  }
  return [
    for (final (k, v) in visits.indexed)
      AllocatedVisit(
        plotId: v.plotId,
        start: v.start,
        end: v.end,
        fieldTime: Duration(seconds: (field[k] / 1e6).round()),
        transitTime: Duration(seconds: (transit[k] / 1e6).round()),
      ),
  ];
}
