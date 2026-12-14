import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/time.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../../plots/plot_description.dart';
import '../plots/plots_screen.dart';
import '../widgets/inset_group.dart';

/// From 1 March until every plot has this wine year's values (ADR-099); only for
/// the farm management with the plot description on. Counted from the plots on
/// the device, so it also shows offline.
class PlotSeasonNotice extends ConsumerWidget {
  const PlotSeasonNotice({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plots = ref.watch(plotsProvider).value ?? const <PlotInfo>[];
    final today = AppTime.nowUtc().toLocal();
    final open = plotsOpenFor(plots, today);
    if (open.isEmpty) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    return InsetGroup(
      children: [
        ListTile(
          leading: Icon(Icons.edit_note, color: Theme.of(context).colorScheme.primary),
          title: Text(l10n.surveyCardTitle(currentWineYear(today))),
          subtitle: Text(l10n.surveyCardBody(open.length)),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push('/plots/seasons'),
        ),
      ],
    );
  }
}
