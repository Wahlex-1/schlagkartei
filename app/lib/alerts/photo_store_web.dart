import 'photo_store.dart';

/// The web client keeps fetched photos in memory only (ADR-013).
Future<PhotoStore> openPhotoStore(String profileId) async => MemoryPhotoStore();
