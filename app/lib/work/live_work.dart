import 'dart:convert';

import '../core/ids.dart';
import '../data/database.dart';
import 'work_session.dart';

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

/// A crew of live work that worked until [until]; the crew after it is the
/// one of the [LiveWork] (ADR-083).
class EarlierCrew {
  const EarlierCrew({required this.crewUserIds, required this.helpers, required this.until});

  factory EarlierCrew.fromJson(Map<String, dynamic> j) => EarlierCrew(
    crewUserIds: [for (final id in j['crew_user_ids'] as List<dynamic>) id as String],
    helpers: j['helpers'] as int? ?? 0,
    until: DateTime.parse(j['until'] as String).toUtc(),
  );

  final List<String> crewUserIds;
  final int helpers;
  final DateTime until;

  Map<String, Object?> toJson() => {
    'crew_user_ids': crewUserIds,
    'helpers': helpers,
    'until': until.toIso8601String(),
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
    this.crewBefore = const [],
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
    crewBefore: [
      for (final c in j['crew_before'] as List<dynamic>? ?? const [])
        EarlierCrew.fromJson(c as Map<String, dynamic>),
    ],
    workTypeId: j['work_type_id'] as String,
    machineId: j['machine_id'] as String?,
    implementId: j['implement_id'] as String?,
    taskId: j['task_id'] as String?,
    parts: [
      for (final p in j['parts'] as List<dynamic>) LivePart.fromJson(p as Map<String, dynamic>),
    ],
  );

  /// The crew working now; who was there before is in [crewBefore].
  final List<String> crewUserIds;

  /// Helpers without a name (ADR-049).
  final int helpers;

  /// Earlier crews, oldest first, when people came or left during the work.
  final List<EarlierCrew> crewBefore;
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

  LiveWork _with(
    List<LivePart> parts, {
    Map<String, DateTime>? checked,
    List<String>? crewUserIds,
    int? helpers,
    List<EarlierCrew>? crewBefore,
  }) => LiveWork(
    sessionId: sessionId,
    gps: gps,
    check: check,
    checked: checked ?? this.checked,
    crewUserIds: crewUserIds ?? this.crewUserIds,
    helpers: helpers ?? this.helpers,
    crewBefore: crewBefore ?? this.crewBefore,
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

  /// People come or leave now: the crew so far worked until now (ADR-083).
  /// Within a minute of the last change (or the start) the crew was only
  /// corrected, so it replaces the current one.
  LiveWork changeCrew(List<String> crew, int helpers, DateTime now) {
    final t = _seconds(now);
    bool same(List<String> a, int h, List<String> b, int g) =>
        h == g && a.toSet().length == b.toSet().length && a.toSet().containsAll(b);
    if (same(crew, helpers, crewUserIds, this.helpers)) return this;
    final since = crewBefore.isEmpty ? startedAt : crewBefore.last.until;
    if (t.difference(since) < const Duration(minutes: 1)) {
      // Back to the crew before the correction: no change at all.
      final back =
          crewBefore.isNotEmpty &&
          same(crew, helpers, crewBefore.last.crewUserIds, crewBefore.last.helpers);
      return _with(
        parts,
        crewUserIds: crew,
        helpers: helpers,
        crewBefore: back ? crewBefore.sublist(0, crewBefore.length - 1) : crewBefore,
      );
    }
    return _with(
      parts,
      crewUserIds: crew,
      helpers: helpers,
      crewBefore: [
        ...crewBefore,
        EarlierCrew(crewUserIds: crewUserIds, helpers: this.helpers, until: t),
      ],
    );
  }

  /// The times at which the crew changed, oldest first.
  List<DateTime> get crewChanges => [for (final c in crewBefore) c.until];

  /// The crew at [t]: index into [crewBefore], or its length for the current one.
  int crewAt(DateTime t) => crewChanges.where((c) => !c.isAfter(t)).length;

  /// Crew and helpers of the [index]-th crew, as [crewAt] counts.
  (List<String>, int) crew(int index) => index < crewBefore.length
      ? (crewBefore[index].crewUserIds, crewBefore[index].helpers)
      : (crewUserIds, helpers);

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
    'crew_before': [for (final c in crewBefore) c.toJson()],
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

/// [start] to [end], cut at the [cuts] that lie strictly between them.
List<(DateTime, DateTime)> cutAt(DateTime start, DateTime end, List<DateTime> cuts) {
  final inside = [
    for (final c in cuts)
      if (c.isAfter(start) && c.isBefore(end)) c,
  ]..sort();
  final points = [start, ...inside, end];
  return [for (var i = 1; i < points.length; i++) (points[i - 1], points[i])];
}

/// The entries live work becomes: one per crew, each over its own time
/// (ADR-083). The entry runs from start to stop (ADR-036); from GPS the first
/// keeps the id of its points. Ticked off: from the first to the last tick.
List<WorkSessionInfo> liveEntries(
  LiveWork work,
  List<WorkSegment> segments, {
  required WorkBookings bookings,
  required String source,
  required DateTime? endedAt,
  String? note,
}) {
  final changes = work.crewChanges;
  final byCrew = <int, List<WorkSegment>>{};
  for (final segment in segments) {
    byCrew.putIfAbsent(work.crewAt(segment.startedAt), () => []).add(segment);
  }
  final crews = byCrew.keys.toList()..sort();
  return [
    for (final i in crews)
      bookings.create(
        crewUserIds: work.crew(i).$1,
        helpers: work.crew(i).$2,
        workTypeId: work.workTypeId,
        machineId: work.machineId,
        implementId: work.implementId,
        taskId: work.taskId,
        source: source,
        note: note,
        segments: byCrew[i]!,
        id: work.gps && i == crews.first ? work.sessionId : null,
        startedAt: work.check ? null : (i == 0 ? work.startedAt : changes[i - 1]),
        endedAt: work.check ? null : (i == changes.length ? endedAt : changes[i]),
      ),
  ];
}
