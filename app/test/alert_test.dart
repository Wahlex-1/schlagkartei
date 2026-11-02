import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/alerts/alert.dart';
import 'package:schlagkartei/alerts/alert_repository.dart';
import 'package:schlagkartei/alerts/photo_store.dart';
import 'package:schlagkartei/alerts/photo_uploader.dart';
import 'package:schlagkartei/data/database.dart';
import 'package:schlagkartei/sync/sync_api.dart';
import 'package:schlagkartei/sync/sync_service.dart';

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

class _Uploads implements PhotoUploadApi {
  final sent = <String, Uint8List>{};

  @override
  Future<void> upload(PhotoKind kind, String photoId, Uint8List bytes) async =>
      sent[photoId] = bytes;
}

const _anna = AlertBookings(userId: 'anna');
const _boss = AlertBookings(userId: 'boss');

final _jpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, ...List.filled(64, 7)]);

PreparedPhoto _photo() =>
    PreparedPhoto(bytes: _jpeg, sha256: sha256Of(_jpeg), width: 1600, height: 1200);

AlertInfo _synced(AlertInfo a, {List<AlertEventInfo> events = const []}) => AlertInfo(
  id: a.id,
  ts: a.ts,
  plotId: a.plotId,
  category: a.category,
  createdBy: a.createdBy,
  isReversal: a.isReversal,
  correctsId: a.correctsId,
  events: events,
);

void main() {
  group('status', () {
    final alert = _anna.create(category: AlertCategory.disease, plotId: 'p1');

    test('open, seen by staff, resolved wins', () {
      final seen = _boss.event(alert.id, AlertEventKind.seen);
      final resolved = _boss.event(alert.id, AlertEventKind.resolved);
      final comment = _anna.event(alert.id, AlertEventKind.comment, text: 'noch da');

      expect(_synced(alert).status, AlertStatus.open);
      expect(_synced(alert, events: [comment]).status, AlertStatus.open);
      expect(_synced(alert, events: [seen]).status, AlertStatus.seen);
      expect(_synced(alert, events: [seen, resolved]).status, AlertStatus.resolved);
    });

    test('a reversed event no longer counts', () {
      final resolved = _boss.event(alert.id, AlertEventKind.resolved);
      final undo = _boss.eventReversal(resolved);

      expect(_synced(alert, events: [resolved, undo]).status, AlertStatus.open);
      expect(undo.kind, AlertEventKind.resolved);
      expect(undo.ts, resolved.ts);
    });

    test('reversed alerts drop out, newest first', () {
      final older = _anna.create(
        category: AlertCategory.damage,
        plotId: 'p2',
        ts: DateTime.utc(2026, 6, 1),
      );
      final newer = _anna.create(
        category: AlertCategory.pest,
        plotId: 'p3',
        ts: DateTime.utc(2026, 6, 2),
      );
      final gone = _anna.create(category: AlertCategory.other, plotId: 'p4');
      final reversal = _boss.reversal(gone);

      expect(
        reversal.toPayload()
          ..remove('is_reversal')
          ..remove('corrects_id'),
        {
          ...gone.toPayload()
            ..remove('is_reversal')
            ..remove('corrects_id'),
        },
      );
      expect(
        [
          for (final a in currentAlerts([older, gone, reversal, newer])) a.id,
        ],
        [newer.id, older.id],
      );
    });

    test('the recording person or admin reverses; only staff sets the status', () {
      final mine = _synced(alert);
      expect(mayReverseAlert(mine, userId: 'anna', isAdmin: false), isTrue);
      expect(mayReverseAlert(mine, userId: 'carl', isAdmin: false), isFalse);
      expect(mayReverseAlert(mine, userId: 'boss', isAdmin: true), isTrue);
      expect(maySetStatus(seasonal: true), isFalse);
    });
  });

  group('on the device', () {
    late AppDatabase db;
    late _Server server;
    late MemoryPhotoStore store;
    late _Uploads uploads;
    var wifi = true;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      server = _Server();
      store = MemoryPhotoStore();
      uploads = _Uploads();
      wifi = true;
    });
    tearDown(() => db.close());

    LocalAlertRepository repo() =>
        LocalAlertRepository(db: db, deviceId: 'dev', store: store, onWritten: () {});

    SyncService sync() {
      final uploader = PhotoUploader(db: db, api: uploads, store: store, allowed: () async => wifi);
      return SyncService(db: db, api: server, afterPush: uploader.run);
    }

    test('an alert with a photo goes out in order, the file follows on Wi-Fi', () async {
      final alert = _anna.create(category: AlertCategory.disease, lat: 49.15, lon: 8.05);
      await repo().record(alert, photos: [_photo()]);

      final [stored] = await repo().watchAll().first;
      expect(stored.photos.single.uploaded, isFalse);
      expect(await store.read(sha256Of(_jpeg)), _jpeg);

      wifi = false;
      await sync().run();
      expect([for (final p in server.pushed) p.table], ['alerts', 'alert_photos']);
      expect(server.pushed.last.payload['sha256'], sha256Of(_jpeg));
      expect(uploads.sent, isEmpty);

      // The server sends the photo row back; it must not count as uploaded.
      final photoId = stored.photos.single.id;
      server.changes = [
        PulledChange(
          table: 'alert_photos',
          id: photoId,
          serverSeq: 7,
          data: {
            ...server.pushed.last.payload,
            'created_at': '2026-06-10T07:30:00Z',
            'created_by': 'anna',
            'device_id': 'dev',
          },
        ),
      ];
      await sync().run();
      expect((await repo().watchAll().first).single.photos.single.uploaded, isFalse);

      wifi = true;
      await sync().run();
      expect(uploads.sent.keys, [photoId]);
      final [done] = await repo().watchAll().first;
      expect(done.photos.single.uploaded, isTrue);
      expect(done.photos.single.syncState, RowSyncState.synced);

      await sync().run();
      expect(uploads.sent, hasLength(1));
    });

    test('subtypes and alerts of others arrive by pull', () async {
      server.changes = [
        const PulledChange(
          table: 'alert_subtypes',
          id: 's1',
          serverSeq: 1,
          data: {
            'category': 'disease',
            'name_l10n': {'de': 'Peronospora', 'en': 'Downy mildew'},
            'sort_order': 0,
            'active': true,
            'version': 1,
          },
        ),
        const PulledChange(
          table: 'alerts',
          id: 'a1',
          serverSeq: 2,
          data: {
            'ts': '2026-06-10T07:30:00Z',
            'lat': null,
            'lon': null,
            'plot_id': 'p1',
            'category': 'disease',
            'subtype_id': 's1',
            'subtype_text': null,
            'severity': 3,
            'incidence_pct': 12.5,
            'description': 'Unterseite',
            'created_at': '2026-06-10T07:30:00Z',
            'created_by': 'carl',
            'device_id': null,
            'corrects_id': null,
            'is_reversal': false,
          },
        ),
      ];
      await sync().run();

      final [subtype] = await repo().watchSubtypes().first;
      expect(subtype.nameIn('fr'), 'Peronospora');
      final [alert] = await repo().watchAll().first;
      expect((alert.severity, alert.incidencePct, alert.subtypeId), (3, 12.5, 's1'));
      expect(alert.status, AlertStatus.open);
    });
  });
}
