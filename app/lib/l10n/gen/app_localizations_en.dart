// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Schlagkartei';

  @override
  String get loading => 'Loading …';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get close => 'Close';

  @override
  String get errorNetwork => 'No connection to the server.';

  @override
  String errorGeneric(String message) {
    return 'Something went wrong: $message';
  }

  @override
  String get enrollTitle => 'Sign in device';

  @override
  String get enrollHint => 'Scan the sign-in code shown to you by the farm management.';

  @override
  String get enrollPasteLink => 'Paste link';

  @override
  String get enrollLinkLabel => 'Sign-in link';

  @override
  String get enrollInvalidCode => 'This is not a valid sign-in code.';

  @override
  String get enrollFailed =>
      'The sign-in code has expired or was already used. Please ask for a new one.';

  @override
  String get enrollInProgress => 'Signing in device …';

  @override
  String get enrollCameraUnavailable =>
      'No access to the camera. You can also paste the sign-in link.';

  @override
  String get loginTitle => 'Sign in';

  @override
  String get loginUsername => 'Username';

  @override
  String get loginPassword => 'Password';

  @override
  String get loginButton => 'Sign in';

  @override
  String get loginFailed => 'Wrong username or password.';

  @override
  String get deviceRevoked => 'This device has been blocked. All local data was deleted.';

  @override
  String get loggedOut => 'You have been signed out.';

  @override
  String get homeTitle => 'Test entries';

  @override
  String get homeEmpty => 'No entries yet.';

  @override
  String get probeAdd => 'Add test entry';

  @override
  String get probeNoteLabel => 'Note';

  @override
  String get probeStatusPending => 'Not sent yet';

  @override
  String get probeStatusSynced => 'Synced';

  @override
  String probeStatusRejected(String reason) {
    return 'Rejected by the server: $reason';
  }

  @override
  String probeCreatedBy(String time, String name) {
    return '$time · $name';
  }

  @override
  String get syncNow => 'Sync now';

  @override
  String syncPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries not sent',
      one: '1 entry not sent',
    );
    return '$_temp0';
  }

  @override
  String get syncAllDone => 'Everything synced';

  @override
  String get syncOffline => 'Offline – will be sent later';

  @override
  String get syncFailed => 'Sync failed';

  @override
  String syncLastRun(String time) {
    return 'Last synced: $time';
  }

  @override
  String get menuAdmin => 'Administration';

  @override
  String get menuLogout => 'Sign out';

  @override
  String get logoutConfirmTitle => 'Sign out?';

  @override
  String get logoutConfirmBody => 'All data on this device will be deleted.';

  @override
  String logoutPendingBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries have not been sent and will be lost.',
      one: '1 entry has not been sent and will be lost.',
    );
    return '$_temp0 Sign out anyway?';
  }

  @override
  String get adminUsersTitle => 'People';

  @override
  String get adminAddUser => 'Add person';

  @override
  String get adminDisplayName => 'Name';

  @override
  String get adminRole => 'Role';

  @override
  String get adminLanguage => 'Language';

  @override
  String get roleAdmin => 'Farm management';

  @override
  String get roleStaff => 'Permanent staff';

  @override
  String get roleSeasonal => 'Seasonal worker';

  @override
  String get adminInactive => 'inactive';

  @override
  String get adminCreateCode => 'Create sign-in code';

  @override
  String get adminCodeHint => 'Scan with the Schlagkartei app on the person\'s device.';

  @override
  String adminCodeValidUntil(String time) {
    return 'Valid until $time, single use';
  }

  @override
  String get adminCodeExpired => 'Code expired';

  @override
  String get adminDevices => 'Devices';

  @override
  String get adminNoDevices => 'No devices signed in.';

  @override
  String get adminRevoke => 'Block';

  @override
  String adminRevokeConfirm(String name) {
    return 'Block device “$name”? Its data will be deleted on next contact.';
  }

  @override
  String adminRevokedAt(String time) {
    return 'Blocked on $time';
  }

  @override
  String adminLastSeen(String time) {
    return 'Last active: $time';
  }

  @override
  String get adminNeverSeen => 'Not active yet';
}
