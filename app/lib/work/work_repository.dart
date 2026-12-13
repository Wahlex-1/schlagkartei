import 'dart:async';

import 'package:drift/drift.dart';

import '../api/work_admin_api.dart';
import '../data/database.dart';
import 'work_master.dart';

/// Active work types and machines, independent of the platform (ADR-013, ADR-030).
abstract class WorkRepository {
  Stream<List<WorkTypeInfo>> watchWorkTypes();

  Stream<List<MachineInfo>> watchMachines();

  void dispose() {}
}

/// Mobile: filled by pull, read for recording work offline (rule 1).
class LocalWorkRepository implements WorkRepository {
  LocalWorkRepository(this.db);

  final AppDatabase db;

  @override
  Stream<List<WorkTypeInfo>> watchWorkTypes() =>
      (db.select(db.localWorkTypes)..where((t) => t.active.equals(true))).watch().map(
        (rows) => [
          for (final r in rows)
            WorkTypeInfo.fromJson({
              'id': r.id,
              'key': r.key,
              'name_l10n': r.nameL10n,
              'category': r.category,
              'counts_area': r.countsArea,
              'work_group': r.workGroup,
              'branch': r.branch,
              'active': r.active,
              'version': r.version,
            }),
        ],
      );

  @override
  Stream<List<MachineInfo>> watchMachines() =>
      (db.select(db.localMachines)
            ..where((m) => m.active.equals(true))
            ..orderBy([(m) => OrderingTerm.asc(m.name)]))
          .watch()
          .map(
            (rows) => [
              for (final r in rows)
                MachineInfo(
                  id: r.id,
                  name: r.name,
                  kind: switch (r.kind) {
                    final String k => MachineKind.values.byName(k),
                    null => null,
                  },
                  hourMeterStart: r.hourMeterStart,
                  notes: r.notes,
                  active: r.active,
                  version: r.version,
                ),
            ],
          );

  @override
  void dispose() {}
}

/// Web: online only (ADR-013); reads the admin API, empty for other roles.
class RemoteWorkRepository implements WorkRepository {
  RemoteWorkRepository(this.api, {required this.enabled});

  final WorkAdminApi api;
  final bool enabled;

  @override
  Stream<List<WorkTypeInfo>> watchWorkTypes() async* {
    yield enabled
        ? [
            for (final t in await api.workTypes())
              if (t.active) t,
          ]
        : const [];
  }

  @override
  Stream<List<MachineInfo>> watchMachines() async* {
    yield enabled
        ? [
            for (final m in await api.machines())
              if (m.active) m,
          ]
        : const [];
  }

  @override
  void dispose() {}
}
