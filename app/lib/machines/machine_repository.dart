import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';

import '../alerts/alert.dart' show AlertPhotoInfo;
import '../alerts/alert_repository.dart' show AlertRejected;
import '../alerts/photo_store.dart';
import '../api/api_client.dart';
import '../core/ids.dart';
import '../data/database.dart';
import '../sync/sync_api.dart';
import 'machine_upkeep.dart';

/// Maintenance items and machine events, independent of the platform (ADR-013, ADR-039).
abstract class MachineUpkeepRepository {
  /// Active maintenance items; empty for seasonal workers.
  Stream<List<MaintenanceItemInfo>> watchItems();

  /// All machine events with their photos, also reversed ones.
  Stream<List<MachineEventInfo>> watchEvents();

  /// A new event or a reversal, with photos for a defect.
  Future<void> record(MachineEventInfo event, {List<PreparedPhoto> photos = const []});

  /// Fetch again after a change elsewhere; a no-op where data arrives by sync.
  Future<void> refresh();

  void dispose() {}
}

AlertPhotoInfo _photoOf(String eventId, String userId, PreparedPhoto p) => AlertPhotoInfo(
  id: newId(),
  alertId: eventId,
  kind: PhotoKind.machineEvent,
  sha256: p.sha256,
  sizeBytes: p.bytes.length,
  width: p.width,
  height: p.height,
  createdBy: userId,
  uploaded: false,
  syncState: RowSyncState.pending,
);

Map<String, Object?> _photoPayload(AlertPhotoInfo p) => {
  'machine_event_id': p.alertId,
  'sha256': p.sha256,
  'content_type': 'image/jpeg',
  'size_bytes': p.sizeBytes,
  'width': p.width,
  'height': p.height,
  'is_reversal': p.isReversal,
  'corrects_id': p.correctsId,
};

/// Mobile: local database and outbox (rule 1); files wait in the [store].
class LocalMachineUpkeepRepository implements MachineUpkeepRepository {
  LocalMachineUpkeepRepository({
    required this.db,
    required this.deviceId,
    required this.store,
    required this.onWritten,
  });

  final AppDatabase db;
  final String deviceId;
  final PhotoStore store;

  /// Asks the sync to run soon; must not block the caller.
  final void Function() onWritten;

  @override
  Stream<List<MaintenanceItemInfo>> watchItems() =>
      (db.select(db.localMaintenanceItems)
            ..where((t) => t.active.equals(true))
            ..orderBy([(t) => OrderingTerm.asc(t.title)]))
          .watch()
          .map(
            (rows) => [
              for (final r in rows)
                MaintenanceItemInfo(
                  id: r.id,
                  machineId: r.machineId,
                  title: r.title,
                  intervalHours: r.intervalHours,
                  intervalDays: r.intervalDays,
                  active: r.active,
                  version: r.version,
                ),
            ],
          );

  @override
  Stream<List<MachineEventInfo>> watchEvents() async* {
    yield await _load();
    await for (final _ in db.tableUpdates(
      TableUpdateQuery.onAllTables([db.localMachineEvents, db.localMachineEventPhotos]),
    )) {
      yield await _load();
    }
  }

  Future<List<MachineEventInfo>> _load() async {
    final events = await (db.select(
      db.localMachineEvents,
    )..orderBy([(e) => OrderingTerm.asc(e.ts)])).get();
    final photos = await (db.select(
      db.localMachineEventPhotos,
    )..orderBy([(p) => OrderingTerm.asc(p.id)])).get();
    final photosBy = <String, List<AlertPhotoInfo>>{};
    for (final p in photos) {
      (photosBy[p.machineEventId] ??= []).add(
        AlertPhotoInfo(
          id: p.id,
          alertId: p.machineEventId,
          kind: PhotoKind.machineEvent,
          sha256: p.sha256,
          sizeBytes: p.sizeBytes,
          width: p.width,
          height: p.height,
          createdBy: p.createdBy,
          uploaded: p.uploaded,
          isReversal: p.isReversal,
          correctsId: p.correctsId,
          syncState: p.syncState,
        ),
      );
    }
    return [
      for (final e in events)
        MachineEventInfo(
          id: e.id,
          machineId: e.machineId,
          kind: MachineEventKindName.parse(e.kind),
          ts: e.ts.toUtc(),
          hours: e.hours,
          maintenanceItemId: e.maintenanceItemId,
          defectId: e.defectId,
          text: e.eventText,
          createdBy: e.createdBy,
          isReversal: e.isReversal,
          correctsId: e.correctsId,
          photos: photosBy[e.id] ?? const [],
          syncState: e.syncState,
          rejectReason: e.rejectReason,
        ),
    ];
  }

  Future<void> _outbox(String table, String id, Map<String, Object?> payload) => db
      .into(db.outbox)
      .insert(
        OutboxCompanion.insert(
          targetTable: table,
          rowId: id,
          payload: jsonEncode(payload),
          createdAt: DateTime.now().toUtc(),
          status: OutboxStatus.pending,
        ),
      );

  @override
  Future<void> record(MachineEventInfo e, {List<PreparedPhoto> photos = const []}) async {
    // Files first: a photo row never points to a missing file.
    for (final p in photos) {
      await store.write(p.sha256, p.bytes);
    }
    final rows = [for (final p in photos) _photoOf(e.id, e.createdBy, p)];
    await db.transaction(() async {
      await db
          .into(db.localMachineEvents)
          .insert(
            LocalMachineEventsCompanion.insert(
              id: e.id,
              machineId: e.machineId,
              kind: e.kind.wire,
              ts: e.ts,
              hours: Value(e.hours),
              maintenanceItemId: Value(e.maintenanceItemId),
              defectId: Value(e.defectId),
              eventText: Value(e.text),
              createdAt: DateTime.now().toUtc(),
              createdBy: e.createdBy,
              deviceId: Value(deviceId),
              correctsId: Value(e.correctsId),
              isReversal: Value(e.isReversal),
              syncState: RowSyncState.pending,
            ),
          );
      // The outbox keeps its order, so the event reaches the server before its photos.
      await _outbox('machine_events', e.id, e.toPayload());
      for (final p in rows) {
        await db
            .into(db.localMachineEventPhotos)
            .insert(
              LocalMachineEventPhotosCompanion.insert(
                id: p.id,
                machineEventId: p.alertId,
                sha256: p.sha256,
                contentType: 'image/jpeg',
                sizeBytes: p.sizeBytes,
                width: p.width,
                height: p.height,
                uploaded: const Value(false),
                createdAt: DateTime.now().toUtc(),
                createdBy: p.createdBy,
                deviceId: Value(deviceId),
                syncState: RowSyncState.pending,
              ),
            );
        await _outbox('machine_event_photos', p.id, _photoPayload(p));
      }
    });
    onWritten();
  }

  @override
  Future<void> refresh() async {}

  @override
  void dispose() {}
}

/// Web: online only (ADR-013); reads the API and records through sync push.
class RemoteMachineUpkeepRepository implements MachineUpkeepRepository {
  RemoteMachineUpkeepRepository(this.api, {required this.userId, required this.isAdmin});

  final ApiClient api;
  final String userId;
  final bool isAdmin;
  final _changes = StreamController<void>.broadcast();
  late final SyncApi _sync = HttpSyncApi(api);

  Stream<T> _watch<T>(Future<T> Function() load) async* {
    yield await load();
    await for (final _ in _changes.stream) {
      yield await load();
    }
  }

  /// The web is a tool of `admin` (ADR-013); others get no list.
  @override
  Stream<List<MaintenanceItemInfo>> watchItems() => _watch(
    () async => !isAdmin
        ? const <MaintenanceItemInfo>[]
        : [
            for (final j in await api.get('/api/v1/admin/maintenance-items') as List<dynamic>)
              if ((j as Map<String, dynamic>)['active'] == true) MaintenanceItemInfo.fromJson(j),
          ],
  );

  @override
  Stream<List<MachineEventInfo>> watchEvents() => _watch(
    () async => [
      for (final j in await api.get('/api/v1/machine-events') as List<dynamic>)
        MachineEventInfo.fromJson(j as Map<String, dynamic>),
    ],
  );

  Future<void> _push(String table, String id, Map<String, Object?> payload) async {
    final [result] = await _sync.push([PushItem(table: table, id: id, payload: payload)]);
    if (result.status == PushStatus.rejected || result.status == PushStatus.conflict) {
      throw AlertRejected(result.reason ?? result.status.name);
    }
  }

  @override
  Future<void> record(MachineEventInfo e, {List<PreparedPhoto> photos = const []}) async {
    try {
      await _push('machine_events', e.id, e.toPayload());
      for (final p in photos) {
        final row = _photoOf(e.id, userId, p);
        await _push('machine_event_photos', row.id, _photoPayload(row));
        await api.putBytes(row.kind.contentUrl(row.id), p.bytes, contentType: 'image/jpeg');
      }
    } finally {
      _changes.add(null);
    }
  }

  @override
  Future<void> refresh() async => _changes.add(null);

  @override
  void dispose() => unawaited(_changes.close());
}
