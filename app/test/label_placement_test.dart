import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/map/label_placement.dart';

void main() {
  test('a label touching one placed before is left out', () {
    final shown = placeLabels([
      const LabelCandidate('gross', Offset(100, 100), Size(120, 24)),
      const LabelCandidate('daneben', Offset(150, 110), Size(120, 24)),
      const LabelCandidate('weit weg', Offset(100, 200), Size(120, 24)),
    ]);

    expect(shown, {'gross', 'weit weg'});
  });

  test('labels just apart are all shown', () {
    final shown = placeLabels([
      const LabelCandidate(1, Offset(0, 0), Size(100, 20)),
      const LabelCandidate(2, Offset(0, 30), Size(100, 20)),
    ]);

    expect(shown, {1, 2});
  });

  test('label width follows the text up to the limit', () {
    expect(labelWidth('Rans', 13), lessThan(labelWidth('Krummer Weg Riesling', 13)));
    expect(labelWidth('x' * 200, 13), 180);
  });
}
