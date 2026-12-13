import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client.dart';
import '../auth/auth_controller.dart';
import '../data/database.dart';
import '../plots/plot.dart';
import '../work/work_master.dart';

/// What the farm uses the Schlagkartei for: vineyards, arable land or both
/// (ADR-061). Only shows or hides; no data depends on it.
class FarmType {
  const FarmType({required this.vineyard, required this.arable, this.chosen = true, this.version});

  factory FarmType.fromJson(Map<String, dynamic> j) => FarmType(
    vineyard: j['vineyard'] as bool,
    arable: j['arable'] as bool,
    chosen: j['chosen'] as bool? ?? true,
    version: j['version'] as int?,
  );

  /// Everything shown: before the choice, offline, and on older servers.
  static const all = FarmType(vineyard: true, arable: true);

  final bool vineyard;
  final bool arable;

  /// False until the farm manager has chosen on the first sign-in.
  final bool chosen;
  final int? version;

  bool get both => vineyard && arable;

  bool allows(PlotKind kind) => kind == PlotKind.vineyard ? vineyard : arable;

  /// The only plot kind of the farm; null for both.
  PlotKind? get onlyKind => both ? null : (vineyard ? PlotKind.vineyard : PlotKind.arable);

  /// Work types with a fixed key that only make sense in one branch, for servers
  /// before ADR-097 that send no branch; general ones and own types always show.
  static const vineyardWork = {
    'pruning',
    'wood_removal',
    'tying',
    'shoot_thinning',
    'tucking',
    'leaf_removal_hand',
    'leaf_removal_machine',
    'crop_thinning',
    'planting',
    'trellis',
    'pre_pruning',
    'under_vine',
    'hedging',
    'trunk_cleaning',
    'hand_harvest',
    'machine_harvest',
  };
  static const arableWork = {'arable_harvest'};

  /// Branch of [type]: as the server says (ADR-097), else from the fixed key.
  static WorkBranch? branchOf(WorkTypeInfo type) =>
      type.branch ??
      (vineyardWork.contains(type.key)
          ? WorkBranch.vineyard
          : arableWork.contains(type.key)
          ? WorkBranch.arable
          : null);

  bool showsWorkType(WorkTypeInfo type) => switch (branchOf(type)) {
    WorkBranch.vineyard => vineyard,
    WorkBranch.arable => arable,
    null => true,
  };

  /// The types to choose from; [keep] stays although hidden, e.g. the type of
  /// an entry recorded before the choice.
  List<WorkTypeInfo> pickable(List<WorkTypeInfo> types, {String? keep}) => [
    for (final t in types)
      if (t.id == keep || showsWorkType(t)) t,
  ];
}

/// The farm type; on mobile from the pulled settings, on the web from the API.
final farmTypeProvider = StreamProvider<FarmType>((ref) {
  final services = ref.watch(servicesProvider);
  if (services == null) return Stream.value(FarmType.all);
  final db = services.db;
  if (db != null) return watchLocalFarmType(db);
  return Stream.fromFuture(loadFarmType(services.api));
});

Stream<FarmType> watchLocalFarmType(AppDatabase db) => db
    .watchKeyValue(AppDatabase.farmTypeKey)
    .map(
      (value) => value == null
          ? FarmType.all
          : FarmType.fromJson(jsonDecode(value) as Map<String, dynamic>),
    );

Future<FarmType> loadFarmType(ApiClient api) async {
  try {
    return FarmType.fromJson(await api.get('/api/v1/settings/farm-type') as Map<String, dynamic>);
  } on Object {
    // Offline or an older server: show everything rather than block.
    return FarmType.all;
  }
}

Future<FarmType> saveFarmType(
  ApiClient api, {
  required bool vineyard,
  required bool arable,
  required int? version,
}) async => FarmType.fromJson(
  await api.put(
    '/api/v1/admin/settings/farm-type',
    body: {'version': version, 'vineyard': vineyard, 'arable': arable},
  ) as Map<String, dynamic>,
);

/// The branch of a task (ADR-086): from its plots, else from its work type;
/// both when nothing tells.
FarmType taskBranch(List<PlotKind> plotKinds, WorkTypeInfo? workType) {
  final kinds = plotKinds.toSet();
  if (kinds.length == 1) {
    return kinds.single == PlotKind.vineyard
        ? const FarmType(vineyard: true, arable: false)
        : const FarmType(vineyard: false, arable: true);
  }
  final branch = workType == null ? null : FarmType.branchOf(workType);
  if (kinds.isEmpty && branch == WorkBranch.vineyard) {
    return const FarmType(vineyard: true, arable: false);
  }
  if (kinds.isEmpty && branch == WorkBranch.arable) {
    return const FarmType(vineyard: false, arable: true);
  }
  return FarmType.all;
}
