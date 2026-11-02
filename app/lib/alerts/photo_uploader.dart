import 'package:drift/drift.dart';

import '../api/api_client.dart';
import '../api/api_exception.dart';
import '../data/database.dart';
import 'photo_store.dart';

/// Sends the file of a photo whose description the server has accepted.
abstract class PhotoUploadApi {
  Future<void> upload(PhotoKind kind, String photoId, Uint8List bytes);
}

class HttpPhotoUploadApi implements PhotoUploadApi {
  HttpPhotoUploadApi(this.api);

  final ApiClient api;

  @override
  Future<void> upload(PhotoKind kind, String photoId, Uint8List bytes) async {
    await api.putBytes(kind.contentUrl(photoId), bytes, contentType: 'image/jpeg');
  }
}

/// Uploads photos taken on this device after each push (docs/SPEC.md §5,
/// ADR-038, ADR-039), over mobile data only when [allowed] says so.
class PhotoUploader {
  PhotoUploader({required this.db, required this.api, required this.store, required this.allowed});

  final AppDatabase db;
  final PhotoUploadApi api;
  final PhotoStore store;

  /// Whether the current network may be used, e.g. Wi-Fi or the setting.
  final Future<bool> Function() allowed;

  Future<void> run() async {
    final alerts = await (db.select(
      db.localAlertPhotos,
    )..where((p) => p.uploaded.equals(false) & p.syncState.equalsValue(RowSyncState.synced))).get();
    final defects = await (db.select(
      db.localMachineEventPhotos,
    )..where((p) => p.uploaded.equals(false) & p.syncState.equalsValue(RowSyncState.synced))).get();
    if ((alerts.isEmpty && defects.isEmpty) || !await allowed()) return;
    for (final p in alerts) {
      await _send(PhotoKind.alert, p.id, p.sha256);
      await (db.update(db.localAlertPhotos)..where((r) => r.id.equals(p.id))).write(
        const LocalAlertPhotosCompanion(uploaded: Value(true)),
      );
    }
    for (final p in defects) {
      await _send(PhotoKind.machineEvent, p.id, p.sha256);
      await (db.update(db.localMachineEventPhotos)..where((r) => r.id.equals(p.id))).write(
        const LocalMachineEventPhotosCompanion(uploaded: Value(true)),
      );
    }
  }

  Future<void> _send(PhotoKind kind, String id, String sha256) async {
    final bytes = await store.read(sha256);
    if (bytes == null) return;
    try {
      await api.upload(kind, id, bytes);
    } on DeviceRevokedException {
      rethrow;
    } on ApiException catch (e) {
      // Server errors are tried again; a refused file would be refused again.
      if (e.statusCode >= 500) rethrow;
    }
  }
}
