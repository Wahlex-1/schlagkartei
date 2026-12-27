import 'dart:async';

import 'package:drift/drift.dart';

import '../api/plot_admin_api.dart';
import '../data/database.dart';
import 'geometry.dart';
import 'plot.dart';

/// Read access to the current plots, independent of the platform (ADR-013).
abstract class PlotRepository {
  /// Plots of the current validity period, sorted by name.
  Stream<List<PlotInfo>> watchCurrent();

  /// Plots that are no longer current, such as the former period of a replanted
  /// one. Older tasks and bookings still name them; nothing new is booked there.
  Stream<List<PlotInfo>> watchFormer();

  /// Fetch again after an admin edit; a no-op where data arrives by sync.
  Future<void> refresh();

  void dispose() {}
}

/// Mobile: plots come from the local database, filled by pull (rule 1).
class LocalPlotRepository implements PlotRepository {
  LocalPlotRepository(this.db);

  final AppDatabase db;

  @override
  Stream<List<PlotInfo>> watchCurrent() => _changes().asyncMap((_) => load());

  @override
  Stream<List<PlotInfo>> watchFormer() => _changes().asyncMap((_) => load(former: true));

  Stream<void> _changes() => db
      .customSelect(
        'SELECT 1',
        readsFrom: {
          db.localPlots,
          db.localPlotParcels,
          db.localPlotCrops,
          db.localPlotSeasons,
          db.localVarieties,
        },
      )
      .watch();

  Future<List<PlotInfo>> load({bool former = false}) async {
    final plots =
        await (db.select(db.localPlots)
              ..where((p) {
                final current = p.active.equals(true) & p.validTo.isNull();
                return former ? current.not() : current;
              })
              ..orderBy([(p) => OrderingTerm.asc(p.name)]))
            .get();
    final varieties = {for (final v in await db.select(db.localVarieties).get()) v.id: v};
    final parcels = <String, List<PlotParcelInfo>>{};
    for (final p
        in await (db.select(db.localPlotParcels)
              ..where((p) => p.active.equals(true))
              ..orderBy([
                (p) => OrderingTerm.asc(p.district),
                (p) => OrderingTerm.asc(p.parcelNumber),
              ]))
            .get()) {
      parcels
          .putIfAbsent(p.plotId, () => [])
          .add(
            PlotParcelInfo(
              id: p.id,
              cadastralParcelId: p.cadastralParcelId,
              districtNumber: p.districtNumber,
              district: p.district,
              flur: p.flur,
              parcelNumber: p.parcelNumber,
              parcelAreaM2: p.parcelAreaM2,
              shareM2: p.shareM2,
              siteName: p.siteName,
              siteNumber: p.siteNumber,
              owned: p.owned,
              cooperativeDelivery: p.cooperativeDelivery,
              polygons: parsePolygons(p.geometry),
            ),
          );
    }
    final crops = <String, List<PlotCropInfo>>{};
    for (final c
        in await (db.select(db.localPlotCrops)
              ..where((c) => c.active.equals(true))
              ..orderBy([(c) => OrderingTerm.desc(c.season)]))
            .get()) {
      crops
          .putIfAbsent(c.plotId, () => [])
          .add(
            PlotCropInfo(
              id: c.id,
              season: c.season,
              cropEppoCode: c.cropEppoCode,
              cropName: c.cropName,
              purpose: c.purpose,
              notes: c.notes,
              version: c.version,
            ),
          );
    }
    final seasons = <String, List<PlotSeasonInfo>>{};
    for (final s
        in await (db.select(db.localPlotSeasons)
              ..where((s) => s.active.equals(true))
              ..orderBy([(s) => OrderingTerm.desc(s.season)]))
            .get()) {
      seasons
          .putIfAbsent(s.plotId, () => [])
          .add(
            PlotSeasonInfo(
              id: s.id,
              plotId: s.plotId,
              season: s.season,
              training: s.training,
              trainingCanes: s.trainingCanes,
              soil: s.soil,
              catchCrop: s.catchCrop,
              notes: s.notes,
              version: s.version,
            ),
          );
    }
    return [
      for (final p in plots)
        PlotInfo(
          id: p.id,
          name: p.name,
          fieldName: p.fieldName,
          fieldLabel: p.fieldLabel,
          kind: PlotKind.values.byName(p.kind),
          polygons: parsePolygons(p.geometry),
          areaM2Calc: p.areaM2Calc,
          areaM2Official: p.areaM2Official,
          varietyId: p.varietyId,
          varietyName: varieties[p.varietyId]?.name,
          varietyIsRed: varieties[p.varietyId]?.color == 'red',
          rootstock: p.rootstock,
          plantingYear: p.plantingYear,
          rowSpacingM: p.rowSpacingM,
          vineSpacingM: p.vineSpacingM,
          rowCount: p.rowCount,
          rowAzimuthDeg: p.rowAzimuthDeg,
          trainingSystem: p.trainingSystem,
          cropEppoCode: p.cropEppoCode,
          status: PlotStatus.values.byName(p.status),
          validFrom: p.validFrom,
          validTo: p.validTo,
          predecessorId: p.predecessorId,
          needsReview: p.geometryNeedsReview,
          notes: p.notes,
          version: p.version,
          parcels: parcels[p.id] ?? const [],
          crops: crops[p.id] ?? const [],
          seasons: seasons[p.id] ?? const [],
        ),
    ];
  }

  @override
  Future<void> refresh() async {}

  @override
  void dispose() {}
}

/// Web: online only (ADR-013); reads the admin API.
class RemotePlotRepository implements PlotRepository {
  RemotePlotRepository(this.api, {required this.enabled});

  final PlotAdminApi api;

  /// The plot API is admin-only for now; others see an empty list.
  final bool enabled;
  final _plots = StreamController<List<PlotInfo>>.broadcast();
  final _changed = StreamController<void>.broadcast();
  List<PlotInfo>? _last;

  @override
  Stream<List<PlotInfo>> watchCurrent() async* {
    if (_last == null) unawaited(refresh());
    if (_last != null) yield _last!;
    yield* _plots.stream;
  }

  @override
  Stream<List<PlotInfo>> watchFormer() async* {
    if (!enabled) return;
    yield await _former();
    yield* _changed.stream.asyncMap((_) => _former());
  }

  /// Without an answer the names stay unknown; nothing else depends on them.
  Future<List<PlotInfo>> _former() async {
    try {
      return await api.formerPlots();
    } on Object {
      return const [];
    }
  }

  @override
  Future<void> refresh() async {
    if (!enabled) {
      _publish(const []);
      return;
    }
    try {
      _publish(await api.plots());
      if (!_changed.isClosed) _changed.add(null);
    } on Object catch (e, s) {
      if (!_plots.isClosed) _plots.addError(e, s);
    }
  }

  void _publish(List<PlotInfo> plots) {
    _last = plots;
    if (!_plots.isClosed) _plots.add(plots);
  }

  @override
  void dispose() {
    unawaited(_plots.close());
    unawaited(_changed.close());
  }
}
