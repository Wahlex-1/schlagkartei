import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';

import '../api/api_client.dart';
import '../core/ids.dart';
import '../data/database.dart';
import '../sync/sync_api.dart';
import 'alert.dart';
import 'photo_store.dart';

/// Alerts with events and photos, independent of the platform (ADR-013, ADR-038).
abstract class AlertRepository {
  /// All visible alerts with their events and photos, also reversed ones.
  Stream<List<AlertInfo>> watchAll();

  /// Active subtypes by category and order.
  Stream<List<AlertSubtypeInfo>> watchSubtypes();

  /// A new alert or a reversal, with photos taken for it.
  Future<void> record(AlertInfo alert, {List<PreparedPhoto> photos = const []});

  Future<void> recordEvent(AlertEventInfo event);

  /// The photo file: from this device, otherwise from the server; null while
  /// it is still on its way or without network.
  Future<Uint8List?> photo(AlertPhotoInfo photo);

  /// Fetch again after a change elsewhere; a no-op where data arrives by sync.
  Future<void> refresh();

  void dispose() {}
}

/// An alert, event or photo the server did not accept; [reason] as in the push result.
class AlertRejected implements Exception {
  const AlertRejected(this.reason);

  final String reason;

  @override
  String toString() => 'AlertRejected($reason)';
}

AlertPhotoInfo _photoOf(String alertId, String userId, PreparedPhoto p) => AlertPhotoInfo(
  id: newId(),
  alertId: alertId,
  sha256: p.sha256,
  sizeBytes: p.bytes.length,
  width: p.width,
  height: p.height,
  createdBy: userId,
  uploaded: false,
  syncState: RowSyncState.pending,
);

Future<Uint8List?> _fetch(ApiClient? api, PhotoStore store, AlertPhotoInfo photo) async {
  final local = await store.read(photo.sha256);
  if (local != null || api == null) return local;
  try {
    final bytes = await api.getBytes('/api/v1/alert-photos/${photo.id}/content');
    if (sha256Of(bytes) != photo.sha256) return null;
    await store.write(photo.sha256, bytes);
    return bytes;
  } on Object {
    return null;
  }
}

/// Mobile: everything in the local database and the outbox (rule 1); photo
/// files wait in the [store] until the uploader sends them.
class LocalAlertRepository implements AlertRepository {
  LocalAlertRepository({
    required this.db,
    required this.deviceId,
    required this.store,
    required this.onWritten,
    this.api,
  });

  final AppDatabase db;
  final String deviceId;
  final PhotoStore store;
  final ApiClient? api;

  /// Asks the sync to run soon; must not block the caller.
  final void Function() onWritten;

  @override
  Stream<List<AlertInfo>> watchAll() async* {
    yield await _load();
    await for (final _ in db.tableUpdates(
      TableUpdateQuery.onAllTables([db.localAlerts, db.localAlertEvents, db.localAlertPhotos]),
    )) {
      yield await _load();
    }
  }

  Future<List<AlertInfo>> _load() async {
    final alerts = await db.select(db.localAlerts).get();
    final events = await (db.select(
      db.localAlertEvents,
    )..orderBy([(e) => OrderingTerm.asc(e.ts)])).get();
    final photos = await (db.select(
      db.localAlertPhotos,
    )..orderBy([(p) => OrderingTerm.asc(p.id)])).get();
    final eventsBy = <String, List<AlertEventInfo>>{};
    for (final e in events) {
      (eventsBy[e.alertId] ??= []).add(
        AlertEventInfo(
          id: e.id,
          alertId: e.alertId,
          kind: AlertEventKind.values.byName(e.kind),
          ts: e.ts.toUtc(),
          text: e.eventText,
          createdBy: e.createdBy,
          isReversal: e.isReversal,
          correctsId: e.correctsId,
          syncState: e.syncState,
          rejectReason: e.rejectReason,
        ),
      );
    }
    final photosBy = <String, List<AlertPhotoInfo>>{};
    for (final p in photos) {
      (photosBy[p.alertId] ??= []).add(
        AlertPhotoInfo(
          id: p.id,
          alertId: p.alertId,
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
      for (final a in alerts)
        AlertInfo(
          id: a.id,
          ts: a.ts.toUtc(),
          lat: a.lat,
          lon: a.lon,
          plotId: a.plotId,
          category: AlertCategory.values.byName(a.category),
          subtypeId: a.subtypeId,
          subtypeText: a.subtypeText,
          severity: a.severity,
          incidencePct: a.incidencePct,
          description: a.description,
          createdBy: a.createdBy,
          isReversal: a.isReversal,
          correctsId: a.correctsId,
          events: eventsBy[a.id] ?? const [],
          photos: photosBy[a.id] ?? const [],
          syncState: a.syncState,
          rejectReason: a.rejectReason,
        ),
    ];
  }

  @override
  Stream<List<AlertSubtypeInfo>> watchSubtypes() =>
      (db.select(db.localAlertSubtypes)
            ..where((t) => t.active.equals(true))
            ..orderBy([(t) => OrderingTerm.asc(t.category), (t) => OrderingTerm.asc(t.sortOrder)]))
          .watch()
          .map(
            (rows) => [
              for (final r in rows)
                AlertSubtypeInfo(
                  id: r.id,
                  category: AlertCategory.values.byName(r.category),
                  names: {
                    for (final e in (jsonDecode(r.nameL10n) as Map<String, dynamic>).entries)
                      e.key: e.value as String,
                  },
                  sortOrder: r.sortOrder,
                  active: r.active,
                  version: r.version,
                ),
            ],
          );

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
  Future<void> record(AlertInfo a, {List<PreparedPhoto> photos = const []}) async {
    // Files first: a photo row never points to a missing file.
    for (final p in photos) {
      await store.write(p.sha256, p.bytes);
    }
    final rows = [for (final p in photos) _photoOf(a.id, a.createdBy, p)];
    await db.transaction(() async {
      await db
          .into(db.localAlerts)
          .insert(
            LocalAlertsCompanion.insert(
              id: a.id,
              ts: a.ts,
              lat: Value(a.lat),
              lon: Value(a.lon),
              plotId: Value(a.plotId),
              category: a.category.name,
              subtypeId: Value(a.subtypeId),
              subtypeText: Value(a.subtypeText),
              severity: Value(a.severity),
              incidencePct: Value(a.incidencePct),
              description: Value(a.description),
              createdAt: DateTime.now().toUtc(),
              createdBy: a.createdBy,
              deviceId: Value(deviceId),
              correctsId: Value(a.correctsId),
              isReversal: Value(a.isReversal),
              syncState: RowSyncState.pending,
            ),
          );
      // The outbox keeps its order, so the alert reaches the server before its photos.
      await _outbox('alerts', a.id, a.toPayload());
      for (final p in rows) {
        await db
            .into(db.localAlertPhotos)
            .insert(
              LocalAlertPhotosCompanion.insert(
                id: p.id,
                alertId: p.alertId,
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
        await _outbox('alert_photos', p.id, p.toPayload());
      }
    });
    onWritten();
  }

  @override
  Future<void> recordEvent(AlertEventInfo e) async {
    await db.transaction(() async {
      await db
          .into(db.localAlertEvents)
          .insert(
            LocalAlertEventsCompanion.insert(
              id: e.id,
              alertId: e.alertId,
              kind: e.kind.name,
              ts: e.ts,
              eventText: Value(e.text),
              createdAt: DateTime.now().toUtc(),
              createdBy: e.createdBy,
              deviceId: Value(deviceId),
              correctsId: Value(e.correctsId),
              isReversal: Value(e.isReversal),
              syncState: RowSyncState.pending,
            ),
          );
      await _outbox('alert_events', e.id, e.toPayload());
    });
    onWritten();
  }

  @override
  Future<Uint8List?> photo(AlertPhotoInfo photo) => _fetch(api, store, photo);

  @override
  Future<void> refresh() async {}

  @override
  void dispose() {}
}

/// Web: online only (ADR-013); reads the alert API and records through sync
/// push, photos right after their description.
class RemoteAlertRepository implements AlertRepository {
  RemoteAlertRepository(this.api, {required this.userId, required this.isAdmin});

  final ApiClient api;
  final String userId;
  final bool isAdmin;
  final PhotoStore _store = MemoryPhotoStore();
  final _changes = StreamController<void>.broadcast();
  late final SyncApi _sync = HttpSyncApi(api);

  Stream<T> _watch<T>(Future<T> Function() load) async* {
    yield await load();
    await for (final _ in _changes.stream) {
      yield await load();
    }
  }

  @override
  Stream<List<AlertInfo>> watchAll() => _watch(
    () async => [
      for (final a in await api.get('/api/v1/alerts') as List<dynamic>)
        AlertInfo.fromJson(a as Map<String, dynamic>),
    ],
  );

  /// The web is a tool of `admin` (ADR-013); others get no list.
  @override
  Stream<List<AlertSubtypeInfo>> watchSubtypes() => _watch(
    () async => !isAdmin
        ? const <AlertSubtypeInfo>[]
        : [
            for (final s in await api.get('/api/v1/admin/alert-subtypes') as List<dynamic>)
              if ((s as Map<String, dynamic>)['active'] == true) AlertSubtypeInfo.fromJson(s),
          ],
  );

  Future<void> _push(String table, String id, Map<String, Object?> payload) async {
    final [result] = await _sync.push([PushItem(table: table, id: id, payload: payload)]);
    if (result.status == PushStatus.rejected || result.status == PushStatus.conflict) {
      throw AlertRejected(result.reason ?? result.status.name);
    }
  }

  @override
  Future<void> record(AlertInfo a, {List<PreparedPhoto> photos = const []}) async {
    try {
      await _push('alerts', a.id, a.toPayload());
      for (final p in photos) {
        final row = _photoOf(a.id, userId, p);
        await _push('alert_photos', row.id, row.toPayload());
        await api.putBytes(
          '/api/v1/alert-photos/${row.id}/content',
          p.bytes,
          contentType: 'image/jpeg',
        );
        await _store.write(p.sha256, p.bytes);
      }
    } finally {
      _changes.add(null);
    }
  }

  @override
  Future<void> recordEvent(AlertEventInfo e) async {
    try {
      await _push('alert_events', e.id, e.toPayload());
    } finally {
      _changes.add(null);
    }
  }

  @override
  Future<Uint8List?> photo(AlertPhotoInfo photo) => _fetch(api, _store, photo);

  @override
  Future<void> refresh() async => _changes.add(null);

  @override
  void dispose() => unawaited(_changes.close());
}
