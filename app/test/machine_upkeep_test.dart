import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/alerts/photo_store.dart';
import 'package:schlagkartei/alerts/photo_uploader.dart';
import 'package:schlagkartei/data/database.dart';
import 'package:schlagkartei/machines/machine_repository.dart';
import 'package:schlagkartei/machines/machine_upkeep.dart';
import 'package:schlagkartei/sync/sync_api.dart';
import 'package:schlagkartei/sync/sync_service.dart';
import 'package:schlagkartei/work/work_session.dart';

const _anna = MachineBookings(userId: 'anna');
const _boss = MachineBookings(userId: 'boss');

DateTime _day(int d, [int h = 8]) => DateTime.utc(2026, 6, d, h);

/// A crew of two working [hours] on the tractor (and the mulcher) from [start].
WorkSessionInfo _work(String id, DateTime start, double hours, {String? implement}) {
  final end = start.add(Duration(minutes: (hours * 60).round()));
  return WorkSessionInfo(
    id: id,
    crewUserIds: const ['anna', 'carl'],
    workTypeId: 'w',
    machineId: 'tractor',
    implementId: implement,
    startedAt: start,
    endedAt: end,
    createdBy: 'anna',
    records: [
      for (final user in ['anna', 'carl'])
        WorkRecordInfo(id: '$id-$user', userId: user, plotId: 'p', startedAt: start, endedAt: end),
    ],
  );
}

class _Server implements SyncApi {
  final pushed = <PushItem>[];

  @override
  Future<List<PushResult>> push(List<PushItem> items) async {
    pushed.addAll(items);
    return [for (final i in items) PushResult(id: i.id, status: PushStatus.accepted)];
  }

  @override
  Future<PullPage> pull(int cursor) async =>
      PullPage(changes: const [], cursor: cursor, hasMore: false);
}

class _Uploads implements PhotoUploadApi {
  final sent = <(PhotoKind, String)>[];

  @override
  Future<void> upload(PhotoKind kind, String photoId, Uint8List bytes) async =>
      sent.add((kind, photoId));
}

void main() {
  group('hour meter', () {
    test('start value plus work, once per entry, not per person', () {
      final meter = HourMeter(
        machineId: 'tractor',
        startHours: 1200,
        valid: const [],
        sessions: [_work('s1', _day(1), 2), _work('s2', _day(2), 1.5)],
      );
      expect(meter.at(_day(3)), 1203.5);
      expect(meter.at(_day(2)), 1203.5, reason: 'work counts from its start');
      expect(meter.at(_day(1, 7)), 1200);
    });

    test('a reading replaces the estimate; work after it is added', () {
      final reading = _anna.create(
        'tractor',
        MachineEventKind.hourMeterReading,
        ts: _day(2, 6),
        hours: 1210,
      );
      final meter = HourMeter(
        machineId: 'tractor',
        startHours: 1200,
        valid: validMachineEvents([reading]),
        sessions: [_work('s1', _day(1), 2), _work('s2', _day(2), 1.5)],
      );
      expect(meter.at(_day(1, 12)), 1202);
      expect(meter.at(_day(3)), 1211.5);
      expect(meter.lastReading?.id, reading.id);
    });

    test('reversed entries, reversed readings and other machines do not count', () {
      final wrong = _anna.create(
        'tractor',
        MachineEventKind.hourMeterReading,
        ts: _day(1, 6),
        hours: 9999,
      );
      final s1 = _work('s1', _day(1), 2);
      final undo = WorkSessionInfo(
        id: 'undo',
        crewUserIds: s1.crewUserIds,
        workTypeId: s1.workTypeId,
        machineId: s1.machineId,
        startedAt: s1.startedAt,
        endedAt: s1.endedAt,
        createdBy: 'boss',
        records: s1.records,
        isReversal: true,
        correctsId: 's1',
      );
      final mulcher = HourMeter(
        machineId: 'mulcher',
        startHours: null,
        valid: const [],
        sessions: [
          _work('s2', _day(2), 3, implement: 'mulcher'),
          s1,
          undo,
        ],
      );
      expect(mulcher.at(_day(3)), 3);
      final tractor = HourMeter(
        machineId: 'tractor',
        startHours: 100,
        valid: validMachineEvents([wrong, _boss.reversal(wrong)]),
        sessions: [s1, undo],
      );
      expect(tractor.at(_day(3)), 100);
    });
  });

  group('maintenance and defects', () {
    const oil = MaintenanceItemInfo(
      id: 'oil',
      machineId: 'tractor',
      title: 'Ölwechsel',
      intervalHours: 250,
      intervalDays: 365,
      active: true,
      version: 1,
    );

    HourMeter meterAt(double hours) =>
        HourMeter(machineId: 'tractor', startHours: hours, valid: const [], sessions: const []);

    test('never recorded, ok, soon by hours, due by days', () {
      expect(maintenanceState(oil, const [], meterAt(0), _day(1)).due, MaintenanceDue.notRecorded);

      final done = _boss.create(
        'tractor',
        MachineEventKind.maintenanceDone,
        ts: _day(1),
        maintenanceItemId: 'oil',
        hours: 1000,
      );
      final valid = validMachineEvents([done]);
      final ok = maintenanceState(oil, valid, meterAt(1100), _day(10));
      expect((ok.due, ok.hoursLeft), (MaintenanceDue.ok, 150));
      expect(maintenanceState(oil, valid, meterAt(1230), _day(10)).due, MaintenanceDue.soon);
      expect(maintenanceState(oil, valid, meterAt(1250), _day(10)).due, MaintenanceDue.due);
      final late = maintenanceState(oil, valid, meterAt(1000), DateTime.utc(2027, 6, 1, 8));
      expect((late.due, late.daysLeft), (MaintenanceDue.due, 0));
      final soon = maintenanceState(oil, valid, meterAt(1000), DateTime.utc(2027, 5, 25, 8));
      expect(soon.due, MaintenanceDue.soon);
    });

    test('without hours the maintenance takes the meter of its day', () {
      final done = _boss.create(
        'tractor',
        MachineEventKind.maintenanceDone,
        ts: _day(2),
        maintenanceItemId: 'oil',
      );
      final meter = HourMeter(
        machineId: 'tractor',
        startHours: 1000,
        valid: const [],
        sessions: [_work('s1', _day(1), 10), _work('s2', _day(3), 5)],
      );
      final state = maintenanceState(oil, validMachineEvents([done]), meter, _day(4));
      expect(state.hoursLeft, 245);
    });

    test('a defect stays open until resolved; undoing the resolution opens it again', () {
      final defect = _anna.create('tractor', MachineEventKind.defect, ts: _day(1), text: 'Leck');
      final fixed = _boss.create(
        'tractor',
        MachineEventKind.defectResolved,
        ts: _day(2),
        defectId: defect.id,
      );
      expect(openDefects('tractor', validMachineEvents([defect])).single.id, defect.id);
      expect(openDefects('tractor', validMachineEvents([defect, fixed])), isEmpty);
      expect(resolutionOf(defect, validMachineEvents([defect, fixed]))?.id, fixed.id);
      final undo = _boss.reversal(fixed);
      expect(openDefects('tractor', validMachineEvents([defect, fixed, undo])), hasLength(1));
      expect(openDefects('mulcher', validMachineEvents([defect])), isEmpty);
      expect(mayCloseUpkeep(seasonal: true), isFalse);
      expect(mayReverseMachineEvent(defect, userId: 'anna', isAdmin: false), isTrue);
      expect(mayReverseMachineEvent(defect, userId: 'carl', isAdmin: false), isFalse);
    });
  });

  test('a defect with photo goes out in order and the file follows', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final store = MemoryPhotoStore();
    final server = _Server();
    final uploads = _Uploads();
    final repo = LocalMachineUpkeepRepository(
      db: db,
      deviceId: 'dev',
      store: store,
      onWritten: () {},
    );
    final jpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, ...List.filled(64, 3)]);
    final defect = _anna.create('tractor', MachineEventKind.defect, text: 'Reifen platt');
    await repo.record(
      defect,
      photos: [PreparedPhoto(bytes: jpeg, sha256: sha256Of(jpeg), width: 800, height: 600)],
    );
    final [stored] = await repo.watchEvents().first;
    expect(stored.photos.single.uploaded, isFalse);
    expect(stored.photos.single.kind, PhotoKind.machineEvent);

    final uploader = PhotoUploader(db: db, api: uploads, store: store, allowed: () async => true);
    await SyncService(db: db, api: server, afterPush: uploader.run).run();
    expect([for (final p in server.pushed) p.table], ['machine_events', 'machine_event_photos']);
    expect(server.pushed.first.payload['kind'], 'defect');
    expect(server.pushed.last.payload['machine_event_id'], defect.id);
    expect(uploads.sent, [(PhotoKind.machineEvent, stored.photos.single.id)]);
    final [done] = await repo.watchEvents().first;
    expect(done.photos.single.uploaded, isTrue);
    expect(done.syncState, RowSyncState.synced);
  });
}
