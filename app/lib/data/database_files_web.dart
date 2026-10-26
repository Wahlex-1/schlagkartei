import 'database.dart';

// The web client is online-only and has no local database (ADR-013).

Future<AppDatabase> openAppDatabase() => throw UnsupportedError('No local database on the web');

Future<void> deleteAppData() async {}
