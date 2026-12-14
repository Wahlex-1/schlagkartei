import 'database.dart';

// The web client is online-only and has no local database (ADR-013).

Future<AppDatabase> openAppDatabase(String profileId) =>
    throw UnsupportedError('No local database on the web');

Future<void> deleteFarmData(String profileId) async {}

Future<void> deleteAppData() async {}
