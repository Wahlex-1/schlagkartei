import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client.dart';
import '../auth/auth_controller.dart';
import '../data/database.dart';

/// Optional parts of the Schlagkartei a farm switches on (ADR-089, ADR-093).
/// Switching off only hides them; the data stay on the server. The defaults are
/// those of a new installation and also hold while nothing is known (offline,
/// older server), so nothing disappears by mistake.
class FarmModules {
  const FarmModules({
    this.leases = false,
    this.fertilising = false,
    this.spray = true,
    this.stock = true,
    this.machines = true,
    this.alerts = true,
    this.gps = true,
    this.costs = false,
    this.research = true,
    this.weingut = false,
    this.assistant = false,
    this.plotDescription = false,
    this.harvest = true,
    this.version,
  });

  factory FarmModules.fromJson(Map<String, dynamic> j) {
    const d = FarmModules.defaults;
    bool get(String key, bool fallback) => j[key] as bool? ?? fallback;
    return FarmModules(
      leases: get('leases', d.leases),
      fertilising: get('fertilising', d.fertilising),
      spray: get('spray', d.spray),
      stock: get('stock', d.stock),
      machines: get('machines', d.machines),
      alerts: get('alerts', d.alerts),
      gps: get('gps', d.gps),
      // An older server without the switch shows costs as before.
      costs: get('costs', !j.containsKey('spray')),
      research: get('research', d.research),
      weingut: get('weingut', d.weingut),
      assistant: get('assistant', d.assistant),
      plotDescription: get('plot_description', d.plotDescription),
      // An older server cannot take a harvest.
      harvest: get('harvest', false),
      version: j['version'] as int?,
    );
  }

  static const defaults = FarmModules();

  /// Leases, plough swaps and their agreements.
  final bool leases;

  /// Fertilising after the DüV: need, plans, records, export (ADR-091).
  final bool fertilising;

  /// Plant protection: plans with tank calculator, applications, export.
  final bool spray;

  /// Stock of products.
  final bool stock;

  /// Machines with operating hours, maintenance and defects.
  final bool machines;

  /// Damage, infestation and scouting reports.
  final bool alerts;

  /// GPS while working, track lines, live position of colleagues.
  final bool gps;

  /// Cost rates, machine rate, costs in the reports.
  final bool costs;

  /// Farm comparison: joining is still asked for (ADR-094).
  final bool research;

  /// Reconciliation with a Weingut.db from the iMac.
  final bool weingut;

  /// KI-Assistent with the farm's own API key; sends data to the provider (ADR-095).
  final bool assistant;

  /// Plot description: rootstock, rows, estimated row lengths, yearly training and
  /// soil management per wine year (ADR-099).
  final bool plotDescription;

  /// Harvest: loads with their weight per plot (ADR-131).
  final bool harvest;

  /// Null while nothing is stored.
  final int? version;

  /// As stored on devices and sent to the server.
  Map<String, Object> toJson() => {
    'leases': leases,
    'fertilising': fertilising,
    'spray': spray,
    'stock': stock,
    'machines': machines,
    'alerts': alerts,
    'gps': gps,
    'costs': costs,
    'research': research,
    'weingut': weingut,
    'assistant': assistant,
    'plot_description': plotDescription,
    'harvest': harvest,
  };

  FarmModules copyWith(Map<String, bool> changes) =>
      FarmModules.fromJson({...toJson(), ...changes, 'version': ?version});
}

/// The modules; on mobile from the pulled settings, on the web from the API.
final farmModulesProvider = StreamProvider<FarmModules>((ref) {
  final services = ref.watch(servicesProvider);
  if (services == null) return Stream.value(FarmModules.defaults);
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
    return FarmModules.defaults;
  }
}

Future<FarmModules> saveModules(ApiClient api, FarmModules modules) async => FarmModules.fromJson(
  await api.put(
    '/api/v1/admin/settings/modules',
    body: {'version': modules.version, ...modules.toJson()},
  ) as Map<String, dynamic>,
);
