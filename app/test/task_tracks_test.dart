import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/api/api_exception.dart';
import 'package:schlagkartei/data/database.dart';
import 'package:schlagkartei/ui/work/task_track_layers.dart';
import 'package:schlagkartei/work/gps_assignment.dart';
import 'package:schlagkartei/work/gps_live.dart';
import 'package:schlagkartei/work/live_work.dart';
import 'package:schlagkartei/work/task_tracks.dart';
import 'package:schlagkartei/work/work_master.dart';

final _t0 = DateTime.utc(2026, 6, 1, 6);

TrackPoint _p(int s) => TrackPoint(
  ts: _t0.add(Duration(seconds: s)),
  lat: 49.15 + s / 1e5,
  lon: 8.05,
  accuracyM: 4,
);

Map<String, dynamic> _line(String key, int offset, List<List<double>> points, {int? total}) => {
  'key': key,
  'user_id': 'u1',
  'name': 'Max',
  'work_type_id': 'w',
  'machine_kind': 'tractor',
  'implement_kind': 'sprayer',
  'live': true,
  'paused': false,
  'started_at': '2026-06-01T06:00:00Z',
  'offset': offset,
  'total': total ?? offset + points.length,
  'last_ts': '2026-06-01T06:00:10Z',
  'points': points,
};

class _FakeApi implements TaskTracksApi {
  final puts = <(String, String, Map<String, Object?>)>[];
  final deletes = <(String, String)>[];
  Object? fail;

  @override
  Future<Map<String, dynamic>> lines(String taskId, Map<String, int> have) async => {
    'closed': false,
    'lines': <Object>[],
  };

  @override
  Future<int> putLive(String taskId, String liveId, Map<String, Object?> body) async {
    if (fail case final e?) throw e;
    puts.add((taskId, liveId, body));
    return 0;
  }

  @override
  Future<void> deleteLive(String taskId, String liveId) async {
    if (fail case final e?) throw e;
    deletes.add((taskId, liveId));
  }
}

void main() {
  group('mergeTaskTracks', () {
    test('keeps the points the device has and adds the new ones', () {
      final first = mergeTaskTracks(const [], {
        'closed': false,
        'lines': [
          _line('l:a', 0, [
            [49.1, 8.0],
            [49.2, 8.0],
          ]),
        ],
      });
      expect(first.single.points, [(49.1, 8.0), (49.2, 8.0)]);
      expect(first.single.machineKind, MachineKind.tractor);
      expect(first.single.implementKind, MachineKind.sprayer);

      final next = mergeTaskTracks(first, {
        'closed': false,
        'lines': [
          _line('l:a', 2, [
            [49.3, 8.0],
          ]),
          _line('s:b', 0, [
            [48.0, 7.0],
          ]),
        ],
      });
      expect(next.first.points, [(49.1, 8.0), (49.2, 8.0), (49.3, 8.0)]);
      expect(next.last.key, 's:b');

      // A line missing in the answer is gone; a closed task shows nothing.
      expect(mergeTaskTracks(next, {'closed': false, 'lines': <Object>[]}), isEmpty);
      expect(mergeTaskTracks(next, {'closed': true, 'lines': <Object>[]}), isEmpty);
    });

    test('round-trips through the device copy', () {
      final [line] = mergeTaskTracks(const [], {
        'closed': false,
        'lines': [
          _line('l:a', 0, [
            [49.1, 8.0],
          ]),
        ],
      });
      final copy = TaskTrackLine.fromJson(line.toJson());
      expect(copy.points, line.points);
      expect(copy.name, 'Max');
      expect(copy.isLiveWork('a'), isTrue);
    });
  });

  test('splitAtPauses cuts the own line at each break', () {
    final points = [_p(0), _p(5), _p(100), _p(105), _p(300)];
    final parts = splitAtPauses(points, [
      (_t0.add(const Duration(seconds: 10)), _t0.add(const Duration(seconds: 90))),
      (_t0.add(const Duration(seconds: 110)), _t0.add(const Duration(seconds: 290))),
    ]);
    expect([for (final p in parts) p.length], [2, 2, 1]);
  });

  test('icons follow the machine, a sprayer wins over the tractor', () {
    expect(trackIcon(null, null), isNot(trackIcon(MachineKind.tractor, null)));
    expect(
      trackIcon(MachineKind.tractor, MachineKind.sprayer),
      trackIcon(MachineKind.sprayer, null),
    );
    expect(trackColor('me', 'me'), isNot(trackColor('other', 'me')));
    expect(trackColor('other', 'me'), trackColor('other', 'someone'));
  });

  group('LiveTrackSharer', () {
    late AppDatabase db;
    late LiveWorkStore store;
    late TrackStore tracks;
    late _FakeApi api;
    late LiveTrackSharer sharer;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      store = LiveWorkStore(db);
      tracks = TrackStore(db);
      api = _FakeApi();
      sharer = LiveTrackSharer(
        liveWork: store,
        tracks: tracks,
        api: api,
        interval: const Duration(hours: 1),
      );
    });
    tearDown(() async {
      await sharer.dispose();
      await db.close();
    });

    LiveWork start({String? taskId = 'task', bool gps = true}) => LiveWork.start(
      crewUserIds: const ['u'],
      workTypeId: 'w',
      now: _t0,
      gps: gps,
      taskId: taskId,
      machineId: 'm',
    );

    Future<void> settle() async {
      await pumpEventQueue();
      await sharer.tick();
    }

    test('sends only new points of GPS work for a task, and waits offline', () async {
      final work = start();
      await store.save(work);
      sharer.start();
      await tracks.add(work.sessionId, _p(0));
      await tracks.add(work.sessionId, _p(5));
      await settle();
      final (task, id, body) = api.puts.last;
      expect((task, id), ('task', work.sessionId));
      expect(body['points'], hasLength(2));
      expect(body['machine_id'], 'm');

      // Nothing new: nothing sent within the heartbeat.
      final count = api.puts.length;
      await sharer.tick();
      expect(api.puts, hasLength(count));

      // Offline: the point goes with the next round.
      api.fail = Exception('offline');
      await tracks.add(work.sessionId, _p(10));
      await sharer.tick();
      api.fail = null;
      await sharer.tick();
      expect(api.puts.last.$3['points'], hasLength(1));

      // Paused: sent although there are no new points.
      await store.save(work.pause(_t0.add(const Duration(seconds: 20))));
      await settle();
      expect(api.puts.last.$3['paused'], isTrue);
    });

    test('does not share work without task or without GPS', () async {
      for (final work in [start(taskId: null), start(gps: false)]) {
        await store.save(work);
        sharer.start();
        await tracks.add(work.sessionId, _p(0));
        await settle();
      }
      expect(api.puts, isEmpty);
    });

    test('ends and discards are kept until the server has them', () async {
      final work = start();
      await tracks.add(work.sessionId, _p(0));
      api.fail = Exception('offline');
      await sharer.finished(work);
      await pumpEventQueue();
      await sharer.tick();
      expect(await db.keyValue(LiveTrackSharer.pendingKey), isNotNull);

      api.fail = null;
      await pumpEventQueue();
      await sharer.tick();
      expect(api.puts.single.$3['ended'], isTrue);
      expect(api.puts.single.$3['points'], hasLength(1));
      expect(await db.keyValue(LiveTrackSharer.pendingKey), isNull);

      await sharer.discarded(start());
      await pumpEventQueue();
      await sharer.tick();
      expect(api.deletes, hasLength(1));
    });

    test('stops for a closed task', () async {
      final work = start();
      await store.save(work);
      sharer.start();
      api.fail = const ApiException(409, 'task_closed');
      await tracks.add(work.sessionId, _p(0));
      await settle();
      api.fail = null;
      await tracks.add(work.sessionId, _p(5));
      await settle();
      expect(api.puts, isEmpty);
    });
  });
}
