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

  @override
  String get mapStyleMap => 'Map';

  @override
  String get mapStyleAerial => 'Aerial';

  @override
  String get menuProbes => 'Test entries';

  @override
  String get plotsTitle => 'Plots';

  @override
  String get plotsEmpty => 'No plots yet.';

  @override
  String plotsSummary(int count, String area) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count plots',
      one: '1 plot',
    );
    return '$_temp0 · $area';
  }

  @override
  String get plotsFilterAll => 'All';

  @override
  String get plotKindVineyard => 'Vineyard';

  @override
  String get plotKindArable => 'Arable';

  @override
  String get plotsViewMap => 'Map';

  @override
  String get plotsViewList => 'List';

  @override
  String get plotsShowParcels => 'Show parcels';

  @override
  String get plotsSearch => 'Search plot';

  @override
  String get plotAdd => 'Schlag anlegen';

  @override
  String get plotNeedsReview => 'Check outline';

  @override
  String get plotNeedsReviewHint =>
      'Nur ein Teil eines Flurstücks gehört zu diesem Schlag. Bitte den Umriss auf der Karte nachzeichnen.';

  @override
  String get plotStatusCleared => 'gerodet';

  @override
  String get plotName => 'Name';

  @override
  String get plotKind => 'Nutzung';

  @override
  String get plotVariety => 'Variety';

  @override
  String get plotVarietyNone => 'keine';

  @override
  String get plotRootstock => 'Unterlage';

  @override
  String get plotPlantingYear => 'Pflanzjahr';

  @override
  String get plotRowCount => 'Zeilen';

  @override
  String get plotRowSpacing => 'Zeilenbreite (m)';

  @override
  String get plotVineSpacing => 'Stockabstand (m)';

  @override
  String get plotRowAzimuth => 'Zeilenrichtung (°)';

  @override
  String get plotTrainingSystem => 'Erziehung';

  @override
  String get plotCrop => 'Crop';

  @override
  String plotCropIn(int season) {
    return 'Crop $season';
  }

  @override
  String get plotCropNone => 'nicht eingetragen';

  @override
  String get plotNotes => 'Notizen';

  @override
  String get plotStatus => 'Status';

  @override
  String get plotAreaCalc => 'Area (measured)';

  @override
  String get plotAreaOfficial => 'Fläche (Kataster)';

  @override
  String get plotValidFrom => 'Gültig seit';

  @override
  String get plotParcels => 'Parcels';

  @override
  String get plotNoParcels => 'Keine Flurstücke zugeordnet.';

  @override
  String get plotCrops => 'Kulturen je Jahr';

  @override
  String get plotAddCrop => 'Kultur eintragen';

  @override
  String get plotCropSeason => 'Erntejahr';

  @override
  String get plotCropEppo => 'EPPO-Code';

  @override
  String get plotCropName => 'Kultur';

  @override
  String get plotEdit => 'Angaben bearbeiten';

  @override
  String get plotEditParcels => 'Flurstücke bearbeiten';

  @override
  String get plotEditOutline => 'Umriss bearbeiten';

  @override
  String get plotNewPeriod => 'Neuer Zeitraum';

  @override
  String get plotNewPeriodHint =>
      'Für Rodung, Neupflanzung oder eine geänderte Fläche. Der bisherige Stand bleibt für alte Buchungen erhalten.';

  @override
  String get plotNewPeriodFrom => 'Neuer Zeitraum ab';

  @override
  String get parcelDistrict => 'District';

  @override
  String get parcelDistrictSearch => 'Gemarkung suchen';

  @override
  String get parcelNumber => 'Parcel';

  @override
  String get parcelNumbers => 'Flurstücksnummern';

  @override
  String get parcelNumbersHint => 'z. B. 447, 448, 1230/2';

  @override
  String get parcelLookup => 'Flurstücke suchen';

  @override
  String parcelNotFound(String numbers) {
    return 'Nicht im Kataster gefunden: $numbers';
  }

  @override
  String get parcelShare => 'Anteil (m²)';

  @override
  String get parcelArea => 'Flurstück (m²)';

  @override
  String get parcelSite => 'Site';

  @override
  String get parcelOwned => 'Eigentum';

  @override
  String get parcelLeased => 'Pacht';

  @override
  String get parcelCooperative => 'ZGM';

  @override
  String get parcelPartial => 'Teilfläche';

  @override
  String get parcelRemove => 'Entfernen';

  @override
  String get outlineTitle => 'Umriss bearbeiten';

  @override
  String get outlineHelpEdit =>
      'Punkte verschieben. Antippen eines Zwischenpunkts fügt einen Punkt ein, langes Drücken löscht ihn.';

  @override
  String get outlineHelpDraw => 'Punkte des neuen Umrisses nacheinander auf die Karte tippen.';

  @override
  String get outlineDraw => 'Neu zeichnen';

  @override
  String get outlineUndo => 'Letzten Punkt entfernen';

  @override
  String get outlineReset => 'Auf Flurstücke zurücksetzen';

  @override
  String get outlineTooFewPoints => 'Ein Umriss braucht mindestens drei Punkte.';

  @override
  String get saved => 'Gespeichert.';

  @override
  String get add => 'Hinzufügen';

  @override
  String get versionConflict => 'Jemand hat den Schlag inzwischen geändert. Bitte neu laden.';

  @override
  String get yes => 'yes';

  @override
  String get no => 'no';
}
