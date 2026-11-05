import 'dart:convert';

import '../core/ids.dart';
import '../data/database.dart';

/// Time on one plot (or none) while live work runs; [endedAt] null while running.
class LivePart {
  const LivePart({required this.startedAt, this.plotId, this.endedAt});

  factory LivePart.fromJson(Map<String, dynamic> j) => LivePart(
    plotId: j['plot_id'] as String?,
    startedAt: DateTime.parse(j['started_at'] as String).toUtc(),
    endedAt: j['ended_at'] == null ? null : DateTime.parse(j['ended_at'] as String).toUtc(),
  );

  final String? plotId;
  final DateTime startedAt;
  final DateTime? endedAt;

  LivePart endAt(DateTime t) => LivePart(plotId: plotId, startedAt: startedAt, endedAt: t);

  Duration durationAt(DateTime now) => (endedAt ?? now).difference(startedAt);

  Map<String, Object?> toJson() => {
    'plot_id': plotId,
    'started_at': startedAt.toIso8601String(),
    'ended_at': endedAt?.toIso8601String(),
  };
}

/// Work started on the device and tapped along live (ADR-032), or recorded with
/// GPS (ADR-035): then the parts are the times of recording without plot, a gap
/// between them is a pause, and the plots come from the track. With [check] the
/// plots are only ticked off, without times (ADR-047).
/// The device keeps the state across restarts.
class LiveWork {
  const LiveWork({
    required this.crewUserIds,
    required this.workTypeId,
    required this.parts,
    required this.sessionId,
    this.helpers = 0,
    this.machineId,
    this.implementId,
    this.taskId,
    this.gps = false,
    this.check = false,
    this.checked = const {},
  });

  factory LiveWork.start({
    required List<String> crewUserIds,
    required String workTypeId,
    required DateTime now,
    int helpers = 0,
    String? plotId,
    String? machineId,
    String? implementId,
    String? taskId,
    bool gps = false,
    bool check = false,
  }) => LiveWork(
    sessionId: newId(),
    gps: gps && !check,
    check: check,
    crewUserIds: crewUserIds,
    helpers: helpers,
    workTypeId: workTypeId,
    machineId: machineId,
    implementId: implementId,
    taskId: taskId,
    parts: [LivePart(plotId: gps ? null : plotId, startedAt: _seconds(now))],
  );

  factory LiveWork.fromJson(Map<String, dynamic> j) => LiveWork(
    // Live work from before GPS has no id yet.
    sessionId: j['session_id'] as String? ?? newId(),
    gps: j['gps'] as bool? ?? false,
    check: j['check'] as bool? ?? false,
    checked: {
      for (final MapEntry(:key, :value)
          in (j['checked'] as Map<String, dynamic>? ?? const {}).entries)
        key: DateTime.parse(value as String).toUtc(),
    },
    crewUserIds: [for (final id in j['crew_user_ids'] as List<dynamic>) id as String],
    helpers: j['helpers'] as int? ?? 0,
    workTypeId: j['work_type_id'] as String,
    machineId: j['machine_id'] as String?,
    implementId: j['implement_id'] as String?,
    taskId: j['task_id'] as String?,
    parts: [
      for (final p in j['parts'] as List<dynamic>) LivePart.fromJson(p as Map<String, dynamic>),
    ],
  );

  final List<String> crewUserIds;

  /// Helpers without a name (ADR-049).
  final int helpers;
  final String workTypeId;
  final String? machineId;
  final String? implementId;
  final String? taskId;
  final List<LivePart> parts;

  /// Id of the entry this becomes; the raw points of GPS refer to it.
  final String sessionId;
  final bool gps;

  /// Only ticking off (ADR-047): the plots ticked off and when.
  final bool check;
  final Map<String, DateTime> checked;

  DateTime get startedAt => parts.first.startedAt;

  /// A part is running; otherwise the work is paused.
  bool get running => parts.isNotEmpty && parts.last.endedAt == null;

  LivePart? get current => running ? parts.last : null;

  Duration elapsedAt(DateTime now) => parts.fold(Duration.zero, (s, p) => s + p.durationAt(now));

  LiveWork _with(List<LivePart> parts, {Map<String, DateTime>? checked}) => LiveWork(
    sessionId: sessionId,
    gps: gps,
    check: check,
    checked: checked ?? this.checked,
    crewUserIds: crewUserIds,
    helpers: helpers,
    workTypeId: workTypeId,
    machineId: machineId,
    implementId: implementId,
    taskId: taskId,
    parts: parts,
  );

  List<LivePart> _closed(DateTime t) => [for (final p in parts) p.endedAt == null ? p.endAt(t) : p];

  /// Ends the running part now and starts one on [plotId]; also resumes a pause.
  LiveWork switchTo(String? plotId, DateTime now) {
    final t = _seconds(now);
    return _with([..._closed(t), LivePart(plotId: plotId, startedAt: t)]);
  }

  /// Ticks [plotId] off now, or takes the tick back.
  LiveWork toggle(String plotId, DateTime now) => _with(
    parts,
    checked: checked.containsKey(plotId)
        ? ({...checked}..remove(plotId))
        : {...checked, plotId: _seconds(now)},
  );

  /// Ends the running part; [switchTo] goes on.
  LiveWork pause(DateTime now) => _with(_closed(_seconds(now)));

  /// The parts at the end, without those shorter than a minute (taps by mistake).
  List<LivePart> finish(DateTime now) => [
    for (final p in _closed(_seconds(now)))
      if (p.endedAt!.difference(p.startedAt) >= const Duration(minutes: 1)) p,
  ];

  /// GPS: the recording times up to [now].
  List<LivePart> recorded(DateTime now) => _closed(_seconds(now));

  /// GPS: the gaps between recording times.
  List<(DateTime, DateTime)> pauses(DateTime now) => [
    for (final (a, b) in pairs(recorded(now))) (a.endedAt!, b.startedAt),
  ];

  Map<String, Object?> toJson() => {
    'session_id': sessionId,
    'gps': gps,
    'check': check,
    'checked': {for (final e in checked.entries) e.key: e.value.toIso8601String()},
    'crew_user_ids': crewUserIds,
    'helpers': helpers,
    'work_type_id': workTypeId,
    'machine_id': machineId,
    'implement_id': implementId,
    'task_id': taskId,
    'parts': [for (final p in parts) p.toJson()],
  };
}

Iterable<(LivePart, LivePart)> pairs(List<LivePart> parts) sync* {
  for (var i = 1; i < parts.length; i++) {
    yield (parts[i - 1], parts[i]);
  }
}

/// Whole seconds, as the server stores them.
DateTime _seconds(DateTime t) {
  final u = t.toUtc();
  return DateTime.utc(u.year, u.month, u.day, u.hour, u.minute, u.second);
}

/// The live work of this device, kept in the local database (rule 1).
class LiveWorkStore {
  LiveWorkStore(this.db);

  final AppDatabase db;

  Stream<LiveWork?> watch() =>
      (db.select(
        db.syncKeyValues,
      )..where((t) => t.key.equals(AppDatabase.liveWorkKey))).watchSingleOrNull().map(
        (row) =>
            row == null ? null : LiveWork.fromJson(jsonDecode(row.value) as Map<String, dynamic>),
      );

  Future<LiveWork?> load() async {
    final value = await db.keyValue(AppDatabase.liveWorkKey);
    return value == null ? null : LiveWork.fromJson(jsonDecode(value) as Map<String, dynamic>);
  }

  Future<void> save(LiveWork? work) =>
      db.setKeyValue(AppDatabase.liveWorkKey, work == null ? null : jsonEncode(work.toJson()));
}

/// A part of live work as booked, with the way that led to it.
typedef LiveBooking = ({LivePart part, Duration transit});

/// Live work tapped on the map (ADR-036): for work on plots, time without a plot
/// is the way to the next plot (as from GPS); a way after the last plot is
/// dropped. Work without area keeps its parts without plot.
List<LiveBooking> liveBookings(LiveWork work, DateTime now, {required bool countsArea}) {
  final out = <LiveBooking>[];
  var way = Duration.zero;
  for (final p in work.finish(now)) {
    final length = p.endedAt!.difference(p.startedAt);
    if (countsArea && p.plotId == null) {
      way += length;
      continue;
    }
    out.add((part: p, transit: way));
    way = Duration.zero;
  }
  return out;
}
