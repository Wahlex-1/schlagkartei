import '../core/ids.dart';
import '../data/database.dart';
import '../stock/stock.dart';

class ApplicationPlot {
  const ApplicationPlot({
    required this.id,
    required this.plotId,
    required this.treatedAreaM2,
    required this.cropEppoCode,
    this.cropPurpose,
  });

  factory ApplicationPlot.fromJson(Map<String, dynamic> j) => ApplicationPlot(
    id: j['id'] as String,
    plotId: j['plot_id'] as String,
    treatedAreaM2: _num(j['treated_area_m2']),
    cropEppoCode: j['crop_eppo_code'] as String,
    cropPurpose: j['crop_purpose'] as String?,
  );

  final String id;
  final String plotId;
  final double treatedAreaM2;
  final String cropEppoCode;

  /// Copy of what the crop was grown for (ADR-113); null where not known.
  final String? cropPurpose;

  Map<String, Object?> toJson() => {
    'id': id,
    'plot_id': plotId,
    'treated_area_m2': treatedAreaM2,
    'crop_eppo_code': cropEppoCode,
    // Left out when empty, as for older servers.
    'crop_purpose': ?cropPurpose,
  };
}

class ApplicationItem {
  const ApplicationItem({
    required this.id,
    required this.productId,
    required this.dosePerHa,
    required this.totalQuantity,
    this.productName,
    this.registrationNumber,
  });

  factory ApplicationItem.fromJson(Map<String, dynamic> j) => ApplicationItem(
    id: j['id'] as String,
    productId: j['product_id'] as String,
    dosePerHa: _num(j['dose_per_ha']),
    totalQuantity: _num(j['total_quantity']),
    productName: j['product_name'] as String?,
    registrationNumber: j['registration_number'] as String?,
  );

  final String id;
  final String productId;
  final double dosePerHa;

  /// Quantity actually used, in the product's unit.
  final double totalQuantity;

  /// Copies the server keeps with the record; null until synced.
  final String? productName;
  final String? registrationNumber;

  Map<String, Object?> toJson() => {
    'id': id,
    'product_id': productId,
    'dose_per_ha': dosePerHa,
    'total_quantity': totalQuantity,
  };
}

/// One plant protection application, the record of docs/SPEC.md §8 (ADR-028).
class SprayApplicationInfo {
  const SprayApplicationInfo({
    required this.id,
    required this.applicatorUserId,
    required this.startedAt,
    required this.bbchStage,
    required this.plots,
    required this.items,
    required this.createdBy,
    this.planId,
    this.taskId,
    this.machineId,
    this.implementId,
    this.endedAt,
    this.waterLPerHa,
    this.plantHeightCm,
    this.target,
    this.weatherNote,
    this.notes,
    this.isReversal = false,
    this.correctsId,
    this.syncState = RowSyncState.synced,
    this.rejectReason,
  });

  factory SprayApplicationInfo.fromJson(Map<String, dynamic> j) => SprayApplicationInfo(
    id: j['id'] as String,
    planId: j['plan_id'] as String?,
    taskId: j['task_id'] as String?,
    applicatorUserId: j['applicator_user_id'] as String,
    machineId: j['machine_id'] as String?,
    implementId: j['implement_id'] as String?,
    startedAt: DateTime.parse(j['started_at'] as String).toUtc(),
    endedAt: j['ended_at'] == null ? null : DateTime.parse(j['ended_at'] as String).toUtc(),
    bbchStage: j['bbch_stage'] as String,
    waterLPerHa: j['water_l_per_ha'] == null ? null : _num(j['water_l_per_ha']),
    plantHeightCm: j['plant_height_cm'] == null ? null : _num(j['plant_height_cm']),
    target: j['target'] as String?,
    weatherNote: j['weather_note'] as String?,
    notes: j['notes'] as String?,
    isReversal: j['is_reversal'] as bool? ?? false,
    correctsId: j['corrects_id'] as String?,
    createdBy: j['created_by'] as String,
    plots: [
      for (final p in j['plots'] as List<dynamic>)
        ApplicationPlot.fromJson(p as Map<String, dynamic>),
    ],
    items: [
      for (final i in j['items'] as List<dynamic>)
        ApplicationItem.fromJson(i as Map<String, dynamic>),
    ],
  );

  final String id;
  final String? planId;

  /// The task this record makes done (ADR-112); not set for those of a plan.
  final String? taskId;
  final String applicatorUserId;

  /// What was used, voluntary (ADR-120).
  final String? machineId;
  final String? implementId;
  final DateTime startedAt;
  final DateTime? endedAt;

  /// BBCH code, two digits.
  final String bbchStage;
  final double? waterLPerHa;

  /// Plant height in cm at the time of use, optional (ADR-076).
  final double? plantHeightCm;

  /// Schaderreger.
  final String? target;
  final String? weatherNote;
  final String? notes;
  final bool isReversal;
  final String? correctsId;
  final String createdBy;
  final List<ApplicationPlot> plots;
  final List<ApplicationItem> items;
  final RowSyncState syncState;
  final String? rejectReason;

  double get treatedAreaM2 => plots.fold(0, (s, p) => s + p.treatedAreaM2);

  /// Body for sync push; the server adds author and device.
  Map<String, Object?> toPayload() => {
    'plan_id': planId,
    // Left out when empty, as for older servers.
    'task_id': ?taskId,
    'applicator_user_id': applicatorUserId,
    // Left out when empty, as for older servers.
    'machine_id': ?machineId,
    'implement_id': ?implementId,
    'started_at': startedAt.toIso8601String(),
    'ended_at': endedAt?.toIso8601String(),
    'bbch_stage': bbchStage,
    'water_l_per_ha': waterLPerHa,
    // Left out when empty, so the payload stays as before for older servers.
    if (plantHeightCm != null) 'plant_height_cm': plantHeightCm,
    'target': target,
    'weather_note': weatherNote,
    'notes': notes,
    'is_reversal': isReversal,
    'corrects_id': correctsId,
    'plots': [for (final p in plots) p.toJson()],
    'items': [for (final i in items) i.toJson()],
  };
}

/// Ids of applications that have been reversed.
Set<String> reversedApplications(Iterable<SprayApplicationInfo> all) => {
  for (final a in all)
    if (a.isReversal && a.syncState != RowSyncState.rejected) ?a.correctsId,
};

/// Valid applications: no reversals, not reversed, not rejected.
List<SprayApplicationInfo> visibleApplications(Iterable<SprayApplicationInfo> all) {
  final reversed = reversedApplications(all);
  return [
    for (final a in all)
      if (!a.isReversal && !reversed.contains(a.id) && a.syncState != RowSyncState.rejected) a,
  ];
}

/// Plots of [planId] with a valid application.
Set<String> recordedPlots(Iterable<SprayApplicationInfo> all, String planId) {
  final reversed = reversedApplications(all);
  return {
    for (final a in all)
      if (a.planId == planId &&
          !a.isReversal &&
          !reversed.contains(a.id) &&
          a.syncState != RowSyncState.rejected)
        for (final p in a.plots) p.plotId,
  };
}

/// Plots with a valid application for the task [taskId] (ADR-112).
Set<String> taskRecordedPlots(Iterable<SprayApplicationInfo> all, String taskId) => {
  for (final a in visibleApplications(all))
    if (a.taskId == taskId)
      for (final p in a.plots) p.plotId,
};

/// An application to store, with the stock consumption it books.
typedef ApplicationRecord = ({SprayApplicationInfo application, List<StockMovement> stock});

/// Builds new applications and their reversals for the signed-in user.
class ApplicationBookings {
  const ApplicationBookings({required this.userId});

  final String userId;

  StockBookings get _stock => StockBookings(userId: userId);

  /// Areas to 0.1 m², doses to 4 and quantities to 3 decimals, as on the server.
  /// [cropPurposes] per plot id, only for servers that know them (ADR-113).
  ApplicationRecord create({
    required String applicatorUserId,
    required DateTime startedAt,
    required String bbchStage,
    required List<({String plotId, double areaM2, String crop})> plots,
    required List<({String productId, double dosePerHa, double total})> items,
    Map<String, String> cropPurposes = const {},
    String? planId,
    String? taskId,
    String? machineId,
    String? implementId,
    DateTime? endedAt,
    double? waterLPerHa,
    double? plantHeightCm,
    String? target,
    String? weatherNote,
    String? notes,
  }) {
    final application = SprayApplicationInfo(
      id: newId(),
      planId: planId,
      taskId: taskId,
      applicatorUserId: applicatorUserId,
      machineId: machineId,
      implementId: implementId,
      startedAt: startedAt,
      endedAt: endedAt,
      bbchStage: bbchStage,
      waterLPerHa: waterLPerHa == null ? null : (waterLPerHa * 10).round() / 10,
      plantHeightCm: plantHeightCm == null ? null : (plantHeightCm * 10).round() / 10,
      target: target,
      weatherNote: weatherNote,
      notes: notes,
      createdBy: userId,
      syncState: RowSyncState.pending,
      plots: [
        for (final p in plots)
          ApplicationPlot(
            id: newId(),
            plotId: p.plotId,
            treatedAreaM2: (p.areaM2 * 10).round() / 10,
            cropEppoCode: p.crop,
            cropPurpose: cropPurposes[p.plotId],
          ),
      ],
      items: [
        for (final i in items)
          ApplicationItem(
            id: newId(),
            productId: i.productId,
            dosePerHa: (i.dosePerHa * 10000).round() / 10000,
            totalQuantity: roundQuantity(i.total),
          ),
      ],
    );
    return (
      application: application,
      stock: [
        for (final i in application.items)
          _stock.consumption(
            productId: i.productId,
            quantity: i.totalQuantity,
            ts: startedAt,
            sprayApplicationId: application.id,
          ),
      ],
    );
  }

  /// Mirrors [original] (new sub-row ids) and reverses its [consumption] bookings;
  /// those refer to the reversal, which the signed-in user created (server rule).
  ApplicationRecord reversal(SprayApplicationInfo original, List<StockMovement> consumption) {
    final id = newId();
    return (
      application: SprayApplicationInfo(
        id: id,
        planId: original.planId,
        taskId: original.taskId,
        applicatorUserId: original.applicatorUserId,
        machineId: original.machineId,
        implementId: original.implementId,
        startedAt: original.startedAt,
        endedAt: original.endedAt,
        bbchStage: original.bbchStage,
        waterLPerHa: original.waterLPerHa,
        plantHeightCm: original.plantHeightCm,
        target: original.target,
        weatherNote: original.weatherNote,
        notes: original.notes,
        isReversal: true,
        correctsId: original.id,
        createdBy: userId,
        syncState: RowSyncState.pending,
        plots: [
          for (final p in original.plots)
            ApplicationPlot(
              id: newId(),
              plotId: p.plotId,
              treatedAreaM2: p.treatedAreaM2,
              cropEppoCode: p.cropEppoCode,
              cropPurpose: p.cropPurpose,
            ),
        ],
        items: [
          for (final i in original.items)
            ApplicationItem(
              id: newId(),
              productId: i.productId,
              dosePerHa: i.dosePerHa,
              totalQuantity: i.totalQuantity,
            ),
        ],
      ),
      stock: [for (final m in consumption) _stock.reversal(m, sprayApplicationId: id)],
    );
  }
}

double _num(Object? value) => switch (value) {
  final num v => v.toDouble(),
  final String v => double.parse(v),
  _ => throw FormatException('not a number: $value'),
};
