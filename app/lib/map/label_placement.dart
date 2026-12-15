import 'package:flutter/painting.dart';

/// A label that wants to be drawn centred on [center] (screen pixels).
class LabelCandidate<K> {
  const LabelCandidate(this.key, this.center, this.size);

  final K key;
  final Offset center;
  final Size size;

  Rect get rect => Rect.fromCenter(center: center, width: size.width, height: size.height);
}

/// The labels to draw so that none overlaps another: the candidates are taken
/// in the given order (most important first) and one that would touch a label
/// already placed is left out. Zooming in makes room and brings it back.
Set<K> placeLabels<K>(Iterable<LabelCandidate<K>> candidates, {double gap = 4}) {
  final placed = <Rect>[];
  final shown = <K>{};
  for (final c in candidates) {
    final rect = c.rect.inflate(gap / 2);
    if (placed.any(rect.overlaps)) continue;
    placed.add(rect);
    shown.add(c.key);
  }
  return shown;
}

/// Width of [text] as [OutlinedLabel] draws it in the font of [base] (the
/// app's text style), plus room for the outline.
double labelWidth(String text, double fontSize, {TextStyle? base, double max = 180}) {
  final painter = TextPainter(
    text: TextSpan(
      text: text,
      style: (base ?? const TextStyle()).copyWith(fontSize: fontSize, fontWeight: FontWeight.w700),
    ),
    maxLines: 1,
    textDirection: TextDirection.ltr,
  )..layout();
  final width = painter.width + 8;
  painter.dispose();
  return width > max ? max : width;
}
