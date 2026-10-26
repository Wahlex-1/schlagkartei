import 'dart:io';

import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

import 'database.dart';

const _dbName = 'schlagkartei';

/// Everything the app stores on the device lives below this directory, so a
/// wipe on logout or revocation only has to delete one folder (docs/SPEC.md §6).
Future<Directory> appDataDirectory() async {
  final support = await getApplicationSupportDirectory();
  return Directory('${support.path}/data');
}

Future<AppDatabase> openAppDatabase() async {
  final dir = await appDataDirectory();
  await dir.create(recursive: true);
  return AppDatabase(
    driftDatabase(
      name: _dbName,
      native: DriftNativeOptions(databaseDirectory: () async => dir),
    ),
  );
}

/// Deletes the database, photos and all other local files. The database must
/// be closed first.
Future<void> deleteAppData() async {
  final dir = await appDataDirectory();
  if (await dir.exists()) await dir.delete(recursive: true);
}
