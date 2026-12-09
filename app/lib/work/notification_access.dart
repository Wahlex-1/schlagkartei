import 'package:flutter/services.dart';

/// Asks Android 13+ for permission to show notifications, so the GPS work
/// notification is visible (Google Play requires it for the location
/// foreground service). Native side in MainActivity.kt.
const notificationChannel = MethodChannel('de.wahlgbr.schlagkartei/notifications');

/// True when notifications may be shown. Never throws: a refusal or a
/// missing native side (tests, other platforms) only hides the notification,
/// the work itself still runs.
Future<bool> requestNotificationAccess([MethodChannel channel = notificationChannel]) async {
  try {
    return await channel.invokeMethod<bool>('request') ?? false;
  } on PlatformException {
    return false;
  } on MissingPluginException {
    return false;
  }
}
