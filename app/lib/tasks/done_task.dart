import 'dart:convert';

import '../core/ids.dart';
import '../core/time.dart';
import '../fertilising/fertilising.dart';
import '../plots/plot.dart';
import '../spray/spray_application.dart';
import '../work/work_session.dart';
import 'task.dart';

/// How long a finished task took, per person (ADR-112).
sealed class DoneTime {
  const DoneTime();
}

class DoneSpan extends DoneTime {
  const DoneSpan(this.start, this.end);

  final DateTime start;
  final DateTime end;
}

/// A number of hours without clock times.
class DoneHours extends DoneTime {
  const DoneHours(this.perPerson);

  final Duration perPerson;
}

/// Hours typed as "1,5", "1.5" or "1:30"; null unless more than 0 and at most 24.
Duration? parseHours(String text) {
  final value = text.trim();
  final clock = RegExp(r'^(\d{1,2}):([0-5]\d)$').firstMatch(value);
  final double? hours = clock == null
      ? (RegExp(r'^\d+([.,]\d+)?$').hasMatch(value)
            ? double.tryParse(value.replaceAll(',', '.'))
            : null)
      : int.parse(clock.group(1)!) + int.parse(clock.group(2)!) / 60;
  if (hours == null || hours > 24) return null;
  final seconds = (hours * 3600).round();
  return seconds < 60 ? null : Duration(seconds: seconds);
}

/// A finished task as entered, before its records are added (ADR-112).
class DoneTaskDraft {
  const DoneTaskDraft({
    required this.sender,
    required this.workTypeId,
    required this.plotIds,
    required this.day,
    required this.crewIds,
    this.helpers = 0,
    this.title,
    this.notes,
    this.machineId,
    this.implementId,
    this.time,
    this.materials = const [],
    this.treatment,
  });

  final DoneTaskSender sender;
  final String workTypeId;
  final List<String> plotIds;

  /// Calendar day in Berlin as UTC midnight.
  final DateTime day;
  final List<String> crewIds;
  final int helpers;
  final String? title;
  final String? notes;
  final String? machineId;
  final String? implementId;

  /// Null when nobody knows how long it took.
  final DoneTime? time;

  /// Only on a server with `ServerFeature.taskMaterials` (ADR-124).
  final List<TaskMaterial> materials;
  final TaskTreatment? treatment;

  String get taskId => sender.taskId;

  DateTime get noon => AppTime.fromBerlin(day.year, day.month, day.day, 12, 0);

  /// The work on all of [plots], or null when only a record is kept and no time
  /// is known. The time is shared evenly among the plots, one after the other as
  /// the work form does with suggested hours; everybody gets all of it (ADR-031).
  WorkSessionInfo? work(List<PlotInfo> plots, {required String userId, required bool hasRecord}) {
    final time = this.time;
    if (time == null && hasRecord) return null;
    WorkSegment segment(PlotInfo p, DateTime start, DateTime end, [Duration? fieldTime]) =>
        WorkSegment(
          plotId: p.id,
          plotAreaM2: p.areaM2Official ?? p.areaM2Calc,
          plotRowCount: p.rowCount,
          startedAt: start,
          endedAt: end,
          fieldTime: fieldTime,
        );
    // Whole seconds that add up to exactly [total].
    int until(Duration total, int i) => total.inSeconds * i ~/ plots.length;
    return WorkBookings(userId: userId).create(
      crewUserIds: crewIds,
      helpers: helpers,
      workTypeId: workTypeId,
      machineId: machineId,
      implementId: implementId,
      taskId: taskId,
      source: switch (time) {
        DoneSpan() => 'manual',
        DoneHours() => hoursSource,
        null => checkSource,
      },
      segments: [
        for (final (i, p) in plots.indexed)
          switch (time) {
            DoneSpan(:final start, :final end) => segment(
              p,
              start.add(Duration(seconds: until(end.difference(start), i))),
              start.add(Duration(seconds: until(end.difference(start), i + 1))),
            ),
            DoneHours(:final perPerson) => segment(
              p,
              noon,
              noon,
              Duration(seconds: until(perPerson, i + 1) - until(perPerson, i)),
            ),
            null => segment(p, noon, noon),
          },
      ],
    );
  }

  /// Everything for the one request that stores the finished task.
  Map<String, Object?> request({
    required List<String> plotIds,
    WorkSessionInfo? work,
    ApplicationRecord? application,
    List<FertiliserRecordInfo> records = const [],
  }) => {
    ...TaskInfo(
        id: taskId,
        title: title,
        workTypeId: workTypeId,
        plotIds: plotIds,
        assignedUserIds: crewIds,
        notes: notes,
        active: true,
        version: 1,
        materials: materials,
        treatment: treatment,
      ).toJson(withMaterials: materials.isNotEmpty || treatment != null)
      ..remove('due_date')
      // Never a draft; the server does not take the field here.
      ..remove('released'),
    'id': taskId,
    'done_on': dayText(day),
    'changes': [
      if (application != null) ...[
        _change('spray_applications', application.application.id, {
          ...application.application.toPayload(),
        }),
        for (final m in application.stock) _change('stock_movements', m.id, m.toPayload()),
      ],
      for (final r in records) _change('fertiliser_records', r.id, r.toPayload()),
      if (work != null) _change('work_sessions', work.id, work.toPayload()),
    ],
  };

  static Map<String, Object?> _change(String table, String id, Map<String, Object?> payload) => {
    'table': table,
    'id': id,
    'payload': payload,
  };
}

/// Keeps the ids of a finished task while its forms are open. When the answer to a
/// request got lost and nothing was changed since, the same request goes out again
/// and the server recognises it, so nothing is stored twice (rule 3, ADR-112).
class DoneTaskSender {
  /// [taskId] of a task that exists already (ADR-125); else a new one.
  DoneTaskSender({String? taskId}) : taskId = taskId ?? newId();

  final String taskId;
  Map<String, Object?>? _last;

  /// [request], or the one sent before if it says the same with other row ids.
  Map<String, Object?> prepare(Map<String, Object?> request) {
    final last = _last;
    if (last != null && _content(last) == _content(request)) return last;
    return _last = request;
  }

  static String _content(Map<String, Object?> request) =>
      jsonEncode({...request, 'changes': _withoutIds(request['changes'])});

  static Object? _withoutIds(Object? value) => switch (value) {
    final Map<String, Object?> map => {
      for (final e in map.entries)
        if (e.key != 'id' && e.key != 'spray_application_id') e.key: _withoutIds(e.value),
    },
    final List<Object?> list => [for (final v in list) _withoutIds(v)],
    _ => value,
  };
}
