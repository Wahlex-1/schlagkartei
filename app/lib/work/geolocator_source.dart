import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import 'gps_assignment.dart';
import 'gps_live.dart';

/// Position from the free geolocator package (ADR-035): on Android a foreground
/// service with a visible notification, on iOS background updates of a session
/// started in the foreground, with the blue indicator. "While in use" is enough.
class GeolocatorSource implements LocationSource {
  GeolocatorSource({required this.notificationTitle, required this.notificationText});

  final String notificationTitle;
  final String notificationText;

  @override
  Future<LocationAccess> ensureAccess() async {
    if (!await Geolocator.isLocationServiceEnabled()) return LocationAccess.serviceOff;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return switch (permission) {
      LocationPermission.always || LocationPermission.whileInUse => LocationAccess.granted,
      _ => LocationAccess.denied,
    };
  }

  @override
  Stream<TrackPoint> positions(GpsParams params) =>
      Geolocator.getPositionStream(locationSettings: _settings(params)).map(_point);

  @override
  Stream<TrackPoint> foregroundPositions() =>
      Geolocator.getPositionStream(locationSettings: const LocationSettings(distanceFilter: 2))
          .map(_point);

  static TrackPoint _point(Position p) => TrackPoint(
    ts: p.timestamp.toUtc(),
    lat: p.latitude,
    lon: p.longitude,
    accuracyM: p.accuracy,
    speedMps: p.speed >= 0 ? p.speed : null,
  );

  LocationSettings _settings(GpsParams params) => switch (defaultTargetPlatform) {
    TargetPlatform.android => AndroidSettings(
      distanceFilter: params.distanceM,
      intervalDuration: params.interval,
      foregroundNotificationConfig: ForegroundNotificationConfig(
        notificationTitle: notificationTitle,
        notificationText: notificationText,
        enableWakeLock: true,
        setOngoing: true,
      ),
    ),
    TargetPlatform.iOS => AppleSettings(
      distanceFilter: params.distanceM,
      activityType: ActivityType.otherNavigation,
      pauseLocationUpdatesAutomatically: false,
      allowBackgroundLocationUpdates: true,
      showBackgroundLocationIndicator: true,
    ),
    _ => LocationSettings(distanceFilter: params.distanceM),
  };
}
