import 'dart:io';

import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

import '../auth/farm_profiles.dart';
import 'database.dart';

const _dbName = 'schlagkartei';

/// Everything the app stores on the device lives below this directory: the farm
/// of an installation from before ADR-103 and the files of all farms (map style,
/// tiles). Later farms have their own folder below [_farmsDirectory].
Future<Directory> appDataDirectory() async {
  final support = await getApplicationSupportDirectory();
  return Directory('${support.path}/data');
}

Future<Directory> _farmsDirectory() async {
  final support = await getApplicationSupportDirectory();
  return Directory('${support.path}/farms');
}

/// Database and photos of one farm (ADR-103).
Future<Directory> farmDataDirectory(String profileId) async => profileId == legacyId
    ? appDataDirectory()
    : Directory('${(await _farmsDirectory()).path}/$profileId');

Future<AppDatabase> openAppDatabase(String profileId) async {
  final dir = await farmDataDirectory(profileId);
  await dir.create(recursive: true);
  return AppDatabase(
    driftDatabase(
      name: _dbName,
      native: DriftNativeOptions(databaseDirectory: () async => dir),
    ),
  );
}

/// Deletes the database and photos of one farm; the database must be closed
/// first. The farm of an old installation shares its folder with the map files,
/// which stay for the other farms.
Future<void> deleteFarmData(String profileId) async {
  final dir = await farmDataDirectory(profileId);
  if (!await dir.exists()) return;
  if (profileId != legacyId) {
    await dir.delete(recursive: true);
    return;
  }
  await for (final entry in dir.list()) {
    final name = entry.uri.pathSegments.where((s) => s.isNotEmpty).last;
    if (name.startsWith(_dbName) || name == 'photos') await entry.delete(recursive: true);
  }
}

/// Deletes the database, photos and all other local files of every farm
/// (docs/SPEC.md §6). All databases must be closed first.
Future<void> deleteAppData() async {
  for (final dir in [await appDataDirectory(), await _farmsDirectory()]) {
    if (await dir.exists()) await dir.delete(recursive: true);
  }
}
