import 'dart:async';
import 'dart:convert';

import '../api/api_client.dart';
import '../api/api_exception.dart';
import '../data/database.dart';
import 'gps_assignment.dart';
import 'gps_live.dart';
import 'live_work.dart';
import 'work_master.dart';

/// One track line of a task (ADR-087): a saved GPS entry (`s:<id>`) or GPS work
/// still running on someone's device (`l:<id>`).
class TaskTrackLine {
  const TaskTrackLine({
    required this.key,
    required this.userId,
    required this.name,
    required this.startedAt,
    required this.points,
    this.machineKind,
    this.implementKind,
    this.live = false,
    this.paused = false,
    this.lastTs,
  });

  factory TaskTrackLine.fromJson(Map<String, dynamic> j, {List<(double, double)>? before}) =>
      TaskTrackLine(
        key: j['key'] as String,
        userId: j['user_id'] as String,
        name: j['name'] as String? ?? '',
        machineKind: _kind(j['machine_kind']),
        implementKind: _kind(j['implement_kind']),
        live: j['live'] as bool? ?? false,
        paused: j['paused'] as bool? ?? false,
        startedAt: DateTime.parse(j['started_at'] as String).toUtc(),
        lastTs: j['last_ts'] == null ? null : DateTime.parse(j['last_ts'] as String).toUtc(),
        points: [
          ...?before,
          for (final p in (j['points'] as List<dynamic>).cast<List<dynamic>>())
            ((p[0] as num).toDouble(), (p[1] as num).toDouble()),
        ],
      );

  final String key;
  final String userId;

  /// First name of the person recording.
  final String name;
  final MachineKind? machineKind;
  final MachineKind? implementKind;

  /// Running right now, with news from the device in the last minutes.
  final bool live;
  final bool paused;
  final DateTime startedAt;
  final DateTime? lastTs;

  /// (lat, lon) in time order.
  final List<(double, double)> points;

  /// The live work of this device, drawn from its own points instead.
  bool isLiveWork(String sessionId) => key == 'l:$sessionId';

  Map<String, Object?> toJson() => {
    'key': key,
    'user_id': userId,
    'name': name,
    'machine_kind': machineKind?.name,
    'implement_kind': implementKind?.name,
    'live': live,
    'paused': paused,
    'started_at': startedAt.toIso8601String(),
    'last_ts': lastTs?.toIso8601String(),
    'points': [
      for (final (lat, lon) in points) [lat, lon],
    ],
  };

  static MachineKind? _kind(Object? v) =>
      v is String ? MachineKind.values.where((k) => k.name == v).firstOrNull : null;
}

/// The server's answer on top of the lines the device has: a line with an
/// offset keeps that many of its points; lines missing in the answer are gone.
List<TaskTrackLine> mergeTaskTracks(List<TaskTrackLine> have, Map<String, dynamic> answer) {
  if (answer['closed'] == true) return const [];
  final byKey = {for (final l in have) l.key: l};
  return [
    for (final j in answer['lines'] as List<dynamic>)
      if (j case final Map<String, dynamic> line)
        TaskTrackLine.fromJson(
          line,
          before: switch ((byKey[line['key']], line['offset'] as int? ?? 0)) {
            (final old?, final offset) when offset > 0 && old.points.length >= offset =>
              old.points.sublist(0, offset),
            _ => null,
          },
        ),
  ];
}

/// Calls to the server for the track lines; behind a type for the tests.
abstract class TaskTracksApi {
  Future<Map<String, dynamic>> lines(String taskId, Map<String, int> have);

  /// Returns the number of points the server has.
  Future<int> putLive(String taskId, String liveId, Map<String, Object?> body);

  Future<void> deleteLive(String taskId, String liveId);
}

class HttpTaskTracksApi implements TaskTracksApi {
  HttpTaskTracksApi(this.api);

  final ApiClient api;

  @override
  Future<Map<String, dynamic>> lines(String taskId, Map<String, int> have) async =>
      await api.post('/api/v1/tasks/$taskId/tracks', body: {'have': have}) as Map<String, dynamic>;

  @override
  Future<int> putLive(String taskId, String liveId, Map<String, Object?> body) async {
    final answer =
        await api.put('/api/v1/tasks/$taskId/live/$liveId', body: body) as Map<String, dynamic>;
    return answer['points'] as int;
  }

  @override
  Future<void> deleteLive(String taskId, String liveId) =>
      api.delete('/api/v1/tasks/$taskId/live/$liveId');
}

/// The lines of the task while the work map is open: first the last copy on
/// the device, then every [interval] from the server (ADR-087). Without network
/// the copy stays; nothing waits for the server (rule 1).
class TaskTracksPoller {
  TaskTracksPoller({
    required this.api,
    required this.taskId,
    this.db,
    this.interval = const Duration(seconds: 10),
  });

  final TaskTracksApi api;
  final String taskId;

  /// The device's copy; none in the web client.
  final AppDatabase? db;
  final Duration interval;

  /// The copy is not shown after this long (docs/SPEC.md §12).
  static const kept = Duration(days: 90);

  static String cacheKey(String taskId) => 'task_tracks:$taskId';

  Stream<List<TaskTrackLine>> watch() {
    late final StreamController<List<TaskTrackLine>> out;
    Timer? timer;
    var lines = <TaskTrackLine>[];
    var busy = false;

    Future<void> poll() async {
      if (busy) return;
      busy = true;
      try {
        final answer = await api.lines(taskId, {for (final l in lines) l.key: l.points.length});
        lines = mergeTaskTracks(lines, answer);
        if (!out.isClosed) out.add(lines);
        await _save(answer['closed'] == true ? null : lines);
      } on ApiException {
        // Forbidden or unknown: show nothing more of the task.
        lines = [];
        if (!out.isClosed) out.add(lines);
      } on Object {
        // Offline: keep showing the copy.
      } finally {
        busy = false;
      }
    }

    out = StreamController<List<TaskTrackLine>>(
      onListen: () async {
        lines = await _load();
        if (!out.isClosed) out.add(lines);
        unawaited(poll());
        timer = Timer.periodic(interval, (_) => unawaited(poll()));
      },
      onCancel: () {
        timer?.cancel();
        return out.close();
      },
    );
    return out.stream;
  }

  Future<List<TaskTrackLine>> _load() async {
    final raw = await db?.keyValue(cacheKey(taskId));
    if (raw == null) return [];
    final j = jsonDecode(raw) as Map<String, dynamic>;
    final saved = DateTime.parse(j['saved_at'] as String);
    if (DateTime.now().toUtc().difference(saved) > kept) {
      await db?.setKeyValue(cacheKey(taskId), null);
      return [];
    }
    return [
      for (final l in j['lines'] as List<dynamic>)
        TaskTrackLine.fromJson(l as Map<String, dynamic>),
    ];
  }

  Future<void> _save(List<TaskTrackLine>? lines) async => db?.setKeyValue(
    cacheKey(taskId),
    lines == null
        ? null
        : jsonEncode({
            'saved_at': DateTime.now().toUtc().toIso8601String(),
            'lines': [for (final l in lines) l.toJson()],
          }),
  );
}

/// Sends the points of the device's running GPS work for a task, so the others
/// on the task see the line and where the machine is (ADR-087). Best effort in
/// the background: without network the points wait on the device and go
/// later; ends and discards are kept until they reached the server.
class LiveTrackSharer {
  LiveTrackSharer({
    required this.liveWork,
    required this.tracks,
    required this.api,
    this.interval = const Duration(seconds: 10),
  });

  final LiveWorkStore liveWork;
  final TrackStore tracks;
  final TaskTracksApi api;
  final Duration interval;

  static const pendingKey = 'live_track_pending';

  /// At most this many points per request, as the server takes.
  static const batch = 2000;

  /// Without new points, the state is still sent this often, so the others
  /// know the device is there.
  static const heartbeat = Duration(minutes: 1);

  StreamSubscription<LiveWork?>? _sub;
  Timer? _timer;
  LiveWork? _work;
  var _busy = false;

  /// Per live work: last point the server has, when and in which state last sent.
  final _sentTs = <String, DateTime>{};
  final _sentAt = <String, DateTime>{};
  final _sentPaused = <String, bool>{};

  /// Live work of a closed task: nothing more is sent.
  final _closed = <String>{};

  void start() {
    _sub ??= liveWork.watch().listen((w) {
      _work = w;
      unawaited(tick());
    });
    _timer ??= Timer.periodic(interval, (_) => unawaited(tick()));
  }

  Future<void> dispose() async {
    _timer?.cancel();
    await _sub?.cancel();
  }

  static bool shares(LiveWork w) => w.gps && !w.check && w.taskId != null;

  Map<String, Object?> _body(LiveWork w, List<TrackPoint> points, {bool ended = false}) => {
    'work_type_id': w.workTypeId,
    'machine_id': w.machineId,
    'implement_id': w.implementId,
    'started_at': w.startedAt.toIso8601String(),
    'paused': !w.running,
    'ended': ended,
    'points': [
      for (final p in points) {'ts': p.ts.toUtc().toIso8601String(), 'lat': p.lat, 'lon': p.lon},
    ],
  };

  List<TrackPoint> _unsent(String id, List<TrackPoint> points) {
    final last = _sentTs[id];
    return [
      for (final p in points)
        if (last == null || p.ts.isAfter(last)) p,
    ];
  }

  /// The work was saved: the last points and the end go to the server. Call
  /// before the points leave the device.
  Future<void> finished(LiveWork w) async {
    if (!shares(w) || _closed.contains(w.sessionId)) return;
    final unsent = _unsent(w.sessionId, await tracks.points(w.sessionId));
    // The saved entry's chunks take over anyway; the newest points matter most.
    final tail = unsent.length > batch ? unsent.sublist(unsent.length - batch) : unsent;
    await _addPending({
      'action': 'end',
      'task_id': w.taskId,
      'live_id': w.sessionId,
      'body': _body(w, tail, ended: true),
    });
    unawaited(tick());
  }

  /// The work was discarded: its line goes away for everyone.
  Future<void> discarded(LiveWork w) async {
    if (!shares(w)) return;
    await _addPending({'action': 'delete', 'task_id': w.taskId, 'live_id': w.sessionId});
    unawaited(tick());
  }

  Future<List<Map<String, dynamic>>> _pending() async {
    final raw = await tracks.db.keyValue(pendingKey);
    return raw == null
        ? []
        : [for (final p in jsonDecode(raw) as List<dynamic>) p as Map<String, dynamic>];
  }

  Future<void> _setPending(List<Map<String, dynamic>> pending) =>
      tracks.db.setKeyValue(pendingKey, pending.isEmpty ? null : jsonEncode(pending));

  Future<void> _addPending(Map<String, dynamic> p) async => _setPending([...await _pending(), p]);

  /// One round: open ends and discards first, then the running work.
  Future<void> tick() async {
    if (_busy) return;
    _busy = true;
    try {
      final pending = await _pending();
      final left = <Map<String, dynamic>>[];
      for (final p in pending) {
        final task = p['task_id'] as String;
        final id = p['live_id'] as String;
        try {
          if (p['action'] == 'delete') {
            await api.deleteLive(task, id);
          } else {
            await api.putLive(task, id, p['body'] as Map<String, dynamic>);
          }
        } on ApiException {
          // Refused (task closed, forbidden): nothing to repeat.
        } on Object {
          left.add(p);
        }
      }
      if (pending.isNotEmpty) await _setPending(left);

      final w = _work;
      if (w == null || !shares(w) || _closed.contains(w.sessionId)) return;
      if (pending.any((p) => p['live_id'] == w.sessionId)) return;
      final id = w.sessionId;
      final unsent = _unsent(id, await tracks.points(id));
      final now = DateTime.now().toUtc();
      final quiet =
          unsent.isEmpty &&
          _sentPaused[id] == !w.running &&
          now.difference(_sentAt[id] ?? DateTime(2000)) < heartbeat;
      if (quiet) return;
      final send = unsent.length > batch ? unsent.sublist(0, batch) : unsent;
      try {
        await api.putLive(w.taskId!, id, _body(w, send));
        if (send.isNotEmpty) _sentTs[id] = send.last.ts;
        _sentAt[id] = now;
        _sentPaused[id] = !w.running;
      } on ApiException catch (e) {
        if (e.code == 'task_closed' || e.statusCode == 403 || e.statusCode == 404) {
          _closed.add(id);
        }
      } on Object {
        // Offline: the points go with the next round.
      }
    } finally {
      _busy = false;
    }
  }
}
