import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client.dart';
import '../auth/auth_controller.dart';
import '../data/database.dart';

/// Optional parts of the Schlagkartei a farm switches on (ADR-089). Switching
/// off only hides them; the data stay on the server.
class FarmModules {
  const FarmModules({this.leases = false, this.fertilising = false, this.version});

  factory FarmModules.fromJson(Map<String, dynamic> j) => FarmModules(
    leases: j['leases'] as bool? ?? false,
    fertilising: j['fertilising'] as bool? ?? false,
    version: j['version'] as int?,
  );

  static const none = FarmModules();

  /// Leases, plough swaps and their agreements.
  final bool leases;

  /// Fertilising after the DüV: need, plans, records, export (ADR-091).
  final bool fertilising;

  /// As stored on devices.
  Map<String, Object> toJson() => {'leases': leases, 'fertilising': fertilising};

  /// Null while nothing is stored.
  final int? version;
}

/// The modules; on mobile from the pulled settings, on the web from the API.
final farmModulesProvider = StreamProvider<FarmModules>((ref) {
  final services = ref.watch(servicesProvider);
  if (services == null) return Stream.value(FarmModules.none);
  final db = services.db;
  if (db != null) {
    return db.watchKeyValue(AppDatabase.modulesKey).asyncMap((value) async {
      if (value != null) return FarmModules.fromJson(jsonDecode(value) as Map<String, dynamic>);
      // Switched on before this app knew the setting: its pull went past it.
      final online = await loadModules(services.api);
      if (online.version != null) {
        await db.setKeyValue(AppDatabase.modulesKey, jsonEncode(online.toJson()));
      }
      return online;
    });
  }
  return Stream.fromFuture(loadModules(services.api));
});

Future<FarmModules> loadModules(ApiClient api) async {
  try {
    return FarmModules.fromJson(await api.get('/api/v1/settings/modules') as Map<String, dynamic>);
  } on Object {
    // Offline or an older server: nothing extra.
    return FarmModules.none;
  }
}

Future<FarmModules> saveModules(
  ApiClient api, {
  required bool leases,
  required bool fertilising,
  required int? version,
}) async => FarmModules.fromJson(
  await api.put(
    '/api/v1/admin/settings/modules',
    body: {'version': version, 'leases': leases, 'fertilising': fertilising},
  ) as Map<String, dynamic>,
);
