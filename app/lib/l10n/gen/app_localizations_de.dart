// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'Schlagkartei';

  @override
  String get loading => 'Wird geladen …';

  @override
  String get save => 'Speichern';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get close => 'Schließen';

  @override
  String get errorNetwork => 'Keine Verbindung zum Server.';

  @override
  String errorGeneric(String message) {
    return 'Etwas ist schiefgelaufen: $message';
  }

  @override
  String get enrollTitle => 'Gerät anmelden';

  @override
  String get enrollHint => 'Scanne den Anmeldecode, den dir die Betriebsleitung zeigt.';

  @override
  String get enrollPasteLink => 'Link einfügen';

  @override
  String get enrollLinkLabel => 'Anmelde-Link';

  @override
  String get enrollInvalidCode => 'Das ist kein gültiger Anmeldecode.';

  @override
  String get enrollFailed =>
      'Der Anmeldecode ist abgelaufen oder wurde schon benutzt. Bitte einen neuen anfordern.';

  @override
  String get enrollInProgress => 'Gerät wird angemeldet …';

  @override
  String get enrollCameraUnavailable =>
      'Kein Zugriff auf die Kamera. Du kannst den Anmelde-Link auch einfügen.';

  @override
  String get loginTitle => 'Anmelden';

  @override
  String get loginUsername => 'Benutzername';

  @override
  String get loginPassword => 'Passwort';

  @override
  String get loginButton => 'Anmelden';

  @override
  String get loginFailed => 'Benutzername oder Passwort falsch.';

  @override
  String get deviceRevoked => 'Dieses Gerät wurde gesperrt. Alle lokalen Daten wurden gelöscht.';

  @override
  String get loggedOut => 'Du wurdest abgemeldet.';

  @override
  String get homeTitle => 'Testeinträge';

  @override
  String get homeEmpty => 'Noch keine Einträge.';

  @override
  String get probeAdd => 'Testeintrag anlegen';

  @override
  String get probeNoteLabel => 'Notiz';

  @override
  String get probeStatusPending => 'Noch nicht gesendet';

  @override
  String get probeStatusSynced => 'Synchronisiert';

  @override
  String probeStatusRejected(String reason) {
    return 'Vom Server abgelehnt: $reason';
  }

  @override
  String probeCreatedBy(String time, String name) {
    return '$time · $name';
  }

  @override
  String get syncNow => 'Jetzt synchronisieren';

  @override
  String syncPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Einträge nicht gesendet',
      one: '1 Eintrag nicht gesendet',
    );
    return '$_temp0';
  }

  @override
  String get syncAllDone => 'Alles synchronisiert';

  @override
  String get syncOffline => 'Offline – wird später gesendet';

  @override
  String get syncFailed => 'Synchronisierung fehlgeschlagen';

  @override
  String syncLastRun(String time) {
    return 'Zuletzt synchronisiert: $time';
  }

  @override
  String get menuAdmin => 'Verwaltung';

  @override
  String get menuLogout => 'Abmelden';

  @override
  String get logoutConfirmTitle => 'Abmelden?';

  @override
  String get logoutConfirmBody => 'Alle Daten auf diesem Gerät werden gelöscht.';

  @override
  String logoutPendingBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Einträge wurden noch nicht gesendet und gehen verloren.',
      one: '1 Eintrag wurde noch nicht gesendet und geht verloren.',
    );
    return '$_temp0 Trotzdem abmelden?';
  }

  @override
  String get adminUsersTitle => 'Personen';

  @override
  String get adminAddUser => 'Person anlegen';

  @override
  String get adminDisplayName => 'Name';

  @override
  String get adminRole => 'Rolle';

  @override
  String get adminLanguage => 'Sprache';

  @override
  String get roleAdmin => 'Betriebsleitung';

  @override
  String get roleStaff => 'Fester Mitarbeiter';

  @override
  String get roleSeasonal => 'Saisonkraft';

  @override
  String get adminInactive => 'inaktiv';

  @override
  String get adminCreateCode => 'Anmeldecode erzeugen';

  @override
  String get adminCodeHint => 'Mit der Schlagkartei-App auf dem Gerät der Person scannen.';

  @override
  String adminCodeValidUntil(String time) {
    return 'Gültig bis $time Uhr, nur einmal verwendbar';
  }

  @override
  String get adminCodeExpired => 'Code abgelaufen';

  @override
  String get adminDevices => 'Geräte';

  @override
  String get adminNoDevices => 'Keine Geräte angemeldet.';

  @override
  String get adminRevoke => 'Sperren';

  @override
  String adminRevokeConfirm(String name) {
    return 'Gerät „$name“ sperren? Die Daten auf dem Gerät werden beim nächsten Kontakt gelöscht.';
  }

  @override
  String adminRevokedAt(String time) {
    return 'Gesperrt am $time';
  }

  @override
  String adminLastSeen(String time) {
    return 'Zuletzt aktiv: $time';
  }

  @override
  String get adminNeverSeen => 'Noch nicht aktiv';
}
