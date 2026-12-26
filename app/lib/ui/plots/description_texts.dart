import '../../core/units.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../../plots/plot_description.dart';

/// "2 Halbbögen", "Kordon" or the farm's own wording (ADR-099).
String? trainingText(AppLocalizations l10n, String? training, int? canes) => switch (training) {
  null => null,
  'flat_bow' => canes == null ? l10n.trainingFlatBow : l10n.trainingFlatBowCount(canes),
  'half_bow' => canes == null ? l10n.trainingHalfBow : l10n.trainingHalfBowCount(canes),
  'cordon' => l10n.trainingCordon,
  'minimal' => l10n.trainingMinimal,
  'reverse' => l10n.trainingReverse,
  _ => training,
};

/// A training group of the farm comparison: both bows together (ADR-099).
String groupText(AppLocalizations l10n, String group) =>
    group == 'bow' ? l10n.trainingBow : trainingText(l10n, group, null) ?? group;

/// Built-in soil management or tillage, or the farm's own wording.
String? soilText(AppLocalizations l10n, String? soil) => switch (soil) {
  null => null,
  'all_green' => l10n.soilAllGreen,
  'alternate_green' => l10n.soilAlternateGreen,
  'all_open' => l10n.soilAllOpen,
  'plough' => l10n.tillagePlough,
  'mulch_till' => l10n.tillageMulch,
  'direct_drill' => l10n.tillageDirect,
  _ => soil,
};

/// The answer about the catch crop, or the farm's own wording (ADR-109).
String? catchCropText(AppLocalizations l10n, String? value) => switch (value) {
  null || '' => null,
  noCatchCrop => l10n.catchCropNone,
  'abgefrorene Nichtleguminose' => l10n.catchCropFrozen,
  'Herbst-eingearb. Nichtlegumin.' => l10n.catchCropAutumn,
  'Frühjahr-eingearb. Nichtlegumin.' => l10n.catchCropSpring,
  'abgefrorene Leguminose' => l10n.catchCropLegumeFrozen,
  'Herbst-eingearb. Leguminose' => l10n.catchCropLegumeAutumn,
  'Frühjahr-eingearb. 50%-Leguminose' => l10n.catchCropHalfLegumeSpring,
  'Frühjahr-eingearb. Leguminose' => l10n.catchCropLegumeSpring,
  'Futter-Nichtleguminose' => l10n.catchCropFodder,
  'Futterleguminose' => l10n.catchCropLegumeFodder,
  _ => value,
};

/// One line for a season, e.g. "2 Halbbögen · Jede 2. Gasse begrünt".
String seasonSummary(AppLocalizations l10n, PlotSeasonInfo s) {
  final parts = [
    ?trainingText(l10n, s.training, s.trainingCanes),
    ?soilText(l10n, s.soil),
    ?catchCropText(l10n, s.catchCrop),
  ];
  return parts.isEmpty ? l10n.descNone : parts.join(' · ');
}

String compassText(AppLocalizations l10n, String side) => switch (side) {
  'n' => l10n.compassN,
  'ne' => l10n.compassNE,
  'e' => l10n.compassE,
  'se' => l10n.compassSE,
  's' => l10n.compassS,
  'sw' => l10n.compassSW,
  'w' => l10n.compassW,
  _ => l10n.compassNW,
};

/// The estimate as label/value pairs.
List<(String, String)> shapeFacts(AppLocalizations l10n, PlotShape s, String locale) {
  String m(double v) => Units.decimal(v, locale, digits: 0);
  final source = switch (s.azimuthSource) {
    'entered' => l10n.shapeFromEntered,
    'tracks' => l10n.shapeFromTracks,
    _ => l10n.shapeFromOutline,
  };
  return [
    (l10n.shapeDirection, '${m(s.azimuthDeg)}° ($source)'),
    (l10n.shapeWidth, '${m(s.widthM)} m'),
    (l10n.shapeLength, '${m(s.extentM)} m'),
    if (s.rowCount != null)
      (
        l10n.shapeRowCount,
        s.rowCountSource == 'spacing'
            ? '${s.rowCount} (${l10n.shapeFromSpacing})'
            : '${s.rowCount}',
      ),
    if (s.rowMinM != null)
      (l10n.shapeRowLength, l10n.shapeRowRange(m(s.rowMinM!), m(s.rowMaxM!), m(s.rowMeanM!))),
    if (s.rowMetres != null) (l10n.shapeRowMetres, '${m(s.rowMetres!)} m'),
    if (s.vines != null) (l10n.shapeVines, '≈ ${s.vines}'),
    if (s.rowsM.isNotEmpty)
      (
        l10n.shapeTaper,
        s.tapers.isEmpty
            ? l10n.shapeNoTaper
            : [
                for (final t in s.tapers)
                  l10n.shapeTaperValue(compassText(l10n, t.side), t.shortRows, m(t.shortestM)),
              ].join('; '),
      ),
  ];
}
