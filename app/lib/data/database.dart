import 'package:drift/drift.dart';

part 'database.g.dart';

/// Sync state of a local row. Technical field, may change (CLAUDE.md rule 2).
enum RowSyncState { pending, synced, rejected }

/// Phase 0 test table, mirrors `sync_probes` on the server.
class SyncProbes extends Table {
  TextColumn get id => text()();
  TextColumn get note => text()();
  DateTimeColumn get recordedAt => dateTime()();
  DateTimeColumn get createdAt => dateTime()();
  TextColumn get createdBy => text()();
  TextColumn get deviceId => text().nullable()();
  TextColumn get correctsId => text().nullable()();
  BoolColumn get isReversal => boolean().withDefault(const Constant(false))();
  IntColumn get serverSeq => integer().nullable()();
  TextColumn get syncState => textEnum<RowSyncState>()();
  TextColumn get rejectReason => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Master data from the server, read-only on the client (rule 4).
class LocalUsers extends Table {
  TextColumn get id => text()();
  TextColumn get displayName => text()();
  TextColumn get role => text()();
  TextColumn get language => text()();
  BoolColumn get canLeadCrew => boolean().withDefault(const Constant(false))();
  BoolColumn get active => boolean()();
  IntColumn get version => integer()();
  IntColumn get serverSeq => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Grape variety (master data).
class LocalVarieties extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get color => text()();
  BoolColumn get active => boolean()();
  IntColumn get version => integer()();
  IntColumn get serverSeq => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// One validity period of a plot (master data, ADR-021). Geometry as GeoJSON in EPSG:4326.
class LocalPlots extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  // Gewanne and the name worked out from it on the server (ADR-052).
  TextColumn get fieldName => text().nullable()();
  TextColumn get fieldLabel => text().nullable()();
  TextColumn get kind => text()();
  TextColumn get geometry => text()();
  RealColumn get areaM2Calc => real()();
  RealColumn get areaM2Official => real().nullable()();
  TextColumn get varietyId => text().nullable()();
  TextColumn get rootstock => text().nullable()();
  IntColumn get plantingYear => integer().nullable()();
  RealColumn get rowSpacingM => real().nullable()();
  RealColumn get vineSpacingM => real().nullable()();
  IntColumn get rowCount => integer().nullable()();
  RealColumn get rowAzimuthDeg => real().nullable()();
  TextColumn get trainingSystem => text().nullable()();
  TextColumn get cropEppoCode => text().nullable()();
  TextColumn get status => text()();
  DateTimeColumn get validFrom => dateTime()();
  DateTimeColumn get validTo => dateTime().nullable()();
  TextColumn get predecessorId => text().nullable()();
  BoolColumn get geometryNeedsReview => boolean()();
  TextColumn get notes => text().nullable()();
  BoolColumn get active => boolean()();
  IntColumn get version => integer()();
  IntColumn get serverSeq => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Part of a cadastral parcel belonging to a plot (Flurstücksebene).
class LocalPlotParcels extends Table {
  TextColumn get id => text()();
  TextColumn get plotId => text()();
  TextColumn get cadastralParcelId => text().nullable()();
  TextColumn get districtNumber => text()();
  TextColumn get district => text()();
  IntColumn get flur => integer()();
  TextColumn get parcelNumber => text()();
  RealColumn get parcelAreaM2 => real().nullable()();
  RealColumn get shareM2 => real()();
  TextColumn get siteName => text().nullable()();
  TextColumn get siteNumber => text().nullable()();
  BoolColumn get owned => boolean().nullable()();
  BoolColumn get cooperativeDelivery => boolean().nullable()();
  TextColumn get geometry => text().nullable()();
  BoolColumn get active => boolean()();
  IntColumn get version => integer()();
  IntColumn get serverSeq => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Crop of an arable plot per season.
class LocalPlotCrops extends Table {
  TextColumn get id => text()();
  TextColumn get plotId => text()();
  IntColumn get season => integer()();
  TextColumn get cropEppoCode => text()();
  TextColumn get cropName => text()();
  TextColumn get purpose => text().nullable()();
  TextColumn get notes => text().nullable()();
  BoolColumn get active => boolean()();
  IntColumn get version => integer()();
  IntColumn get serverSeq => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Yearly values of a plot per wine year (plot description, ADR-099).
class LocalPlotSeasons extends Table {
  TextColumn get id => text()();
  TextColumn get plotId => text()();
  IntColumn get season => integer()();
  TextColumn get training => text().nullable()();
  IntColumn get trainingCanes => integer().nullable()();
  TextColumn get soil => text().nullable()();
  TextColumn get catchCrop => text().nullable()();
  TextColumn get notes => text().nullable()();
  BoolColumn get active => boolean()();
  IntColumn get version => integer()();
  IntColumn get serverSeq => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Plot group (master data, ADR-027); [plotIds] as a JSON list.
class LocalPlotGroups extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get color => text()();
  TextColumn get plotIds => text()();
  BoolColumn get active => boolean()();
  IntColumn get version => integer()();
  IntColumn get serverSeq => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Product of the farm's list (master data, ADR-024). Uses, restrictions and active
/// substances stay in [data], the pulled row as JSON.
class LocalProducts extends Table {
  TextColumn get id => text()();
  TextColumn get kind => text()();
  TextColumn get name => text()();
  TextColumn get registrationNumber => text().nullable()();
  TextColumn get unit => text()();
  TextColumn get approvalStatus => text().nullable()();
  DateTimeColumn get authorizedUntil => dateTime().nullable()();
  DateTimeColumn get useBy => dateTime().nullable()();
  TextColumn get data => text()();
  BoolColumn get active => boolean()();
  IntColumn get version => integer()();
  IntColumn get serverSeq => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Spray plan (planning data, read-only on the client, ADR-026). Plot ids and the
/// numbers stay in [data], the pulled row as JSON.
class LocalSprayPlans extends Table {
  TextColumn get id => text()();
  DateTimeColumn get plannedDate => dateTime()();
  TextColumn get status => text()();
  TextColumn get data => text()();
  BoolColumn get active => boolean()();
  IntColumn get version => integer()();
  IntColumn get serverSeq => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class LocalSprayPlanItems extends Table {
  TextColumn get id => text()();
  TextColumn get planId => text()();
  TextColumn get productId => text()();
  RealColumn get dosePerHa => real()();

  /// Authorised uses chosen for the product, as JSON (ADR-111).
  TextColumn get useIds => text().withDefault(const Constant('[]'))();
  IntColumn get position => integer()();
  BoolColumn get active => boolean()();
  IntColumn get version => integer()();
  IntColumn get serverSeq => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Stock booking (movement data, append-only except the sync fields; ADR-025).
class LocalStockMovements extends Table {
  TextColumn get id => text()();
  TextColumn get productId => text()();
  TextColumn get kind => text()();
  RealColumn get quantity => real()();
  IntColumn get packageCount => integer().nullable()();
  RealColumn get packageSize => real().nullable()();
  RealColumn get unitPrice => real().nullable()();
  RealColumn get countedQuantity => real().nullable()();
  DateTimeColumn get ts => dateTime()();
  TextColumn get notes => text().nullable()();
  TextColumn get sprayApplicationId => text().nullable()();

  /// Consumption the server booked for this fertiliser record (ADR-110).
  TextColumn get fertiliserRecordId => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  TextColumn get createdBy => text()();
  TextColumn get deviceId => text().nullable()();
  TextColumn get correctsId => text().nullable()();
  BoolColumn get isReversal => boolean().withDefault(const Constant(false))();
  IntColumn get serverSeq => integer().nullable()();
  TextColumn get syncState => textEnum<RowSyncState>()();
  TextColumn get rejectReason => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Plant protection application (movement data, append-only except the sync
/// fields; ADR-028). Plots and products are kept in the two tables below.
class LocalSprayApplications extends Table {
  TextColumn get id => text()();
  TextColumn get planId => text().nullable()();
  TextColumn get taskId => text().nullable()();
  TextColumn get applicatorUserId => text()();
  TextColumn get machineId => text().nullable()();
  TextColumn get implementId => text().nullable()();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get endedAt => dateTime().nullable()();
  TextColumn get bbchStage => text()();
  RealColumn get waterLPerHa => real().nullable()();
  RealColumn get plantHeightCm => real().nullable()();
  TextColumn get target => text().nullable()();
  TextColumn get weatherNote => text().nullable()();
  TextColumn get notes => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  TextColumn get createdBy => text()();
  TextColumn get deviceId => text().nullable()();
  TextColumn get correctsId => text().nullable()();
  BoolColumn get isReversal => boolean().withDefault(const Constant(false))();
  IntColumn get serverSeq => integer().nullable()();
  TextColumn get syncState => textEnum<RowSyncState>()();
  TextColumn get rejectReason => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class LocalSprayApplicationPlots extends Table {
  TextColumn get id => text()();
  TextColumn get applicationId => text()();
  TextColumn get plotId => text()();
  RealColumn get treatedAreaM2 => real()();
  TextColumn get cropEppoCode => text()();
  TextColumn get cropPurpose => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class LocalSprayApplicationItems extends Table {
  TextColumn get id => text()();
  TextColumn get applicationId => text()();
  TextColumn get productId => text()();
  RealColumn get dosePerHa => real()();
  RealColumn get totalQuantity => real()();
  TextColumn get productName => text().nullable()();
  TextColumn get registrationNumber => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Work type (master data, read-only on the client, ADR-030). Names per language as JSON.
class LocalWorkTypes extends Table {
  TextColumn get id => text()();
  TextColumn get key => text().nullable()();
  TextColumn get nameL10n => text()();
  TextColumn get category => text()();
  BoolColumn get countsArea => boolean()();
  // Group and branch in the pickers (ADR-097); null for own types and both branches.
  TextColumn get workGroup => text().nullable()();
  TextColumn get branch => text().nullable()();
  BoolColumn get active => boolean()();
  IntColumn get version => integer()();
  IntColumn get serverSeq => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Machine (master data, read-only on the client; prices stay on the server).
class LocalMachines extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get kind => text().nullable()();
  RealColumn get hourMeterStart => real().nullable()();
  TextColumn get notes => text().nullable()();
  BoolColumn get active => boolean()();
  IntColumn get version => integer()();
  IntColumn get serverSeq => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Work entry of a crew (movement data, append-only except the sync fields;
/// ADR-031). Crew ids as a JSON list; the records per person and plot below.
class LocalWorkSessions extends Table {
  TextColumn get id => text()();
  TextColumn get crewUserIds => text()();

  /// Helpers without a name, on the same plots and times (ADR-049).
  IntColumn get helpers => integer().withDefault(const Constant(0))();
  TextColumn get workTypeId => text()();
  TextColumn get machineId => text().nullable()();
  TextColumn get implementId => text().nullable()();
  TextColumn get taskId => text().nullable()();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get endedAt => dateTime()();
  TextColumn get source => text()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  TextColumn get createdBy => text()();
  TextColumn get deviceId => text().nullable()();
  TextColumn get correctsId => text().nullable()();
  BoolColumn get isReversal => boolean().withDefault(const Constant(false))();
  IntColumn get serverSeq => integer().nullable()();
  TextColumn get syncState => textEnum<RowSyncState>()();
  TextColumn get rejectReason => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class LocalWorkRecords extends Table {
  TextColumn get id => text()();
  TextColumn get sessionId => text()();
  TextColumn get userId => text()();
  TextColumn get plotId => text().nullable()();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get endedAt => dateTime()();
  RealColumn get workedAreaM2 => real().nullable()();
  IntColumn get workedRows => integer().nullable()();
  RealColumn get workedSharePct => real().nullable()();

  /// Null: the whole span; from GPS the share of it (ADR-033).
  IntColumn get fieldTimeS => integer().nullable()();
  IntColumn get transitTimeS => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Raw GPS points of the running live work (ADR-035). Only while a session
/// runs (rule 6); handed to the outbox in chunks when it is saved, deleted when
/// it is saved or discarded.
class LocalTrackPoints extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get sessionId => text()();
  DateTimeColumn get ts => dateTime()();
  RealColumn get lat => real()();
  RealColumn get lon => real()();
  RealColumn get accuracyM => real()();
  RealColumn get speedMps => real().nullable()();
  // Study recording (ADR-108).
  RealColumn get headingDeg => real().nullable()();
  RealColumn get yawRateDps => real().nullable()();
  RealColumn get vibrationMps2 => real().nullable()();
  BoolColumn get study => boolean().withDefault(const Constant(false))();
}

/// Fertiliser plan (planning data, read-only on the client, ADR-091). Plot ids
/// as JSON list.
class LocalFertiliserPlans extends Table {
  TextColumn get id => text()();
  DateTimeColumn get plannedDate => dateTime()();
  TextColumn get plotIds => text()();
  TextColumn get productId => text()();
  RealColumn get amountKgPerHa => real()();
  TextColumn get notes => text().nullable()();
  TextColumn get status => text()();
  BoolColumn get active => boolean()();
  IntColumn get version => integer()();
  IntColumn get serverSeq => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Düngeaufzeichnung (movement data, append-only except the sync fields; ADR-091).
class LocalFertiliserRecords extends Table {
  TextColumn get id => text()();
  TextColumn get plotId => text()();
  TextColumn get productId => text()();
  DateTimeColumn get appliedOn => dateTime()();
  IntColumn get season => integer()();
  RealColumn get amountKgPerHa => real()();
  RealColumn get areaM2 => real()();
  TextColumn get planId => text().nullable()();
  TextColumn get taskId => text().nullable()();
  TextColumn get applicatorUserId => text()();
  TextColumn get notes => text().nullable()();
  TextColumn get productName => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  TextColumn get createdBy => text()();
  TextColumn get deviceId => text().nullable()();
  TextColumn get correctsId => text().nullable()();
  BoolColumn get isReversal => boolean().withDefault(const Constant(false))();
  IntColumn get serverSeq => integer().nullable()();
  TextColumn get syncState => textEnum<RowSyncState>()();
  TextColumn get rejectReason => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// A weighed load of the harvest (movement data, ADR-131); [parts] as a JSON list.
class LocalHarvestLoads extends Table {
  TextColumn get id => text()();
  DateTimeColumn get harvestedOn => dateTime()();
  IntColumn get season => integer()();
  RealColumn get netKg => real()();
  RealColumn get grossKg => real().nullable()();
  RealColumn get tareKg => real().nullable()();
  TextColumn get parts => text()();
  TextColumn get split => text()();
  RealColumn get oechsle => real().nullable()();
  RealColumn get moisturePct => real().nullable()();
  RealColumn get proteinPct => real().nullable()();
  RealColumn get sugarPct => real().nullable()();
  TextColumn get buyer => text().nullable()();
  TextColumn get ticketNumber => text().nullable()();
  TextColumn get notes => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  TextColumn get createdBy => text()();
  TextColumn get correctsId => text().nullable()();
  BoolColumn get isReversal => boolean().withDefault(const Constant(false))();
  IntColumn get serverSeq => integer().nullable()();
  TextColumn get syncState => textEnum<RowSyncState>()();
  TextColumn get rejectReason => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Whether a plot is harvested completely; the latest one counts (ADR-131).
class LocalHarvestMarks extends Table {
  TextColumn get id => text()();
  TextColumn get plotId => text()();
  IntColumn get season => integer()();
  BoolColumn get finished => boolean()();
  DateTimeColumn get createdAt => dateTime()();
  TextColumn get createdBy => text()();
  IntColumn get serverSeq => integer().nullable()();
  TextColumn get syncState => textEnum<RowSyncState>()();
  TextColumn get rejectReason => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Task (planning data, read-only on the client, ADR-032). Plot and person ids
/// as JSON lists.
class LocalTasks extends Table {
  TextColumn get id => text()();
  TextColumn get title => text().nullable()();
  TextColumn get workTypeId => text()();
  TextColumn get plotIds => text()();
  DateTimeColumn get dueDate => dateTime().nullable()();
  TextColumn get priority => text()();
  TextColumn get assignedUserIds => text()();
  TextColumn get notes => text().nullable()();
  TextColumn get sprayPlanId => text().nullable()();
  TextColumn get fertiliserPlanId => text().nullable()();
  BoolColumn get needsRecord => boolean().withDefault(const Constant(false))();

  /// JSON list and object as the server sends them (ADR-124).
  TextColumn get materials => text().withDefault(const Constant('[]'))();
  TextColumn get treatment => text().nullable()();
  BoolColumn get released => boolean().withDefault(const Constant(true))();

  /// Who created it and until when `admin` may erase it (ADR-126).
  TextColumn get createdBy => text().nullable()();
  DateTimeColumn get provisionalUntil => dateTime().nullable()();

  /// Why the server did not take a task created on this device.
  TextColumn get rejectReason => text().nullable()();
  BoolColumn get active => boolean()();
  IntColumn get version => integer()();
  IntColumn get serverSeq => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Task event (movement data, append-only except the sync fields; ADR-032).
class LocalTaskEvents extends Table {
  TextColumn get id => text()();
  TextColumn get taskId => text()();
  TextColumn get kind => text()();
  TextColumn get plotId => text().nullable()();
  DateTimeColumn get ts => dateTime()();
  TextColumn get eventText => text().named('text').nullable()();
  DateTimeColumn get createdAt => dateTime()();
  TextColumn get createdBy => text()();
  TextColumn get deviceId => text().nullable()();
  TextColumn get correctsId => text().nullable()();
  BoolColumn get isReversal => boolean().withDefault(const Constant(false))();
  IntColumn get serverSeq => integer().nullable()();
  TextColumn get syncState => textEnum<RowSyncState>()();
  TextColumn get rejectReason => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Subtype of an alert category (master data, read-only on the client, ADR-038).
class LocalAlertSubtypes extends Table {
  TextColumn get id => text()();
  TextColumn get category => text()();
  TextColumn get nameL10n => text()();
  IntColumn get sortOrder => integer()();
  BoolColumn get active => boolean()();
  IntColumn get version => integer()();
  IntColumn get serverSeq => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Alert from the field (movement data, append-only except the sync fields;
/// ADR-038). The position is tapped on the map, never from GPS (rule 6).
class LocalAlerts extends Table {
  TextColumn get id => text()();
  DateTimeColumn get ts => dateTime()();
  RealColumn get lat => real().nullable()();
  RealColumn get lon => real().nullable()();
  TextColumn get plotId => text().nullable()();
  TextColumn get category => text()();
  TextColumn get subtypeId => text().nullable()();
  TextColumn get subtypeText => text().nullable()();
  IntColumn get severity => integer().nullable()();
  RealColumn get incidencePct => real().nullable()();
  TextColumn get description => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  TextColumn get createdBy => text()();
  TextColumn get deviceId => text().nullable()();
  TextColumn get correctsId => text().nullable()();
  BoolColumn get isReversal => boolean().withDefault(const Constant(false))();
  IntColumn get serverSeq => integer().nullable()();
  TextColumn get syncState => textEnum<RowSyncState>()();
  TextColumn get rejectReason => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Seen, resolved or a comment on an alert (movement data, ADR-038).
class LocalAlertEvents extends Table {
  TextColumn get id => text()();
  TextColumn get alertId => text()();
  TextColumn get kind => text()();
  DateTimeColumn get ts => dateTime()();
  TextColumn get eventText => text().named('text').nullable()();
  DateTimeColumn get createdAt => dateTime()();
  TextColumn get createdBy => text()();
  TextColumn get deviceId => text().nullable()();
  TextColumn get correctsId => text().nullable()();
  BoolColumn get isReversal => boolean().withDefault(const Constant(false))();
  IntColumn get serverSeq => integer().nullable()();
  TextColumn get syncState => textEnum<RowSyncState>()();
  TextColumn get rejectReason => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Description of an alert photo (movement data, ADR-038). [uploaded] is a
/// technical field: whether the file of a photo taken here reached the server.
class LocalAlertPhotos extends Table {
  TextColumn get id => text()();
  TextColumn get alertId => text()();
  TextColumn get sha256 => text()();
  TextColumn get contentType => text()();
  IntColumn get sizeBytes => integer()();
  IntColumn get width => integer()();
  IntColumn get height => integer()();
  BoolColumn get uploaded => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime()();
  TextColumn get createdBy => text()();
  TextColumn get deviceId => text().nullable()();
  TextColumn get correctsId => text().nullable()();
  BoolColumn get isReversal => boolean().withDefault(const Constant(false))();
  IntColumn get serverSeq => integer().nullable()();
  TextColumn get syncState => textEnum<RowSyncState>()();
  TextColumn get rejectReason => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Recurring upkeep of a machine (master data, admin and staff only, ADR-039).
class LocalMaintenanceItems extends Table {
  TextColumn get id => text()();
  TextColumn get machineId => text()();
  TextColumn get title => text()();
  RealColumn get intervalHours => real().nullable()();
  IntColumn get intervalDays => integer().nullable()();
  BoolColumn get active => boolean()();
  IntColumn get version => integer()();
  IntColumn get serverSeq => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Hour meter reading, maintenance, defect or its resolution (movement data,
/// ADR-039).
class LocalMachineEvents extends Table {
  TextColumn get id => text()();
  TextColumn get machineId => text()();
  TextColumn get kind => text()();
  DateTimeColumn get ts => dateTime()();
  RealColumn get hours => real().nullable()();
  TextColumn get maintenanceItemId => text().nullable()();
  TextColumn get defectId => text().nullable()();
  TextColumn get eventText => text().named('text').nullable()();
  DateTimeColumn get createdAt => dateTime()();
  TextColumn get createdBy => text()();
  TextColumn get deviceId => text().nullable()();
  TextColumn get correctsId => text().nullable()();
  BoolColumn get isReversal => boolean().withDefault(const Constant(false))();
  IntColumn get serverSeq => integer().nullable()();
  TextColumn get syncState => textEnum<RowSyncState>()();
  TextColumn get rejectReason => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Description of a defect photo, like [LocalAlertPhotos] (ADR-039).
class LocalMachineEventPhotos extends Table {
  TextColumn get id => text()();
  TextColumn get machineEventId => text()();
  TextColumn get sha256 => text()();
  TextColumn get contentType => text()();
  IntColumn get sizeBytes => integer()();
  IntColumn get width => integer()();
  IntColumn get height => integer()();
  BoolColumn get uploaded => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime()();
  TextColumn get createdBy => text()();
  TextColumn get deviceId => text().nullable()();
  TextColumn get correctsId => text().nullable()();
  BoolColumn get isReversal => boolean().withDefault(const Constant(false))();
  IntColumn get serverSeq => integer().nullable()();
  TextColumn get syncState => textEnum<RowSyncState>()();
  TextColumn get rejectReason => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

enum OutboxStatus { pending, rejected }

/// Local writes waiting for push (docs/SPEC.md §5).
class Outbox extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get targetTable => text()();
  TextColumn get rowId => text()();
  TextColumn get payload => text()();
  DateTimeColumn get createdAt => dateTime()();
  TextColumn get status => textEnum<OutboxStatus>()();
  TextColumn get reason => text().nullable()();
  IntColumn get attempts => integer().withDefault(const Constant(0))();
}

class SyncKeyValues extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

@DriftDatabase(
  tables: [
    SyncProbes,
    LocalUsers,
    LocalVarieties,
    LocalPlots,
    LocalPlotParcels,
    LocalPlotCrops,
    LocalPlotSeasons,
    LocalPlotGroups,
    LocalProducts,
    LocalStockMovements,
    LocalSprayPlans,
    LocalSprayPlanItems,
    LocalSprayApplications,
    LocalSprayApplicationPlots,
    LocalSprayApplicationItems,
    LocalWorkTypes,
    LocalMachines,
    LocalWorkSessions,
    LocalWorkRecords,
    LocalTasks,
    LocalTaskEvents,
    LocalTrackPoints,
    LocalAlertSubtypes,
    LocalAlerts,
    LocalAlertEvents,
    LocalAlertPhotos,
    LocalMaintenanceItems,
    LocalMachineEvents,
    LocalMachineEventPhotos,
    LocalFertiliserPlans,
    LocalFertiliserRecords,
    LocalHarvestLoads,
    LocalHarvestMarks,
    Outbox,
    SyncKeyValues,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// Increase on every schema change and add a migration step (CLAUDE.md).
  @override
  int get schemaVersion => 29;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.createTable(localVarieties);
        await m.createTable(localPlots);
        await m.createTable(localPlotParcels);
        await m.createTable(localPlotCrops);
      }
      if (from < 3) await m.createTable(localProducts);
      if (from < 4) {
        await m.createTable(localStockMovements);
        // products.package_size is new; their rows come again with the full pull.
      }
      if (from < 5) {
        await m.createTable(localSprayPlans);
        await m.createTable(localSprayPlanItems);
      }
      if (from < 6) await m.createTable(localPlotGroups);
      if (from >= 4 &&
          from < 7 &&
          !await _hasColumn('local_stock_movements', 'spray_application_id')) {
        await m.addColumn(localStockMovements, localStockMovements.sprayApplicationId);
      }
      if (from < 8) {
        await m.createTable(localWorkTypes);
        await m.createTable(localMachines);
      }
      if (from < 9) {
        if (!await _hasColumn('local_users', 'can_lead_crew')) {
          await m.addColumn(localUsers, localUsers.canLeadCrew);
        }
        await m.createTable(localWorkSessions);
        await m.createTable(localWorkRecords);
      }
      if (from >= 9 && from < 10 && !await _hasColumn('local_work_sessions', 'task_id')) {
        await m.addColumn(localWorkSessions, localWorkSessions.taskId);
      }
      if (from < 10) {
        await m.createTable(localTasks);
        await m.createTable(localTaskEvents);
      }
      if (from >= 9 && from < 11) {
        await m.addColumn(localWorkRecords, localWorkRecords.fieldTimeS);
        await m.addColumn(localWorkRecords, localWorkRecords.transitTimeS);
      }
      if (from < 11) await m.createTable(localTrackPoints);
      if (from < 12) {
        await m.createTable(localAlertSubtypes);
        await m.createTable(localAlerts);
        await m.createTable(localAlertEvents);
        await m.createTable(localAlertPhotos);
      }
      if (from < 13) {
        await m.createTable(localMaintenanceItems);
        await m.createTable(localMachineEvents);
        await m.createTable(localMachineEventPhotos);
      }
      if (from >= 9 && from < 14 && !await _hasColumn('local_work_sessions', 'helpers')) {
        await m.addColumn(localWorkSessions, localWorkSessions.helpers);
      }
      if (from >= 2 && from < 15 && !await _hasColumn('local_plots', 'field_name')) {
        await m.addColumn(localPlots, localPlots.fieldName);
        await m.addColumn(localPlots, localPlots.fieldLabel);
      }
      if (from >= 7 &&
          from < 16 &&
          !await _hasColumn('local_spray_applications', 'plant_height_cm')) {
        await m.addColumn(localSprayApplications, localSprayApplications.plantHeightCm);
      }
      if (from >= 10 && from < 17 && !await _hasColumn('local_tasks', 'fertiliser_plan_id')) {
        await m.addColumn(localTasks, localTasks.fertiliserPlanId);
      }
      if (from < 17) {
        await m.createTable(localFertiliserPlans);
        await m.createTable(localFertiliserRecords);
      }
      if (from < 18 && !await _hasColumn('local_work_types', 'work_group')) {
        await m.addColumn(localWorkTypes, localWorkTypes.workGroup);
        await m.addColumn(localWorkTypes, localWorkTypes.branch);
      }
      if (from < 19) await m.createTable(localPlotSeasons);
      if (from >= 11 && from < 20 && !await _hasColumn('local_track_points', 'study')) {
        await m.addColumn(localTrackPoints, localTrackPoints.headingDeg);
        await m.addColumn(localTrackPoints, localTrackPoints.yawRateDps);
        await m.addColumn(localTrackPoints, localTrackPoints.vibrationMps2);
        await m.addColumn(localTrackPoints, localTrackPoints.study);
      }
      if (from >= 4 &&
          from < 22 &&
          !await _hasColumn('local_stock_movements', 'fertiliser_record_id')) {
        await m.addColumn(localStockMovements, localStockMovements.fertiliserRecordId);
      }
      if (from >= 5 && from < 23 && !await _hasColumn('local_spray_plan_items', 'use_ids')) {
        await m.addColumn(localSprayPlanItems, localSprayPlanItems.useIds);
      }
      // Tasks created as done, applications of a task (ADR-112).
      if (from < 24) {
        if (from >= 10 && !await _hasColumn('local_tasks', 'needs_record')) {
          await m.addColumn(localTasks, localTasks.needsRecord);
        }
        if (from >= 7 && !await _hasColumn('local_spray_applications', 'task_id')) {
          await m.addColumn(localSprayApplications, localSprayApplications.taskId);
        }
      }
      // Intended use of a crop, also with an application (ADR-113).
      if (from < 25) {
        if (from >= 2 && !await _hasColumn('local_plot_crops', 'purpose')) {
          await m.addColumn(localPlotCrops, localPlotCrops.purpose);
        }
        if (from >= 7 && !await _hasColumn('local_spray_application_plots', 'crop_purpose')) {
          await m.addColumn(localSprayApplicationPlots, localSprayApplicationPlots.cropPurpose);
        }
      }
      // Machine and implement of an application (ADR-120).
      if (from >= 7 && from < 26 && !await _hasColumn('local_spray_applications', 'machine_id')) {
        await m.addColumn(localSprayApplications, localSprayApplications.machineId);
        await m.addColumn(localSprayApplications, localSprayApplications.implementId);
      }
      // Products, treatment and drafts of a task (ADR-124).
      if (from >= 10 && from < 27 && !await _hasColumn('local_tasks', 'materials')) {
        await m.addColumn(localTasks, localTasks.materials);
        await m.addColumn(localTasks, localTasks.treatment);
        await m.addColumn(localTasks, localTasks.released);
      }
      // Tasks created by staff (ADR-126).
      if (from >= 10 && from < 28 && !await _hasColumn('local_tasks', 'created_by')) {
        await m.addColumn(localTasks, localTasks.createdBy);
        await m.addColumn(localTasks, localTasks.provisionalUntil);
        await m.addColumn(localTasks, localTasks.rejectReason);
      }
      // Harvest (ADR-131).
      if (from < 29) {
        await m.createTable(localHarvestLoads);
        await m.createTable(localHarvestMarks);
      }
      if (from < 7) {
        await m.createTable(localSprayApplications);
        await m.createTable(localSprayApplicationPlots);
        await m.createTable(localSprayApplicationItems);
      }
      // New tables start empty, but the server already sent their rows before the
      // update and the cursor has moved on: pull everything again (idempotent).
      await setPullCursor(0);
    },
  );

  Future<bool> _hasColumn(String table, String column) async {
    final rows = await customSelect('PRAGMA table_info($table)').get();
    return rows.any((r) => r.read<String>('name') == column);
  }

  static const pullCursorKey = 'pull_cursor';

  /// Features of the server from the last pull, comma-separated (ADR-076).
  static const serverFeaturesKey = 'server_features';

  /// The running live work of this device (ADR-032), as JSON.
  static const liveWorkKey = 'live_work';

  /// GPS parameters set by `admin` (ADR-035), as JSON; absent means defaults.
  static const gpsParamsKey = 'gps_params';

  /// Vineyard, arable or both (ADR-061), as JSON; absent means both.
  static const farmTypeKey = 'farm_type';

  /// Optional modules such as leases (ADR-089), as JSON; absent means none.
  static const modulesKey = 'modules';

  /// Whether alert photos may be uploaded over mobile data (ADR-038), "true".
  static const photosOnMobileDataKey = 'photos_mobile_data';

  Future<String?> keyValue(String key) async =>
      (await (select(syncKeyValues)..where((t) => t.key.equals(key))).getSingleOrNull())?.value;

  Stream<String?> watchKeyValue(String key) => (select(
    syncKeyValues,
  )..where((t) => t.key.equals(key))).watchSingleOrNull().map((row) => row?.value);

  Future<void> setKeyValue(String key, String? value) => value == null
      ? (delete(syncKeyValues)..where((t) => t.key.equals(key))).go()
      : into(syncKeyValues)
            .insertOnConflictUpdate(SyncKeyValuesCompanion.insert(key: key, value: value));

  /// [setKeyValue] as part of a batch.
  void setKeyValueIn(Batch batch, String key, String? value) => value == null
      ? batch.deleteWhere(syncKeyValues, (t) => t.key.equals(key))
      : batch.insertAllOnConflictUpdate(syncKeyValues, [
          SyncKeyValuesCompanion.insert(key: key, value: value),
        ]);

  Future<int> pullCursor() async {
    final row = await (select(
      syncKeyValues,
    )..where((t) => t.key.equals(pullCursorKey))).getSingleOrNull();
    return row == null ? 0 : int.parse(row.value);
  }

  Future<void> setPullCursor(int cursor) => into(syncKeyValues)
      .insertOnConflictUpdate(SyncKeyValuesCompanion.insert(key: pullCursorKey, value: '$cursor'));

  Stream<int> watchPendingCount() {
    final count = outbox.id.count();
    final query = selectOnly(outbox)
      ..addColumns([count])
      ..where(outbox.status.equalsValue(OutboxStatus.pending));
    return query.map((row) => row.read(count) ?? 0).watchSingle();
  }

  Future<int> pendingCount() => watchPendingCount().first;
}
