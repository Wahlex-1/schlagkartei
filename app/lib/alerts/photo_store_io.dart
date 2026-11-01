import 'dart:io';
import 'dart:typed_data';

import '../data/database_files_io.dart';
import 'photo_store.dart';

/// Below the app data folder, so a wipe removes the photos too (docs/SPEC.md §6).
Future<PhotoStore> openPhotoStore() async {
  final dir = Directory('${(await appDataDirectory()).path}/photos');
  await dir.create(recursive: true);
  return FilePhotoStore(dir);
}

class FilePhotoStore implements PhotoStore {
  FilePhotoStore(this.dir);

  final Directory dir;

  File _file(String sha256) => File('${dir.path}/$sha256.jpg');

  @override
  Future<Uint8List?> read(String sha256) async {
    final file = _file(sha256);
    return await file.exists() ? file.readAsBytes() : null;
  }

  @override
  Future<void> write(String sha256, Uint8List bytes) async {
    final partial = File('${dir.path}/$sha256.part');
    await partial.writeAsBytes(bytes, flush: true);
    await partial.rename(_file(sha256).path);
  }
}
