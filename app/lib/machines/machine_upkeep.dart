import '../alerts/alert.dart' show AlertPhotoInfo;
import '../alerts/photo_store.dart';
import '../core/ids.dart';
import '../data/database.dart';
import '../work/work_session.dart';

/// Kinds of machine events (docs/SPEC.md §4, ADR-039).
enum MachineEventKind { hourMeterReading, maintenanceDone, defect, defectResolved }

const _kindNames = {
  MachineEventKind.hourMeterReading: 'hour_meter_reading',
  MachineEventKind.maintenanceDone: 'maintenance_done',
  MachineEventKind.defect: 'defect',
  MachineEventKind.defectResolved: 'defect_resolved',
};

extension MachineEventKindName on MachineEventKind {
  /// The name in the database and the API.
  String get wire => _kindNames[this]!;

  static MachineEventKind parse(String wire) =>
      _kindNames.entries.firstWhere((e) => e.value == wire).key;
}

/// Readings and defects come from anyone; closing them is for admin and staff.
bool mayCloseUpkeep({required bool seasonal}) => !seasonal;

/// Recurring upkeep of a machine, kept by `admin`.
class MaintenanceItemInfo {
  const MaintenanceItemInfo({
    required this.id,
    required this.machineId,
    required this.title,
    required this.active,
    required this.version,
    this.intervalHours,
    this.intervalDays,
  });

  factory MaintenanceItemInfo.fromJson(Map<String, dynamic> j) => MaintenanceItemInfo(
    id: j['id'] as String,
    machineId: j['machine_id'] as String,
    title: j['title'] as String,
    intervalHours: _num(j['interval_hours']),
    intervalDays: j['interval_days'] as int?,
    active: j['active'] as bool? ?? true,
    version: j['version'] as int,
  );

  final String id;
  final String machineId;
  final String title;
  final double? intervalHours;
  final int? intervalDays;
  final bool active;
  final int version;
}

class MachineEventInfo {
  const MachineEventInfo({
    required this.id,
    required this.machineId,
    required this.kind,
    required this.ts,
    required this.createdBy,
    this.hours,
    this.maintenanceItemId,
    this.defectId,
    this.text,
    this.photos = const [],
    this.isReversal = false,
    this.correctsId,
    this.syncState = RowSyncState.synced,
    this.rejectReason,
  });

  factory MachineEventInfo.fromJson(Map<String, dynamic> j) {
    final id = j['id'] as String;
    return MachineEventInfo(
      id: id,
      machineId: j['machine_id'] as String,
      kind: MachineEventKindName.parse(j['kind'] as String),
      ts: DateTime.parse(j['ts'] as String).toUtc(),
      hours: _num(j['hours']),
      maintenanceItemId: j['maintenance_item_id'] as String?,
      defectId: j['defect_id'] as String?,
      text: j['text'] as String?,
      createdBy: j['created_by'] as String,
      isReversal: j['is_reversal'] as bool? ?? false,
      correctsId: j['corrects_id'] as String?,
      photos: [
        for (final p in j['photos'] as List<dynamic>? ?? const [])
          AlertPhotoInfo.fromJson(
            p as Map<String, dynamic>,
            alertId: id,
            kind: PhotoKind.machineEvent,
          ),
      ],
    );
  }

  final String id;
  final String machineId;
  final MachineEventKind kind;
  final DateTime ts;
  final double? hours;
  final String? maintenanceItemId;
  final String? defectId;
  final String? text;
  final String createdBy;

  /// Defect photos, described like alert photos with this event as owner.
  final List<AlertPhotoInfo> photos;
  final bool isReversal;
  final String? correctsId;
  final RowSyncState syncState;
  final String? rejectReason;

  /// Photos still valid, without reversed ones.
  List<AlertPhotoInfo> get validPhotos {
    final reversed = {
      for (final p in photos)
        if (p.isReversal) p.correctsId,
    };
    return [
      for (final p in photos)
        if (!p.isReversal && !reversed.contains(p.id)) p,
    ];
  }

  Map<String, Object?> toPayload() => {
    'machine_id': machineId,
    'kind': kind.wire,
    'ts': ts.toUtc().toIso8601String(),
    'hours': hours,
    'maintenance_item_id': maintenanceItemId,
    'defect_id': defectId,
    'text': text,
    'is_reversal': isReversal,
    'corrects_id': correctsId,
  };
}

/// New events of the signed-in person (rule 3: ids from the client).
class MachineBookings {
  const MachineBookings({required this.userId});

  final String userId;

  MachineEventInfo create(
    String machineId,
    MachineEventKind kind, {
    DateTime? ts,
    double? hours,
    String? maintenanceItemId,
    String? defectId,
    String? text,
  }) => MachineEventInfo(
    id: newId(),
    machineId: machineId,
    kind: kind,
    ts: (ts ?? DateTime.now()).toUtc(),
    hours: hours,
    maintenanceItemId: maintenanceItemId,
    defectId: defectId,
    text: text,
    createdBy: userId,
    syncState: RowSyncState.pending,
  );

  /// Takes an event back, e.g. a defect resolved by mistake (rule 2).
  MachineEventInfo reversal(MachineEventInfo e) => MachineEventInfo(
    id: newId(),
    machineId: e.machineId,
    kind: e.kind,
    ts: e.ts,
    hours: e.hours,
    maintenanceItemId: e.maintenanceItemId,
    defectId: e.defectId,
    text: e.text,
    createdBy: userId,
    isReversal: true,
    correctsId: e.id,
    syncState: RowSyncState.pending,
  );
}

/// The recording person or admin takes an event back, as with alerts.
bool mayReverseMachineEvent(MachineEventInfo e, {required String userId, required bool isAdmin}) =>
    isAdmin || e.createdBy == userId;

/// Events still valid, without reversals and what they reversed, oldest first.
List<MachineEventInfo> validMachineEvents(Iterable<MachineEventInfo> all) {
  final reversed = {
    for (final e in all)
      if (e.isReversal) e.correctsId,
  };
  return [
    for (final e in all)
      if (!e.isReversal && !reversed.contains(e.id) && e.syncState != RowSyncState.rejected) e,
  ]..sort((a, b) => a.ts.compareTo(b.ts));
}

/// Defects of one machine without a valid resolution, newest first.
List<MachineEventInfo> openDefects(String machineId, List<MachineEventInfo> valid) {
  final resolved = {
    for (final e in valid)
      if (e.kind == MachineEventKind.defectResolved) e.defectId,
  };
  return [
    for (final e in valid.reversed)
      if (e.machineId == machineId && e.kind == MachineEventKind.defect && !resolved.contains(e.id))
        e,
  ];
}

/// The resolution of a defect, if any.
MachineEventInfo? resolutionOf(MachineEventInfo defect, List<MachineEventInfo> valid) => valid
    .where((e) => e.kind == MachineEventKind.defectResolved && e.defectId == defect.id)
    .firstOrNull;

/// Hour meter of one machine at any time: the last reading plus the work
/// after it (ADR-039). Built once from valid events and work entries.
class HourMeter {
  HourMeter({
    required this.machineId,
    required double? startHours,
    required List<MachineEventInfo> valid,
    required Iterable<WorkSessionInfo> sessions,
  }) : _start = startHours ?? 0,
       _readings = [
         for (final e in valid)
           if (e.machineId == machineId && e.hours != null) e,
       ],
       _work = _workOf(machineId, sessions);

  final String machineId;
  final double _start;

  /// Readings and maintenances with hours, oldest first; both set the meter.
  final List<MachineEventInfo> _readings;

  /// (start, hours) of every valid entry with this machine, oldest first.
  final List<(DateTime, double)> _work;

  static List<(DateTime, double)> _workOf(String id, Iterable<WorkSessionInfo> sessions) {
    final reversed = reversedSessions(sessions);
    return [
      for (final s in sessions)
        if (!s.isReversal &&
            !reversed.contains(s.id) &&
            s.syncState != RowSyncState.rejected &&
            (s.machineId == id || s.implementId == id))
          // Once per entry, not per person (docs/SPEC.md §9).
          (s.startedAt, (s.fieldTime + s.transitTime).inSeconds / 3600),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
  }

  /// The meter at [at]; work counts from its start.
  double at(DateTime at) {
    final reading = _readings.where((r) => !r.ts.isAfter(at)).lastOrNull;
    final from = reading?.ts;
    var hours = reading?.hours ?? _start;
    for (final (start, h) in _work) {
      if (start.isAfter(at)) break;
      if (from == null || !start.isBefore(from)) hours += h;
    }
    return hours;
  }

  /// The last reading, if any, e.g. to show how old the estimate is.
  MachineEventInfo? get lastReading => _readings.lastOrNull;
}

enum MaintenanceDue { notRecorded, ok, soon, due }

/// Where an item stands; [hoursLeft] and [daysLeft] are negative when overdue.
class MaintenanceState {
  const MaintenanceState({
    required this.item,
    required this.due,
    this.last,
    this.hoursLeft,
    this.daysLeft,
  });

  final MaintenanceItemInfo item;
  final MaintenanceDue due;
  final MachineEventInfo? last;
  final double? hoursLeft;
  final int? daysLeft;
}

/// Due when the hours or the days are reached; soon with at most 10 % of the
/// hours or 14 days left (ADR-039).
MaintenanceState maintenanceState(
  MaintenanceItemInfo item,
  List<MachineEventInfo> valid,
  HourMeter meter,
  DateTime now,
) {
  final last = valid
      .where((e) => e.kind == MachineEventKind.maintenanceDone && e.maintenanceItemId == item.id)
      .lastOrNull;
  if (last == null) return MaintenanceState(item: item, due: MaintenanceDue.notRecorded);
  double? hoursLeft;
  int? daysLeft;
  var due = MaintenanceDue.ok;
  if (item.intervalHours case final interval?) {
    final doneAt = last.hours ?? meter.at(last.ts);
    hoursLeft = doneAt + interval - meter.at(now);
    if (hoursLeft <= 0) {
      due = MaintenanceDue.due;
    } else if (hoursLeft <= interval * 0.1) {
      due = MaintenanceDue.soon;
    }
  }
  if (item.intervalDays case final interval?) {
    daysLeft = last.ts.add(Duration(days: interval)).difference(now).inDays;
    if (!now.isBefore(last.ts.add(Duration(days: interval)))) {
      due = MaintenanceDue.due;
    } else if (daysLeft <= 14 && due == MaintenanceDue.ok) {
      due = MaintenanceDue.soon;
    }
  }
  return MaintenanceState(
    item: item,
    due: due,
    last: last,
    hoursLeft: hoursLeft,
    daysLeft: daysLeft,
  );
}

double? _num(Object? value) => switch (value) {
  final num v => v.toDouble(),
  final String v => double.tryParse(v),
  _ => null,
};
