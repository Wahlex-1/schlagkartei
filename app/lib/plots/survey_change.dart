import 'crop_purpose.dart';
import 'plot.dart';
import 'plot_description.dart';

/// What can be set for several plots at once in the yearly question.
enum SurveyField { crop, catchCrop, tillage, training, soil }

/// One value for several plots.
class SurveyChange {
  const SurveyChange.crop(CropKey this.crop) : field = SurveyField.crop, values = const {};
  const SurveyChange(this.field, this.values) : crop = null;

  final SurveyField field;
  final Map<String, Object?> values;
  final CropKey? crop;

  /// Sorts [plots] by what the change would do to them (ADR-115). `other` holds the
  /// plots where something else is entered; it must never be replaced unasked.
  ({List<SurveyPlot> empty, List<SurveyPlot> same, List<SurveyPlot> other}) sort(
    Iterable<SurveyPlot> plots,
  ) {
    final result = (empty: <SurveyPlot>[], same: <SurveyPlot>[], other: <SurveyPlot>[]);
    for (final p in plots) {
      (switch (_compare(p)) {
        null => result.empty,
        true => result.same,
        false => result.other,
      }).add(p);
    }
    return result;
  }

  /// Null where nothing is entered yet, else whether it is the same.
  bool? _compare(SurveyPlot p) {
    bool? value(String? entered, String key) =>
        (entered ?? '').isEmpty ? null : entered == values[key];
    final entry = p.entry;
    switch (field) {
      case SurveyField.crop:
        final now = p.crop;
        if (now == null) return null;
        if (now.cropEppoCode != crop!.code || now.cropName != crop!.name) return false;
        if (now.purpose == crop!.purpose) return true;
        // Only adds the intended use.
        return now.purpose == null ? null : false;
      case SurveyField.catchCrop:
        return value(entry?.catchCrop, 'catch_crop');
      case SurveyField.tillage || SurveyField.soil:
        return value(entry?.soil, 'soil');
      case SurveyField.training:
        final same = value(entry?.training, 'training');
        if (same != true || entry?.trainingCanes == values['training_canes']) return same;
        return entry?.trainingCanes == null ? null : false;
    }
  }
}

/// Whether last year's entry can fill something in: of an arable plot the tillage
/// only, crop and catch crop follow the rotation (ADR-109).
bool canCopyPrevious(SurveyPlot p) => p.kind == PlotKind.arable
    ? p.entry?.soil == null && p.previous?.soil != null
    : p.entry == null && p.previous != null;
