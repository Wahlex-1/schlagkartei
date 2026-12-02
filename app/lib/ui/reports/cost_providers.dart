import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/auth_controller.dart';
import '../../reports/machine_costs.dart';
import '../products/product_texts.dart';

/// All sets of machine defaults; admin, online (ADR-077).
final costDefaultsProvider = FutureProvider.autoDispose<List<CostDefaultsInfo>>((ref) async {
  final api = ref.watch(servicesProvider)?.reports;
  return api == null ? const [] : api.costDefaults();
});

/// The set valid today.
final currentCostDefaultsProvider = Provider.autoDispose<CostDefaultsInfo?>((ref) {
  final all = ref.watch(costDefaultsProvider).value;
  return all == null ? null : defaultsOn(all, berlinToday());
});

/// How each machine's rate comes about today, by machine id.
final machineRatesProvider = FutureProvider.autoDispose<Map<String, MachineRateInfo>>((ref) async {
  final api = ref.watch(servicesProvider)?.reports;
  if (api == null) return const {};
  return {for (final r in await api.machineRates()) r.machineId: r};
});
