import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';

import '../api/spray_plan_admin_api.dart';
import '../data/database.dart';
import 'spray_plan.dart';

/// Read access to the spray plans, independent of the platform (ADR-013, ADR-026).
abstract class SprayPlanRepository {
  /// Active plans, newest planned date first.
  Stream<List<SprayPlanInfo>> watchAll();

  /// Fetch again after an admin edit; a no-op where data arrives by sync.
  Future<void> refresh();

  void dispose() {}
}

/// Mobile: plans come from the local database, filled by pull (rule 1).
class LocalSprayPlanRepository implements SprayPlanRepository {
  LocalSprayPlanRepository(this.db);

  final AppDatabase db;

  @override
  Stream<List<SprayPlanInfo>> watchAll() => db
      .customSelect('SELECT 1', readsFrom: {db.localSprayPlans, db.localSprayPlanItems})
      .watch()
      .asyncMap((_) => _load());

  Future<List<SprayPlanInfo>> _load() async {
    final rows =
        await (db.select(db.localSprayPlans)
              ..where((p) => p.active.equals(true))
              ..orderBy([(p) => OrderingTerm.desc(p.plannedDate)]))
            .get();
    final items = await (db.select(
      db.localSprayPlanItems,
    )..where((i) => i.active.equals(true))).get();
    return [
      for (final r in rows)
        SprayPlanInfo.fromJson({
          ...jsonDecode(r.data) as Map<String, dynamic>,
          'id': r.id,
          'version': r.version,
          'items': [
            for (final i in items.where((i) => i.planId == r.id))
              {
                'id': i.id,
                'product_id': i.productId,
                'dose_per_ha': i.dosePerHa,
                'use_ids': jsonDecode(i.useIds),
                'position': i.position,
              },
          ],
        }),
    ];
  }

  Future<List<SprayPlanInfo>> load() => _load();

  @override
  Future<void> refresh() async {}

  @override
  void dispose() {}
}

/// Web: online only (ADR-013); reads the admin API.
class RemoteSprayPlanRepository implements SprayPlanRepository {
  RemoteSprayPlanRepository(this.api, {required this.enabled});

  final SprayPlanAdminApi api;

  /// The spray plan API is admin-only; others see an empty list.
  final bool enabled;
  final _plans = StreamController<List<SprayPlanInfo>>.broadcast();
  List<SprayPlanInfo>? _last;

  @override
  Stream<List<SprayPlanInfo>> watchAll() async* {
    if (_last == null) unawaited(refresh());
    if (_last != null) yield _last!;
    yield* _plans.stream;
  }

  @override
  Future<void> refresh() async {
    if (!enabled) {
      _publish(const []);
      return;
    }
    try {
      _publish(await api.plans());
    } on Object catch (e, s) {
      if (!_plans.isClosed) _plans.addError(e, s);
    }
  }

  void _publish(List<SprayPlanInfo> plans) {
    _last = plans;
    if (!_plans.isClosed) _plans.add(plans);
  }

  @override
  void dispose() => unawaited(_plans.close());
}
