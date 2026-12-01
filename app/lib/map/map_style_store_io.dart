import 'dart:io';

import '../data/database_files.dart';

// Inside the app data directory, so it goes with everything else on logout
// (docs/SPEC.md §6).
Future<File> _file() async => File('${(await appDataDirectory()).path}/map_style');

/// The stored name of the last chosen map background, or null.
Future<String?> readMapStyle() async {
  try {
    final file = await _file();
    return await file.exists() ? (await file.readAsString()).trim() : null;
  } on FileSystemException {
    return null;
  }
}

Future<void> writeMapStyle(String name) async {
  try {
    final file = await _file();
    await file.parent.create(recursive: true);
    await file.writeAsString(name);
  } on FileSystemException {
    // Only a convenience; the map works without it.
  }
}

/// Other small map settings, one file each next to the background.
Future<String?> readMapSetting(String key) async {
  try {
    final file = File('${(await appDataDirectory()).path}/map_$key');
    return await file.exists() ? (await file.readAsString()).trim() : null;
  } on FileSystemException {
    return null;
  }
}

Future<void> writeMapSetting(String key, String value) async {
  try {
    final file = File('${(await appDataDirectory()).path}/map_$key');
    await file.parent.create(recursive: true);
    await file.writeAsString(value);
  } on FileSystemException {
    // Only a convenience; the map works without it.
  }
}
