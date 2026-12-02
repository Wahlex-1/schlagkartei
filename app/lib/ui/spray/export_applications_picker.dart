import 'package:flutter/material.dart';

import '../../core/time.dart';
import '../../data/database.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../../products/product.dart';
import '../../spray/spray_application.dart';

/// Applications the export can contain: in the period (Berlin calendar days, start
/// counts), on one of [plotIds] if given, neither reversed nor reversals nor rejected;
/// newest first, as in the list.
List<SprayApplicationInfo> exportableApplications(
  Iterable<SprayApplicationInfo> all, {
  required DateTime from,
  required DateTime to,
  List<String>? plotIds,
}) {
  final reversed = reversedApplications(all);
  final first = DateTime.utc(from.year, from.month, from.day);
  final last = DateTime.utc(to.year, to.month, to.day);
  return [
    for (final a in all)
      if (!a.isReversal &&
          !reversed.contains(a.id) &&
          a.syncState != RowSyncState.rejected &&
          (plotIds == null || a.plots.any((p) => plotIds.contains(p.plotId))))
        if (AppTime.toBerlin(a.startedAt) case final local
            when !DateTime.utc(local.year, local.month, local.day).isBefore(first) &&
                !DateTime.utc(local.year, local.month, local.day).isAfter(last))
          a,
  ]..sort((a, b) => b.startedAt.compareTo(a.startedAt));
}

/// Lets the farm manager tick the applications to export, e.g. the ones an inspection
/// asks for. Returns the chosen ids, or null when cancelled.
Future<Set<String>?> showExportApplicationsPicker(
  BuildContext context, {
  required List<SprayApplicationInfo> applications,
  required Set<String> selected,
  required Map<String, PlotInfo> plots,
  required Map<String, ProductInfo> products,
}) => showDialog<Set<String>>(
  context: context,
  builder: (_) =>
      _Picker(applications: applications, selected: selected, plots: plots, products: products),
);

class _Picker extends StatefulWidget {
  const _Picker({
    required this.applications,
    required this.selected,
    required this.plots,
    required this.products,
  });

  final List<SprayApplicationInfo> applications;
  final Set<String> selected;
  final Map<String, PlotInfo> plots;
  final Map<String, ProductInfo> products;

  @override
  State<_Picker> createState() => _PickerState();
}

class _PickerState extends State<_Picker> {
  late final _chosen = {...widget.selected};

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final all = {for (final a in widget.applications) a.id};
    return AlertDialog(
      title: Text(l10n.exportChooseApplications),
      content: SizedBox(
        width: 480,
        height: 480,
        child: Column(
          children: [
            // Wraps on narrow phones instead of overflowing.
            Wrap(
              spacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(l10n.exportApplicationsCount(_chosen.length)),
                TextButton(
                  onPressed: () => setState(() => _chosen.addAll(all)),
                  child: Text(l10n.exportSelectAll),
                ),
                TextButton(
                  onPressed: () => setState(_chosen.clear),
                  child: Text(l10n.exportSelectNone),
                ),
              ],
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                children: [
                  for (final a in widget.applications)
                    CheckboxListTile(
                      value: _chosen.contains(a.id),
                      onChanged: (v) =>
                          setState(() => v ?? false ? _chosen.add(a.id) : _chosen.remove(a.id)),
                      title: Text(AppTime.formatDateTime(a.startedAt, locale)),
                      subtitle: Text(
                        [
                          [
                            for (final p in a.plots)
                              widget.plots[p.plotId]?.name ?? l10n.sprayUnknown,
                          ].join(', '),
                          [
                            for (final i in a.items)
                              widget.products[i.productId]?.name ??
                                  i.productName ??
                                  l10n.sprayUnknown,
                          ].join(', '),
                        ].join('\n'),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                      isThreeLine: true,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(
          onPressed: _chosen.isEmpty ? null : () => Navigator.pop(context, _chosen),
          child: Text(l10n.exportApply),
        ),
      ],
    );
  }
}
