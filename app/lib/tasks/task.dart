import 'dart:convert';

import '../core/ids.dart';
import '../core/time.dart';
import '../data/database.dart';
import '../products/product.dart' show ProductUnit;
import '../spray/plan_plot_crop.dart';
import '../spray/spray_application.dart';
import '../work/work_session.dart';

enum TaskPriority { low, normal, high }

enum TaskEventKind {
  started,
  plotDone,
  done,
  comment,
  cancelled;

  String get wire => this == plotDone ? 'plot_done' : name;

  static TaskEventKind fromWire(String value) =>
      value == 'plot_done' ? plotDone : TaskEventKind.values.byName(value);
}

/// A product of a plant protection or fertilising task (ADR-124).
class TaskMaterial {
  const TaskMaterial({
    required this.productId,
    required this.amountPerHa,
    this.useIds = const [],
    this.productName,
    this.unit,
  });

  factory TaskMaterial.fromJson(Map<String, dynamic> j) => TaskMaterial(
    productId: j['product_id'] as String,
    amountPerHa: _num(j['amount_per_ha'])!,
    useIds: _ids(j['use_ids'] ?? const []),
    productName: j['product_name'] as String?,
    unit: ProductUnit.values.where((u) => u.name == j['unit']).firstOrNull,
  );

  final String productId;

  /// Plant protection: in the product's unit. Fertilising: always kg.
  final double amountPerHa;

  /// Authorised uses the product is applied for, at most one per crop (ADR-111).
  final List<String> useIds;

  /// Copies the server keeps for seasonal workers, who get no products; never sent.
  final String? productName;
  final ProductUnit? unit;

  Map<String, Object?> toJson() => {
    'product_id': productId,
    'amount_per_ha': amountPerHa,
    'use_ids': useIds,
  };
}

/// How a plant protection task is to be applied (ADR-124); only the share is always
/// known.
class TaskTreatment {
  const TaskTreatment({
    this.treatedSharePct = 100,
    this.waterLPerHa,
    this.tankVolumeL,
    this.bbchStage,
    this.plotCrops = const [],
  });

  factory TaskTreatment.fromJson(Map<String, dynamic> j) => TaskTreatment(
    treatedSharePct: _num(j['treated_share_pct']) ?? 100,
    waterLPerHa: _num(j['water_l_per_ha']),
    tankVolumeL: _num(j['tank_volume_l']),
    bbchStage: j['bbch_stage'] as String?,
    plotCrops: [
      for (final c in j['plot_crops'] as List<dynamic>? ?? const [])
        PlanPlotCrop.fromJson(c as Map<String, dynamic>),
    ],
  );

  final double treatedSharePct;
  final double? waterLPerHa;
  final double? tankVolumeL;

  /// Expected stage for the checks; the record needs its own.
  final String? bbchStage;

  /// The crop per arable plot.
  final List<PlanPlotCrop> plotCrops;

  /// Season of the crop per plot id, as the checks take it.
  Map<String, int> get cropSeasons => {for (final c in plotCrops) c.plotId: c.season};

  Map<String, Object?> toJson() => {
    'treated_share_pct': treatedSharePct,
    'water_l_per_ha': waterLPerHa,
    'tank_volume_l': tankVolumeL,
    'bbch_stage': bbchStage,
    'plot_crops': [for (final c in plotCrops) c.toJson()],
  };
}

/// A task planned by `admin` (docs/SPEC.md §4, ADR-032).
class TaskInfo {
  const TaskInfo({
    required this.id,
    required this.workTypeId,
    required this.plotIds,
    required this.active,
    required this.version,
    this.title,
    this.dueDate,
    this.priority = TaskPriority.normal,
    this.assignedUserIds = const [],
    this.notes,
    this.sprayPlanId,
    this.fertiliserPlanId,
    this.needsRecord = false,
    this.materials = const [],
    this.treatment,
    this.released = true,
    this.createdBy,
    this.provisionalUntil,
    this.rejectReason,
  });

  /// Lists and objects may also come as JSON text, as the local database keeps them.
  factory TaskInfo.fromJson(Map<String, dynamic> j) => TaskInfo(
    id: j['id'] as String,
    title: j['title'] as String?,
    workTypeId: j['work_type_id'] as String,
    plotIds: _ids(j['plot_ids']),
    dueDate: j['due_date'] == null ? null : _day(j['due_date'] as String),
    priority: TaskPriority.values.byName(j['priority'] as String? ?? 'normal'),
    assignedUserIds: _ids(j['assigned_user_ids'] ?? const []),
    notes: j['notes'] as String?,
    sprayPlanId: j['spray_plan_id'] as String?,
    fertiliserPlanId: j['fertiliser_plan_id'] as String?,
    needsRecord: j['needs_record'] as bool? ?? false,
    materials: [
      for (final m in _json(j['materials']) as List<dynamic>? ?? const [])
        TaskMaterial.fromJson(m as Map<String, dynamic>),
    ],
    treatment: switch (_json(j['treatment'])) {
      final Map<String, dynamic> t => TaskTreatment.fromJson(t),
      _ => null,
    },
    released: j['released'] as bool? ?? true,
    createdBy: j['created_by'] as String?,
    provisionalUntil: j['provisional_until'] == null
        ? null
        : DateTime.parse(j['provisional_until'] as String).toUtc(),
    rejectReason: j['reject_reason'] as String?,
    active: j['active'] as bool? ?? true,
    version: j['version'] as int,
  );

  final String id;

  /// Null shows the work type's name.
  final String? title;
  final String workTypeId;
  final List<String> plotIds;

  /// Calendar day as UTC midnight.
  final DateTime? dueDate;
  final TaskPriority priority;
  final List<String> assignedUserIds;
  final String? notes;

  /// The spray plan the task was made from before ADR-124; old records name only that.
  final String? sprayPlanId;

  /// The same for a fertiliser plan.
  final String? fertiliserPlanId;

  /// Done only by its plant protection application or fertiliser records, not by
  /// work or by hand; the server ticks the plots they cover (ADR-112).
  final bool needsRecord;

  /// What to spray or spread, in the order entered; may be empty (ADR-124).
  final List<TaskMaterial> materials;

  /// Only for plant protection.
  final TaskTreatment? treatment;

  /// False for a draft, which only `admin` sees.
  final bool released;

  /// Null for tasks from before ADR-126.
  final String? createdBy;

  /// Only on tasks created by `staff`: until then `admin` may erase them completely,
  /// afterwards they are fixed (ADR-126).
  final DateTime? provisionalUntil;

  /// Why the server did not take a task created on this device.
  final String? rejectReason;
  final bool active;
  final int version;

  TaskInfo copyWith({List<TaskMaterial>? materials, TaskTreatment? treatment, bool? released}) =>
      TaskInfo(
        id: id,
        title: title,
        workTypeId: workTypeId,
        plotIds: plotIds,
        dueDate: dueDate,
        priority: priority,
        assignedUserIds: assignedUserIds,
        notes: notes,
        sprayPlanId: sprayPlanId,
        fertiliserPlanId: fertiliserPlanId,
        needsRecord: needsRecord,
        materials: materials ?? this.materials,
        treatment: treatment ?? this.treatment,
        released: released ?? this.released,
        createdBy: createdBy,
        provisionalUntil: provisionalUntil,
        rejectReason: rejectReason,
        active: active,
        version: version,
      );

  bool get provisional => provisionalUntil?.isAfter(AppTime.nowUtc()) ?? false;

  /// Seasonal workers work on tasks assigned to them, admin and staff on all (§2).
  bool mayWorkOn({required String userId, required bool seasonal}) =>
      !seasonal || assignedUserIds.contains(userId);

  /// Whether this person sees the task at all: drafts only `admin`, seasonal workers
  /// only what is assigned to them.
  bool visibleTo({required String userId, required bool admin, required bool seasonal}) =>
      (released || admin) && mayWorkOn(userId: userId, seasonal: seasonal);

  /// Body for the admin API. [withMaterials] also sends materials, treatment and
  /// release: only to a server with `ServerFeature.taskMaterials`. Left out of an
  /// update they stay as they are.
  Map<String, Object?> toJson({required bool withMaterials}) => {
    'title': title,
    'work_type_id': workTypeId,
    'plot_ids': plotIds,
    'due_date': dueDate == null ? null : dayText(dueDate!),
    'priority': priority.name,
    'assigned_user_ids': assignedUserIds,
    'notes': notes,
    if (withMaterials) ...{
      'materials': [for (final m in materials) m.toJson()],
      'treatment': treatment?.toJson(),
      'released': released,
    },
  };
}

class TaskEventInfo {
  const TaskEventInfo({
    required this.id,
    required this.taskId,
    required this.kind,
    required this.ts,
    required this.createdBy,
    this.plotId,
    this.text,
    this.isReversal = false,
    this.correctsId,
    this.syncState = RowSyncState.synced,
    this.rejectReason,
  });

  factory TaskEventInfo.fromJson(Map<String, dynamic> j) => TaskEventInfo(
    id: j['id'] as String,
    taskId: j['task_id'] as String,
    kind: TaskEventKind.fromWire(j['kind'] as String),
    plotId: j['plot_id'] as String?,
    ts: DateTime.parse(j['ts'] as String).toUtc(),
    text: j['text'] as String?,
    isReversal: j['is_reversal'] as bool? ?? false,
    correctsId: j['corrects_id'] as String?,
    createdBy: j['created_by'] as String,
  );

  final String id;
  final String taskId;
  final TaskEventKind kind;
  final String? plotId;
  final DateTime ts;
  final String? text;
  final bool isReversal;
  final String? correctsId;
  final String createdBy;
  final RowSyncState syncState;
  final String? rejectReason;

  Map<String, Object?> toPayload() => {
    'task_id': taskId,
    'kind': kind.wire,
    'plot_id': plotId,
    'ts': ts.toIso8601String(),
    'text': text,
    'is_reversal': isReversal,
    'corrects_id': correctsId,
  };
}

/// Builds task events for the signed-in user.
class TaskBookings {
  const TaskBookings({required this.userId});

  final String userId;

  TaskEventInfo event(
    String taskId,
    TaskEventKind kind, {
    required DateTime ts,
    String? plotId,
    String? text,
  }) => TaskEventInfo(
    id: newId(),
    taskId: taskId,
    kind: kind,
    plotId: plotId,
    ts: ts,
    text: text,
    createdBy: userId,
    syncState: RowSyncState.pending,
  );

  TaskEventInfo reversal(TaskEventInfo original, {required DateTime ts}) => TaskEventInfo(
    id: newId(),
    taskId: original.taskId,
    kind: original.kind,
    plotId: original.plotId,
    ts: ts,
    isReversal: true,
    correctsId: original.id,
    createdBy: userId,
    syncState: RowSyncState.pending,
  );
}

enum PlotProgress { open, started, done }

/// How a plot became done; manual can be taken back, the others only by
/// reversing the work, application or record.
enum DoneBy { work, application, record, manual }

enum TaskStatus { open, inProgress, done, cancelled }

class TaskProgressInfo {
  const TaskProgressInfo({
    required this.status,
    required this.plots,
    required this.doneBy,
    required this.manualDone,
    required this.workTime,
    this.doneAreaM2 = 0,
    this.totalAreaM2 = 0,
    this.doneOn,
  });

  final TaskStatus status;
  final Map<String, PlotProgress> plots;
  final Map<String, DoneBy> doneBy;

  /// Valid `plot_done` events per plot, for taking a manual tick back.
  final Map<String, TaskEventInfo> manualDone;

  /// Working hours of everyone on the task (AKh), from the visible records.
  final Duration workTime;

  /// Worked area of the task's plots: done plots in full, started ones by
  /// their recorded rows or share.
  final double doneAreaM2;
  final double totalAreaM2;

  /// Day the task was finished in Berlin, as UTC midnight; null unless done.
  final DateTime? doneOn;

  /// 0 to 1, by area.
  double get areaFraction => totalAreaM2 <= 0 ? 0 : (doneAreaM2 / totalAreaM2).clamp(0, 1);
}

Set<String> _reversedEvents(Iterable<TaskEventInfo> events) => {
  for (final e in events)
    if (e.isReversal && e.syncState != RowSyncState.rejected) ?e.correctsId,
};

/// Valid events of [taskId]: no reversals, not reversed, not rejected.
List<TaskEventInfo> validEvents(Iterable<TaskEventInfo> events, String taskId) {
  final mine = [
    for (final e in events)
      if (e.taskId == taskId) e,
  ];
  final reversed = _reversedEvents(mine);
  return [
    for (final e in mine)
      if (!e.isReversal && !reversed.contains(e.id) && e.syncState != RowSyncState.rejected) e,
  ];
}

/// Status derived from events, recorded work and applications, never stored
/// (docs/SPEC.md §4). A plot is done when work for the task covered the whole
/// plot, also in parts that add up (rows by [rowCounts] of the plots, shares to
/// 100 %), an application of the task or of the plan it came from treated it, or
/// someone ticked it. Each row counts once, also when worked from both sides.
/// Where the task needs its record, only that makes a plot done (ADR-112).
TaskProgressInfo taskProgress(
  TaskInfo task, {
  required Iterable<TaskEventInfo> events,
  required Iterable<WorkSessionInfo> sessions,
  Iterable<SprayApplicationInfo> applications = const [],
  Map<String, int?> rowCounts = const {},
  Map<String, double> areasM2 = const {},
}) {
  final valid = validEvents(events, task.id);
  final plots = {for (final id in task.plotIds) id: PlotProgress.open};
  final doneBy = <String, DoneBy>{};
  final reversed = reversedSessions(sessions);
  var workTime = Duration.zero;
  final covered = <String, double>{};
  DateTime? last;
  void finished(DateTime ts) => last = last == null || ts.isAfter(last!) ? ts : last;
  for (final s in sessions) {
    if (s.taskId != task.id ||
        s.isReversal ||
        reversed.contains(s.id) ||
        s.syncState == RowSyncState.rejected) {
      continue;
    }
    for (final r in s.records) {
      workTime += r.fieldTime;
    }
    finished(s.endedAt);
    for (final r in s.segments) {
      final id = r.plotId;
      if (id == null || !plots.containsKey(id)) continue;
      final rows = rowCounts[id];
      final part = switch (r.areaMode) {
        AreaMode.full => 1.0,
        AreaMode.rows => rows == null || rows <= 0 ? 0.0 : r.workedRows! / rows,
        AreaMode.share => r.workedSharePct! / 100,
      };
      covered[id] = (covered[id] ?? 0) + part;
      // A little tolerance for shares like 33.3 + 33.3 + 33.4.
      if (covered[id]! >= 0.999 && !task.needsRecord) {
        plots[id] = PlotProgress.done;
        doneBy[id] ??= DoneBy.work;
      } else if (plots[id] == PlotProgress.open) {
        plots[id] = PlotProgress.started;
      }
    }
  }
  // Linked by the task, older ones by the plan it came from (ADR-124). Fertiliser
  // records count through the ticks that follow them (ADR-114).
  bool ofTask(SprayApplicationInfo a) =>
      a.taskId == task.id || (a.planId != null && a.planId == task.sprayPlanId);
  if (applications.any(ofTask)) {
    for (final a in visibleApplications(applications).where(ofTask)) {
      finished(a.startedAt);
      for (final p in a.plots) {
        if (!plots.containsKey(p.plotId)) continue;
        plots[p.plotId] = PlotProgress.done;
        doneBy[p.plotId] ??= task.needsRecord ? DoneBy.record : DoneBy.application;
      }
    }
  }
  final manualDone = <String, TaskEventInfo>{};
  for (final e in valid) {
    final id = e.plotId;
    if (e.kind != TaskEventKind.plotDone || id == null || !plots.containsKey(id)) continue;
    if (!task.needsRecord) manualDone[id] = e;
    plots[id] = PlotProgress.done;
    doneBy[id] ??= task.needsRecord ? DoneBy.record : DoneBy.manual;
  }
  for (final e in valid) {
    if (e.kind == TaskEventKind.plotDone || e.kind == TaskEventKind.done) finished(e.ts);
  }
  final kinds = {for (final e in valid) e.kind};
  final allDone = plots.isNotEmpty && plots.values.every((p) => p == PlotProgress.done);
  final status = kinds.contains(TaskEventKind.cancelled)
      ? TaskStatus.cancelled
      : kinds.contains(TaskEventKind.done) || allDone
      ? TaskStatus.done
      : kinds.contains(TaskEventKind.started) || plots.values.any((p) => p != PlotProgress.open)
      ? TaskStatus.inProgress
      : TaskStatus.open;
  var doneArea = 0.0;
  var totalArea = 0.0;
  for (final MapEntry(key: id, value: state) in plots.entries) {
    final area = areasM2[id] ?? 0;
    totalArea += area;
    doneArea += switch (state) {
      PlotProgress.done => area,
      // Worked but not recorded: open as far as the task goes.
      PlotProgress.started => task.needsRecord ? 0 : area * (covered[id] ?? 0).clamp(0, 1),
      PlotProgress.open => 0,
    };
  }
  return TaskProgressInfo(
    status: status,
    doneAreaM2: doneArea,
    totalAreaM2: totalArea,
    plots: plots,
    doneBy: doneBy,
    manualDone: manualDone,
    workTime: workTime,
    doneOn: status == TaskStatus.done && last != null ? berlinDay(last!) : null,
  );
}

/// Calendar day in Berlin as UTC midnight.
DateTime berlinDay(DateTime utc) {
  final t = AppTime.toBerlin(utc);
  return DateTime.utc(t.year, t.month, t.day);
}

Object? _json(Object? value) => value is String ? jsonDecode(value) : value;

List<String> _ids(Object? value) => [for (final id in _json(value) as List<dynamic>) id as String];

/// Decimals may arrive as text.
double? _num(Object? value) => switch (value) {
  null => null,
  final num v => v.toDouble(),
  final String v => double.parse(v),
  _ => throw FormatException('not a number: $value'),
};

DateTime _day(String text) {
  final d = DateTime.parse(text);
  return DateTime.utc(d.year, d.month, d.day);
}

/// "2026-06-02" of a calendar day.
String dayText(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';
