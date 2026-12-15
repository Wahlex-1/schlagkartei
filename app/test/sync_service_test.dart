import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/api/api_exception.dart';
import 'package:schlagkartei/data/database.dart';
import 'package:schlagkartei/data/probe_repository.dart';
import 'package:schlagkartei/sync/sync_api.dart';
import 'package:schlagkartei/sync/sync_service.dart';

/// In-memory stand-in for the server: idempotent push, paged pull.
class FakeServer implements SyncApi {
  final rows = <String, Map<String, Object?>>{};
  final seqs = <String, int>{};
  var seq = 0;
  var online = true;
  var pushCalls = 0;
  var pushFails = false;
  Set<String> rejectIds = {};
  int pageSize = 500;

  @override
  Future<List<PushResult>> push(List<PushItem> items) async {
    if (!online) throw const NetworkException('offline');
    pushCalls++;
    if (pushFails) throw const ApiException(500, 'http_500');
    final results = <PushResult>[];
    for (final item in items) {
      if (rejectIds.contains(item.id)) {
        results.add(
          PushResult(id: item.id, status: PushStatus.rejected, reason: 'invalid_payload:note'),
        );
      } else if (rows.containsKey(item.id)) {
        results.add(PushResult(id: item.id, status: PushStatus.duplicate));
      } else {
        rows[item.id] = item.payload;
        seqs[item.id] = ++seq;
        results.add(PushResult(id: item.id, status: PushStatus.accepted));
      }
    }
    return results;
  }

  void addFromOtherDevice(String id, String note) {
    rows[id] = {'note': note, 'recorded_at': '2026-10-26T08:00:00.000Z', 'is_reversal': false};
    seqs[id] = ++seq;
  }

  @override
  Future<PullPage> pull(int cursor) async {
    if (!online) throw const NetworkException('offline');
    final ids = seqs.keys.where((id) => seqs[id]! > cursor).toList()
      ..sort((a, b) => seqs[a]!.compareTo(seqs[b]!));
    final page = ids.take(pageSize).toList();
    return PullPage(
      changes: [
        for (final id in page)
          PulledChange(
            table: 'sync_probes',
            id: id,
            serverSeq: seqs[id]!,
            data: {
              ...rows[id]!,
              'created_at': rows[id]!['recorded_at'],
              'created_by': 'user-1',
              'device_id': 'device-1',
              'corrects_id': null,
            },
          ),
      ],
      cursor: page.isEmpty ? cursor : seqs[page.last]!,
      hasMore: ids.length > page.length,
    );
  }
}

void main() {
  late AppDatabase db;
  late FakeServer server;
  late SyncService sync;
  late LocalProbeRepository repo;
  var syncRequests = 0;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    server = FakeServer();
    sync = SyncService(db: db, api: server);
    syncRequests = 0;
    repo = LocalProbeRepository(
      db: db,
      userId: 'user-1',
      deviceId: 'device-1',
      onWritten: () => syncRequests++,
    );
  });

  tearDown(() async {
    await sync.dispose();
    await db.close();
  });

  Future<List<SyncProbe>> probes() => db.select(db.syncProbes).get();
  Future<List<OutboxData>> outbox() => db.select(db.outbox).get();

  test('create writes record and outbox locally without network', () async {
    server.online = false;

    await repo.create('offline angelegt');

    final rows = await probes();
    expect(rows.single.note, 'offline angelegt');
    expect(rows.single.syncState, RowSyncState.pending);
    expect((await outbox()).single.rowId, rows.single.id);
    expect(syncRequests, 1);
  });

  test('offline sync keeps the outbox, reconnect pushes it', () async {
    server.online = false;
    await repo.create('A');

    final offline = await sync.run();
    expect(offline.outcome, SyncOutcome.offline);
    expect(await outbox(), hasLength(1));

    server.online = true;
    final online = await sync.run();

    expect(online.outcome, SyncOutcome.done);
    expect(await outbox(), isEmpty);
    expect((await probes()).single.syncState, RowSyncState.synced);
    expect(server.rows, hasLength(1));
  });

  test('repeated upload after lost response does not duplicate', () async {
    await repo.create('A');
    final id = (await probes()).single.id;
    // The server stored it, but the app never got the answer.
    server.rows[id] = {'note': 'A'};
    server.seqs[id] = ++server.seq;

    await sync.run();

    expect(await outbox(), isEmpty);
    expect(server.rows, hasLength(1));
    expect((await probes()).single.syncState, RowSyncState.synced);
  });

  test('rejected entries stay visible with reason and are not retried', () async {
    await repo.create('bad');
    final id = (await probes()).single.id;
    server.rejectIds = {id};

    await sync.run();
    await sync.run();

    final entry = (await outbox()).single;
    expect(entry.status, OutboxStatus.rejected);
    expect(entry.reason, 'invalid_payload:note');
    expect(entry.attempts, 1);
    final probe = (await probes()).single;
    expect(probe.syncState, RowSyncState.rejected);
    expect(probe.rejectReason, 'invalid_payload:note');
    expect(await db.pendingCount(), 0);
  });

  test('pull pages through changes and stores the cursor', () async {
    server.pageSize = 2;
    for (var i = 0; i < 5; i++) {
      server.addFromOtherDevice('other-$i', 'Eintrag $i');
    }

    await sync.run();

    expect(await probes(), hasLength(5));
    expect(await db.pullCursor(), 5);

    server.addFromOtherDevice('other-5', 'neu');
    await sync.run();
    expect(await probes(), hasLength(6));
    expect(await db.pullCursor(), 6);
  });

  test('a push the server refuses still pulls, and the outbox is kept', () async {
    await repo.create('A');
    server.pushFails = true;
    server.addFromOtherDevice('other-1', 'neue Aufgabe');

    final report = await sync.run();

    expect(report.outcome, SyncOutcome.failed);
    expect((await probes()).map((p) => p.note), contains('neue Aufgabe'));
    expect(await outbox(), hasLength(1));

    server.pushFails = false;
    expect((await sync.run()).outcome, SyncOutcome.done);
    expect(await outbox(), isEmpty);
  });

  test('concurrent runs share one sync', () async {
    await repo.create('A');

    final results = await Future.wait([sync.run(), sync.run(), sync.run()]);

    expect(results.map((r) => r.outcome), everyElement(SyncOutcome.done));
    expect(server.pushCalls, 1);
  });

  test('outbox is pushed in batches in creation order', () async {
    sync = SyncService(db: db, api: server, batchSize: 2);
    for (var i = 0; i < 5; i++) {
      await repo.create('E$i');
    }

    await sync.run();

    expect(server.pushCalls, 3);
    expect(await outbox(), isEmpty);
    final order = (server.seqs.entries.toList()..sort((a, b) => a.value.compareTo(b.value))).map(
      (e) => server.rows[e.key]!['note'],
    );
    expect(order, ['E0', 'E1', 'E2', 'E3', 'E4']);
  });

  test('payload contains recorded_at in UTC', () async {
    await repo.create('A');

    final payload = (await outbox()).single.payload;

    expect(payload, contains('"recorded_at":"'));
    expect(payload, contains('Z"'));
    expect(
      await (db.select(db.syncProbes)..where((p) => p.note.equals('A'))).getSingle(),
      isA<SyncProbe>(),
    );
  });
}
