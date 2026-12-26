import 'dart:convert';
import 'dart:math';

import '../core/ids.dart';
import '../core/time.dart';
import '../data/database.dart';

/// How much of a plot was worked; the full plot unless stated (docs/SPEC.md §7).
enum AreaMode { full, rows, share }

/// Work of one person on one plot (Arbeitsgang, ADR-031).
class WorkRecordInfo {
  const WorkRecordInfo({
    required this.id,
    required this.userId,
    required this.startedAt,
    required this.endedAt,
    this.plotId,
    this.workedAreaM2,
    this.workedRows,
    this.workedSharePct,
    this.fieldTimeS,
    this.transitTimeS = 0,
  });

  factory WorkRecordInfo.fromJson(Map<String, dynamic> j) => WorkRecordInfo(
    id: j['id'] as String,
    userId: j['user_id'] as String,
    plotId: j['plot_id'] as String?,
    startedAt: DateTime.parse(j['started_at'] as String).toUtc(),
    endedAt: DateTime.parse(j['ended_at'] as String).toUtc(),
    workedAreaM2: _num(j['worked_area_m2']),
    workedRows: j['worked_rows'] as int?,
    workedSharePct: _num(j['worked_share_pct']),
    fieldTimeS: j['field_time_s'] as int?,
    transitTimeS: j['transit_time_s'] as int? ?? 0,
  );

  final String id;
  final String userId;

  /// Null for work without area, e.g. in the workshop.
  final String? plotId;
  final DateTime startedAt;
  final DateTime endedAt;
  final double? workedAreaM2;
  final int? workedRows;
  final double? workedSharePct;

  /// From GPS a share of the span when plots are worked at once (ADR-033);
  /// null means the whole span.
  final int? fieldTimeS;
  final int transitTimeS;

  Duration get duration => endedAt.difference(startedAt);

  Duration get fieldTime => fieldTimeS == null ? duration : Duration(seconds: fieldTimeS!);

  AreaMode get areaMode => workedRows != null
      ? AreaMode.rows
      : workedSharePct != null
      ? AreaMode.share
      : AreaMode.full;

  Map<String, Object?> toJson() => {
    'id': id,
    'user_id': userId,
    'plot_id': plotId,
    'started_at': startedAt.toIso8601String(),
    'ended_at': endedAt.toIso8601String(),
    'worked_area_m2': workedAreaM2,
    'worked_rows': workedRows,
    'worked_share_pct': workedSharePct,
    'field_time_s': ?fieldTimeS,
    if (transitTimeS != 0) 'transit_time_s': transitTimeS,
  };
}

/// One entry for a crew: same work, same plots and times for everyone (ADR-031).
class WorkSessionInfo {
  const WorkSessionInfo({
    required this.id,
    required this.crewUserIds,
    required this.workTypeId,
    required this.startedAt,
    required this.endedAt,
    required this.records,
    required this.createdBy,
    this.helpers = 0,
    this.machineId,
    this.implementId,
    this.taskId,
    this.source = 'manual',
    this.note,
    this.isReversal = false,
    this.correctsId,
    this.syncState = RowSyncState.synced,
    this.rejectReason,
  });

  factory WorkSessionInfo.fromJson(Map<String, dynamic> j) => WorkSessionInfo(
    id: j['id'] as String,
    crewUserIds: _ids(j['crew_user_ids']),
    helpers: j['helpers'] as int? ?? 0,
    workTypeId: j['work_type_id'] as String,
    machineId: j['machine_id'] as String?,
    implementId: j['implement_id'] as String?,
    taskId: j['task_id'] as String?,
    startedAt: DateTime.parse(j['started_at'] as String).toUtc(),
    endedAt: DateTime.parse(j['ended_at'] as String).toUtc(),
    source: j['source'] as String? ?? 'manual',
    note: j['note'] as String?,
    isReversal: j['is_reversal'] as bool? ?? false,
    correctsId: j['corrects_id'] as String?,
    createdBy: j['created_by'] as String,
    records: [
      for (final r in j['records'] as List<dynamic>? ?? const [])
        WorkRecordInfo.fromJson(r as Map<String, dynamic>),
    ],
  );

  final String id;
  final List<String> crewUserIds;

  /// Helpers without a name: no records of their own, but the same time (ADR-049).
  final int helpers;
  final String workTypeId;
  final String? machineId;
  final String? implementId;
  final String? taskId;
  final DateTime startedAt;
  final DateTime endedAt;

  /// `manual` (entered afterwards), `live` (start/stop tapped), `gps` (work mode),
  /// `check` (only ticked off, without times; ADR-047) or `hours` (a number of
  /// hours without clock times; ADR-112).
  final String source;
  final String? note;
  final bool isReversal;
  final String? correctsId;
  final String createdBy;

  /// Records the signed-in person may see; seasonal workers only get their own.
  final List<WorkRecordInfo> records;
  final RowSyncState syncState;
  final String? rejectReason;

  /// Only ticked off: no times, not in the reports (ADR-047).
  bool get isCheck => source == checkSource;

  /// Only the number of hours is known: start and end are noon of the day and
  /// must never be shown as times (ADR-112).
  bool get hoursOnly => source == hoursSource;

  /// The plots and times, the same for every person; taken from one of them.
  List<WorkRecordInfo> get segments {
    if (records.isEmpty) return const [];
    final first = records.first.userId;
    return [
      for (final r in records)
        if (r.userId == first) r,
    ]..sort((a, b) => a.startedAt.compareTo(b.startedAt));
  }

  /// Field time of one person.
  Duration get fieldTime => segments.fold(Duration.zero, (s, r) => s + r.fieldTime);

  Duration get transitTime =>
      segments.fold(Duration.zero, (s, r) => s + Duration(seconds: r.transitTimeS));

  /// Working hours of the whole crew (AKh).
  Duration get crewTime => fieldTime * people;

  /// Everyone who worked, the helpers without a name included.
  int get people => crewUserIds.length + helpers;

  double get workedAreaM2 => totalWorkedArea([
    for (final r in segments)
      (
        plotId: r.plotId,
        m2: r.workedAreaM2,
        plotM2: r.areaMode == AreaMode.full ? r.workedAreaM2 : null,
      ),
  ]);

  /// Body for sync push; the server adds author, device and the derived fields.
  Map<String, Object?> toPayload() => {
    'crew_user_ids': crewUserIds,
    'helpers': helpers,
    'work_type_id': workTypeId,
    'machine_id': machineId,
    'implement_id': implementId,
    'task_id': taskId,
    'started_at': startedAt.toIso8601String(),
    'ended_at': endedAt.toIso8601String(),
    'source': source,
    'note': note,
    'is_reversal': isReversal,
    'corrects_id': correctsId,
    'records': [for (final r in records) r.toJson()],
  };
}

/// Worked area of one entry. A plot booked more than once, e.g. started twice,
/// counts at most with its area, as in the reports (ADR-055); [plotM2] is that
/// area where known.
double totalWorkedArea(Iterable<({String? plotId, double? m2, double? plotM2})> parts) {
  final sums = <String, double>{};
  final limits = <String, double>{};
  for (final p in parts) {
    final (id, m2) = (p.plotId, p.m2);
    if (id == null || m2 == null) continue;
    sums[id] = (sums[id] ?? 0) + m2;
    if (p.plotM2 case final limit?) limits[id] = limit;
  }
  return sums.entries.fold(0, (s, e) => s + min(e.value, limits[e.key] ?? e.value));
}

/// Area of each record as the reports count it (ADR-055, ADR-079), by record id:
/// in one pass over a plot (a task, else the work type on one day) a plot counts
/// at most with what is left of it, so "whole plot" after a part is the rest,
/// also when the part was on an earlier day. [plotM2] is the area of each plot.
/// A visit of the crew counts once: the first of its records carries the area,
/// the others of the crew 0, and visits of only part of the crew count too
/// (ADR-083). Only valid entries with times are in it; ticked ones count no area.
Map<String, double> passAreas(Iterable<WorkSessionInfo> all, Map<String, double> plotM2) {
  final reversed = reversedSessions(all);
  final sessions = [
    for (final s in all)
      if (!s.isReversal &&
          !s.isCheck &&
          !reversed.contains(s.id) &&
          s.syncState != RowSyncState.rejected)
        s,
  ]..sort((a, b) => a.startedAt.compareTo(b.startedAt));
  final booked = <String, double>{};
  final areas = <String, double>{};
  for (final s in sessions) {
    for (final visit in _visits(s.records)) {
      final r = visit.first;
      final (id, m2) = (r.plotId, r.workedAreaM2);
      if (id == null || m2 == null) continue;
      final day = AppTime.toBerlin(r.startedAt);
      final key = s.taskId != null
          ? 'task|${s.taskId}|$id'
          : 'day|${s.workTypeId}|$id|${day.year}-${day.month}-${day.day}';
      final before = booked[key] ?? 0;
      final area = switch (plotM2[id]) {
        final limit? => max(0.0, min(m2, limit - before)),
        null => m2,
      };
      booked[key] = before + area;
      areas[r.id] = area;
      for (final other in visit.skip(1)) {
        areas[other.id] = 0;
      }
    }
  }
  return areas;
}

/// Records of a crew grouped by visit (same plot and times), in order of time.
List<List<WorkRecordInfo>> _visits(Iterable<WorkRecordInfo> records) {
  final visits = <String, List<WorkRecordInfo>>{};
  for (final r in records) {
    visits
        .putIfAbsent(
          '${r.plotId}|${r.startedAt.toIso8601String()}|${r.endedAt.toIso8601String()}',
          () => [],
        )
        .add(r);
  }
  return visits.values.toList()..sort((a, b) => a.first.startedAt.compareTo(b.first.startedAt));
}

/// Worked area of [records], which may be the whole crew's, with [passAreas];
/// records not in it as booked, each visit once.
double recordsArea(Iterable<WorkRecordInfo> records, Map<String, double> pass) =>
    records.any((r) => pass.containsKey(r.id))
    ? records.fold(0.0, (sum, r) => sum + (pass[r.id] ?? 0))
    : totalWorkedArea([
        for (final visit in _visits(records))
          (
            plotId: visit.first.plotId,
            m2: visit.first.workedAreaM2,
            plotM2: visit.first.areaMode == AreaMode.full ? visit.first.workedAreaM2 : null,
          ),
      ]);

/// One plot (or none) with from-to times, as entered in the form.
class WorkSegment {
  const WorkSegment({
    required this.startedAt,
    required this.endedAt,
    this.plotId,
    this.plotAreaM2,
    this.plotRowCount,
    this.areaMode = AreaMode.full,
    this.rows,
    this.sharePct,
    this.fieldTime,
    this.transitTime = Duration.zero,
  });

  final String? plotId;

  /// Official (else drawn) area and row count of the plot.
  final double? plotAreaM2;
  final int? plotRowCount;
  final DateTime startedAt;
  final DateTime endedAt;
  final AreaMode areaMode;
  final int? rows;
  final double? sharePct;

  /// Set from GPS (ADR-033); null is the whole span.
  final Duration? fieldTime;
  final Duration transitTime;

  /// Worked area in m² to 0.1, as on the server; null without plot.
  double? get workedAreaM2 {
    final area = plotAreaM2;
    if (plotId == null || area == null) return null;
    final m2 = switch (areaMode) {
      AreaMode.full => area,
      AreaMode.rows => area * (rows ?? 0) / (plotRowCount ?? 1),
      AreaMode.share => area * (sharePct ?? 0) / 100,
    };
    return (m2 * 10).round() / 10;
  }
}

sealed class SegmentProblem {
  const SegmentProblem(this.index);

  /// Position of the segment in the entered list.
  final int index;
}

class EndNotAfterStart extends SegmentProblem {
  const EndNotAfterStart(super.index);
}

/// Starts before the previous segment (in time) has ended.
class SegmentOverlap extends SegmentProblem {
  const SegmentOverlap(super.index);
}

class PlotMissing extends SegmentProblem {
  const PlotMissing(super.index);
}

class RowsInvalid extends SegmentProblem {
  const RowsInvalid(super.index);
}

class ShareInvalid extends SegmentProblem {
  const ShareInvalid(super.index);
}

/// Source of work only ticked off, without times (ADR-047).
const checkSource = 'check';

/// Source of work with a number of hours but no clock times (ADR-112).
const hoursSource = 'hours';

/// What blocks saving; the server checks the same (ADR-031). Work ticked off
/// ([untimed]) has no times, but always a plot (ADR-047).
List<SegmentProblem> checkSegments(
  List<WorkSegment> segments, {
  required bool countsArea,
  bool mayOverlap = false,
  bool untimed = false,
}) {
  final problems = <SegmentProblem>[];
  for (final (i, s) in segments.indexed) {
    if (!untimed && !s.endedAt.isAfter(s.startedAt)) problems.add(EndNotAfterStart(i));
    if ((countsArea || untimed) && s.plotId == null) problems.add(PlotMissing(i));
    if (s.plotId != null && s.areaMode == AreaMode.rows) {
      final rows = s.rows;
      final total = s.plotRowCount;
      if (rows == null || rows < 1 || total == null || rows > total) problems.add(RowsInvalid(i));
    }
    if (s.plotId != null && s.areaMode == AreaMode.share) {
      final share = s.sharePct;
      if (share == null || share <= 0 || share > 100) problems.add(ShareInvalid(i));
    }
  }
  final order = [for (var i = 0; i < segments.length; i++) i]
    ..sort((a, b) => segments[a].startedAt.compareTo(segments[b].startedAt));
  for (var k = 1; k < order.length && !mayOverlap && !untimed; k++) {
    if (segments[order[k]].startedAt.isBefore(segments[order[k - 1]].endedAt)) {
      problems.add(SegmentOverlap(order[k]));
    }
  }
  return problems;
}

/// How much of a plot one visit worked.
typedef VisitArea = ({AreaMode mode, int? rows, double? sharePct});

/// The area entered once for all visits of a plot, split over the visits by
/// their time (ADR-082). "Whole" stays whole on each visit; the pass counts the
/// plot once (ADR-055). Rows give each visit at least one row, or become a share
/// when there are more visits than rows. Invalid input is passed on unchanged,
/// so that the check of the segments names it.
List<VisitArea> splitArea(
  List<Duration> times, {
  required AreaMode mode,
  int? rows,
  double? sharePct,
  int? rowCount,
}) {
  final n = times.length;
  final same = [for (var i = 0; i < n; i++) (mode: mode, rows: rows, sharePct: sharePct)];
  if (n < 2 || mode == AreaMode.full) return same;
  final total = times.fold<int>(0, (s, t) => s + t.inSeconds);
  final weights = [for (final t in times) total == 0 ? 1.0 : t.inSeconds / total];
  final weightSum = weights.fold<double>(0, (s, w) => s + w);
  List<VisitArea> shares(double pct) {
    double round2(double v) => (v * 100).round() / 100;
    final parts = [for (final w in weights) max(0.01, round2(pct * w / weightSum))];
    final rest = round2(pct - parts.take(n - 1).fold<double>(0, (s, v) => s + v));
    parts[n - 1] = max(0.01, rest);
    return [for (final v in parts) (mode: AreaMode.share, rows: null, sharePct: v)];
  }

  switch (mode) {
    case AreaMode.rows:
      if (rows == null || rowCount == null || rows < 1 || rows > rowCount) return same;
      if (rows < n) return shares(rows / rowCount * 100);
      // One row each, the others by largest remainder.
      final extra = rows - n;
      final exact = [for (final w in weights) extra * w / weightSum];
      final counts = [for (final e in exact) e.floor()];
      final order = [for (var i = 0; i < n; i++) i]
        ..sort((a, b) => (exact[b] - counts[b]).compareTo(exact[a] - counts[a]));
      var left = extra - counts.fold<int>(0, (s, c) => s + c);
      for (final i in order) {
        if (left-- <= 0) break;
        counts[i]++;
      }
      return [for (final c in counts) (mode: AreaMode.rows, rows: c + 1, sharePct: null)];
    case AreaMode.share:
      if (sharePct == null || sharePct <= 0 || sharePct > 100) return same;
      return shares(sharePct);
    case AreaMode.full:
      return same;
  }
}

/// Ids of entries that have been reversed.
Set<String> reversedSessions(Iterable<WorkSessionInfo> all) => {
  for (final s in all)
    if (s.isReversal && s.syncState != RowSyncState.rejected) ?s.correctsId,
};

/// Entries the work list shows (ADR-081): neither reversals nor what they
/// reversed; a rejected one stays, it needs a look.
List<WorkSessionInfo> visibleSessions(List<WorkSessionInfo> all) {
  final reversed = reversedSessions(all);
  return [
    for (final s in all)
      if (!(s.isReversal && s.syncState != RowSyncState.rejected) && !reversed.contains(s.id)) s,
  ];
}

/// The valid entry that took the place of [s] after a change or a restore.
WorkSessionInfo? replacementOf(WorkSessionInfo s, Iterable<WorkSessionInfo> all) => all
    .where((x) => !x.isReversal && x.correctsId == s.id && x.syncState != RowSyncState.rejected)
    .firstOrNull;

/// Reversed entries nothing took the place of: deleted ones, which can be
/// booked again (ADR-081).
List<WorkSessionInfo> deletedSessions(List<WorkSessionInfo> all) {
  final reversed = reversedSessions(all);
  return [
    for (final s in all)
      if (!s.isReversal && reversed.contains(s.id) && replacementOf(s, all) == null) s,
  ];
}

/// Whether [a] and [b] book the same work: a restore rather than a change.
bool sameWork(WorkSessionInfo a, WorkSessionInfo b) {
  String key(WorkRecordInfo r) => [
    r.userId,
    r.plotId,
    r.startedAt.toIso8601String(),
    r.endedAt.toIso8601String(),
    r.workedAreaM2,
    r.workedRows,
    r.workedSharePct,
    r.fieldTimeS,
  ].join('|');
  List<String> keys(WorkSessionInfo s) => [for (final r in s.records) key(r)]..sort();
  return a.workTypeId == b.workTypeId &&
      a.machineId == b.machineId &&
      a.implementId == b.implementId &&
      a.helpers == b.helpers &&
      a.note == b.note &&
      keys(a).join('\n') == keys(b).join('\n');
}

/// Crew members of [entry] who have other valid work at the same time, e.g.
/// when two people booked the same work; only a hint, the entry may be right.
/// The entry [entry] replaces does not count; it is reversed with it.
/// Hours without clock times are at no time of the day (ADR-112).
Set<String> crewAlreadyBooked(WorkSessionInfo entry, Iterable<WorkSessionInfo> all) {
  if (entry.hoursOnly) return const {};
  final reversed = reversedSessions(all);
  final crew = entry.crewUserIds.toSet();
  bool overlaps(WorkSessionInfo other) => entry.segments.any(
    (a) => other.segments.any(
      (b) => a.startedAt.isBefore(b.endedAt) && b.startedAt.isBefore(a.endedAt),
    ),
  );
  return {
    for (final other in all)
      if (other.id != entry.id &&
          other.id != entry.correctsId &&
          !other.isReversal &&
          !other.hoursOnly &&
          !reversed.contains(other.id) &&
          other.syncState != RowSyncState.rejected &&
          other.crewUserIds.any(crew.contains) &&
          overlaps(other))
        ...other.crewUserIds.where(crew.contains),
  };
}

/// The recording person or `admin` may reverse a valid entry (ADR-031).
bool canReverseSession(
  WorkSessionInfo s, {
  required String userId,
  required bool isAdmin,
  required Set<String> reversed,
}) =>
    !s.isReversal &&
    !reversed.contains(s.id) &&
    s.syncState != RowSyncState.rejected &&
    (isAdmin || s.createdBy == userId);

/// Builds new entries and their reversals for the signed-in user.
class WorkBookings {
  const WorkBookings({required this.userId});

  final String userId;

  /// One record per person and segment, all with the same times.
  WorkSessionInfo create({
    required List<String> crewUserIds,
    required String workTypeId,
    required List<WorkSegment> segments,
    int helpers = 0,
    String? machineId,
    String? implementId,
    String? taskId,
    String source = 'manual',
    String? note,
    String? id,
    String? correctsId,
    DateTime? startedAt,
    DateTime? endedAt,
  }) {
    final crew = {...crewUserIds}.toList();
    final ordered = [...segments]..sort((a, b) => a.startedAt.compareTo(b.startedAt));
    return WorkSessionInfo(
      id: id ?? newId(),
      crewUserIds: crew,
      helpers: helpers,
      workTypeId: workTypeId,
      machineId: machineId,
      implementId: implementId,
      taskId: taskId,
      source: source,
      // From GPS the entry runs from start to stop, around its plots.
      startedAt: startedAt ?? ordered.first.startedAt,
      endedAt: endedAt ?? ordered.map((s) => s.endedAt).reduce((a, b) => a.isAfter(b) ? a : b),
      note: note,
      correctsId: correctsId,
      createdBy: userId,
      syncState: RowSyncState.pending,
      records: [
        for (final user in crew)
          for (final s in ordered)
            WorkRecordInfo(
              id: newId(),
              userId: user,
              plotId: s.plotId,
              startedAt: s.startedAt,
              endedAt: s.endedAt,
              workedAreaM2: s.workedAreaM2,
              workedRows: s.plotId != null && s.areaMode == AreaMode.rows ? s.rows : null,
              workedSharePct: s.plotId != null && s.areaMode == AreaMode.share
                  ? (s.sharePct! * 100).round() / 100
                  : null,
              fieldTimeS: s.fieldTime?.inSeconds,
              transitTimeS: s.transitTime.inSeconds,
            ),
      ],
    );
  }

  /// Books a deleted entry again as it was, in its place (ADR-081).
  WorkSessionInfo restore(WorkSessionInfo deleted) => _copy(deleted, reversal: false);

  /// Mirrors [original] with new record ids. A seasonal worker only knows their
  /// own records, so only entries they recorded (and see in full) can be mirrored.
  WorkSessionInfo reversal(WorkSessionInfo original) => _copy(original, reversal: true);

  /// [original] again, now booked to [taskId]: started without a task, the
  /// task created afterwards (ADR-106). Book [reversal] of the original first.
  WorkSessionInfo withTask(WorkSessionInfo original, String taskId) =>
      _copy(original, reversal: false, taskId: taskId);

  WorkSessionInfo _copy(WorkSessionInfo original, {required bool reversal, String? taskId}) =>
      WorkSessionInfo(
        id: newId(),
        crewUserIds: original.crewUserIds,
        helpers: original.helpers,
        workTypeId: original.workTypeId,
        machineId: original.machineId,
        implementId: original.implementId,
        taskId: taskId ?? original.taskId,
        startedAt: original.startedAt,
        endedAt: original.endedAt,
        source: original.source,
        note: original.note,
        isReversal: reversal,
        correctsId: original.id,
        createdBy: userId,
        syncState: RowSyncState.pending,
        records: [
          for (final r in original.records)
            WorkRecordInfo(
              id: newId(),
              userId: r.userId,
              plotId: r.plotId,
              startedAt: r.startedAt,
              endedAt: r.endedAt,
              workedAreaM2: r.workedAreaM2,
              workedRows: r.workedRows,
              workedSharePct: r.workedSharePct,
              fieldTimeS: r.fieldTimeS,
              transitTimeS: r.transitTimeS,
            ),
        ],
      );
}

List<String> _ids(Object? value) => [
  for (final id in (value is String ? jsonDecode(value) : value) as List<dynamic>) id as String,
];

double? _num(Object? value) => switch (value) {
  final num v => v.toDouble(),
  final String v => double.tryParse(v),
  _ => null,
};
