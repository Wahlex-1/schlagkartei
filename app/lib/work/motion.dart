import 'dart:math' as math;

import 'package:sensors_plus/sensors_plus.dart';

/// Motion values between two GPS points of the study recording (ADR-108).
typedef MotionSummary = ({double? yawRateDps, double? vibrationMps2});

/// Turn rate about the vertical axis and shaking, from the phone's gyroscope and
/// accelerometer, whatever way the phone lies: the gyroscope's rotation is
/// projected onto the gravity direction, which a low-pass filter takes from the
/// accelerometer. Positive yaw rate = left turn (counter-clockwise seen from
/// above), the sign convention of both platforms' sensors.
class MotionWindow {
  /// Share of each new accelerometer sample in the gravity estimate.
  static const gravitySmoothing = 0.05;

  var _gx = 0.0, _gy = 0.0, _gz = 0.0;
  var _hasGravity = false;

  var _yawSum = 0.0;
  var _yawCount = 0;
  var _magnitudeSum = 0.0;
  var _magnitudeSquares = 0.0;
  var _magnitudeCount = 0;

  /// Acceleration including gravity, m/s².
  void addAcceleration(double x, double y, double z) {
    if (_hasGravity) {
      _gx += gravitySmoothing * (x - _gx);
      _gy += gravitySmoothing * (y - _gy);
      _gz += gravitySmoothing * (z - _gz);
    } else {
      _gx = x;
      _gy = y;
      _gz = z;
      _hasGravity = true;
    }
    final magnitude = math.sqrt(x * x + y * y + z * z);
    _magnitudeSum += magnitude;
    _magnitudeSquares += magnitude * magnitude;
    _magnitudeCount++;
  }

  /// Rotation rate about the phone's axes, rad/s.
  void addRotation(double x, double y, double z) {
    final g = math.sqrt(_gx * _gx + _gy * _gy + _gz * _gz);
    if (!_hasGravity || g < 1) return;
    _yawSum += (x * _gx + y * _gy + z * _gz) / g;
    _yawCount++;
  }

  /// The values since the previous call; null where no sample came.
  MotionSummary take() {
    final yaw = _yawCount == 0 ? null : _yawSum / _yawCount * 180 / math.pi;
    double? vibration;
    if (_magnitudeCount >= 2) {
      final mean = _magnitudeSum / _magnitudeCount;
      vibration = math.sqrt(math.max(0, _magnitudeSquares / _magnitudeCount - mean * mean));
    }
    _yawSum = 0;
    _yawCount = 0;
    _magnitudeSum = 0;
    _magnitudeSquares = 0;
    _magnitudeCount = 0;
    return (yawRateDps: yaw, vibrationMps2: vibration);
  }
}

/// The phone's motion sensors; behind an interface so the recorder is tested
/// without a device.
abstract class MotionSource {
  /// Feeds [window] until the returned function is called.
  Future<void> Function() feed(MotionWindow window);
}

/// About 50 samples a second from the free sensors_plus package. No permission
/// is needed for the raw sensors on Android or iOS.
class SensorsMotionSource implements MotionSource {
  static const period = Duration(milliseconds: 20);

  @override
  Future<void> Function() feed(MotionWindow window) {
    final acceleration = accelerometerEventStream(
      samplingPeriod: period,
    ).listen((e) => window.addAcceleration(e.x, e.y, e.z), onError: (Object _) {});
    final rotation = gyroscopeEventStream(
      samplingPeriod: period,
    ).listen((e) => window.addRotation(e.x, e.y, e.z), onError: (Object _) {});
    return () async {
      await acceleration.cancel();
      await rotation.cancel();
    };
  }
}
