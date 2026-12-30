import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';

import '../api/api_client.dart';
import '../api/api_exception.dart';
import '../data/database.dart';
import '../sync/sync_api.dart';
import 'harvest.dart';

/// Loads and finished plots, independent of the platform (ADR-013, ADR-131).
abstract class HarvestRepository {
  /// Everything of all years: a plot shows its earlier harvests, too.
  Stream<HarvestData> watch();

  /// Stores rows together, in the given order (a reversal before its new row).
  Future<void> save({List<HarvestLoad> loads = const [], List<HarvestMark> marks = const []});

  void dispose() {}
}

List<PushItem> _items(List<HarvestLoad> loads, List<HarvestMark> marks) => [
  for (final l in loads) PushItem(table: 'harvest_loads', id: l.id, payload: l.toPayload()),
  for (final m in marks) PushItem(table: 'harvest_marks', id: m.id, payload: m.toPayload()),
];

/// Mobile: everything lands in the local database and the outbox (rule 1).
class LocalHarvestRepository implements HarvestRepository {
  LocalHarvestRepository({required this.db, required this.onWritten});

  final AppDatabase db;

  /// Asks the sync to run soon; must not block the caller.
  final void Function() onWritten;

  @override
  Stream<HarvestData> watch() => db
      .customSelect('SELECT 1', readsFrom: {db.localHarvestLoads, db.localHarvestMarks})
      .watch()
      .asyncMap((_) async {
        final loads = await db.select(db.localHarvestLoads).get();
        final marks = await db.select(db.localHarvestMarks).get();
        return HarvestData(
          loads: [for (final l in loads) _load(l)],
          marks: [
            for (final m in marks)
              HarvestMark(
                id: m.id,
                plotId: m.plotId,
                season: m.season,
                finished: m.finished,
                createdBy: m.createdBy,
                syncState: m.syncState,
              ),
          ],
        );
      });

  static HarvestLoad _load(LocalHarvestLoad r) => HarvestLoad(
    id: r.id,
    harvestedOn: r.harvestedOn.toUtc(),
    season: r.season,
    netKg: r.netKg,
    grossKg: r.grossKg,
    tareKg: r.tareKg,
    parts: [
      for (final p in jsonDecode(r.parts) as List<dynamic>)
        HarvestPart.fromJson(p as Map<String, dynamic>),
    ],
    split: HarvestSplit.values.byName(r.split),
    oechsle: r.oechsle,
    moisturePct: r.moisturePct,
    proteinPct: r.proteinPct,
    sugarPct: r.sugarPct,
    buyer: r.buyer,
    ticketNumber: r.ticketNumber,
    notes: r.notes,
    isReversal: r.isReversal,
    correctsId: r.correctsId,
    createdBy: r.createdBy,
    syncState: r.syncState,
    rejectReason: r.rejectReason,
  );

  @override
  Future<void> save({
    List<HarvestLoad> loads = const [],
    List<HarvestMark> marks = const [],
  }) async {
    final now = DateTime.now().toUtc();
    await db.transaction(() async {
      for (final l in loads) {
        await db
            .into(db.localHarvestLoads)
            .insert(harvestLoadRow(l, createdAt: now, syncState: RowSyncState.pending));
      }
      for (final m in marks) {
        await db
            .into(db.localHarvestMarks)
            .insert(harvestMarkRow(m, createdAt: now, syncState: RowSyncState.pending));
      }
      for (final item in _items(loads, marks)) {
        await db
            .into(db.outbox)
            .insert(
              OutboxCompanion.insert(
                targetTable: item.table,
                rowId: item.id,
                payload: jsonEncode(item.payload),
                createdAt: now,
                status: OutboxStatus.pending,
              ),
            );
      }
    });
    onWritten();
  }

  @override
  void dispose() {}
}

/// A load as kept on the device, recorded here or pulled.
LocalHarvestLoadsCompanion harvestLoadRow(
  HarvestLoad l, {
  required DateTime createdAt,
  required RowSyncState syncState,
  int? serverSeq,
}) => LocalHarvestLoadsCompanion.insert(
  id: l.id,
  harvestedOn: l.harvestedOn,
  season: l.season,
  netKg: l.netKg,
  grossKg: Value(l.grossKg),
  tareKg: Value(l.tareKg),
  parts: jsonEncode([for (final p in l.parts) p.toJson()]),
  split: l.split.name,
  oechsle: Value(l.oechsle),
  moisturePct: Value(l.moisturePct),
  proteinPct: Value(l.proteinPct),
  sugarPct: Value(l.sugarPct),
  buyer: Value(l.buyer),
  ticketNumber: Value(l.ticketNumber),
  notes: Value(l.notes),
  createdAt: createdAt,
  createdBy: l.createdBy,
  correctsId: Value(l.correctsId),
  isReversal: Value(l.isReversal),
  serverSeq: Value(serverSeq),
  syncState: syncState,
  rejectReason: const Value(null),
);

LocalHarvestMarksCompanion harvestMarkRow(
  HarvestMark m, {
  required DateTime createdAt,
  required RowSyncState syncState,
  int? serverSeq,
}) => LocalHarvestMarksCompanion.insert(
  id: m.id,
  plotId: m.plotId,
  season: m.season,
  finished: m.finished,
  createdAt: createdAt,
  createdBy: m.createdBy,
  serverSeq: Value(serverSeq),
  syncState: syncState,
  rejectReason: const Value(null),
);

/// Web: online only (ADR-013); reads the API and records through sync push.
class RemoteHarvestRepository implements HarvestRepository {
  RemoteHarvestRepository(this.api);

  final ApiClient api;
  final _changes = StreamController<void>.broadcast();
  late final SyncApi _sync = HttpSyncApi(api);

  @override
  Stream<HarvestData> watch() async* {
    yield await _read();
    await for (final _ in _changes.stream) {
      yield await _read();
    }
  }

  Future<HarvestData> _read() async {
    final Map<String, dynamic> json;
    try {
      json = await api.get('/api/v1/harvest') as Map<String, dynamic>;
    } on ApiException catch (e) {
      if (e.code == 'module_off' || e.statusCode == 403) return HarvestData.empty;
      rethrow;
    }
    List<Map<String, dynamic>> rows(String key) =>
        (json[key] as List<dynamic>).cast<Map<String, dynamic>>();
    return HarvestData(
      loads: [for (final r in rows('loads')) HarvestLoad.fromJson(r['id'] as String, r)],
      marks: [for (final r in rows('marks')) HarvestMark.fromJson(r['id'] as String, r)],
    );
  }

  @override
  Future<void> save({
    List<HarvestLoad> loads = const [],
    List<HarvestMark> marks = const [],
  }) async {
    final results = await _sync.push(_items(loads, marks));
    _changes.add(null);
    for (final r in results) {
      if (r.status == PushStatus.rejected || r.status == PushStatus.conflict) {
        throw ApiException(422, r.reason ?? r.status.name);
      }
    }
  }

  @override
  void dispose() => unawaited(_changes.close());
}
