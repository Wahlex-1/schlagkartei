import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:schlagkartei/data/database.dart';
import 'package:schlagkartei/plots/geometry.dart';
import 'package:schlagkartei/plots/plot.dart';
import 'package:schlagkartei/plots/plot_repository.dart';
import 'package:schlagkartei/sync/sync_api.dart';
import 'package:schlagkartei/sync/sync_service.dart';

const _square = {
  'type': 'MultiPolygon',
  'coordinates': [
    [
      [
        [8.08, 49.13],
        [8.081, 49.13],
        [8.081, 49.131],
        [8.08, 49.131],
        [8.08, 49.13],
      ],
    ],
  ],
};

Map<String, Object?> _master(int version, {bool active = true}) => {
  'created_at': '2026-10-29T10:00:00+00:00',
  'updated_at': '2026-10-29T10:00:00+00:00',
  'version': version,
  'active': active,
};

class _PlotServer implements SyncApi {
  _PlotServer(this.changes);

  final List<PulledChange> changes;

  @override
  Future<List<PushResult>> push(List<PushItem> items) async => const [];

  @override
  Future<PullPage> pull(int cursor) async {
    final page = changes.where((c) => c.serverSeq > cursor).toList();
    return PullPage(
      changes: page,
      cursor: page.isEmpty ? cursor : page.last.serverSeq,
      hasMore: false,
    );
  }
}

PulledChange _plot(int seq, {String name = 'Am Berg', String? validTo}) => PulledChange(
  table: 'plots',
  id: 'plot-1',
  serverSeq: seq,
  data: {
    ..._master(seq),
    'name': name,
    'kind': 'vineyard',
    'geometry': _square,
    'area_m2_calc': 8107.3,
    'area_m2_official': 8100.0,
    'variety_id': 'variety-1',
    'rootstock': '5 BB',
    'planting_year': 2013,
    'row_spacing_m': null,
    'vine_spacing_m': 1.2,
    'row_count': 37,
    'row_azimuth_deg': null,
    'training_system': null,
    'crop_eppo_code': 'VITVI',
    'status': 'active',
    'valid_from': '2013-01-01',
    'valid_to': validTo,
    'predecessor_id': null,
    'geometry_needs_review': true,
    'notes': null,
  },
);

PulledChange _parcel(int seq, String id, String number, {bool active = true}) => PulledChange(
  table: 'plot_parcels',
  id: id,
  serverSeq: seq,
  data: {
    ..._master(seq, active: active),
    'plot_id': 'plot-1',
    'cadastral_parcel_id': '07538600001230______',
    'district_number': '5386',
    'district': 'Testdorf',
    'flur': 0,
    'parcel_number': number,
    'parcel_area_m2': 11740.0,
    'share_m2': 2260.0,
    'site_name': 'Steingebiss',
    'site_number': '810307',
    'owned': true,
    'cooperative_delivery': false,
    'geometry': _square,
  },
);

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<List<PlotInfo>> pullAndLoad(List<PulledChange> changes) async {
    final sync = SyncService(db: db, api: _PlotServer(changes));
    await sync.run();
    await sync.dispose();
    return LocalPlotRepository(db).load();
  }

  final variety = PulledChange(
    table: 'varieties',
    id: 'variety-1',
    serverSeq: 1,
    data: {..._master(1), 'name': 'Weißer Riesling', 'color': 'white'},
  );

  test('a plot whose period has ended is former, no longer current', () async {
    expect(await pullAndLoad([variety, _plot(2, validTo: '2026-11-30')]), isEmpty);
    final [former] = await LocalPlotRepository(db).load(former: true);
    expect((former.name, former.areaM2Official), ('Am Berg', 8100.0));
    expect(await LocalPlotRepository(db).watchFormer().first, hasLength(1));
  });

  test('pulled yearly values belong to their plot, newest first (ADR-099)', () async {
    PulledChange season(int seq, String id, int year, String training, {bool active = true}) =>
        PulledChange(
          table: 'plot_seasons',
          id: id,
          serverSeq: seq,
          data: {
            ..._master(seq, active: active),
            'plot_id': 'plot-1',
            'season': year,
            'training': training,
            'training_canes': training == 'half_bow' ? 2 : null,
            'soil': 'alternate_green',
            'catch_crop': null,
            'notes': null,
          },
        );
    final plots = await pullAndLoad([
      variety,
      _plot(2),
      season(3, 's-2026', 2026, 'flat_bow'),
      season(4, 's-2027', 2027, 'half_bow'),
      season(5, 's-old', 2025, 'cordon', active: false),
    ]);

    final plot = plots.single;
    expect([for (final s in plot.seasons) s.season], [2027, 2026]);
    expect(plot.seasonIn(2027)?.trainingCanes, 2);
    expect(plot.latestSeason(2026)?.training, 'flat_bow');
    expect(plot.seasonIn(2025), isNull);
  });

  test('pulled plots come with variety, parcels and geometry', () async {
    final plots = await pullAndLoad([variety, _plot(2), _parcel(3, 'parcel-1', '1230')]);

    expect(plots, hasLength(1));
    final plot = plots.single;
    expect(plot.name, 'Am Berg');
    expect(plot.varietyName, 'Weißer Riesling');
    expect(plot.varietyIsRed, isFalse);
    expect(plot.vineSpacingM, 1.2);
    expect(plot.validFrom, DateTime.utc(2013));
    expect(plot.needsReview, isTrue);
    expect(plot.polygons.single.outer.first, const LatLng(49.13, 8.08));
    final parcel = plot.parcels.single;
    expect(parcel.parcelNumber, '1230');
    expect(parcel.isPartial, isTrue);
    expect(parcel.polygons, hasLength(1));
  });

  test('deactivated parcels and closed periods are not shown', () async {
    final plots = await pullAndLoad([
      variety,
      _plot(2),
      _parcel(3, 'parcel-1', '1230'),
      _parcel(4, 'parcel-2', '1231', active: false),
    ]);
    expect(plots.single.parcels.map((p) => p.parcelNumber), ['1230']);

    final closed = await pullAndLoad([_plot(5, validTo: '2026-02-28')]);
    expect(closed, isEmpty);
  });

  test('an update from schema 1 pulls everything again', () async {
    await db.setPullCursor(42);
    final migrator = db.createMigrator();
    await db.migration.onUpgrade(migrator, 1, 2);
    expect(await db.pullCursor(), 0);
  });

  test('GeoJSON round trip keeps rings closed', () {
    final polygons = parsePolygons(_square);
    final open = PolygonRings(polygons.single.outer.take(4).toList());

    final json = toGeoJson([open]);

    final ring = ((json['coordinates']! as List).single as List).single as List;
    expect(ring, hasLength(5));
    expect(ring.first, ring.last);
    expect(boundsOf(polygons)!.$2, const LatLng(49.131, 8.081));
  });
}
