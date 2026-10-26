import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('de'), Locale('en')];

  /// No description provided for @appTitle.
  ///
  /// In de, this message translates to:
  /// **'Schlagkartei'**
  String get appTitle;

  /// No description provided for @loading.
  ///
  /// In de, this message translates to:
  /// **'Wird geladen …'**
  String get loading;

  /// No description provided for @save.
  ///
  /// In de, this message translates to:
  /// **'Speichern'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In de, this message translates to:
  /// **'Abbrechen'**
  String get cancel;

  /// No description provided for @close.
  ///
  /// In de, this message translates to:
  /// **'Schließen'**
  String get close;

  /// No description provided for @errorNetwork.
  ///
  /// In de, this message translates to:
  /// **'Keine Verbindung zum Server.'**
  String get errorNetwork;

  /// No description provided for @errorGeneric.
  ///
  /// In de, this message translates to:
  /// **'Etwas ist schiefgelaufen: {message}'**
  String errorGeneric(String message);

  /// No description provided for @enrollTitle.
  ///
  /// In de, this message translates to:
  /// **'Gerät anmelden'**
  String get enrollTitle;

  /// No description provided for @enrollHint.
  ///
  /// In de, this message translates to:
  /// **'Scanne den Anmeldecode, den dir die Betriebsleitung zeigt.'**
  String get enrollHint;

  /// No description provided for @enrollPasteLink.
  ///
  /// In de, this message translates to:
  /// **'Link einfügen'**
  String get enrollPasteLink;

  /// No description provided for @enrollLinkLabel.
  ///
  /// In de, this message translates to:
  /// **'Anmelde-Link'**
  String get enrollLinkLabel;

  /// No description provided for @enrollInvalidCode.
  ///
  /// In de, this message translates to:
  /// **'Das ist kein gültiger Anmeldecode.'**
  String get enrollInvalidCode;

  /// No description provided for @enrollFailed.
  ///
  /// In de, this message translates to:
  /// **'Der Anmeldecode ist abgelaufen oder wurde schon benutzt. Bitte einen neuen anfordern.'**
  String get enrollFailed;

  /// No description provided for @enrollInProgress.
  ///
  /// In de, this message translates to:
  /// **'Gerät wird angemeldet …'**
  String get enrollInProgress;

  /// No description provided for @enrollCameraUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Kein Zugriff auf die Kamera. Du kannst den Anmelde-Link auch einfügen.'**
  String get enrollCameraUnavailable;

  /// No description provided for @loginTitle.
  ///
  /// In de, this message translates to:
  /// **'Anmelden'**
  String get loginTitle;

  /// No description provided for @loginUsername.
  ///
  /// In de, this message translates to:
  /// **'Benutzername'**
  String get loginUsername;

  /// No description provided for @loginPassword.
  ///
  /// In de, this message translates to:
  /// **'Passwort'**
  String get loginPassword;

  /// No description provided for @loginButton.
  ///
  /// In de, this message translates to:
  /// **'Anmelden'**
  String get loginButton;

  /// No description provided for @loginFailed.
  ///
  /// In de, this message translates to:
  /// **'Benutzername oder Passwort falsch.'**
  String get loginFailed;

  /// No description provided for @deviceRevoked.
  ///
  /// In de, this message translates to:
  /// **'Dieses Gerät wurde gesperrt. Alle lokalen Daten wurden gelöscht.'**
  String get deviceRevoked;

  /// No description provided for @loggedOut.
  ///
  /// In de, this message translates to:
  /// **'Du wurdest abgemeldet.'**
  String get loggedOut;

  /// No description provided for @homeTitle.
  ///
  /// In de, this message translates to:
  /// **'Testeinträge'**
  String get homeTitle;

  /// No description provided for @homeEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Einträge.'**
  String get homeEmpty;

  /// No description provided for @probeAdd.
  ///
  /// In de, this message translates to:
  /// **'Testeintrag anlegen'**
  String get probeAdd;

  /// No description provided for @probeNoteLabel.
  ///
  /// In de, this message translates to:
  /// **'Notiz'**
  String get probeNoteLabel;

  /// No description provided for @probeStatusPending.
  ///
  /// In de, this message translates to:
  /// **'Noch nicht gesendet'**
  String get probeStatusPending;

  /// No description provided for @probeStatusSynced.
  ///
  /// In de, this message translates to:
  /// **'Synchronisiert'**
  String get probeStatusSynced;

  /// No description provided for @probeStatusRejected.
  ///
  /// In de, this message translates to:
  /// **'Vom Server abgelehnt: {reason}'**
  String probeStatusRejected(String reason);

  /// No description provided for @probeCreatedBy.
  ///
  /// In de, this message translates to:
  /// **'{time} · {name}'**
  String probeCreatedBy(String time, String name);

  /// No description provided for @syncNow.
  ///
  /// In de, this message translates to:
  /// **'Jetzt synchronisieren'**
  String get syncNow;

  /// No description provided for @syncPending.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Eintrag nicht gesendet} other{{count} Einträge nicht gesendet}}'**
  String syncPending(int count);

  /// No description provided for @syncAllDone.
  ///
  /// In de, this message translates to:
  /// **'Alles synchronisiert'**
  String get syncAllDone;

  /// No description provided for @syncOffline.
  ///
  /// In de, this message translates to:
  /// **'Offline – wird später gesendet'**
  String get syncOffline;

  /// No description provided for @syncFailed.
  ///
  /// In de, this message translates to:
  /// **'Synchronisierung fehlgeschlagen'**
  String get syncFailed;

  /// No description provided for @syncLastRun.
  ///
  /// In de, this message translates to:
  /// **'Zuletzt synchronisiert: {time}'**
  String syncLastRun(String time);

  /// No description provided for @menuAdmin.
  ///
  /// In de, this message translates to:
  /// **'Verwaltung'**
  String get menuAdmin;

  /// No description provided for @menuLogout.
  ///
  /// In de, this message translates to:
  /// **'Abmelden'**
  String get menuLogout;

  /// No description provided for @logoutConfirmTitle.
  ///
  /// In de, this message translates to:
  /// **'Abmelden?'**
  String get logoutConfirmTitle;

  /// No description provided for @logoutConfirmBody.
  ///
  /// In de, this message translates to:
  /// **'Alle Daten auf diesem Gerät werden gelöscht.'**
  String get logoutConfirmBody;

  /// No description provided for @logoutPendingBody.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Eintrag wurde noch nicht gesendet und geht verloren.} other{{count} Einträge wurden noch nicht gesendet und gehen verloren.}} Trotzdem abmelden?'**
  String logoutPendingBody(int count);

  /// No description provided for @adminUsersTitle.
  ///
  /// In de, this message translates to:
  /// **'Personen'**
  String get adminUsersTitle;

  /// No description provided for @adminAddUser.
  ///
  /// In de, this message translates to:
  /// **'Person anlegen'**
  String get adminAddUser;

  /// No description provided for @adminDisplayName.
  ///
  /// In de, this message translates to:
  /// **'Name'**
  String get adminDisplayName;

  /// No description provided for @adminRole.
  ///
  /// In de, this message translates to:
  /// **'Rolle'**
  String get adminRole;

  /// No description provided for @adminLanguage.
  ///
  /// In de, this message translates to:
  /// **'Sprache'**
  String get adminLanguage;

  /// No description provided for @roleAdmin.
  ///
  /// In de, this message translates to:
  /// **'Betriebsleitung'**
  String get roleAdmin;

  /// No description provided for @roleStaff.
  ///
  /// In de, this message translates to:
  /// **'Fester Mitarbeiter'**
  String get roleStaff;

  /// No description provided for @roleSeasonal.
  ///
  /// In de, this message translates to:
  /// **'Saisonkraft'**
  String get roleSeasonal;

  /// No description provided for @adminInactive.
  ///
  /// In de, this message translates to:
  /// **'inaktiv'**
  String get adminInactive;

  /// No description provided for @adminCreateCode.
  ///
  /// In de, this message translates to:
  /// **'Anmeldecode erzeugen'**
  String get adminCreateCode;

  /// No description provided for @adminCodeHint.
  ///
  /// In de, this message translates to:
  /// **'Mit der Schlagkartei-App auf dem Gerät der Person scannen.'**
  String get adminCodeHint;

  /// No description provided for @adminCodeValidUntil.
  ///
  /// In de, this message translates to:
  /// **'Gültig bis {time} Uhr, nur einmal verwendbar'**
  String adminCodeValidUntil(String time);

  /// No description provided for @adminCodeExpired.
  ///
  /// In de, this message translates to:
  /// **'Code abgelaufen'**
  String get adminCodeExpired;

  /// No description provided for @adminDevices.
  ///
  /// In de, this message translates to:
  /// **'Geräte'**
  String get adminDevices;

  /// No description provided for @adminNoDevices.
  ///
  /// In de, this message translates to:
  /// **'Keine Geräte angemeldet.'**
  String get adminNoDevices;

  /// No description provided for @adminRevoke.
  ///
  /// In de, this message translates to:
  /// **'Sperren'**
  String get adminRevoke;

  /// No description provided for @adminRevokeConfirm.
  ///
  /// In de, this message translates to:
  /// **'Gerät „{name}“ sperren? Die Daten auf dem Gerät werden beim nächsten Kontakt gelöscht.'**
  String adminRevokeConfirm(String name);

  /// No description provided for @adminRevokedAt.
  ///
  /// In de, this message translates to:
  /// **'Gesperrt am {time}'**
  String adminRevokedAt(String time);

  /// No description provided for @adminLastSeen.
  ///
  /// In de, this message translates to:
  /// **'Zuletzt aktiv: {time}'**
  String adminLastSeen(String time);

  /// No description provided for @adminNeverSeen.
  ///
  /// In de, this message translates to:
  /// **'Noch nicht aktiv'**
  String get adminNeverSeen;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['de', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
