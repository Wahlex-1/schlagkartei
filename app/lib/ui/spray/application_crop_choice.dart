import 'package:flutter/material.dart';

import '../../core/season.dart';
import '../../core/time.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../../spray/plan_checks.dart';
import '../plots/purpose_texts.dart';
import '../widgets/sheet.dart';

/// Asks which crop a treatment belongs to while the standing and the next crop are
/// both possible, and says so when only the next one is entered (ADR-109).
class ApplicationCropChoice extends StatelessWidget {
  const ApplicationCropChoice({
    required this.plot,
    required this.day,
    required this.season,
    required this.onChanged,
    super.key,
  });

  final PlotInfo plot;
  final DateTime day;

  /// The season chosen so far.
  final int? season;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final choices = cropChoices(plot, day);
    final l10n = AppLocalizations.of(context);
    final current = seasonOf(AppTime.toBerlin(day));
    if (choices.length == 1 && choices.single.season != current) {
      return Padding(
        padding: const EdgeInsets.only(left: 16, bottom: 8),
        child: Text(
          l10n.applCropNext(current, cropInfoTitle(l10n, choices.single)),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      );
    }
    if ({for (final c in choices) (c.cropEppoCode, c.grownFor)}.length < 2) {
      return const SizedBox.shrink();
    }
    final chosen = choices.any((c) => c.season == season) ? season : choices.first.season;
    return Padding(
      padding: const EdgeInsets.only(left: 16, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.applCropChoice, style: Theme.of(context).textTheme.bodySmall),
          Wrap(
            spacing: 8,
            children: [
              for (final c in choices)
                ChoiceChip(
                  label: Text(l10n.applCropOption(cropInfoTitle(l10n, c), c.season)),
                  selected: c.season == chosen,
                  onSelected: (_) => onChanged(c.season),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Asks which crop of [plot] a treatment on [day] is for; null when it was closed.
Future<int?> pickCropSeason(BuildContext context, PlotInfo plot, DateTime day, int? season) =>
    showAppSheet<int>(
      context,
      builder: (context) => SheetForm(
        title: Text(plot.name),
        content: ApplicationCropChoice(
          plot: plot,
          day: day,
          season: season,
          onChanged: (season) => Navigator.pop(context, season),
        ),
      ),
    );
