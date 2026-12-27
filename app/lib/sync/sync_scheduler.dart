import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';

import 'sync_service.dart';

/// Decides when to sync (docs/SPEC.md §5): app start, return to foreground,
/// network available again, after local writes, manually and periodically
/// while the app is in the foreground.
class SyncScheduler {
  SyncScheduler(
    this._sync, {
    this.interval = const Duration(minutes: 5),
    this.debounce = const Duration(seconds: 2),
  });

  final SyncService _sync;
  final Duration interval;
  final Duration debounce;

  /// A write may ask from inside a transaction; the sync must not run in its zone.
  final Zone _zone = Zone.current;

  Timer? _periodic;
  Timer? _debounced;
  StreamSubscription<List<ConnectivityResult>>? _connectivity;
  AppLifecycleListener? _lifecycle;

  void start() {
    _lifecycle = AppLifecycleListener(
      onResume: () {
        _startPeriodic();
        _trigger();
      },
      onPause: () => _periodic?.cancel(),
    );
    _connectivity = Connectivity().onConnectivityChanged.listen((results) {
      if (results.any((r) => r != ConnectivityResult.none)) _trigger();
    });
    _startPeriodic();
    _trigger();
  }

  /// After a local write: sync shortly, coalescing several quick writes.
  void requestSoon() {
    _debounced?.cancel();
    _debounced = _zone.run(() => Timer(debounce, _trigger));
  }

  /// Manual sync button.
  Future<SyncReport> runNow() => _sync.run();

  void _startPeriodic() {
    _periodic?.cancel();
    _periodic = Timer.periodic(interval, (_) => _trigger());
  }

  void _trigger() {
    // Errors are reported through SyncService.reports; a revoked device is
    // handled by the ApiClient callback.
    unawaited(_sync.run().then((_) {}, onError: (Object _) {}));
  }

  void dispose() {
    _periodic?.cancel();
    _debounced?.cancel();
    unawaited(_connectivity?.cancel());
    _lifecycle?.dispose();
  }
}
