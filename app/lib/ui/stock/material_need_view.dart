import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/auth_controller.dart';
import '../../auth/session.dart';
import '../../farm/modules.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../../products/product.dart';
import '../../stock/material_need.dart';
import '../../tasks/task.dart';
import '../../tasks/task_record.dart';
import '../../work/work_master.dart';
import '../fertilising/fert_texts.dart';
import '../plots/plots_screen.dart';
import '../products/products_screen.dart';
import '../spray/spray_texts.dart';
import '../tasks/record_flow.dart';
import '../tasks/task_texts.dart';
import '../work/work_session_texts.dart';
import 'stock_section.dart';
import 'stock_texts.dart';

/// Whether this person sees stock figures here: not without the stock module, not
/// as a seasonal worker (docs/SPEC.md §2), in the browser only as `admin`, because
/// the server gives the stock to nobody else.
final stockVisibleProvider = Provider<bool>((ref) {
  final services = ref.watch(servicesProvider);
  final modules = ref.watch(farmModulesProvider).value ?? FarmModules.defaults;
  if (services == null || !modules.stock) return false;
  return services.session.isAdmin ||
      (services.db != null && services.session.user.role != Role.seasonal);
});

Map<String, ProductInfo> _productsById(List<ProductInfo>? all) => {
  for (final p in all ?? const <ProductInfo>[]) p.id: p,
};

/// Needs of all open tasks with materials this person sees, from the data on this device.
final openTaskNeedsProvider = Provider<List<TaskNeed>>((ref) {
  final modules = ref.watch(farmModulesProvider).value ?? FarmModules.defaults;
  final plots = {for (final p in ref.watch(plotsProvider).value ?? const <PlotInfo>[]) p.id: p};
  final types = ref.watch(workTypesProvider).value ?? const <WorkTypeInfo>[];
  return openTaskNeeds(
    ref.watch(tasksProvider).value ?? const <TaskInfo>[],
    kindOf: (t) => recordKindOf(t, types, modules),
    progress: ref.watch(taskProgressProvider),
    records: ref.watch(taskRecordsProvider),
    areasM2: plotAreasM2(plots.keys, plots),
    products: _productsById(ref.watch(productsProvider).value),
  );
});

/// Table "needed, in stock, for other open ones, still to buy" of one task
/// (ADR-110). Without access to the stock only what is needed; empty without a need
/// and for seasonal workers. [products] adds ones the list does not hold yet.
class MaterialNeedCard extends ConsumerWidget {
  const MaterialNeedCard({required this.need, this.products = const {}, super.key});

  final TaskNeed need;
  final Map<String, ProductInfo> products;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(servicesProvider)?.session.user.role ?? Role.seasonal;
    if (role == Role.seasonal) return const SizedBox.shrink();
    final stock = ref.watch(stockVisibleProvider) ? ref.watch(stockProvider).value : null;
    final rows = materialNeeds(
      need: need,
      open: ref.watch(openTaskNeedsProvider),
      products: {...products, ..._productsById(ref.watch(productsProvider).value)},
      stock: stock,
    );
    if (rows.isEmpty) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.needTitle, style: theme.textTheme.titleMedium),
            Text(l10n.needOpenPlots, style: theme.textTheme.bodySmall),
            for (final (i, row) in rows.indexed) ...[
              if (i > 0) const Divider(),
              const SizedBox(height: 8),
              _NeedRow(row),
            ],
          ],
        ),
      ),
    );
  }
}

class _NeedRow extends StatelessWidget {
  const _NeedRow(this.row);

  final MaterialNeed row;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);
    final p = row.product;
    String quantity(double v) => quantityText(v, p.unit, l10n, locale);
    final toBuy = row.toBuy;
    final short = (toBuy ?? 0) > 0;

    Widget line(String label, String value, {TextStyle? style}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(label, style: style)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(value, style: style, textAlign: TextAlign.end),
          ),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(p.name, style: theme.textTheme.titleSmall),
        line(
          l10n.needNeeded,
          row.neededKg == null ? quantity(row.needed) : kg(row.neededKg!, locale, digits: 1),
        ),
        if (row.stock case final stock?) line(l10n.needStock, quantity(stock)),
        if (row.stock != null && row.others > 0) line(l10n.needOthers, quantity(row.others)),
        if (toBuy != null)
          line(
            l10n.needToBuy,
            !short
                ? l10n.needEnough
                : switch (row.packages) {
                    final count? => l10n.needPackages(
                      quantity(toBuy),
                      count,
                      quantity(p.packageSize!),
                    ),
                    null => quantity(toBuy),
                  },
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: short ? theme.colorScheme.error : null,
            ),
          ),
        if (row.neededKg != null)
          Text(
            unconvertibleText(l10n, p),
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
          )
        else if (row.stock != null && row.othersIncomplete)
          Text(
            l10n.needOthersIncomplete,
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
          ),
      ],
    );
  }
}

/// Why kg of [product] cannot be told in its stock unit.
String unconvertibleText(AppLocalizations l10n, ProductInfo product) =>
    product.unit == ProductUnit.pcs ? l10n.productPiecesNoStock : l10n.productDensityMissing;

/// The table for a saved task with materials; empty once it is done.
class SavedTaskNeedCard extends ConsumerWidget {
  const SavedTaskNeedCard({required this.taskId, super.key});

  final String taskId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final need = ref.watch(openTaskNeedsProvider).where((n) => n.taskId == taskId).firstOrNull;
    return need == null ? const SizedBox.shrink() : MaterialNeedCard(need: need);
  }
}
