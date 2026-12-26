import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/work/motion.dart';

void main() {
  group('MotionWindow (ADR-108)', () {
    test('turn rate about the vertical axis, however the phone lies', () {
      // Phone flat, screen up: gravity reaction along +z; left turn = +z rotation.
      final flat = MotionWindow();
      for (var i = 0; i < 10; i++) {
        flat
          ..addAcceleration(0, 0, 9.81)
          ..addRotation(0, 0, math.pi / 18); // 10 °/s
      }
      expect(flat.take().yawRateDps, closeTo(10, 1e-9));

      // Phone upright in a holder (gravity along +y): the same left turn shows
      // on the y axis; rotation about the other axes is not yaw.
      final upright = MotionWindow();
      for (var i = 0; i < 10; i++) {
        upright
          ..addAcceleration(0, 9.81, 0)
          ..addRotation(math.pi, -math.pi / 18, 0);
      }
      expect(upright.take().yawRateDps, closeTo(-10, 1e-9));
    });

    test('vibration is the spread of the acceleration, reset on every take', () {
      final w = MotionWindow();
      for (final a in [9.0, 11.0, 9.0, 11.0]) {
        w.addAcceleration(0, 0, a);
      }
      final first = w.take();
      expect(first.vibrationMps2, closeTo(1, 1e-9));
      expect(first.yawRateDps, isNull);
      expect(w.take(), (yawRateDps: null, vibrationMps2: null));
    });
  });
}
