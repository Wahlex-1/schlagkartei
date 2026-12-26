import '../../core/season.dart';
import '../../core/units.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import 'purpose_texts.dart';

String plotKindText(AppLocalizations l10n, PlotKind kind) => switch (kind) {
  PlotKind.vineyard => l10n.plotKindVineyard,
  PlotKind.arable => l10n.plotKindArable,
};

/// "Riesling · 38,6 a · 2013" or "Winterweizen 2026 · 1,20 ha".
String plotSubtitle(AppLocalizations l10n, PlotInfo plot, String locale) {
  final crop = plot.kind == PlotKind.arable
      ? switch (plot.cropIn(seasonOf(DateTime.now()))) {
          final c? => cropInfoTitle(l10n, c),
          null => plotKindText(l10n, plot.kind),
        }
      : plot.varietyName;
  return [
    ?crop,
    Units.area(plot.areaM2Calc, locale),
    if (plot.plantingYear != null) '${plot.plantingYear}',
    if (plot.status == PlotStatus.cleared) l10n.plotStatusCleared,
  ].join(' · ');
}
