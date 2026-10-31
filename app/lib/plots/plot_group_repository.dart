import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';

import '../api/plot_admin_api.dart';
import '../data/database.dart';
import 'plot_group.dart';

/// Plot groups, independent of the platform (ADR-013, ADR-027).
abstract class PlotGroupRepository {
  /// Active groups, sorted by name.
  Stream<List<PlotGroupInfo>> watchAll();

  /// Fetch again after an admin edit; a no-op where data arrives by sync.
  Future<void> refresh();

  void dispose() {}
}

/// Mobile: groups come from the local database, filled by pull (rule 1).
class LocalPlotGroupRepository implements PlotGroupRepository {
  LocalPlotGroupRepository(this.db);

  final AppDatabase db;

  @override
  Stream<List<PlotGroupInfo>> watchAll() =>
      (db.select(db.localPlotGroups)
            ..where((g) => g.active.equals(true))
            ..orderBy([(g) => OrderingTerm.asc(g.name.lower())]))
          .watch()
          .map(
            (rows) => [
              for (final r in rows)
                PlotGroupInfo(
                  id: r.id,
                  name: r.name,
                  color: r.color,
                  plotIds: [for (final p in jsonDecode(r.plotIds) as List<dynamic>) p as String],
                  version: r.version,
                ),
            ],
          );

  @override
  Future<void> refresh() async {}

  @override
  void dispose() {}
}

/// Web: online only (ADR-013); reads the admin API.
class RemotePlotGroupRepository implements PlotGroupRepository {
  RemotePlotGroupRepository(this.api, {required this.enabled});

  final PlotAdminApi api;

  /// The admin API is admin-only; others see no groups.
  final bool enabled;
  final _groups = StreamController<List<PlotGroupInfo>>.broadcast();
  List<PlotGroupInfo>? _last;

  @override
  Stream<List<PlotGroupInfo>> watchAll() async* {
    if (_last == null) unawaited(refresh());
    if (_last != null) yield _last!;
    yield* _groups.stream;
  }

  @override
  Future<void> refresh() async {
    if (!enabled) {
      _publish(const []);
      return;
    }
    try {
      _publish(await api.groups());
    } on Object catch (e, s) {
      if (!_groups.isClosed) _groups.addError(e, s);
    }
  }

  void _publish(List<PlotGroupInfo> groups) {
    _last = groups;
    if (!_groups.isClosed) _groups.add(groups);
  }

  @override
  void dispose() => unawaited(_groups.close());
}
