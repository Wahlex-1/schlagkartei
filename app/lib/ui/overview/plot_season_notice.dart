import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/time.dart';
import '../../farm/farm_type.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../../plots/plot_description.dart';
import '../plots/plots_screen.dart';
import '../widgets/inset_group.dart';

/// From 1 November until every plot is answered for the season (ADR-109); only for
/// the farm management with the plot description on. Counted from the plots on
/// the device, so it also shows offline.
class PlotSeasonNotice extends ConsumerWidget {
  const PlotSeasonNotice({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plots = ref.watch(plotsProvider).value ?? const <PlotInfo>[];
    final today = AppTime.nowUtc().toLocal();
    final farm = ref.watch(farmTypeProvider).value ?? FarmType.all;
    final open = plotsOpenFor([
      for (final p in plots)
        if (farm.allows(p.kind)) p,
    ], today);
    if (open.isEmpty) return const SizedBox.shrink();
    final fields = open.where((p) => p.kind == PlotKind.arable).length;
    final vineyards = open.length - fields;
    final l10n = AppLocalizations.of(context);
    return InsetGroup(
      children: [
        ListTile(
          leading: Icon(Icons.edit_note, color: Theme.of(context).colorScheme.primary),
          title: Text(l10n.surveyCardTitle(currentWineYear(today))),
          subtitle: Text(
            fields == 0
                ? l10n.surveyCardBody(vineyards)
                : vineyards == 0
                ? l10n.surveyCardBodyArable(fields)
                : l10n.surveyCardBodyBoth(vineyards, fields),
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push('/plots/seasons'),
        ),
      ],
    );
  }
}
