import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/data/database.dart';
import 'package:schlagkartei/sync/sync_api.dart';
import 'package:schlagkartei/sync/sync_service.dart';
import 'package:schlagkartei/work/work_session.dart';
import 'package:schlagkartei/work/work_session_repository.dart';

class _Server implements SyncApi {
  final pushed = <PushItem>[];
  var changes = <PulledChange>[];

  @override
  Future<List<PushResult>> push(List<PushItem> items) async {
    pushed.addAll(items);
    return [for (final i in items) PushResult(id: i.id, status: PushStatus.accepted)];
  }

  @override
  Future<PullPage> pull(int cursor) async => cursor > 0
      ? PullPage(changes: const [], cursor: cursor, hasMore: false)
      : PullPage(changes: changes, cursor: changes.length, hasMore: false);
}

DateTime _at(int hour, [int minute = 0]) => DateTime.utc(2026, 5, 4, hour, minute);

WorkSegment _segment(
  String? plot,
  int from,
  int to, {
  AreaMode mode = AreaMode.full,
  num? amount,
}) => WorkSegment(
  plotId: plot,
  plotAreaM2: plot == null ? null : 4000,
  plotRowCount: plot == null ? null : 20,
  startedAt: _at(from),
  endedAt: _at(to),
  areaMode: mode,
  rows: mode == AreaMode.rows ? amount?.toInt() : null,
  sharePct: mode == AreaMode.share ? amount?.toDouble() : null,
);

const _bookings = WorkBookings(userId: 'leader');

/// Records in id order; ids made in the same millisecond have no fixed order.
Map<String, Object?> _sorted(Map<String, Object?> payload) => {
  ...payload,
  'records': [...payload['records']! as List<Map<String, Object?>>]
    ..sort((a, b) => (a['id']! as String).compareTo(b['id']! as String)),
};

void main() {
  group('entry for a crew', () {
    test('gives every person a record per plot with the same times', () {
      final s = _bookings.create(
        crewUserIds: ['leader', 'anna', 'leader', 'bogdan'],
        workTypeId: 'pruning',
        segments: [
          _segment('p2', 9, 12),
          _segment('p1', 5, 8, mode: AreaMode.rows, amount: 5),
        ],
      );

      expect(s.crewUserIds, ['leader', 'anna', 'bogdan']);
      expect(s.records, hasLength(6));
      expect((s.startedAt, s.endedAt), (_at(5), _at(12)));
      expect(s.fieldTime, const Duration(hours: 6));
      expect(s.crewTime, const Duration(hours: 18));
      for (final user in s.crewUserIds) {
        final own = [
          for (final r in s.records)
            if (r.userId == user) r,
        ];
        expect([for (final r in own) r.plotId], ['p1', 'p2']);
        expect(own.first.workedRows, 5);
        expect(own.first.workedAreaM2, 1000);
        expect(own.last.workedAreaM2, 4000);
      }
      expect(s.workedAreaM2, 5000);
      final payload = s.toPayload();
      expect(payload['source'], 'manual');
      expect((payload['records']! as List).first, containsPair('worked_share_pct', null));
      expect(s.syncState, RowSyncState.pending);
    });

    test('works without plot for work without area', () {
      final s = _bookings.create(
        crewUserIds: ['leader'],
        workTypeId: 'workshop',
        segments: [_segment(null, 6, 7)],
      );

      expect(s.records.single.plotId, isNull);
      expect(s.records.single.workedAreaM2, isNull);
    });

    test('takes a share of the plot area', () {
      final s = _bookings.create(
        crewUserIds: ['leader'],
        workTypeId: 'mulching',
        segments: [_segment('p1', 6, 7, mode: AreaMode.share, amount: 33.333)],
      );

      expect(s.records.single.workedSharePct, 33.33);
      expect(s.records.single.workedAreaM2, 1333.3);
    });
  });

  test('a plot started twice counts its area once', () {
    final s = _bookings.create(
      crewUserIds: ['leader', 'anna'],
      workTypeId: 'mulching',
      segments: [
        _segment('p1', 6, 7),
        _segment('p2', 7, 8, mode: AreaMode.rows, amount: 5),
        _segment('p1', 8, 9),
        _segment('p2', 9, 10, mode: AreaMode.rows, amount: 5),
        _segment('p3', 10, 11, mode: AreaMode.rows, amount: 15),
        _segment('p3', 11, 12),
      ],
    );

    // p1 once in full, p2 two halves, p3 at most the whole plot.
    expect(s.workedAreaM2, 4000 + 2000 + 4000);
    expect(
      totalWorkedArea([
        for (final x in s.segments) (plotId: x.plotId, m2: x.workedAreaM2, plotM2: 4000.0),
      ]),
      10000,
    );
  });

  group('checkSegments', () {
    test('accepts consecutive times', () {
      expect(
        checkSegments([_segment('p1', 5, 8), _segment('p2', 8, 9)], countsArea: true),
        isEmpty,
      );
    });

    test('needs the end after the start, no overlap and a plot where area counts', () {
      final problems = checkSegments([
        _segment('p1', 8, 8),
        _segment('p2', 6, 9),
        _segment(null, 10, 11),
      ], countsArea: true);

      expect(problems.whereType<EndNotAfterStart>().map((p) => p.index), [0]);
      expect(problems.whereType<SegmentOverlap>().map((p) => p.index), [0]);
      expect(problems.whereType<PlotMissing>().map((p) => p.index), [2]);
      expect(checkSegments([_segment(null, 10, 11)], countsArea: false), isEmpty);
    });

    test('checks rows against the row count and the share against 100 %', () {
      final problems = checkSegments([
        _segment('p1', 5, 6, mode: AreaMode.rows, amount: 21),
        _segment('p2', 6, 7, mode: AreaMode.share, amount: 120),
        _segment('p3', 7, 8, mode: AreaMode.rows),
      ], countsArea: true);

      expect(problems.whereType<RowsInvalid>().map((p) => p.index), [0, 2]);
      expect(problems.whereType<ShareInvalid>().map((p) => p.index), [1]);
    });
  });

  group('reversal', () {
    final original = _bookings.create(
      crewUserIds: ['leader', 'anna'],
      workTypeId: 'pruning',
      segments: [_segment('p1', 5, 8)],
    );

    test('mirrors the entry with new record ids', () {
      final reversal = const WorkBookings(userId: 'admin').reversal(original);

      expect(reversal.isReversal, isTrue);
      expect(reversal.correctsId, original.id);
      expect(reversal.createdBy, 'admin');
      expect(reversal.records, hasLength(2));
      expect(
        reversal.records.map((r) => r.id).toSet().intersection({
          for (final r in original.records) r.id,
        }),
        isEmpty,
      );
      expect(reversedSessions([original, reversal]), {original.id});
    });

    test('changed and deleted entries leave the list; deleted ones can come back', () {
      final kept = _bookings.create(
        crewUserIds: ['leader'],
        workTypeId: 'pruning',
        segments: [_segment('p2', 9, 10)],
      );
      final changed = _bookings.create(
        correctsId: original.id,
        crewUserIds: ['leader', 'anna'],
        workTypeId: 'pruning',
        segments: [_segment('p1', 5, 9)],
      );
      final all = [kept, original, _bookings.reversal(original), changed];
      expect(visibleSessions(all), [kept, changed]);
      expect(deletedSessions(all), isEmpty);
      expect(replacementOf(original, all), changed);
      expect(sameWork(original, changed), isFalse);

      // Deleting the changed one: it is deleted, the first version is not.
      final deletedAll = [...all, _bookings.reversal(changed)];
      expect(visibleSessions(deletedAll), [kept]);
      expect(deletedSessions(deletedAll), [changed]);

      final restored = _bookings.restore(changed);
      final restoredAll = [...deletedAll, restored];
      expect(restored.isReversal, isFalse);
      expect(restored.correctsId, changed.id);
      expect(sameWork(changed, restored), isTrue);
      expect(visibleSessions(restoredAll), [kept, restored]);
      expect(deletedSessions(restoredAll), isEmpty);
    });

    test('work started without a task is booked to one created later (ADR-106)', () {
      expect(original.taskId, isNull);
      const admin = WorkBookings(userId: 'admin');
      final booked = admin.withTask(original, 'task-1');
      final all = [original, admin.reversal(original), booked];
      expect(booked.taskId, 'task-1');
      expect(booked.isReversal, isFalse);
      expect(booked.correctsId, original.id);
      expect(booked.source, original.source);
      expect(booked.createdBy, 'admin');
      expect(sameWork(original, booked), isTrue);
      expect([for (final r in booked.records) r.id], isNot(contains(original.records.first.id)));
      expect(visibleSessions(all), [booked]);
      expect(deletedSessions(all), isEmpty);
      expect(replacementOf(original, all), booked);
    });

    test('only by the recording person or admin, and only once', () {
      final reversal = _bookings.reversal(original);
      bool can(String user, {bool admin = false, Set<String> reversed = const {}}) =>
          canReverseSession(original, userId: user, isAdmin: admin, reversed: reversed);

      expect(can('leader'), isTrue);
      expect(can('anna'), isFalse);
      expect(can('boss', admin: true), isTrue);
      expect(can('leader', reversed: {original.id}), isFalse);
      expect(
        canReverseSession(reversal, userId: 'leader', isAdmin: true, reversed: const {}),
        isFalse,
      );
    });
  });

  group('local repository', () {
    late AppDatabase db;
    late _Server server;
    late SyncService sync;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      server = _Server();
      sync = SyncService(db: db, api: server);
    });

    tearDown(() async {
      await sync.dispose();
      await db.close();
    });

    LocalWorkSessionRepository repo(String userId) =>
        LocalWorkSessionRepository(db: db, userId: userId, deviceId: 'd1', onWritten: () {});

    PulledChange user(String id, String role, {bool lead = false, int seq = 1}) => PulledChange(
      table: 'users',
      id: id,
      serverSeq: seq,
      data: {
        'display_name': id,
        'role': role,
        'language': 'de',
        'can_lead_crew': lead,
        'active': true,
        'version': 1,
      },
    );

    test('stores the entry offline and pushes it in one piece', () async {
      final s = _bookings.create(
        crewUserIds: ['leader', 'anna'],
        workTypeId: 'pruning',
        segments: [_segment('p1', 5, 8), _segment('p2', 8, 10)],
      );

      await repo('leader').record(s);
      final [stored] = await repo('leader').watchAll().first;
      expect(stored.records, hasLength(4));
      expect(stored.syncState, RowSyncState.pending);
      expect(_sorted(stored.toPayload()), _sorted(s.toPayload()));

      await sync.run();
      expect(server.pushed.single.table, 'work_sessions');
      expect(jsonEncode(server.pushed.single.payload), jsonEncode(s.toPayload()));
      expect((await repo('leader').watchAll().first).single.syncState, RowSyncState.synced);
    });

    test('helpers without a name go along and count in the hours', () async {
      final s = _bookings.create(
        crewUserIds: ['leader'],
        helpers: 2,
        workTypeId: 'pruning',
        segments: [_segment('p1', 5, 8)],
      );
      // Only the named person has records; the helpers count in the crew time.
      expect(s.records, hasLength(1));
      expect((s.people, s.crewTime), (3, const Duration(hours: 9)));
      expect(_bookings.reversal(s).helpers, 2);

      await repo('leader').record(s);
      expect((await repo('leader').watchAll().first).single.helpers, 2);
      await sync.run();
      expect(server.pushed.single.payload['helpers'], 2);
    });

    test('a seasonal worker picks a crew only with the permission', () async {
      server.changes = [user('anna', 'seasonal'), user('leader', 'staff', seq: 2)];
      await sync.run();
      expect([for (final c in await repo('anna').crewCandidates()) c.id], ['anna']);
      expect([for (final c in await repo('leader').crewCandidates()) c.id], ['anna', 'leader']);

      server.changes = [user('anna', 'seasonal', lead: true, seq: 3)];
      await db.setPullCursor(0);
      await sync.run();
      expect([for (final c in await repo('anna').crewCandidates()) c.id], ['anna', 'leader']);
    });

    test('pulled entries and records from the server', () async {
      server.changes = [
        PulledChange(
          table: 'work_sessions',
          id: 's1',
          serverSeq: 1,
          data: {
            'crew_user_ids': ['anna', 'leader'],
            'work_type_id': 'pruning',
            'machine_id': null,
            'implement_id': null,
            'started_at': '2026-05-04T05:00:00+00:00',
            'ended_at': '2026-05-04T08:00:00+00:00',
            'source': 'manual',
            'note': null,
            'created_at': '2026-05-04T08:05:00+00:00',
            'created_by': 'leader',
            'device_id': null,
            'corrects_id': null,
            'is_reversal': false,
            'helpers': 1,
          },
        ),
        const PulledChange(
          table: 'work_records',
          id: 'r1',
          serverSeq: 2,
          data: {
            'session_id': 's1',
            'user_id': 'anna',
            'plot_id': 'p1',
            'started_at': '2026-05-04T05:00:00+00:00',
            'ended_at': '2026-05-04T08:00:00+00:00',
            'worked_area_m2': '4000.0',
            'worked_rows': null,
            'worked_share_pct': null,
          },
        ),
      ];

      await sync.run();

      final [s] = await repo('anna').watchAll().first;
      expect(s.crewUserIds, ['anna', 'leader']);
      expect(s.crewTime, const Duration(hours: 9));
      expect(s.helpers, 1);
      expect(s.segments.single.workedAreaM2, 4000);
      expect(s.syncState, RowSyncState.synced);
    });
  });

  group('booked twice', () {
    WorkSessionInfo entry(List<String> crew, List<WorkSegment> segments) =>
        _bookings.create(crewUserIds: crew, workTypeId: 'pruning', segments: segments);

    test('names crew members with other work at the same time', () {
      final earlier = entry(['anna', 'bogdan'], [_segment('p1', 7, 9), _segment('p2', 14, 16)]);
      final other = entry(['carl'], [_segment('p1', 8, 10)]);
      final next = entry(['anna', 'carl', 'leader'], [_segment('p3', 8, 9)]);

      expect(crewAlreadyBooked(next, [earlier, other, next]), {'anna', 'carl'});
    });

    test('gaps between plots and touching times are no conflict', () {
      final earlier = entry(['anna'], [_segment('p1', 7, 9), _segment('p2', 14, 16)]);

      expect(crewAlreadyBooked(entry(['anna'], [_segment('p3', 10, 13)]), [earlier]), isEmpty);
      expect(crewAlreadyBooked(entry(['anna'], [_segment('p3', 9, 10)]), [earlier]), isEmpty);
    });

    test('reversed entries do not count', () {
      final earlier = entry(['anna'], [_segment('p1', 7, 9)]);
      final reversal = const WorkBookings(userId: 'admin').reversal(earlier);

      expect(
        crewAlreadyBooked(entry(['anna'], [_segment('p2', 8, 9)]), [earlier, reversal]),
        isEmpty,
      );
    });

    test('the entry being changed does not count, its reversal is booked with it', () {
      final earlier = entry(['anna'], [_segment('p1', 7, 9), _segment('p2', 14, 16)]);
      final changed = _bookings.create(
        crewUserIds: ['anna'],
        workTypeId: 'pruning',
        correctsId: earlier.id,
        segments: [_segment('p1', 7, 9), _segment('p2', 9, 13)],
      );

      expect(changed.correctsId, earlier.id);
      expect(changed.isReversal, isFalse);
      expect(changed.toPayload()['corrects_id'], earlier.id);
      expect(crewAlreadyBooked(changed, [earlier, changed]), isEmpty);
      // Other work at that time still counts.
      final other = entry(['anna'], [_segment('p3', 10, 11)]);
      expect(crewAlreadyBooked(changed, [earlier, other, changed]), {'anna'});
    });
  });

  group('whole plot after a part on an earlier day is the rest (ADR-079)', () {
    final plots = {'p1': 4000.0, 'p2': 4000.0};
    WorkSessionInfo entry(
      List<WorkSegment> segments, {
      String? task = 'pruning-2027',
      DateTime? at,
      String source = 'live',
    }) => _bookings.create(
      crewUserIds: ['leader', 'anna'],
      workTypeId: 'pruning',
      taskId: task,
      source: source,
      segments: [
        for (final x in segments)
          WorkSegment(
            plotId: x.plotId,
            plotAreaM2: x.plotAreaM2,
            plotRowCount: x.plotRowCount,
            startedAt: (at ?? _at(0)).add(x.startedAt.difference(_at(0))),
            endedAt: (at ?? _at(0)).add(x.endedAt.difference(_at(0))),
            areaMode: x.areaMode,
            rows: x.rows,
            sharePct: x.sharePct,
          ),
      ],
    );

    test('counts only what was left of the plot', () {
      final monday = entry([_segment('p1', 6, 9, mode: AreaMode.share, amount: 80)]);
      final today = entry([
        _segment('p1', 6, 7),
        _segment('p2', 7, 10, mode: AreaMode.rows, amount: 10),
      ], at: DateTime.utc(2026, 5, 7));
      final pass = passAreas([today, monday], plots);

      expect(recordsArea(monday.records, pass), 3200);
      // 800 m² left of p1, half of p2.
      expect(recordsArea(today.records, pass), 800 + 2000);
      expect(today.workedAreaM2, 4000 + 2000);
    });

    test('without a task only on the same day', () {
      final monday = entry([_segment('p1', 6, 9, mode: AreaMode.share, amount: 80)], task: null);
      final later = entry([_segment('p1', 6, 7)], task: null, at: DateTime.utc(2026, 5, 7));
      final same = entry([_segment('p1', 10, 11)], task: null);
      final pass = passAreas([monday, later, same], plots);

      expect(recordsArea(later.records, pass), 4000);
      expect(recordsArea(same.records, pass), 800);
    });

    test('a deleted part and a ticked plot do not count', () {
      final part = entry([_segment('p1', 6, 9, mode: AreaMode.share, amount: 80)]);
      final reversal = _bookings.reversal(part);
      final ticked = entry([_segment('p2', 5, 5)], source: checkSource);
      final rest = entry([
        _segment('p1', 10, 11),
        _segment('p2', 11, 12),
      ], at: DateTime.utc(2026, 5, 7));
      final pass = passAreas([part, reversal, ticked, rest], plots);

      expect(recordsArea(rest.records, pass), 8000);
      // Outside the passes: as booked.
      expect(recordsArea(ticked.records, pass), 4000);
      expect(recordsArea(part.records, pass), 3200);
    });

    test('a visit of only part of the crew counts too (ADR-083)', () {
      final crew = entry([_segment('p1', 6, 8, mode: AreaMode.share, amount: 50)]);
      final alone = entry([_segment('p1', 8, 9, mode: AreaMode.share, amount: 25)]);
      // Anna was taken out for the second visit.
      final both = WorkSessionInfo(
        id: 'both',
        crewUserIds: crew.crewUserIds,
        workTypeId: crew.workTypeId,
        taskId: crew.taskId,
        startedAt: crew.startedAt,
        endedAt: alone.endedAt,
        createdBy: 'leader',
        source: 'live',
        records: [
          ...crew.records,
          for (final r in alone.records)
            if (r.userId == 'leader') r,
        ],
      );
      final rest = entry([_segment('p1', 6, 7)], at: DateTime.utc(2026, 5, 7));
      final pass = passAreas([both, rest], plots);

      expect(recordsArea(both.records, pass), 3000);
      expect(recordsArea(rest.records, pass), 1000);
    });
  });

  group('area entered once for several visits of a plot (ADR-082)', () {
    const hour = Duration(hours: 1);

    test('whole stays whole, one visit stays as entered', () {
      expect(splitArea([hour, hour], mode: AreaMode.full), [
        (mode: AreaMode.full, rows: null, sharePct: null),
        (mode: AreaMode.full, rows: null, sharePct: null),
      ]);
      expect(splitArea([hour], mode: AreaMode.rows, rows: 7, rowCount: 20), [
        (mode: AreaMode.rows, rows: 7, sharePct: null),
      ]);
    });

    test('rows by time, each visit at least one', () {
      final split = splitArea(
        [hour * 3, hour, const Duration(minutes: 5)],
        mode: AreaMode.rows,
        rows: 10,
        rowCount: 20,
      );
      expect([for (final v in split) v.rows], [6, 3, 1]);
    });

    test('fewer rows than visits become a share', () {
      final split = splitArea([hour, hour, hour], mode: AreaMode.rows, rows: 2, rowCount: 20);
      expect(split.every((v) => v.mode == AreaMode.share), isTrue);
      expect(split.fold<double>(0, (s, v) => s + v.sharePct!), closeTo(10, 0.001));
    });

    test('a share by time; invalid input unchanged', () {
      final split = splitArea([hour * 3, hour], mode: AreaMode.share, sharePct: 50);
      expect([for (final v in split) v.sharePct], [37.5, 12.5]);
      expect(splitArea([hour, hour], mode: AreaMode.rows, rows: 25, rowCount: 20).first.rows, 25);
    });
  });
}
