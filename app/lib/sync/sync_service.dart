import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';

import '../api/api_exception.dart';
import '../core/time.dart';
import '../data/database.dart';
import '../harvest/harvest.dart';
import '../harvest/harvest_repository.dart';
import 'sync_api.dart';

enum SyncOutcome { done, offline, failed }

class SyncReport {
  const SyncReport(this.outcome, {this.at, this.error});

  final SyncOutcome outcome;
  final DateTime? at;
  final Object? error;
}

/// Pushes the outbox and pulls server changes (docs/SPEC.md §5).
///
/// Runs decoupled from the UI: screens only write to the local database and
/// never wait for this (CLAUDE.md rule 1).
class SyncService {
  SyncService({required this.db, required this.api, this.batchSize = 500, this.afterPush});

  final AppDatabase db;
  final SyncApi api;
  final int batchSize;

  /// Runs after each push, e.g. the photo upload (ADR-038).
  final Future<void> Function()? afterPush;

  Future<SyncReport>? _running;
  final _reports = StreamController<SyncReport>.broadcast();

  Stream<SyncReport> get reports => _reports.stream;

  /// Starts a sync run or joins the one already running.
  Future<SyncReport> run() => _running ??= _run().whenComplete(() => _running = null);

  Future<SyncReport> _run() async {
    SyncReport report;
    try {
      // A push the server refuses as a whole must not stop the pull too:
      // the device would otherwise never get new tasks or plots again.
      ApiException? pushError;
      try {
        await _push();
        await afterPush?.call();
      } on DeviceRevokedException {
        rethrow;
      } on ApiException catch (e) {
        pushError = e;
      }
      await _pull();
      report = pushError == null
          ? SyncReport(SyncOutcome.done, at: AppTime.nowUtc())
          : SyncReport(SyncOutcome.failed, error: pushError);
    } on NetworkException catch (e) {
      report = SyncReport(SyncOutcome.offline, error: e);
    } on DeviceRevokedException {
      rethrow; // handled by the auth layer, which wipes the device
    } on Object catch (e) {
      report = SyncReport(SyncOutcome.failed, error: e);
    }
    if (!_reports.isClosed) _reports.add(report);
    return report;
  }

  Future<void> _push() async {
    while (true) {
      final batch =
          await (db.select(db.outbox)
                ..where((o) => o.status.equalsValue(OutboxStatus.pending))
                ..orderBy([(o) => OrderingTerm.asc(o.id)])
                ..limit(batchSize))
              .get();
      if (batch.isEmpty) return;

      await db.customUpdate(
        'UPDATE outbox SET attempts = attempts + 1 WHERE id IN (${batch.map((e) => e.id).join(',')})',
        updates: {db.outbox},
      );
      final results = await api.push([
        for (final entry in batch)
          PushItem(
            table: entry.targetTable,
            id: entry.rowId,
            payload: jsonDecode(entry.payload) as Map<String, Object?>,
          ),
      ]);
      final byId = {for (final r in results) r.id: r};

      await db.transaction(() async {
        for (final entry in batch) {
          final result = byId[entry.rowId];
          if (result == null) continue;
          switch (result.status) {
            case PushStatus.accepted:
            case PushStatus.duplicate:
              await (db.delete(db.outbox)..where((o) => o.id.equals(entry.id))).go();
              await _setRowState(entry.targetTable, entry.rowId, RowSyncState.synced, null);
            case PushStatus.conflict:
            case PushStatus.rejected:
              final reason = result.reason ?? result.status.name;
              await (db.update(db.outbox)..where((o) => o.id.equals(entry.id))).write(
                OutboxCompanion(status: const Value(OutboxStatus.rejected), reason: Value(reason)),
              );
              await _setRowState(entry.targetTable, entry.rowId, RowSyncState.rejected, reason);
          }
        }
      });
      if (batch.length < batchSize) return;
    }
  }

  Future<void> _setRowState(String table, String id, RowSyncState state, String? reason) async {
    switch (table) {
      case 'sync_probes':
        await (db.update(db.syncProbes)..where((p) => p.id.equals(id))).write(
          SyncProbesCompanion(syncState: Value(state), rejectReason: Value(reason)),
        );
      case 'stock_movements':
        await (db.update(db.localStockMovements)..where((m) => m.id.equals(id))).write(
          LocalStockMovementsCompanion(syncState: Value(state), rejectReason: Value(reason)),
        );
      case 'spray_applications':
        await (db.update(db.localSprayApplications)..where((a) => a.id.equals(id))).write(
          LocalSprayApplicationsCompanion(syncState: Value(state), rejectReason: Value(reason)),
        );
      case 'task_events':
        await (db.update(db.localTaskEvents)..where((e) => e.id.equals(id))).write(
          LocalTaskEventsCompanion(syncState: Value(state), rejectReason: Value(reason)),
        );
      case 'alerts':
        await (db.update(db.localAlerts)..where((r) => r.id.equals(id))).write(
          LocalAlertsCompanion(syncState: Value(state), rejectReason: Value(reason)),
        );
      case 'alert_events':
        await (db.update(db.localAlertEvents)..where((r) => r.id.equals(id))).write(
          LocalAlertEventsCompanion(syncState: Value(state), rejectReason: Value(reason)),
        );
      case 'alert_photos':
        await (db.update(db.localAlertPhotos)..where((r) => r.id.equals(id))).write(
          LocalAlertPhotosCompanion(syncState: Value(state), rejectReason: Value(reason)),
        );
      case 'machine_events':
        await (db.update(db.localMachineEvents)..where((r) => r.id.equals(id))).write(
          LocalMachineEventsCompanion(syncState: Value(state), rejectReason: Value(reason)),
        );
      case 'machine_event_photos':
        await (db.update(db.localMachineEventPhotos)..where((r) => r.id.equals(id))).write(
          LocalMachineEventPhotosCompanion(syncState: Value(state), rejectReason: Value(reason)),
        );
      case 'work_sessions':
        await (db.update(db.localWorkSessions)..where((s) => s.id.equals(id))).write(
          LocalWorkSessionsCompanion(syncState: Value(state), rejectReason: Value(reason)),
        );
      case 'tasks':
        await (db.update(
          db.localTasks,
        )..where((t) => t.id.equals(id))).write(LocalTasksCompanion(rejectReason: Value(reason)));
      case 'harvest_loads':
        await (db.update(db.localHarvestLoads)..where((r) => r.id.equals(id))).write(
          LocalHarvestLoadsCompanion(syncState: Value(state), rejectReason: Value(reason)),
        );
      case 'harvest_marks':
        await (db.update(db.localHarvestMarks)..where((r) => r.id.equals(id))).write(
          LocalHarvestMarksCompanion(syncState: Value(state), rejectReason: Value(reason)),
        );
      case 'fertiliser_records':
        await (db.update(db.localFertiliserRecords)..where((r) => r.id.equals(id))).write(
          LocalFertiliserRecordsCompanion(syncState: Value(state), rejectReason: Value(reason)),
        );
    }
  }

  Future<void> _pull() async {
    var cursor = await db.pullCursor();
    while (true) {
      final page = await api.pull(cursor);
      // Rows and cursor are stored together, so an interrupted pull resumes cleanly.
      await db.transaction(() async {
        await db.batch((batch) {
          for (final change in page.changes) {
            _apply(batch, change);
          }
        });
        await db.setPullCursor(page.cursor);
      });
      cursor = page.cursor;
      if (!page.hasMore) {
        await db.setKeyValue(AppDatabase.serverFeaturesKey, page.features.join(','));
        return;
      }
    }
  }

  /// Adds the change to [batch]. One message for the whole page instead of one per
  /// row to the isolate that runs the database (ADR-123).
  void _apply(Batch batch, PulledChange change) {
    final d = change.data;
    switch (change.table) {
      case 'users':
        batch.insertAllOnConflictUpdate(db.localUsers, [
          LocalUsersCompanion.insert(
            id: change.id,
            displayName: d['display_name'] as String,
            role: d['role'] as String,
            language: d['language'] as String,
            canLeadCrew: Value(d['can_lead_crew'] as bool? ?? false),
            active: d['active'] as bool,
            version: d['version'] as int,
            serverSeq: change.serverSeq,
          ),
        ]);
      case 'sync_probes':
        batch.insertAllOnConflictUpdate(db.syncProbes, [
          SyncProbesCompanion.insert(
            id: change.id,
            note: d['note'] as String,
            recordedAt: DateTime.parse(d['recorded_at'] as String),
            createdAt: DateTime.parse(d['created_at'] as String),
            createdBy: d['created_by'] as String,
            deviceId: Value(d['device_id'] as String?),
            correctsId: Value(d['corrects_id'] as String?),
            isReversal: Value(d['is_reversal'] as bool),
            serverSeq: Value(change.serverSeq),
            syncState: RowSyncState.synced,
          ),
        ]);
      case 'varieties':
        batch.insertAllOnConflictUpdate(db.localVarieties, [
          LocalVarietiesCompanion.insert(
            id: change.id,
            name: d['name'] as String,
            color: d['color'] as String,
            active: d['active'] as bool,
            version: d['version'] as int,
            serverSeq: change.serverSeq,
          ),
        ]);
      case 'plots':
        batch.insertAllOnConflictUpdate(db.localPlots, [
          LocalPlotsCompanion.insert(
            id: change.id,
            name: d['name'] as String,
            fieldName: Value(d['field_name'] as String?),
            fieldLabel: Value(d['field_label'] as String?),
            kind: d['kind'] as String,
            geometry: jsonEncode(d['geometry']),
            areaM2Calc: (d['area_m2_calc'] as num).toDouble(),
            areaM2Official: Value(_double(d['area_m2_official'])),
            varietyId: Value(d['variety_id'] as String?),
            rootstock: Value(d['rootstock'] as String?),
            plantingYear: Value(d['planting_year'] as int?),
            rowSpacingM: Value(_double(d['row_spacing_m'])),
            vineSpacingM: Value(_double(d['vine_spacing_m'])),
            rowCount: Value(d['row_count'] as int?),
            rowAzimuthDeg: Value(_double(d['row_azimuth_deg'])),
            trainingSystem: Value(d['training_system'] as String?),
            cropEppoCode: Value(d['crop_eppo_code'] as String?),
            status: d['status'] as String,
            validFrom: _date(d['valid_from'])!,
            validTo: Value(_date(d['valid_to'])),
            predecessorId: Value(d['predecessor_id'] as String?),
            geometryNeedsReview: d['geometry_needs_review'] as bool,
            notes: Value(d['notes'] as String?),
            active: d['active'] as bool,
            version: d['version'] as int,
            serverSeq: change.serverSeq,
          ),
        ]);
      case 'plot_parcels':
        final geometry = d['geometry'];
        batch.insertAllOnConflictUpdate(db.localPlotParcels, [
          LocalPlotParcelsCompanion.insert(
            id: change.id,
            plotId: d['plot_id'] as String,
            cadastralParcelId: Value(d['cadastral_parcel_id'] as String?),
            districtNumber: d['district_number'] as String,
            district: d['district'] as String,
            flur: d['flur'] as int,
            parcelNumber: d['parcel_number'] as String,
            parcelAreaM2: Value(_double(d['parcel_area_m2'])),
            shareM2: (d['share_m2'] as num).toDouble(),
            siteName: Value(d['site_name'] as String?),
            siteNumber: Value(d['site_number'] as String?),
            owned: Value(d['owned'] as bool?),
            cooperativeDelivery: Value(d['cooperative_delivery'] as bool?),
            geometry: Value(geometry == null ? null : jsonEncode(geometry)),
            active: d['active'] as bool,
            version: d['version'] as int,
            serverSeq: change.serverSeq,
          ),
        ]);
      case 'plot_crops':
        batch.insertAllOnConflictUpdate(db.localPlotCrops, [
          LocalPlotCropsCompanion.insert(
            id: change.id,
            plotId: d['plot_id'] as String,
            season: d['season'] as int,
            cropEppoCode: d['crop_eppo_code'] as String,
            cropName: d['crop_name'] as String,
            purpose: Value(d['purpose'] as String?),
            notes: Value(d['notes'] as String?),
            active: d['active'] as bool,
            version: d['version'] as int,
            serverSeq: change.serverSeq,
          ),
        ]);
      case 'plot_seasons':
        batch.insertAllOnConflictUpdate(db.localPlotSeasons, [
          LocalPlotSeasonsCompanion.insert(
            id: change.id,
            plotId: d['plot_id'] as String,
            season: d['season'] as int,
            training: Value(d['training'] as String?),
            trainingCanes: Value(d['training_canes'] as int?),
            soil: Value(d['soil'] as String?),
            catchCrop: Value(d['catch_crop'] as String?),
            notes: Value(d['notes'] as String?),
            active: d['active'] as bool,
            version: d['version'] as int,
            serverSeq: change.serverSeq,
          ),
        ]);
      case 'plot_groups':
        batch.insertAllOnConflictUpdate(db.localPlotGroups, [
          LocalPlotGroupsCompanion.insert(
            id: change.id,
            name: d['name'] as String,
            color: d['color'] as String,
            plotIds: jsonEncode(d['plot_ids']),
            active: d['active'] as bool,
            version: d['version'] as int,
            serverSeq: change.serverSeq,
          ),
        ]);
      case 'products':
        batch.insertAllOnConflictUpdate(db.localProducts, [
          LocalProductsCompanion.insert(
            id: change.id,
            kind: d['kind'] as String,
            name: d['name'] as String,
            registrationNumber: Value(d['registration_number'] as String?),
            unit: d['unit'] as String,
            approvalStatus: Value(d['approval_status'] as String?),
            authorizedUntil: Value(_date(d['authorized_until'])),
            useBy: Value(_date(d['use_by'])),
            data: jsonEncode(d),
            active: d['active'] as bool,
            version: d['version'] as int,
            serverSeq: change.serverSeq,
          ),
        ]);
      case 'spray_plans':
        batch.insertAllOnConflictUpdate(db.localSprayPlans, [
          LocalSprayPlansCompanion.insert(
            id: change.id,
            plannedDate: _date(d['planned_date'])!,
            status: d['status'] as String,
            data: jsonEncode(d),
            active: d['active'] as bool,
            version: d['version'] as int,
            serverSeq: change.serverSeq,
          ),
        ]);
      case 'spray_plan_items':
        batch.insertAllOnConflictUpdate(db.localSprayPlanItems, [
          LocalSprayPlanItemsCompanion.insert(
            id: change.id,
            planId: d['plan_id'] as String,
            productId: d['product_id'] as String,
            dosePerHa: _double(d['dose_per_ha'])!,
            useIds: Value(jsonEncode(d['use_ids'] ?? const <String>[])),
            position: d['position'] as int,
            active: d['active'] as bool,
            version: d['version'] as int,
            serverSeq: change.serverSeq,
          ),
        ]);
      case 'stock_movements':
        batch.insertAllOnConflictUpdate(db.localStockMovements, [
          LocalStockMovementsCompanion.insert(
            id: change.id,
            productId: d['product_id'] as String,
            kind: d['kind'] as String,
            quantity: _double(d['quantity'])!,
            packageCount: Value(d['package_count'] as int?),
            packageSize: Value(_double(d['package_size'])),
            unitPrice: Value(_double(d['unit_price'])),
            countedQuantity: Value(_double(d['counted_quantity'])),
            ts: DateTime.parse(d['ts'] as String),
            notes: Value(d['notes'] as String?),
            sprayApplicationId: Value(d['spray_application_id'] as String?),
            fertiliserRecordId: Value(d['fertiliser_record_id'] as String?),
            createdAt: DateTime.parse(d['created_at'] as String),
            createdBy: d['created_by'] as String,
            deviceId: Value(d['device_id'] as String?),
            correctsId: Value(d['corrects_id'] as String?),
            isReversal: Value(d['is_reversal'] as bool),
            serverSeq: Value(change.serverSeq),
            syncState: RowSyncState.synced,
            rejectReason: const Value(null),
          ),
        ]);
      case 'spray_applications':
        batch.insertAllOnConflictUpdate(db.localSprayApplications, [
          LocalSprayApplicationsCompanion.insert(
            id: change.id,
            planId: Value(d['plan_id'] as String?),
            taskId: Value(d['task_id'] as String?),
            applicatorUserId: d['applicator_user_id'] as String,
            machineId: Value(d['machine_id'] as String?),
            implementId: Value(d['implement_id'] as String?),
            startedAt: DateTime.parse(d['started_at'] as String),
            endedAt: Value(d['ended_at'] == null ? null : DateTime.parse(d['ended_at'] as String)),
            bbchStage: d['bbch_stage'] as String,
            waterLPerHa: Value(_double(d['water_l_per_ha'])),
            plantHeightCm: Value(_double(d['plant_height_cm'])),
            target: Value(d['target'] as String?),
            weatherNote: Value(d['weather_note'] as String?),
            notes: Value(d['notes'] as String?),
            createdAt: DateTime.parse(d['created_at'] as String),
            createdBy: d['created_by'] as String,
            deviceId: Value(d['device_id'] as String?),
            correctsId: Value(d['corrects_id'] as String?),
            isReversal: Value(d['is_reversal'] as bool),
            serverSeq: Value(change.serverSeq),
            syncState: RowSyncState.synced,
            rejectReason: const Value(null),
          ),
        ]);
      case 'spray_application_plots':
        batch.insertAllOnConflictUpdate(db.localSprayApplicationPlots, [
          LocalSprayApplicationPlotsCompanion.insert(
            id: change.id,
            applicationId: d['application_id'] as String,
            plotId: d['plot_id'] as String,
            treatedAreaM2: _double(d['treated_area_m2'])!,
            cropEppoCode: d['crop_eppo_code'] as String,
            cropPurpose: Value(d['crop_purpose'] as String?),
          ),
        ]);
      case 'spray_application_items':
        batch.insertAllOnConflictUpdate(db.localSprayApplicationItems, [
          LocalSprayApplicationItemsCompanion.insert(
            id: change.id,
            applicationId: d['application_id'] as String,
            productId: d['product_id'] as String,
            dosePerHa: _double(d['dose_per_ha'])!,
            totalQuantity: _double(d['total_quantity'])!,
            productName: Value(d['product_name'] as String?),
            registrationNumber: Value(d['registration_number'] as String?),
          ),
        ]);
      case 'work_types':
        batch.insertAllOnConflictUpdate(db.localWorkTypes, [
          LocalWorkTypesCompanion.insert(
            id: change.id,
            key: Value(d['key'] as String?),
            nameL10n: jsonEncode(d['name_l10n']),
            category: d['category'] as String,
            countsArea: d['counts_area'] as bool,
            workGroup: Value(d['work_group'] as String?),
            branch: Value(d['branch'] as String?),
            active: d['active'] as bool,
            version: d['version'] as int,
            serverSeq: change.serverSeq,
          ),
        ]);
      case 'machines':
        batch.insertAllOnConflictUpdate(db.localMachines, [
          LocalMachinesCompanion.insert(
            id: change.id,
            name: d['name'] as String,
            kind: Value(d['kind'] as String?),
            hourMeterStart: Value(_double(d['hour_meter_start'])),
            notes: Value(d['notes'] as String?),
            active: d['active'] as bool,
            version: d['version'] as int,
            serverSeq: change.serverSeq,
          ),
        ]);
      case 'work_sessions':
        batch.insertAllOnConflictUpdate(db.localWorkSessions, [
          LocalWorkSessionsCompanion.insert(
            id: change.id,
            crewUserIds: jsonEncode(d['crew_user_ids']),
            helpers: Value(d['helpers'] as int? ?? 0),
            workTypeId: d['work_type_id'] as String,
            machineId: Value(d['machine_id'] as String?),
            implementId: Value(d['implement_id'] as String?),
            taskId: Value(d['task_id'] as String?),
            startedAt: DateTime.parse(d['started_at'] as String),
            endedAt: DateTime.parse(d['ended_at'] as String),
            source: d['source'] as String,
            note: Value(d['note'] as String?),
            createdAt: DateTime.parse(d['created_at'] as String),
            createdBy: d['created_by'] as String,
            deviceId: Value(d['device_id'] as String?),
            correctsId: Value(d['corrects_id'] as String?),
            isReversal: Value(d['is_reversal'] as bool),
            serverSeq: Value(change.serverSeq),
            syncState: RowSyncState.synced,
            rejectReason: const Value(null),
          ),
        ]);
      case 'tasks':
        if (d['erased_at'] != null) return _eraseTask(batch, change.id);
        batch.insertAllOnConflictUpdate(db.localTasks, [
          LocalTasksCompanion.insert(
            id: change.id,
            title: Value(d['title'] as String?),
            workTypeId: d['work_type_id'] as String,
            plotIds: jsonEncode(d['plot_ids']),
            dueDate: Value(_date(d['due_date'])),
            priority: d['priority'] as String,
            assignedUserIds: jsonEncode(d['assigned_user_ids']),
            notes: Value(d['notes'] as String?),
            sprayPlanId: Value(d['spray_plan_id'] as String?),
            fertiliserPlanId: Value(d['fertiliser_plan_id'] as String?),
            needsRecord: Value(d['needs_record'] as bool? ?? false),
            materials: Value(jsonEncode(d['materials'] ?? const <Object?>[])),
            treatment: Value(d['treatment'] == null ? null : jsonEncode(d['treatment'])),
            released: Value(d['released'] as bool? ?? true),
            createdBy: Value(d['created_by'] as String?),
            provisionalUntil: Value(
              d['provisional_until'] == null
                  ? null
                  : DateTime.parse(d['provisional_until'] as String),
            ),
            rejectReason: const Value(null),
            active: d['active'] as bool,
            version: d['version'] as int,
            serverSeq: change.serverSeq,
          ),
        ]);
      case 'task_events':
        batch.insertAllOnConflictUpdate(db.localTaskEvents, [
          LocalTaskEventsCompanion.insert(
            id: change.id,
            taskId: d['task_id'] as String,
            kind: d['kind'] as String,
            plotId: Value(d['plot_id'] as String?),
            ts: DateTime.parse(d['ts'] as String),
            eventText: Value(d['text'] as String?),
            createdAt: DateTime.parse(d['created_at'] as String),
            createdBy: d['created_by'] as String,
            deviceId: Value(d['device_id'] as String?),
            correctsId: Value(d['corrects_id'] as String?),
            isReversal: Value(d['is_reversal'] as bool),
            serverSeq: Value(change.serverSeq),
            syncState: RowSyncState.synced,
            rejectReason: const Value(null),
          ),
        ]);
      case 'work_records':
        batch.insertAllOnConflictUpdate(db.localWorkRecords, [
          LocalWorkRecordsCompanion.insert(
            id: change.id,
            sessionId: d['session_id'] as String,
            userId: d['user_id'] as String,
            plotId: Value(d['plot_id'] as String?),
            startedAt: DateTime.parse(d['started_at'] as String),
            endedAt: DateTime.parse(d['ended_at'] as String),
            workedAreaM2: Value(_double(d['worked_area_m2'])),
            workedRows: Value(d['worked_rows'] as int?),
            workedSharePct: Value(_double(d['worked_share_pct'])),
            fieldTimeS: Value(d['field_time_s'] as int?),
            transitTimeS: Value(d['transit_time_s'] as int? ?? 0),
          ),
        ]);
      case 'alert_subtypes':
        batch.insertAllOnConflictUpdate(db.localAlertSubtypes, [
          LocalAlertSubtypesCompanion.insert(
            id: change.id,
            category: d['category'] as String,
            nameL10n: jsonEncode(d['name_l10n']),
            sortOrder: d['sort_order'] as int,
            active: d['active'] as bool,
            version: d['version'] as int,
            serverSeq: change.serverSeq,
          ),
        ]);
      case 'alerts':
        batch.insertAllOnConflictUpdate(db.localAlerts, [
          LocalAlertsCompanion.insert(
            id: change.id,
            ts: DateTime.parse(d['ts'] as String),
            lat: Value(_double(d['lat'])),
            lon: Value(_double(d['lon'])),
            plotId: Value(d['plot_id'] as String?),
            category: d['category'] as String,
            subtypeId: Value(d['subtype_id'] as String?),
            subtypeText: Value(d['subtype_text'] as String?),
            severity: Value(d['severity'] as int?),
            incidencePct: Value(_double(d['incidence_pct'])),
            description: Value(d['description'] as String?),
            createdAt: DateTime.parse(d['created_at'] as String),
            createdBy: d['created_by'] as String,
            deviceId: Value(d['device_id'] as String?),
            correctsId: Value(d['corrects_id'] as String?),
            isReversal: Value(d['is_reversal'] as bool),
            serverSeq: Value(change.serverSeq),
            syncState: RowSyncState.synced,
            rejectReason: const Value(null),
          ),
        ]);
      case 'alert_events':
        batch.insertAllOnConflictUpdate(db.localAlertEvents, [
          LocalAlertEventsCompanion.insert(
            id: change.id,
            alertId: d['alert_id'] as String,
            kind: d['kind'] as String,
            ts: DateTime.parse(d['ts'] as String),
            eventText: Value(d['text'] as String?),
            createdAt: DateTime.parse(d['created_at'] as String),
            createdBy: d['created_by'] as String,
            deviceId: Value(d['device_id'] as String?),
            correctsId: Value(d['corrects_id'] as String?),
            isReversal: Value(d['is_reversal'] as bool),
            serverSeq: Value(change.serverSeq),
            syncState: RowSyncState.synced,
            rejectReason: const Value(null),
          ),
        ]);
      case 'alert_photos':
        // `uploaded` is left out: a photo of this device keeps its upload state,
        // one from elsewhere is on the server already (the default).
        batch.insertAllOnConflictUpdate(db.localAlertPhotos, [
          LocalAlertPhotosCompanion.insert(
            id: change.id,
            alertId: d['alert_id'] as String,
            sha256: d['sha256'] as String,
            contentType: d['content_type'] as String,
            sizeBytes: d['size_bytes'] as int,
            width: d['width'] as int,
            height: d['height'] as int,
            createdAt: DateTime.parse(d['created_at'] as String),
            createdBy: d['created_by'] as String,
            deviceId: Value(d['device_id'] as String?),
            correctsId: Value(d['corrects_id'] as String?),
            isReversal: Value(d['is_reversal'] as bool),
            serverSeq: Value(change.serverSeq),
            syncState: RowSyncState.synced,
            rejectReason: const Value(null),
          ),
        ]);
      case 'maintenance_items':
        batch.insertAllOnConflictUpdate(db.localMaintenanceItems, [
          LocalMaintenanceItemsCompanion.insert(
            id: change.id,
            machineId: d['machine_id'] as String,
            title: d['title'] as String,
            intervalHours: Value(_double(d['interval_hours'])),
            intervalDays: Value(d['interval_days'] as int?),
            active: d['active'] as bool,
            version: d['version'] as int,
            serverSeq: change.serverSeq,
          ),
        ]);
      case 'machine_events':
        batch.insertAllOnConflictUpdate(db.localMachineEvents, [
          LocalMachineEventsCompanion.insert(
            id: change.id,
            machineId: d['machine_id'] as String,
            kind: d['kind'] as String,
            ts: DateTime.parse(d['ts'] as String),
            hours: Value(_double(d['hours'])),
            maintenanceItemId: Value(d['maintenance_item_id'] as String?),
            defectId: Value(d['defect_id'] as String?),
            eventText: Value(d['text'] as String?),
            createdAt: DateTime.parse(d['created_at'] as String),
            createdBy: d['created_by'] as String,
            deviceId: Value(d['device_id'] as String?),
            correctsId: Value(d['corrects_id'] as String?),
            isReversal: Value(d['is_reversal'] as bool),
            serverSeq: Value(change.serverSeq),
            syncState: RowSyncState.synced,
            rejectReason: const Value(null),
          ),
        ]);
      case 'machine_event_photos':
        // `uploaded` is left out, as with alert photos.
        batch.insertAllOnConflictUpdate(db.localMachineEventPhotos, [
          LocalMachineEventPhotosCompanion.insert(
            id: change.id,
            machineEventId: d['machine_event_id'] as String,
            sha256: d['sha256'] as String,
            contentType: d['content_type'] as String,
            sizeBytes: d['size_bytes'] as int,
            width: d['width'] as int,
            height: d['height'] as int,
            createdAt: DateTime.parse(d['created_at'] as String),
            createdBy: d['created_by'] as String,
            deviceId: Value(d['device_id'] as String?),
            correctsId: Value(d['corrects_id'] as String?),
            isReversal: Value(d['is_reversal'] as bool),
            serverSeq: Value(change.serverSeq),
            syncState: RowSyncState.synced,
            rejectReason: const Value(null),
          ),
        ]);
      case 'fertiliser_plans':
        batch.insertAllOnConflictUpdate(db.localFertiliserPlans, [
          LocalFertiliserPlansCompanion.insert(
            id: change.id,
            plannedDate: _date(d['planned_date'])!,
            plotIds: jsonEncode(d['plot_ids']),
            productId: d['product_id'] as String,
            amountKgPerHa: _double(d['amount_kg_per_ha'])!,
            notes: Value(d['notes'] as String?),
            status: d['status'] as String,
            active: d['active'] as bool,
            version: d['version'] as int,
            serverSeq: change.serverSeq,
          ),
        ]);
      case 'fertiliser_records':
        batch.insertAllOnConflictUpdate(db.localFertiliserRecords, [
          LocalFertiliserRecordsCompanion.insert(
            id: change.id,
            plotId: d['plot_id'] as String,
            productId: d['product_id'] as String,
            appliedOn: _date(d['applied_on'])!,
            season: d['season'] as int,
            amountKgPerHa: _double(d['amount_kg_per_ha'])!,
            areaM2: _double(d['area_m2'])!,
            planId: Value(d['plan_id'] as String?),
            taskId: Value(d['task_id'] as String?),
            applicatorUserId: d['applicator_user_id'] as String,
            notes: Value(d['notes'] as String?),
            productName: Value(d['product_name'] as String?),
            createdAt: DateTime.parse(d['created_at'] as String),
            createdBy: d['created_by'] as String,
            deviceId: Value(d['device_id'] as String?),
            correctsId: Value(d['corrects_id'] as String?),
            isReversal: Value(d['is_reversal'] as bool),
            serverSeq: Value(change.serverSeq),
            syncState: RowSyncState.synced,
            rejectReason: const Value(null),
          ),
        ]);
      case 'harvest_loads':
        batch.insertAllOnConflictUpdate(db.localHarvestLoads, [
          harvestLoadRow(
            HarvestLoad.fromJson(change.id, d),
            createdAt: DateTime.parse(d['created_at'] as String),
            syncState: RowSyncState.synced,
            serverSeq: change.serverSeq,
          ),
        ]);
      case 'harvest_marks':
        batch.insertAllOnConflictUpdate(db.localHarvestMarks, [
          harvestMarkRow(
            HarvestMark.fromJson(change.id, d),
            createdAt: DateTime.parse(d['created_at'] as String),
            syncState: RowSyncState.synced,
            serverSeq: change.serverSeq,
          ),
        ]);
      case 'farm_settings':
        // GPS parameters (ADR-035), the farm type (ADR-061) and the modules
        // (ADR-089); defaults apply
        // without them. The farm details are only needed online.
        final key = switch (d['key']) {
          'gps' => AppDatabase.gpsParamsKey,
          'farm_type' => AppDatabase.farmTypeKey,
          'modules' => AppDatabase.modulesKey,
          _ => null,
        };
        if (key != null) {
          db.setKeyValueIn(
            batch,
            key,
            (d['active'] as bool? ?? true) ? jsonEncode(d['value']) : null,
          );
        }
      default:
        // Table from a newer server. The cursor still advances, so an app update
        // that adds a table must reset the cursor in its Drift migration.
        break;
    }
  }

  /// Removes a task `admin` erased with everything that was booked for it (ADR-126).
  /// The server reversed those rows before. What is not sent yet stays, and what
  /// arrived there later comes again with a higher number.
  void _eraseTask(Batch batch, String id) {
    const synced = "sync_state = 'synced'";
    void delete(TableInfo<Table, Object?> table, String where) => batch.customStatement(
      'DELETE FROM ${table.actualTableName} WHERE $where',
      [id],
      [TableUpdate.onTable(table, kind: UpdateKind.delete)],
    );
    const applications = 'SELECT id FROM local_spray_applications WHERE task_id = ? AND $synced';
    const sessions = 'SELECT id FROM local_work_sessions WHERE task_id = ? AND $synced';
    const records = 'SELECT id FROM local_fertiliser_records WHERE task_id = ? AND $synced';
    // What hangs on a row goes before the row itself.
    delete(db.localStockMovements, '$synced AND spray_application_id IN ($applications)');
    delete(db.localStockMovements, '$synced AND fertiliser_record_id IN ($records)');
    delete(db.localSprayApplicationPlots, 'application_id IN ($applications)');
    delete(db.localSprayApplicationItems, 'application_id IN ($applications)');
    delete(db.localWorkRecords, 'session_id IN ($sessions)');
    for (final table in <TableInfo<Table, Object?>>[
      db.localSprayApplications,
      db.localFertiliserRecords,
      db.localWorkSessions,
      db.localTaskEvents,
    ]) {
      delete(table, 'task_id = ? AND $synced');
    }
    delete(db.localTasks, 'id = ?');
  }

  Future<void> dispose() => _reports.close();
}

/// Accepts numbers and numeric strings (decimals may arrive as "1.20").
double? _double(Object? value) => switch (value) {
  final num v => v.toDouble(),
  final String v => double.tryParse(v),
  _ => null,
};

/// Calendar dates ("2026-03-01") are kept as UTC midnight, so they never shift a day.
DateTime? _date(Object? value) {
  if (value == null) return null;
  final d = DateTime.parse(value as String);
  return DateTime.utc(d.year, d.month, d.day);
}
