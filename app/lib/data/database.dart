import 'package:drift/drift.dart';

part 'database.g.dart';

/// Sync state of a local row. Technical field, may change (CLAUDE.md rule 2).
enum RowSyncState { pending, synced, rejected }

/// Phase 0 test table, mirrors `sync_probes` on the server.
class SyncProbes extends Table {
  TextColumn get id => text()();
  TextColumn get note => text()();
  DateTimeColumn get recordedAt => dateTime()();
  DateTimeColumn get createdAt => dateTime()();
  TextColumn get createdBy => text()();
  TextColumn get deviceId => text().nullable()();
  TextColumn get correctsId => text().nullable()();
  BoolColumn get isReversal => boolean().withDefault(const Constant(false))();
  IntColumn get serverSeq => integer().nullable()();
  TextColumn get syncState => textEnum<RowSyncState>()();
  TextColumn get rejectReason => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Master data from the server, read-only on the client (rule 4).
class LocalUsers extends Table {
  TextColumn get id => text()();
  TextColumn get displayName => text()();
  TextColumn get role => text()();
  TextColumn get language => text()();
  BoolColumn get active => boolean()();
  IntColumn get version => integer()();
  IntColumn get serverSeq => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

enum OutboxStatus { pending, rejected }

/// Local writes waiting for push (docs/SPEC.md §5).
class Outbox extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get targetTable => text()();
  TextColumn get rowId => text()();
  TextColumn get payload => text()();
  DateTimeColumn get createdAt => dateTime()();
  TextColumn get status => textEnum<OutboxStatus>()();
  TextColumn get reason => text().nullable()();
  IntColumn get attempts => integer().withDefault(const Constant(0))();
}

class SyncKeyValues extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

@DriftDatabase(tables: [SyncProbes, LocalUsers, Outbox, SyncKeyValues])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// Increase on every schema change and add a migration step (CLAUDE.md).
  @override
  int get schemaVersion => 1;

  static const pullCursorKey = 'pull_cursor';

  Future<int> pullCursor() async {
    final row = await (select(
      syncKeyValues,
    )..where((t) => t.key.equals(pullCursorKey))).getSingleOrNull();
    return row == null ? 0 : int.parse(row.value);
  }

  Future<void> setPullCursor(int cursor) => into(syncKeyValues)
      .insertOnConflictUpdate(SyncKeyValuesCompanion.insert(key: pullCursorKey, value: '$cursor'));

  Stream<int> watchPendingCount() {
    final count = outbox.id.count();
    final query = selectOnly(outbox)
      ..addColumns([count])
      ..where(outbox.status.equalsValue(OutboxStatus.pending));
    return query.map((row) => row.read(count) ?? 0).watchSingle();
  }

  Future<int> pendingCount() => watchPendingCount().first;
}
