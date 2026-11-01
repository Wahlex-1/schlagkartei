import 'package:drift/drift.dart';

import '../api/api_client.dart';
import '../api/api_exception.dart';
import '../data/database.dart';
import 'photo_store.dart';

/// Sends the file of a photo whose description the server has accepted.
abstract class PhotoUploadApi {
  Future<void> upload(String photoId, Uint8List bytes);
}

class HttpPhotoUploadApi implements PhotoUploadApi {
  HttpPhotoUploadApi(this.api);

  final ApiClient api;

  @override
  Future<void> upload(String photoId, Uint8List bytes) async {
    await api.putBytes('/api/v1/alert-photos/$photoId/content', bytes, contentType: 'image/jpeg');
  }
}

/// Uploads photos taken on this device after each push (docs/SPEC.md §5,
/// ADR-038), over mobile data only when [allowed] says so.
class PhotoUploader {
  PhotoUploader({required this.db, required this.api, required this.store, required this.allowed});

  final AppDatabase db;
  final PhotoUploadApi api;
  final PhotoStore store;

  /// Whether the current network may be used, e.g. Wi-Fi or the setting.
  final Future<bool> Function() allowed;

  Future<void> run() async {
    final waiting = await (db.select(
      db.localAlertPhotos,
    )..where((p) => p.uploaded.equals(false) & p.syncState.equalsValue(RowSyncState.synced))).get();
    if (waiting.isEmpty || !await allowed()) return;
    for (final p in waiting) {
      final bytes = await store.read(p.sha256);
      if (bytes != null) {
        try {
          await api.upload(p.id, bytes);
        } on DeviceRevokedException {
          rethrow;
        } on ApiException catch (e) {
          // Server errors are tried again; a refused file would be refused again.
          if (e.statusCode >= 500) rethrow;
        }
      }
      await (db.update(db.localAlertPhotos)..where((r) => r.id.equals(p.id))).write(
        const LocalAlertPhotosCompanion(uploaded: Value(true)),
      );
    }
  }
}
