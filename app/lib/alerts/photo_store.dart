import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:crypto/crypto.dart';

/// Photo files by their SHA-256 (ADR-038): taken on this device and waiting
/// for upload, or fetched from the server for viewing.
abstract class PhotoStore {
  Future<Uint8List?> read(String sha256);

  Future<void> write(String sha256, Uint8List bytes);
}

/// Web and tests: kept for the running session only.
class MemoryPhotoStore implements PhotoStore {
  final _files = <String, Uint8List>{};

  @override
  Future<Uint8List?> read(String sha256) async => _files[sha256];

  @override
  Future<void> write(String sha256, Uint8List bytes) async => _files[sha256] = bytes;
}

/// A photo ready to be stored with an alert.
class PreparedPhoto {
  const PreparedPhoto({
    required this.bytes,
    required this.sha256,
    required this.width,
    required this.height,
  });

  final Uint8List bytes;
  final String sha256;
  final int width;
  final int height;
}

/// Thrown for pictures that are not JPEG, e.g. a PNG screenshot.
class PhotoNotJpeg implements Exception {
  const PhotoNotJpeg();
}

bool isJpeg(Uint8List bytes) =>
    bytes.length > 3 && bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF;

String sha256Of(Uint8List bytes) => sha256.convert(bytes).toString();

/// Checks the format and reads the size; the camera already scaled it down.
Future<PreparedPhoto> preparePhoto(Uint8List bytes) async {
  if (!isJpeg(bytes)) throw const PhotoNotJpeg();
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  final descriptor = await ui.ImageDescriptor.encoded(buffer);
  final photo = PreparedPhoto(
    bytes: bytes,
    sha256: sha256Of(bytes),
    width: descriptor.width,
    height: descriptor.height,
  );
  descriptor.dispose();
  buffer.dispose();
  return photo;
}

/// Which description a photo belongs to; each has its own upload path.
enum PhotoKind {
  alert('alert-photos'),
  machineEvent('machine-event-photos');

  const PhotoKind(this.path);

  final String path;

  String contentUrl(String photoId) => '/api/v1/$path/$photoId/content';
}
