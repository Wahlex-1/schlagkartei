import 'dart:async';

import 'package:flutter/foundation.dart';

import 'gps_assignment.dart';
import 'gps_live.dart';

/// "Where am I?" on the map (ADR-044): the position only while switched on and
/// the app is in front. It is shown, never stored or sent, so it is no
/// tracking in the sense of rule 6.
class WhereAmI extends ChangeNotifier {
  WhereAmI(this._source);

  final LocationSource? _source;
  StreamSubscription<TrackPoint>? _sub;

  /// The latest position; null until the first fix or when off.
  TrackPoint? get position => _position;
  TrackPoint? _position;

  bool get on => _sub != null;

  /// Called on the first fix after switching on, e.g. to centre the map.
  void Function(TrackPoint)? onFirstFix;

  /// Switches on; the answer tells why not if permission is missing.
  Future<LocationAccess> start() async {
    final source = _source;
    if (source == null) return LocationAccess.denied;
    if (on) return LocationAccess.granted;
    final access = await source.ensureAccess();
    if (access != LocationAccess.granted || on) return access;
    _sub = source.foregroundPositions().listen((p) {
      final first = _position == null;
      _position = p;
      if (first) onFirstFix?.call(p);
      notifyListeners();
    });
    notifyListeners();
    return access;
  }

  void stop() {
    if (!on) return;
    unawaited(_sub?.cancel());
    _sub = null;
    _position = null;
    notifyListeners();
  }

  @override
  void dispose() {
    unawaited(_sub?.cancel());
    super.dispose();
  }
}
