import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_pl.dart';
import 'app_localizations_ro.dart';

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
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
    Locale('pl'),
    Locale('ro'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In de, this message translates to:
  /// **'Open-Schlagkartei'**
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

  /// No description provided for @formMore.
  ///
  /// In de, this message translates to:
  /// **'Weitere Angaben'**
  String get formMore;

  /// No description provided for @fertFertiliserMoreContents.
  ///
  /// In de, this message translates to:
  /// **'Aktiv, Notiz'**
  String get fertFertiliserMoreContents;

  /// No description provided for @fertNeedMoreContents.
  ///
  /// In de, this message translates to:
  /// **'Ermittelt am, eigene Werte, Notiz'**
  String get fertNeedMoreContents;

  /// No description provided for @applMoreContents.
  ///
  /// In de, this message translates to:
  /// **'Schaderreger, Pflanzenhöhe, Notiz'**
  String get applMoreContents;

  /// No description provided for @formCheck.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Bitte noch eine Angabe prüfen, sie ist rot markiert.} other{Bitte noch {count} Angaben prüfen, sie sind rot markiert.}}'**
  String formCheck(int count);

  /// No description provided for @formWhenWho.
  ///
  /// In de, this message translates to:
  /// **'Wann und wer'**
  String get formWhenWho;

  /// No description provided for @formWhen.
  ///
  /// In de, this message translates to:
  /// **'Wann'**
  String get formWhen;

  /// No description provided for @dayToday.
  ///
  /// In de, this message translates to:
  /// **'Heute'**
  String get dayToday;

  /// No description provided for @dayYesterday.
  ///
  /// In de, this message translates to:
  /// **'Gestern'**
  String get dayYesterday;

  /// No description provided for @dayTomorrow.
  ///
  /// In de, this message translates to:
  /// **'Morgen'**
  String get dayTomorrow;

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
  /// **'Scannen Sie den Anmeldecode, den Ihnen die Betriebsleitung zeigt.'**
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
  /// **'Kein Zugriff auf die Kamera. Sie können den Anmelde-Link auch einfügen.'**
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

  /// No description provided for @loginUsernameMissing.
  ///
  /// In de, this message translates to:
  /// **'Bitte den Benutzernamen eingeben.'**
  String get loginUsernameMissing;

  /// No description provided for @loginPasswordMissing.
  ///
  /// In de, this message translates to:
  /// **'Bitte das Passwort eingeben.'**
  String get loginPasswordMissing;

  /// No description provided for @passwordShow.
  ///
  /// In de, this message translates to:
  /// **'Passwort anzeigen'**
  String get passwordShow;

  /// No description provided for @passwordHide.
  ///
  /// In de, this message translates to:
  /// **'Passwort verbergen'**
  String get passwordHide;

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
  /// **'Sie wurden abgemeldet.'**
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
  /// **'Personen und Geräte'**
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

  /// No description provided for @adminNameRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte einen Namen eingeben'**
  String get adminNameRequired;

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

  /// No description provided for @adminDeviceTokenReused.
  ///
  /// In de, this message translates to:
  /// **'Am {time} wurde eine alte Anmeldung dieses Geräts benutzt. Wenn das Gerät verloren oder kopiert sein könnte: sperren und neu anmelden.'**
  String adminDeviceTokenReused(String time);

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

  /// No description provided for @mapStyleMap.
  ///
  /// In de, this message translates to:
  /// **'Karte'**
  String get mapStyleMap;

  /// No description provided for @mapStyleAerial.
  ///
  /// In de, this message translates to:
  /// **'Luftbild'**
  String get mapStyleAerial;

  /// No description provided for @menuProbes.
  ///
  /// In de, this message translates to:
  /// **'Testeinträge'**
  String get menuProbes;

  /// No description provided for @plotsTitle.
  ///
  /// In de, this message translates to:
  /// **'Schläge'**
  String get plotsTitle;

  /// No description provided for @plotsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Schläge.'**
  String get plotsEmpty;

  /// No description provided for @plotsSummary.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Schlag} other{{count} Schläge}} · {area}'**
  String plotsSummary(int count, String area);

  /// No description provided for @plotsFilterAll.
  ///
  /// In de, this message translates to:
  /// **'Alle'**
  String get plotsFilterAll;

  /// No description provided for @plotsFilter.
  ///
  /// In de, this message translates to:
  /// **'Filter'**
  String get plotsFilter;

  /// No description provided for @plotsFilterShow.
  ///
  /// In de, this message translates to:
  /// **'Anzeigen'**
  String get plotsFilterShow;

  /// No description provided for @plotKindVineyard.
  ///
  /// In de, this message translates to:
  /// **'Weinbau'**
  String get plotKindVineyard;

  /// No description provided for @plotKindArable.
  ///
  /// In de, this message translates to:
  /// **'Ackerbau'**
  String get plotKindArable;

  /// No description provided for @plotsViewMap.
  ///
  /// In de, this message translates to:
  /// **'Karte'**
  String get plotsViewMap;

  /// No description provided for @plotsViewList.
  ///
  /// In de, this message translates to:
  /// **'Liste'**
  String get plotsViewList;

  /// No description provided for @plotsShowParcels.
  ///
  /// In de, this message translates to:
  /// **'Flurstücke anzeigen'**
  String get plotsShowParcels;

  /// No description provided for @plotsSearch.
  ///
  /// In de, this message translates to:
  /// **'Schlag suchen'**
  String get plotsSearch;

  /// No description provided for @plotAdd.
  ///
  /// In de, this message translates to:
  /// **'Schlag anlegen'**
  String get plotAdd;

  /// No description provided for @plotNeedsReview.
  ///
  /// In de, this message translates to:
  /// **'Umriss prüfen'**
  String get plotNeedsReview;

  /// No description provided for @plotNeedsReviewHint.
  ///
  /// In de, this message translates to:
  /// **'Nur ein Teil eines Flurstücks gehört zu diesem Schlag. Bitte den Umriss auf der Karte nachzeichnen.'**
  String get plotNeedsReviewHint;

  /// No description provided for @plotStatusCleared.
  ///
  /// In de, this message translates to:
  /// **'Brache (gerodet)'**
  String get plotStatusCleared;

  /// No description provided for @plotFallow.
  ///
  /// In de, this message translates to:
  /// **'Brache'**
  String get plotFallow;

  /// No description provided for @plotFallowHint.
  ///
  /// In de, this message translates to:
  /// **'Gerodet, aber noch nicht neu gepflanzt. Der Schlag bleibt auswählbar, fällt aber aus den Sorten- und Pflanzungs-Gruppen heraus.'**
  String get plotFallowHint;

  /// No description provided for @plotName.
  ///
  /// In de, this message translates to:
  /// **'Name'**
  String get plotName;

  /// No description provided for @plotFieldName.
  ///
  /// In de, this message translates to:
  /// **'Gewanne'**
  String get plotFieldName;

  /// No description provided for @plotFieldNameOptional.
  ///
  /// In de, this message translates to:
  /// **'Gewanne (optional)'**
  String get plotFieldNameOptional;

  /// No description provided for @plotUnitName.
  ///
  /// In de, this message translates to:
  /// **'Einheitsname'**
  String get plotUnitName;

  /// No description provided for @plotKind.
  ///
  /// In de, this message translates to:
  /// **'Nutzung'**
  String get plotKind;

  /// No description provided for @plotVariety.
  ///
  /// In de, this message translates to:
  /// **'Rebsorte'**
  String get plotVariety;

  /// No description provided for @plotVarietyNone.
  ///
  /// In de, this message translates to:
  /// **'keine'**
  String get plotVarietyNone;

  /// No description provided for @plotVarietySearch.
  ///
  /// In de, this message translates to:
  /// **'Sorte suchen'**
  String get plotVarietySearch;

  /// No description provided for @plotVarietyOwn.
  ///
  /// In de, this message translates to:
  /// **'Im Betrieb'**
  String get plotVarietyOwn;

  /// No description provided for @plotVarietyMore.
  ///
  /// In de, this message translates to:
  /// **'Weitere Sorten'**
  String get plotVarietyMore;

  /// No description provided for @plotVarietyNewWhite.
  ///
  /// In de, this message translates to:
  /// **'„{name}“ als weiße Sorte anlegen'**
  String plotVarietyNewWhite(String name);

  /// No description provided for @plotVarietyNewRed.
  ///
  /// In de, this message translates to:
  /// **'„{name}“ als rote Sorte anlegen'**
  String plotVarietyNewRed(String name);

  /// No description provided for @plotRootstock.
  ///
  /// In de, this message translates to:
  /// **'Unterlage'**
  String get plotRootstock;

  /// No description provided for @plotPlantingYear.
  ///
  /// In de, this message translates to:
  /// **'Pflanzjahr'**
  String get plotPlantingYear;

  /// No description provided for @plotRowCount.
  ///
  /// In de, this message translates to:
  /// **'Zeilen'**
  String get plotRowCount;

  /// No description provided for @plotRowSpacing.
  ///
  /// In de, this message translates to:
  /// **'Zeilenbreite (m)'**
  String get plotRowSpacing;

  /// No description provided for @plotVineSpacing.
  ///
  /// In de, this message translates to:
  /// **'Stockabstand (m)'**
  String get plotVineSpacing;

  /// No description provided for @plotRowAzimuth.
  ///
  /// In de, this message translates to:
  /// **'Zeilenrichtung (°)'**
  String get plotRowAzimuth;

  /// No description provided for @plotCropIn.
  ///
  /// In de, this message translates to:
  /// **'Kultur {season}'**
  String plotCropIn(int season);

  /// No description provided for @plotCropNone.
  ///
  /// In de, this message translates to:
  /// **'nicht eingetragen'**
  String get plotCropNone;

  /// No description provided for @plotNotes.
  ///
  /// In de, this message translates to:
  /// **'Notizen'**
  String get plotNotes;

  /// No description provided for @plotMoreContents.
  ///
  /// In de, this message translates to:
  /// **'Unterlage, Zeilen und Abstände'**
  String get plotMoreContents;

  /// No description provided for @plotStatus.
  ///
  /// In de, this message translates to:
  /// **'Status'**
  String get plotStatus;

  /// No description provided for @plotAreaCalc.
  ///
  /// In de, this message translates to:
  /// **'Fläche (gemessen)'**
  String get plotAreaCalc;

  /// No description provided for @plotAreaOfficial.
  ///
  /// In de, this message translates to:
  /// **'Fläche (Kataster)'**
  String get plotAreaOfficial;

  /// No description provided for @plotValidFrom.
  ///
  /// In de, this message translates to:
  /// **'Gültig seit'**
  String get plotValidFrom;

  /// No description provided for @plotParcels.
  ///
  /// In de, this message translates to:
  /// **'Flurstücke'**
  String get plotParcels;

  /// No description provided for @plotNoParcels.
  ///
  /// In de, this message translates to:
  /// **'Keine Flurstücke zugeordnet.'**
  String get plotNoParcels;

  /// No description provided for @plotCrops.
  ///
  /// In de, this message translates to:
  /// **'Kulturen je Jahr'**
  String get plotCrops;

  /// No description provided for @plotAddCrop.
  ///
  /// In de, this message translates to:
  /// **'Kultur eintragen'**
  String get plotAddCrop;

  /// No description provided for @plotCropSeason.
  ///
  /// In de, this message translates to:
  /// **'Erntejahr'**
  String get plotCropSeason;

  /// No description provided for @plotCropName.
  ///
  /// In de, this message translates to:
  /// **'Kultur'**
  String get plotCropName;

  /// No description provided for @cropSearch.
  ///
  /// In de, this message translates to:
  /// **'Kultur oder EPPO-Code suchen'**
  String get cropSearch;

  /// No description provided for @cropSearchBvl.
  ///
  /// In de, this message translates to:
  /// **'Weitere Kulturen (BVL)'**
  String get cropSearchBvl;

  /// No description provided for @cropSearchBvlFailed.
  ///
  /// In de, this message translates to:
  /// **'Weitere Kulturen lassen sich gerade nicht suchen.'**
  String get cropSearchBvlFailed;

  /// No description provided for @cropSearchNone.
  ///
  /// In de, this message translates to:
  /// **'Keine Kultur gefunden'**
  String get cropSearchNone;

  /// No description provided for @cropGroupCereals.
  ///
  /// In de, this message translates to:
  /// **'Getreide'**
  String get cropGroupCereals;

  /// No description provided for @cropGroupMaize.
  ///
  /// In de, this message translates to:
  /// **'Mais'**
  String get cropGroupMaize;

  /// No description provided for @cropGroupRootCrops.
  ///
  /// In de, this message translates to:
  /// **'Hackfrüchte'**
  String get cropGroupRootCrops;

  /// No description provided for @cropGroupOilseeds.
  ///
  /// In de, this message translates to:
  /// **'Ölfrüchte'**
  String get cropGroupOilseeds;

  /// No description provided for @cropGroupLegumes.
  ///
  /// In de, this message translates to:
  /// **'Leguminosen'**
  String get cropGroupLegumes;

  /// No description provided for @cropGroupForage.
  ///
  /// In de, this message translates to:
  /// **'Futterbau und Grünland'**
  String get cropGroupForage;

  /// No description provided for @cropGroupOther.
  ///
  /// In de, this message translates to:
  /// **'Sonstige Kulturen'**
  String get cropGroupOther;

  /// No description provided for @plotEdit.
  ///
  /// In de, this message translates to:
  /// **'Angaben bearbeiten'**
  String get plotEdit;

  /// No description provided for @plotEditParcels.
  ///
  /// In de, this message translates to:
  /// **'Flurstücke bearbeiten'**
  String get plotEditParcels;

  /// No description provided for @plotEditOutline.
  ///
  /// In de, this message translates to:
  /// **'Umriss bearbeiten'**
  String get plotEditOutline;

  /// No description provided for @plotNewPeriod.
  ///
  /// In de, this message translates to:
  /// **'Neuer Zeitraum'**
  String get plotNewPeriod;

  /// No description provided for @plotNewPeriodHint.
  ///
  /// In de, this message translates to:
  /// **'Für Rodung, Neupflanzung oder eine geänderte Fläche. Der bisherige Stand bleibt für alte Buchungen erhalten.'**
  String get plotNewPeriodHint;

  /// No description provided for @plotNewPeriodFrom.
  ///
  /// In de, this message translates to:
  /// **'Neuer Zeitraum ab'**
  String get plotNewPeriodFrom;

  /// No description provided for @parcelDistrict.
  ///
  /// In de, this message translates to:
  /// **'Gemarkung'**
  String get parcelDistrict;

  /// No description provided for @parcelDistrictSearch.
  ///
  /// In de, this message translates to:
  /// **'Gemarkung suchen'**
  String get parcelDistrictSearch;

  /// No description provided for @parcelNumber.
  ///
  /// In de, this message translates to:
  /// **'Flurstück'**
  String get parcelNumber;

  /// No description provided for @parcelNumbers.
  ///
  /// In de, this message translates to:
  /// **'Flurstücksnummern'**
  String get parcelNumbers;

  /// No description provided for @parcelNumbersHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. 447, 448, 1230/2'**
  String get parcelNumbersHint;

  /// No description provided for @parcelLookup.
  ///
  /// In de, this message translates to:
  /// **'Flurstücke suchen'**
  String get parcelLookup;

  /// No description provided for @parcelDistrictMissing.
  ///
  /// In de, this message translates to:
  /// **'Bitte eine Gemarkung aus der Liste wählen.'**
  String get parcelDistrictMissing;

  /// No description provided for @parcelNumbersMissing.
  ///
  /// In de, this message translates to:
  /// **'Bitte Flurstücksnummern eingeben.'**
  String get parcelNumbersMissing;

  /// No description provided for @parcelShareInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte eine Zahl größer als 0 eingeben.'**
  String get parcelShareInvalid;

  /// No description provided for @parcelShareOf.
  ///
  /// In de, this message translates to:
  /// **'{share} von {total}'**
  String parcelShareOf(String share, String total);

  /// No description provided for @parcelNotFound.
  ///
  /// In de, this message translates to:
  /// **'Nicht im Kataster gefunden: {numbers}'**
  String parcelNotFound(String numbers);

  /// No description provided for @parcelShare.
  ///
  /// In de, this message translates to:
  /// **'Anteil (m²)'**
  String get parcelShare;

  /// No description provided for @parcelArea.
  ///
  /// In de, this message translates to:
  /// **'Flurstück (m²)'**
  String get parcelArea;

  /// No description provided for @parcelSite.
  ///
  /// In de, this message translates to:
  /// **'Lage'**
  String get parcelSite;

  /// No description provided for @parcelOwned.
  ///
  /// In de, this message translates to:
  /// **'Eigentum'**
  String get parcelOwned;

  /// No description provided for @parcelLeased.
  ///
  /// In de, this message translates to:
  /// **'Pacht'**
  String get parcelLeased;

  /// No description provided for @parcelCooperative.
  ///
  /// In de, this message translates to:
  /// **'ZGM'**
  String get parcelCooperative;

  /// No description provided for @parcelPartial.
  ///
  /// In de, this message translates to:
  /// **'Teilfläche'**
  String get parcelPartial;

  /// No description provided for @parcelRemove.
  ///
  /// In de, this message translates to:
  /// **'Entfernen'**
  String get parcelRemove;

  /// No description provided for @outlineTitle.
  ///
  /// In de, this message translates to:
  /// **'Umriss bearbeiten'**
  String get outlineTitle;

  /// No description provided for @outlineHelpEdit.
  ///
  /// In de, this message translates to:
  /// **'Punkte verschieben. Antippen eines Zwischenpunkts fügt einen Punkt ein, langes Drücken löscht ihn.'**
  String get outlineHelpEdit;

  /// No description provided for @outlineHelpDraw.
  ///
  /// In de, this message translates to:
  /// **'Punkte des neuen Umrisses nacheinander auf die Karte tippen.'**
  String get outlineHelpDraw;

  /// No description provided for @outlineDraw.
  ///
  /// In de, this message translates to:
  /// **'Neu zeichnen'**
  String get outlineDraw;

  /// No description provided for @outlineUndo.
  ///
  /// In de, this message translates to:
  /// **'Letzten Punkt entfernen'**
  String get outlineUndo;

  /// No description provided for @outlineReset.
  ///
  /// In de, this message translates to:
  /// **'Auf Flurstücke zurücksetzen'**
  String get outlineReset;

  /// No description provided for @outlineTooFewPoints.
  ///
  /// In de, this message translates to:
  /// **'Ein Umriss braucht mindestens drei Punkte.'**
  String get outlineTooFewPoints;

  /// No description provided for @saved.
  ///
  /// In de, this message translates to:
  /// **'Gespeichert.'**
  String get saved;

  /// No description provided for @add.
  ///
  /// In de, this message translates to:
  /// **'Hinzufügen'**
  String get add;

  /// No description provided for @versionConflict.
  ///
  /// In de, this message translates to:
  /// **'Jemand hat den Schlag inzwischen geändert. Bitte neu laden.'**
  String get versionConflict;

  /// No description provided for @plotGroupVersionConflict.
  ///
  /// In de, this message translates to:
  /// **'Jemand hat die Gruppe inzwischen geändert. Bitte neu laden.'**
  String get plotGroupVersionConflict;

  /// No description provided for @yes.
  ///
  /// In de, this message translates to:
  /// **'ja'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In de, this message translates to:
  /// **'nein'**
  String get no;

  /// No description provided for @productsTitle.
  ///
  /// In de, this message translates to:
  /// **'Mittel'**
  String get productsTitle;

  /// No description provided for @productsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Mittel in der Liste.'**
  String get productsEmpty;

  /// No description provided for @productsSearch.
  ///
  /// In de, this message translates to:
  /// **'Mittel suchen'**
  String get productsSearch;

  /// No description provided for @productKind.
  ///
  /// In de, this message translates to:
  /// **'Art'**
  String get productKind;

  /// No description provided for @productKindPpp.
  ///
  /// In de, this message translates to:
  /// **'Pflanzenschutz'**
  String get productKindPpp;

  /// No description provided for @productKindFertilizer.
  ///
  /// In de, this message translates to:
  /// **'Dünger'**
  String get productKindFertilizer;

  /// No description provided for @productKindOther.
  ///
  /// In de, this message translates to:
  /// **'Sonstiges'**
  String get productKindOther;

  /// No description provided for @productUnit.
  ///
  /// In de, this message translates to:
  /// **'Einheit'**
  String get productUnit;

  /// No description provided for @productUnitL.
  ///
  /// In de, this message translates to:
  /// **'l'**
  String get productUnitL;

  /// No description provided for @productUnitKg.
  ///
  /// In de, this message translates to:
  /// **'kg'**
  String get productUnitKg;

  /// No description provided for @productUnitPcs.
  ///
  /// In de, this message translates to:
  /// **'Stück'**
  String get productUnitPcs;

  /// No description provided for @productName.
  ///
  /// In de, this message translates to:
  /// **'Name'**
  String get productName;

  /// No description provided for @productRegistrationNumber.
  ///
  /// In de, this message translates to:
  /// **'Zulassungsnummer'**
  String get productRegistrationNumber;

  /// No description provided for @productManufacturer.
  ///
  /// In de, this message translates to:
  /// **'Hersteller'**
  String get productManufacturer;

  /// No description provided for @productNotes.
  ///
  /// In de, this message translates to:
  /// **'Notizen'**
  String get productNotes;

  /// No description provided for @productActiveSubstances.
  ///
  /// In de, this message translates to:
  /// **'Wirkstoffe'**
  String get productActiveSubstances;

  /// No description provided for @productAdd.
  ///
  /// In de, this message translates to:
  /// **'Mittel hinzufügen'**
  String get productAdd;

  /// No description provided for @productAddFromBvl.
  ///
  /// In de, this message translates to:
  /// **'Aus der BVL-Datenbank'**
  String get productAddFromBvl;

  /// No description provided for @productAddManual.
  ///
  /// In de, this message translates to:
  /// **'Eigenes Mittel anlegen'**
  String get productAddManual;

  /// No description provided for @productEdit.
  ///
  /// In de, this message translates to:
  /// **'Bearbeiten'**
  String get productEdit;

  /// No description provided for @productDeactivate.
  ///
  /// In de, this message translates to:
  /// **'Aus der Liste entfernen'**
  String get productDeactivate;

  /// No description provided for @productDeactivateConfirm.
  ///
  /// In de, this message translates to:
  /// **'„{name}“ aus der Liste entfernen? Bisherige Buchungen bleiben erhalten.'**
  String productDeactivateConfirm(String name);

  /// No description provided for @productAuthorizedUntil.
  ///
  /// In de, this message translates to:
  /// **'Zugelassen bis {date}'**
  String productAuthorizedUntil(String date);

  /// No description provided for @productUseBy.
  ///
  /// In de, this message translates to:
  /// **'Zulassung beendet, Aufbrauchfrist bis {date}'**
  String productUseBy(String date);

  /// No description provided for @productNotUsable.
  ///
  /// In de, this message translates to:
  /// **'Darf nicht mehr angewendet werden'**
  String get productNotUsable;

  /// No description provided for @productUnknown.
  ///
  /// In de, this message translates to:
  /// **'Nicht mehr in der BVL-Datenbank'**
  String get productUnknown;

  /// No description provided for @productOwn.
  ///
  /// In de, this message translates to:
  /// **'Eigenes Mittel'**
  String get productOwn;

  /// No description provided for @productUses.
  ///
  /// In de, this message translates to:
  /// **'Anwendungen für Ihre Kulturen'**
  String get productUses;

  /// No description provided for @productNoUses.
  ///
  /// In de, this message translates to:
  /// **'Für Ihre Kulturen ist keine Anwendung zugelassen.'**
  String get productNoUses;

  /// No description provided for @productRestrictions.
  ///
  /// In de, this message translates to:
  /// **'Auflagen zum Mittel'**
  String get productRestrictions;

  /// No description provided for @productExists.
  ///
  /// In de, this message translates to:
  /// **'Das Mittel ist schon in der Liste.'**
  String get productExists;

  /// No description provided for @productRegistrationRequired.
  ///
  /// In de, this message translates to:
  /// **'Für Pflanzenschutzmittel ist die Zulassungsnummer Pflicht.'**
  String get productRegistrationRequired;

  /// No description provided for @productNameRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte einen Namen eingeben.'**
  String get productNameRequired;

  /// No description provided for @productVersionConflict.
  ///
  /// In de, this message translates to:
  /// **'Jemand hat das Mittel inzwischen geändert. Bitte neu laden.'**
  String get productVersionConflict;

  /// No description provided for @useStage.
  ///
  /// In de, this message translates to:
  /// **'BBCH {from} bis {to}'**
  String useStage(String from, String to);

  /// No description provided for @useDose.
  ///
  /// In de, this message translates to:
  /// **'Aufwand'**
  String get useDose;

  /// No description provided for @useWater.
  ///
  /// In de, this message translates to:
  /// **'Wasser {range}'**
  String useWater(String range);

  /// No description provided for @useApplications.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{höchstens 1 Anwendung je Kultur oder Jahr} other{höchstens {count} Anwendungen je Kultur oder Jahr}}'**
  String useApplications(int count);

  /// No description provided for @useInterval.
  ///
  /// In de, this message translates to:
  /// **'Abstand {range}'**
  String useInterval(String range);

  /// No description provided for @useWaitingPeriod.
  ///
  /// In de, this message translates to:
  /// **'Wartezeit'**
  String get useWaitingPeriod;

  /// No description provided for @useWaitingDays.
  ///
  /// In de, this message translates to:
  /// **'{days, plural, =1{1 Tag} other{{days} Tage}}'**
  String useWaitingDays(int days);

  /// No description provided for @useExcluded.
  ///
  /// In de, this message translates to:
  /// **'ohne {name}'**
  String useExcluded(String name);

  /// No description provided for @usePests.
  ///
  /// In de, this message translates to:
  /// **'Schaderreger'**
  String get usePests;

  /// No description provided for @useRestrictions.
  ///
  /// In de, this message translates to:
  /// **'Auflagen'**
  String get useRestrictions;

  /// No description provided for @useDistance.
  ///
  /// In de, this message translates to:
  /// **'{distance} m'**
  String useDistance(String distance);

  /// No description provided for @bvlSearchTitle.
  ///
  /// In de, this message translates to:
  /// **'BVL-Datenbank'**
  String get bvlSearchTitle;

  /// No description provided for @bvlSearchHint.
  ///
  /// In de, this message translates to:
  /// **'Name oder Zulassungsnummer'**
  String get bvlSearchHint;

  /// No description provided for @bvlStatus.
  ///
  /// In de, this message translates to:
  /// **'BVL-Stand vom {date}'**
  String bvlStatus(String date);

  /// No description provided for @bvlNotLoaded.
  ///
  /// In de, this message translates to:
  /// **'Die BVL-Daten sind noch nicht geladen. Der Server holt sie in den nächsten Minuten.'**
  String get bvlNotLoaded;

  /// No description provided for @bvlFarmUses.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{keine Anwendung für Ihre Kulturen} =1{1 Anwendung für Ihre Kulturen} other{{count} Anwendungen für Ihre Kulturen}}'**
  String bvlFarmUses(int count);

  /// No description provided for @bvlInList.
  ///
  /// In de, this message translates to:
  /// **'In der Liste'**
  String get bvlInList;

  /// No description provided for @bvlAdd.
  ///
  /// In de, this message translates to:
  /// **'Zur Liste hinzufügen'**
  String get bvlAdd;

  /// No description provided for @bvlNoResults.
  ///
  /// In de, this message translates to:
  /// **'Nichts gefunden.'**
  String get bvlNoResults;

  /// No description provided for @bvlSource.
  ///
  /// In de, this message translates to:
  /// **'Daten: Bundesamt für Verbraucherschutz und Lebensmittelsicherheit (BVL)'**
  String get bvlSource;

  /// No description provided for @navPlots.
  ///
  /// In de, this message translates to:
  /// **'Schläge'**
  String get navPlots;

  /// No description provided for @navProducts.
  ///
  /// In de, this message translates to:
  /// **'Mittel'**
  String get navProducts;

  /// No description provided for @productPackageSize.
  ///
  /// In de, this message translates to:
  /// **'Gebindegröße ({unit}, optional)'**
  String productPackageSize(String unit);

  /// No description provided for @productPackageSizeHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. 5 für einen 5-l-Kanister'**
  String get productPackageSizeHint;

  /// No description provided for @stockTitle.
  ///
  /// In de, this message translates to:
  /// **'Lager'**
  String get stockTitle;

  /// No description provided for @stockInStore.
  ///
  /// In de, this message translates to:
  /// **'{quantity} im Lager'**
  String stockInStore(String quantity);

  /// No description provided for @stockMovements.
  ///
  /// In de, this message translates to:
  /// **'Buchungen'**
  String get stockMovements;

  /// No description provided for @stockQuantity.
  ///
  /// In de, this message translates to:
  /// **'Bestand: {quantity}'**
  String stockQuantity(String quantity);

  /// No description provided for @stockNegative.
  ///
  /// In de, this message translates to:
  /// **'Bestand ist negativ – bitte Zugänge und Inventur prüfen.'**
  String get stockNegative;

  /// No description provided for @stockPurchase.
  ///
  /// In de, this message translates to:
  /// **'Zugang'**
  String get stockPurchase;

  /// No description provided for @stockConsumption.
  ///
  /// In de, this message translates to:
  /// **'Verbrauch'**
  String get stockConsumption;

  /// No description provided for @stockInventory.
  ///
  /// In de, this message translates to:
  /// **'Inventur'**
  String get stockInventory;

  /// No description provided for @stockGiveBack.
  ///
  /// In de, this message translates to:
  /// **'Rückgabe an Händler'**
  String get stockGiveBack;

  /// No description provided for @stockDisposal.
  ///
  /// In de, this message translates to:
  /// **'Entsorgung'**
  String get stockDisposal;

  /// No description provided for @stockEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Buchungen.'**
  String get stockEmpty;

  /// No description provided for @stockDate.
  ///
  /// In de, this message translates to:
  /// **'Datum'**
  String get stockDate;

  /// No description provided for @stockPackageCount.
  ///
  /// In de, this message translates to:
  /// **'Anzahl Gebinde'**
  String get stockPackageCount;

  /// No description provided for @stockPackageSize.
  ///
  /// In de, this message translates to:
  /// **'Gebindegröße ({unit})'**
  String stockPackageSize(String unit);

  /// No description provided for @stockAmount.
  ///
  /// In de, this message translates to:
  /// **'Menge ({unit})'**
  String stockAmount(String unit);

  /// No description provided for @stockTotal.
  ///
  /// In de, this message translates to:
  /// **'Menge: {quantity}'**
  String stockTotal(String quantity);

  /// No description provided for @stockUnitPrice.
  ///
  /// In de, this message translates to:
  /// **'Preis je {unit} in € (optional)'**
  String stockUnitPrice(String unit);

  /// No description provided for @stockNotes.
  ///
  /// In de, this message translates to:
  /// **'Notiz (optional)'**
  String get stockNotes;

  /// No description provided for @stockCounted.
  ///
  /// In de, this message translates to:
  /// **'Gezählter Bestand ({unit})'**
  String stockCounted(String unit);

  /// No description provided for @stockBooked.
  ///
  /// In de, this message translates to:
  /// **'Laut Buchungen: {quantity}'**
  String stockBooked(String quantity);

  /// No description provided for @stockDifference.
  ///
  /// In de, this message translates to:
  /// **'Korrektur: {quantity}'**
  String stockDifference(String quantity);

  /// No description provided for @stockNoDifference.
  ///
  /// In de, this message translates to:
  /// **'Bestand stimmt, es wird nichts gebucht.'**
  String get stockNoDifference;

  /// No description provided for @stockInvalidNumber.
  ///
  /// In de, this message translates to:
  /// **'Bitte eine Zahl größer 0 eingeben.'**
  String get stockInvalidNumber;

  /// No description provided for @stockInvalidCount.
  ///
  /// In de, this message translates to:
  /// **'Bitte eine ganze Zahl ab 1 eingeben.'**
  String get stockInvalidCount;

  /// No description provided for @stockInvalidPrice.
  ///
  /// In de, this message translates to:
  /// **'Bitte einen Preis ab 0 eingeben.'**
  String get stockInvalidPrice;

  /// No description provided for @stockBook.
  ///
  /// In de, this message translates to:
  /// **'Buchen'**
  String get stockBook;

  /// No description provided for @stockBookedSnack.
  ///
  /// In de, this message translates to:
  /// **'Gebucht.'**
  String get stockBookedSnack;

  /// No description provided for @stockReverse.
  ///
  /// In de, this message translates to:
  /// **'Stornieren'**
  String get stockReverse;

  /// No description provided for @stockReverseConfirm.
  ///
  /// In de, this message translates to:
  /// **'Buchung „{text}“ stornieren? Sie bleibt durchgestrichen sichtbar.'**
  String stockReverseConfirm(String text);

  /// No description provided for @stockReversal.
  ///
  /// In de, this message translates to:
  /// **'Storno'**
  String get stockReversal;

  /// No description provided for @stockReversed.
  ///
  /// In de, this message translates to:
  /// **'storniert'**
  String get stockReversed;

  /// No description provided for @stockPending.
  ///
  /// In de, this message translates to:
  /// **'Noch nicht übertragen'**
  String get stockPending;

  /// No description provided for @stockRejected.
  ///
  /// In de, this message translates to:
  /// **'Vom Server abgelehnt: {reason}'**
  String stockRejected(String reason);

  /// No description provided for @stockCountedText.
  ///
  /// In de, this message translates to:
  /// **'gezählt {quantity}'**
  String stockCountedText(String quantity);

  /// No description provided for @stockPackagesText.
  ///
  /// In de, this message translates to:
  /// **'{count} × {size}'**
  String stockPackagesText(int count, String size);

  /// No description provided for @stockPriceText.
  ///
  /// In de, this message translates to:
  /// **'{price} €/{unit}'**
  String stockPriceText(String price, String unit);

  /// No description provided for @sprayRelease.
  ///
  /// In de, this message translates to:
  /// **'Freigeben'**
  String get sprayRelease;

  /// No description provided for @sprayPlots.
  ///
  /// In de, this message translates to:
  /// **'Schläge'**
  String get sprayPlots;

  /// No description provided for @sprayPlotsChoose.
  ///
  /// In de, this message translates to:
  /// **'Schläge wählen'**
  String get sprayPlotsChoose;

  /// No description provided for @sprayProductRemove.
  ///
  /// In de, this message translates to:
  /// **'{product} entfernen'**
  String sprayProductRemove(String product);

  /// No description provided for @sprayPlotsCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Schlag} other{{count} Schläge}}'**
  String sprayPlotsCount(int count);

  /// No description provided for @sprayPlotsRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte mindestens einen Schlag wählen.'**
  String get sprayPlotsRequired;

  /// No description provided for @sprayShare.
  ///
  /// In de, this message translates to:
  /// **'Behandelter Anteil (%)'**
  String get sprayShare;

  /// No description provided for @sprayShareHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. 33 für den Unterstockstreifen'**
  String get sprayShareHint;

  /// No description provided for @sprayShareInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte 1 bis 100 eingeben.'**
  String get sprayShareInvalid;

  /// No description provided for @sprayWater.
  ///
  /// In de, this message translates to:
  /// **'Wasser (l/ha)'**
  String get sprayWater;

  /// No description provided for @sprayTank.
  ///
  /// In de, this message translates to:
  /// **'Tankvolumen (l)'**
  String get sprayTank;

  /// No description provided for @sprayProducts.
  ///
  /// In de, this message translates to:
  /// **'Mittel'**
  String get sprayProducts;

  /// No description provided for @sprayProductAdd.
  ///
  /// In de, this message translates to:
  /// **'Mittel hinzufügen'**
  String get sprayProductAdd;

  /// No description provided for @sprayProductsRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte mindestens ein Mittel hinzufügen.'**
  String get sprayProductsRequired;

  /// No description provided for @sprayDose.
  ///
  /// In de, this message translates to:
  /// **'Aufwand ({unit}/ha)'**
  String sprayDose(String unit);

  /// No description provided for @sprayAuthorisedDoses.
  ///
  /// In de, this message translates to:
  /// **'Zugelassen:'**
  String get sprayAuthorisedDoses;

  /// No description provided for @sprayNotes.
  ///
  /// In de, this message translates to:
  /// **'Notiz (optional)'**
  String get sprayNotes;

  /// No description provided for @sprayTotalArea.
  ///
  /// In de, this message translates to:
  /// **'Behandelte Fläche: {area}'**
  String sprayTotalArea(String area);

  /// No description provided for @sprayShareText.
  ///
  /// In de, this message translates to:
  /// **'Anteil {pct} %'**
  String sprayShareText(String pct);

  /// No description provided for @sprayWaterTotal.
  ///
  /// In de, this message translates to:
  /// **'Wasser gesamt: {quantity}'**
  String sprayWaterTotal(String quantity);

  /// No description provided for @sprayProductTotal.
  ///
  /// In de, this message translates to:
  /// **'{dose}/ha · gesamt {total}'**
  String sprayProductTotal(String dose, String total);

  /// No description provided for @sprayFills.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Keine Füllung} =1{1 Füllung} other{{count} Füllungen}}'**
  String sprayFills(int count);

  /// No description provided for @sprayFill.
  ///
  /// In de, this message translates to:
  /// **'Füllung {n}: {water} Wasser'**
  String sprayFill(int n, String water);

  /// No description provided for @sprayFillRest.
  ///
  /// In de, this message translates to:
  /// **'Restfüllung: {water} Wasser'**
  String sprayFillRest(String water);

  /// No description provided for @sprayWarnings.
  ///
  /// In de, this message translates to:
  /// **'Hinweise'**
  String get sprayWarnings;

  /// No description provided for @sprayWarnNotUsable.
  ///
  /// In de, this message translates to:
  /// **'{product}: keine gültige Zulassung.'**
  String sprayWarnNotUsable(String product);

  /// No description provided for @sprayWarnDose.
  ///
  /// In de, this message translates to:
  /// **'{product}: Aufwand {dose} liegt über der zugelassenen Höchstmenge {max}.'**
  String sprayWarnDose(String product, String dose, String max);

  /// No description provided for @sprayWarnCrop.
  ///
  /// In de, this message translates to:
  /// **'{product}: keine Zulassung für die Kultur von {plots}.'**
  String sprayWarnCrop(String product, String plots);

  /// No description provided for @sprayWarnStock.
  ///
  /// In de, this message translates to:
  /// **'{product}: gebraucht {needed}, im Lager {available}.'**
  String sprayWarnStock(String product, String needed, String available);

  /// No description provided for @sprayPickProduct.
  ///
  /// In de, this message translates to:
  /// **'Mittel wählen'**
  String get sprayPickProduct;

  /// No description provided for @sprayUnknown.
  ///
  /// In de, this message translates to:
  /// **'Unbekannt'**
  String get sprayUnknown;

  /// No description provided for @sprayDone.
  ///
  /// In de, this message translates to:
  /// **'Fertig'**
  String get sprayDone;

  /// No description provided for @sprayPlotsSearch.
  ///
  /// In de, this message translates to:
  /// **'Schlag suchen'**
  String get sprayPlotsSearch;

  /// No description provided for @plotPickMap.
  ///
  /// In de, this message translates to:
  /// **'Karte'**
  String get plotPickMap;

  /// No description provided for @plotPickList.
  ///
  /// In de, this message translates to:
  /// **'Liste'**
  String get plotPickList;

  /// No description provided for @plotPickTapHint.
  ///
  /// In de, this message translates to:
  /// **'Schläge auf der Karte antippen'**
  String get plotPickTapHint;

  /// No description provided for @plotPickNone.
  ///
  /// In de, this message translates to:
  /// **'Noch kein Schlag gewählt'**
  String get plotPickNone;

  /// No description provided for @plotPickSummary.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Schlag · {area}} other{{count} Schläge · {area}}}'**
  String plotPickSummary(int count, String area);

  /// No description provided for @plotGroups.
  ///
  /// In de, this message translates to:
  /// **'Gruppen'**
  String get plotGroups;

  /// No description provided for @plotGroupsTitle.
  ///
  /// In de, this message translates to:
  /// **'Schlaggruppen'**
  String get plotGroupsTitle;

  /// No description provided for @plotGroupsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Gruppen.'**
  String get plotGroupsEmpty;

  /// No description provided for @plotGroupAdd.
  ///
  /// In de, this message translates to:
  /// **'Gruppe anlegen'**
  String get plotGroupAdd;

  /// No description provided for @plotGroupEdit.
  ///
  /// In de, this message translates to:
  /// **'Gruppe bearbeiten'**
  String get plotGroupEdit;

  /// No description provided for @plotGroupName.
  ///
  /// In de, this message translates to:
  /// **'Name'**
  String get plotGroupName;

  /// No description provided for @plotGroupNameRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte einen Namen eingeben.'**
  String get plotGroupNameRequired;

  /// No description provided for @plotGroupColor.
  ///
  /// In de, this message translates to:
  /// **'Farbe'**
  String get plotGroupColor;

  /// No description provided for @plotGroupPlots.
  ///
  /// In de, this message translates to:
  /// **'Schläge der Gruppe'**
  String get plotGroupPlots;

  /// No description provided for @plotGroupDelete.
  ///
  /// In de, this message translates to:
  /// **'Gruppe löschen'**
  String get plotGroupDelete;

  /// No description provided for @plotGroupDeleteConfirm.
  ///
  /// In de, this message translates to:
  /// **'Gruppe „{name}“ löschen? Die Schläge bleiben erhalten.'**
  String plotGroupDeleteConfirm(String name);

  /// No description provided for @plotGroupExists.
  ///
  /// In de, this message translates to:
  /// **'Es gibt schon eine Gruppe mit diesem Namen.'**
  String get plotGroupExists;

  /// No description provided for @plotGroupFilterAll.
  ///
  /// In de, this message translates to:
  /// **'Alle Gruppen'**
  String get plotGroupFilterAll;

  /// No description provided for @plotGroupsHint.
  ///
  /// In de, this message translates to:
  /// **'Gruppe antippen wählt alle ihre Schläge, nochmal antippen nimmt sie heraus.'**
  String get plotGroupsHint;

  /// No description provided for @plotGroupNewPlanting.
  ///
  /// In de, this message translates to:
  /// **'Pflanzung dieses Jahr ({year})'**
  String plotGroupNewPlanting(String year);

  /// No description provided for @plotGroupLastPlanting.
  ///
  /// In de, this message translates to:
  /// **'Pflanzung letztes Jahr ({year})'**
  String plotGroupLastPlanting(String year);

  /// No description provided for @plotGroupsOwn.
  ///
  /// In de, this message translates to:
  /// **'Eigene Gruppen'**
  String get plotGroupsOwn;

  /// No description provided for @plotGroupsAuto.
  ///
  /// In de, this message translates to:
  /// **'Automatische Gruppen'**
  String get plotGroupsAuto;

  /// No description provided for @plotGroupsAutoHint.
  ///
  /// In de, this message translates to:
  /// **'Ergeben sich aus Sorte und Pflanzjahr der Weinberge und halten sich selbst aktuell.'**
  String get plotGroupsAutoHint;

  /// No description provided for @navApplications.
  ///
  /// In de, this message translates to:
  /// **'Anwendungen'**
  String get navApplications;

  /// No description provided for @applTitle.
  ///
  /// In de, this message translates to:
  /// **'Pflanzenschutz-Anwendungen'**
  String get applTitle;

  /// No description provided for @applEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Anwendungen erfasst.'**
  String get applEmpty;

  /// No description provided for @applAdd.
  ///
  /// In de, this message translates to:
  /// **'Anwendung erfassen'**
  String get applAdd;

  /// No description provided for @applStageWeather.
  ///
  /// In de, this message translates to:
  /// **'Stadium und Wetter'**
  String get applStageWeather;

  /// No description provided for @applWarningsOpen.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Hinweis steht oben beim Mittel.} other{{count} Hinweise stehen oben bei den Mitteln.}}'**
  String applWarningsOpen(int count);

  /// No description provided for @applTitleOne.
  ///
  /// In de, this message translates to:
  /// **'Anwendung vom {date}'**
  String applTitleOne(String date);

  /// No description provided for @applApplicator.
  ///
  /// In de, this message translates to:
  /// **'Anwender'**
  String get applApplicator;

  /// No description provided for @applStart.
  ///
  /// In de, this message translates to:
  /// **'Beginn'**
  String get applStart;

  /// No description provided for @applEnd.
  ///
  /// In de, this message translates to:
  /// **'Ende'**
  String get applEnd;

  /// No description provided for @applEndNone.
  ///
  /// In de, this message translates to:
  /// **'Ende (optional)'**
  String get applEndNone;

  /// No description provided for @applEndBeforeStart.
  ///
  /// In de, this message translates to:
  /// **'Das Ende liegt vor dem Beginn.'**
  String get applEndBeforeStart;

  /// No description provided for @applBbch.
  ///
  /// In de, this message translates to:
  /// **'BBCH-Stadium'**
  String get applBbch;

  /// No description provided for @applBbchHint.
  ///
  /// In de, this message translates to:
  /// **'zweistellig, z. B. 61'**
  String get applBbchHint;

  /// No description provided for @applBbchInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte ein zweistelliges BBCH-Stadium eingeben.'**
  String get applBbchInvalid;

  /// No description provided for @applTarget.
  ///
  /// In de, this message translates to:
  /// **'Schaderreger (optional)'**
  String get applTarget;

  /// No description provided for @applWeather.
  ///
  /// In de, this message translates to:
  /// **'Wetter (optional)'**
  String get applWeather;

  /// No description provided for @applWater.
  ///
  /// In de, this message translates to:
  /// **'Wasser in l/ha (optional)'**
  String get applWater;

  /// No description provided for @applStartHint.
  ///
  /// In de, this message translates to:
  /// **'Tag und Uhrzeit gehören in die Aufzeichnung.'**
  String get applStartHint;

  /// No description provided for @applCrop.
  ///
  /// In de, this message translates to:
  /// **'Kultur'**
  String get applCrop;

  /// No description provided for @applPlotRecorded.
  ///
  /// In de, this message translates to:
  /// **'bereits erfasst'**
  String get applPlotRecorded;

  /// No description provided for @applTotal.
  ///
  /// In de, this message translates to:
  /// **'Verbrauch gesamt ({unit})'**
  String applTotal(String unit);

  /// No description provided for @applTotalHint.
  ///
  /// In de, this message translates to:
  /// **'berechnet, änderbar'**
  String get applTotalHint;

  /// No description provided for @applTotalReset.
  ///
  /// In de, this message translates to:
  /// **'Wieder berechnen'**
  String get applTotalReset;

  /// No description provided for @applTotalNoArea.
  ///
  /// In de, this message translates to:
  /// **'Wird berechnet, sobald Schläge gewählt sind.'**
  String get applTotalNoArea;

  /// No description provided for @applNoCrop.
  ///
  /// In de, this message translates to:
  /// **'{plot}: Für diese Saison ist keine Kultur eingetragen. Bitte zuerst am Schlag die Kultur erfassen.'**
  String applNoCrop(String plot);

  /// No description provided for @applCropChoice.
  ///
  /// In de, this message translates to:
  /// **'Für welche Kultur war die Behandlung?'**
  String get applCropChoice;

  /// No description provided for @applCropOption.
  ///
  /// In de, this message translates to:
  /// **'{crop} (Ernte {season})'**
  String applCropOption(String crop, int season);

  /// No description provided for @applCropNext.
  ///
  /// In de, this message translates to:
  /// **'Für {year} ist keine Kultur eingetragen. Aufgezeichnet wird die Folgekultur {crop}.'**
  String applCropNext(int year, String crop);

  /// No description provided for @applNoRegistration.
  ///
  /// In de, this message translates to:
  /// **'{product}: Die Zulassungsnummer fehlt. Bitte am Mittel ergänzen.'**
  String applNoRegistration(String product);

  /// No description provided for @applSaved.
  ///
  /// In de, this message translates to:
  /// **'Anwendung gespeichert'**
  String get applSaved;

  /// No description provided for @applRejected.
  ///
  /// In de, this message translates to:
  /// **'Vom Server abgelehnt: {reason}'**
  String applRejected(String reason);

  /// No description provided for @applReverse.
  ///
  /// In de, this message translates to:
  /// **'Stornieren'**
  String get applReverse;

  /// No description provided for @applReverseConfirm.
  ///
  /// In de, this message translates to:
  /// **'Anwendung vom {date} stornieren? Der Verbrauch wird dem Lager wieder gutgeschrieben.'**
  String applReverseConfirm(String date);

  /// No description provided for @applReversedSnack.
  ///
  /// In de, this message translates to:
  /// **'Anwendung storniert'**
  String get applReversedSnack;

  /// No description provided for @applReversal.
  ///
  /// In de, this message translates to:
  /// **'Storno'**
  String get applReversal;

  /// No description provided for @applReversed.
  ///
  /// In de, this message translates to:
  /// **'storniert'**
  String get applReversed;

  /// No description provided for @applWarnBbch.
  ///
  /// In de, this message translates to:
  /// **'{product}: BBCH {stage} liegt außerhalb des zugelassenen Bereichs ({ranges}).'**
  String applWarnBbch(String product, String stage, String ranges);

  /// No description provided for @exportTitle.
  ///
  /// In de, this message translates to:
  /// **'Pflanzenschutz exportieren'**
  String get exportTitle;

  /// No description provided for @exportPeriod.
  ///
  /// In de, this message translates to:
  /// **'Zeitraum'**
  String get exportPeriod;

  /// No description provided for @exportAllPlots.
  ///
  /// In de, this message translates to:
  /// **'Alle Schläge'**
  String get exportAllPlots;

  /// No description provided for @exportFormat.
  ///
  /// In de, this message translates to:
  /// **'Format'**
  String get exportFormat;

  /// No description provided for @exportPdf.
  ///
  /// In de, this message translates to:
  /// **'PDF für Kontrollen'**
  String get exportPdf;

  /// No description provided for @exportCsv.
  ///
  /// In de, this message translates to:
  /// **'CSV für Excel'**
  String get exportCsv;

  /// No description provided for @exportOrder.
  ///
  /// In de, this message translates to:
  /// **'PDF ordnen'**
  String get exportOrder;

  /// No description provided for @exportByDate.
  ///
  /// In de, this message translates to:
  /// **'nach Datum'**
  String get exportByDate;

  /// No description provided for @exportByPlot.
  ///
  /// In de, this message translates to:
  /// **'nach Schlag'**
  String get exportByPlot;

  /// No description provided for @exportHint.
  ///
  /// In de, this message translates to:
  /// **'Eine Zeile je Anwendung, Schlag und Mittel. Stornierte Anwendungen sind nicht enthalten. Der Export braucht eine Internetverbindung.'**
  String get exportHint;

  /// No description provided for @exportStart.
  ///
  /// In de, this message translates to:
  /// **'Exportieren'**
  String get exportStart;

  /// No description provided for @workTypesTitle.
  ///
  /// In de, this message translates to:
  /// **'Arbeitsarten'**
  String get workTypesTitle;

  /// No description provided for @workTypeAdd.
  ///
  /// In de, this message translates to:
  /// **'Arbeitsart anlegen'**
  String get workTypeAdd;

  /// No description provided for @workTypeEdit.
  ///
  /// In de, this message translates to:
  /// **'Arbeitsart bearbeiten'**
  String get workTypeEdit;

  /// No description provided for @workTypeNameDe.
  ///
  /// In de, this message translates to:
  /// **'Name (Deutsch)'**
  String get workTypeNameDe;

  /// No description provided for @workTypeCategory.
  ///
  /// In de, this message translates to:
  /// **'Bereich'**
  String get workTypeCategory;

  /// No description provided for @workTypeCountsArea.
  ///
  /// In de, this message translates to:
  /// **'Zählt Fläche'**
  String get workTypeCountsArea;

  /// No description provided for @workTypeCountsAreaHint.
  ///
  /// In de, this message translates to:
  /// **'Aus für Arbeiten ohne Schlagfläche, z. B. Werkstatt'**
  String get workTypeCountsAreaHint;

  /// No description provided for @workTypeNoArea.
  ///
  /// In de, this message translates to:
  /// **'ohne Fläche'**
  String get workTypeNoArea;

  /// No description provided for @workCategoryManual.
  ///
  /// In de, this message translates to:
  /// **'Handarbeit'**
  String get workCategoryManual;

  /// No description provided for @workCategoryMachine.
  ///
  /// In de, this message translates to:
  /// **'Maschinenarbeit'**
  String get workCategoryMachine;

  /// No description provided for @workCategorySpray.
  ///
  /// In de, this message translates to:
  /// **'Pflanzenschutz'**
  String get workCategorySpray;

  /// No description provided for @workCategoryHarvest.
  ///
  /// In de, this message translates to:
  /// **'Ernte'**
  String get workCategoryHarvest;

  /// No description provided for @workCategoryOther.
  ///
  /// In de, this message translates to:
  /// **'Sonstiges'**
  String get workCategoryOther;

  /// No description provided for @workActive.
  ///
  /// In de, this message translates to:
  /// **'Aktiv'**
  String get workActive;

  /// No description provided for @workInactive.
  ///
  /// In de, this message translates to:
  /// **'deaktiviert'**
  String get workInactive;

  /// No description provided for @workNameRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte einen Namen eingeben.'**
  String get workNameRequired;

  /// No description provided for @machinesTitle.
  ///
  /// In de, this message translates to:
  /// **'Maschinen'**
  String get machinesTitle;

  /// No description provided for @machineAdd.
  ///
  /// In de, this message translates to:
  /// **'Maschine anlegen'**
  String get machineAdd;

  /// No description provided for @machineEdit.
  ///
  /// In de, this message translates to:
  /// **'Maschine bearbeiten'**
  String get machineEdit;

  /// No description provided for @machineName.
  ///
  /// In de, this message translates to:
  /// **'Name'**
  String get machineName;

  /// No description provided for @machineKind.
  ///
  /// In de, this message translates to:
  /// **'Typ'**
  String get machineKind;

  /// No description provided for @machineMoreContents.
  ///
  /// In de, this message translates to:
  /// **'Kauf, Nutzung und Kosten'**
  String get machineMoreContents;

  /// No description provided for @machineOne.
  ///
  /// In de, this message translates to:
  /// **'Maschine'**
  String get machineOne;

  /// No description provided for @machineKindNone.
  ///
  /// In de, this message translates to:
  /// **'Typ nicht gesetzt'**
  String get machineKindNone;

  /// No description provided for @machineKindTractor.
  ///
  /// In de, this message translates to:
  /// **'Schlepper'**
  String get machineKindTractor;

  /// No description provided for @machineKindImplement.
  ///
  /// In de, this message translates to:
  /// **'Anbaugerät'**
  String get machineKindImplement;

  /// No description provided for @machineKindSprayer.
  ///
  /// In de, this message translates to:
  /// **'Pflanzenschutzgerät'**
  String get machineKindSprayer;

  /// No description provided for @machineKindHarvester.
  ///
  /// In de, this message translates to:
  /// **'Vollernter'**
  String get machineKindHarvester;

  /// No description provided for @machineKindVehicle.
  ///
  /// In de, this message translates to:
  /// **'Fahrzeug'**
  String get machineKindVehicle;

  /// No description provided for @machineKindOther.
  ///
  /// In de, this message translates to:
  /// **'Sonstiges Gerät'**
  String get machineKindOther;

  /// No description provided for @machineHourMeterStart.
  ///
  /// In de, this message translates to:
  /// **'Betriebsstunden bei Übernahme (optional)'**
  String get machineHourMeterStart;

  /// No description provided for @machinePurchaseDate.
  ///
  /// In de, this message translates to:
  /// **'Kaufdatum'**
  String get machinePurchaseDate;

  /// No description provided for @machinePurchasePrice.
  ///
  /// In de, this message translates to:
  /// **'Kaufpreis in € (optional)'**
  String get machinePurchasePrice;

  /// No description provided for @machineServiceLife.
  ///
  /// In de, this message translates to:
  /// **'Nutzungsdauer in Jahren (optional)'**
  String get machineServiceLife;

  /// No description provided for @navWork.
  ///
  /// In de, this message translates to:
  /// **'Arbeit'**
  String get navWork;

  /// No description provided for @workTitle.
  ///
  /// In de, this message translates to:
  /// **'Arbeitsgänge'**
  String get workTitle;

  /// No description provided for @workAdd.
  ///
  /// In de, this message translates to:
  /// **'Arbeit nachtragen'**
  String get workAdd;

  /// No description provided for @workChange.
  ///
  /// In de, this message translates to:
  /// **'Arbeit ändern'**
  String get workChange;

  /// No description provided for @workChangeHint.
  ///
  /// In de, this message translates to:
  /// **'Beim Speichern wird der bisherige Eintrag storniert und der geänderte neu gebucht.'**
  String get workChangeHint;

  /// No description provided for @workCrewCount.
  ///
  /// In de, this message translates to:
  /// **'{count} Personen'**
  String workCrewCount(int count);

  /// No description provided for @workRejected.
  ///
  /// In de, this message translates to:
  /// **'Vom Server abgelehnt: {reason}'**
  String workRejected(String reason);

  /// No description provided for @workType.
  ///
  /// In de, this message translates to:
  /// **'Arbeitsart'**
  String get workType;

  /// No description provided for @workTypeRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte eine Arbeitsart wählen.'**
  String get workTypeRequired;

  /// No description provided for @workDay.
  ///
  /// In de, this message translates to:
  /// **'Tag'**
  String get workDay;

  /// No description provided for @workCrew.
  ///
  /// In de, this message translates to:
  /// **'Personen'**
  String get workCrew;

  /// No description provided for @workCrewChoose.
  ///
  /// In de, this message translates to:
  /// **'Personen wählen'**
  String get workCrewChoose;

  /// No description provided for @workCrewHint.
  ///
  /// In de, this message translates to:
  /// **'Alle Personen bekommen dieselben Schläge und Zeiten.'**
  String get workCrewHint;

  /// No description provided for @workHelpers.
  ///
  /// In de, this message translates to:
  /// **'Helfer ohne Namen'**
  String get workHelpers;

  /// No description provided for @workHelpersHint.
  ///
  /// In de, this message translates to:
  /// **'Zählen in der Auswertung mit dem Satz „Aushilfe“.'**
  String get workHelpersHint;

  /// No description provided for @workHelpersCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Helfer} other{{count} Helfer}}'**
  String workHelpersCount(int count);

  /// No description provided for @workHelpersLess.
  ///
  /// In de, this message translates to:
  /// **'Einer weniger'**
  String get workHelpersLess;

  /// No description provided for @workHelpersMore.
  ///
  /// In de, this message translates to:
  /// **'Einer mehr'**
  String get workHelpersMore;

  /// No description provided for @workCrewApply.
  ///
  /// In de, this message translates to:
  /// **'{count} übernehmen'**
  String workCrewApply(int count);

  /// No description provided for @workTask.
  ///
  /// In de, this message translates to:
  /// **'Aufgabe (optional)'**
  String get workTask;

  /// No description provided for @workTaskPick.
  ///
  /// In de, this message translates to:
  /// **'Aufgabe wählen'**
  String get workTaskPick;

  /// No description provided for @workTaskHint.
  ///
  /// In de, this message translates to:
  /// **'Gehört die Arbeit zu einer geplanten Aufgabe? Dann zählt sie dort mit.'**
  String get workTaskHint;

  /// No description provided for @workBranch.
  ///
  /// In de, this message translates to:
  /// **'Arbeit im'**
  String get workBranch;

  /// No description provided for @workTaskPlots.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Offenen Schlag der Aufgabe übernehmen} other{{count} offene Schläge der Aufgabe übernehmen}}'**
  String workTaskPlots(int count);

  /// No description provided for @workMachine.
  ///
  /// In de, this message translates to:
  /// **'Maschine (optional)'**
  String get workMachine;

  /// No description provided for @workImplement.
  ///
  /// In de, this message translates to:
  /// **'Anbaugerät (optional)'**
  String get workImplement;

  /// No description provided for @workMachineNone.
  ///
  /// In de, this message translates to:
  /// **'keine'**
  String get workMachineNone;

  /// No description provided for @workSegments.
  ///
  /// In de, this message translates to:
  /// **'Schläge und Zeiten'**
  String get workSegments;

  /// No description provided for @workAddTimeSpan.
  ///
  /// In de, this message translates to:
  /// **'Zeitraum'**
  String get workAddTimeSpan;

  /// No description provided for @workSegmentsRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte mindestens einen Schlag mit Uhrzeit von–bis hinzufügen.'**
  String get workSegmentsRequired;

  /// No description provided for @workNoPlot.
  ///
  /// In de, this message translates to:
  /// **'ohne Schlag'**
  String get workNoPlot;

  /// No description provided for @workAreaFull.
  ///
  /// In de, this message translates to:
  /// **'ganz'**
  String get workAreaFull;

  /// No description provided for @workAreaRows.
  ///
  /// In de, this message translates to:
  /// **'Zeilen'**
  String get workAreaRows;

  /// No description provided for @workAreaShare.
  ///
  /// In de, this message translates to:
  /// **'Prozent'**
  String get workAreaShare;

  /// No description provided for @workRowsOf.
  ///
  /// In de, this message translates to:
  /// **'Zeilen (von {total})'**
  String workRowsOf(int total);

  /// No description provided for @workSharePct.
  ///
  /// In de, this message translates to:
  /// **'Anteil in %'**
  String get workSharePct;

  /// No description provided for @workRowsInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte eine Zeilenzahl zwischen 1 und {total} eingeben.'**
  String workRowsInvalid(int total);

  /// No description provided for @workRowsCount.
  ///
  /// In de, this message translates to:
  /// **'{count} Zeilen'**
  String workRowsCount(int count);

  /// No description provided for @workEndNotAfterStart.
  ///
  /// In de, this message translates to:
  /// **'Das Ende muss nach dem Beginn liegen.'**
  String get workEndNotAfterStart;

  /// No description provided for @workOverlap.
  ///
  /// In de, this message translates to:
  /// **'Die Zeit überschneidet sich mit einem anderen Schlag.'**
  String get workOverlap;

  /// No description provided for @workPlotMissing.
  ///
  /// In de, this message translates to:
  /// **'Für diese Arbeitsart bitte einen Schlag wählen.'**
  String get workPlotMissing;

  /// No description provided for @workFieldTime.
  ///
  /// In de, this message translates to:
  /// **'Je Person {time}'**
  String workFieldTime(String time);

  /// No description provided for @workCrewTime.
  ///
  /// In de, this message translates to:
  /// **'zusammen {time}'**
  String workCrewTime(String time);

  /// No description provided for @workSaved.
  ///
  /// In de, this message translates to:
  /// **'Arbeit gespeichert'**
  String get workSaved;

  /// No description provided for @workTimes.
  ///
  /// In de, this message translates to:
  /// **'Uhrzeit'**
  String get workTimes;

  /// No description provided for @workFieldTimeLabel.
  ///
  /// In de, this message translates to:
  /// **'Zeit je Person'**
  String get workFieldTimeLabel;

  /// No description provided for @workCrewTimeLabel.
  ///
  /// In de, this message translates to:
  /// **'Arbeitsstunden gesamt'**
  String get workCrewTimeLabel;

  /// No description provided for @workArea.
  ///
  /// In de, this message translates to:
  /// **'Bearbeitete Fläche'**
  String get workArea;

  /// No description provided for @workRecordedBy.
  ///
  /// In de, this message translates to:
  /// **'Erfasst von'**
  String get workRecordedBy;

  /// No description provided for @workReverseConfirm.
  ///
  /// In de, this message translates to:
  /// **'Arbeit vom {date} stornieren? Sie gilt dann für alle Personen als nicht erfasst.'**
  String workReverseConfirm(String date);

  /// No description provided for @workReversedSnack.
  ///
  /// In de, this message translates to:
  /// **'Arbeit storniert – wiederherstellbar unter ⋮ › Gelöschte Arbeiten'**
  String get workReversedSnack;

  /// No description provided for @workDeleted.
  ///
  /// In de, this message translates to:
  /// **'Gelöschte Arbeiten'**
  String get workDeleted;

  /// No description provided for @workDeletedEmpty.
  ///
  /// In de, this message translates to:
  /// **'Keine gelöschten Arbeiten.'**
  String get workDeletedEmpty;

  /// No description provided for @workDeletedHint.
  ///
  /// In de, this message translates to:
  /// **'Gelöscht – zählt nirgends mit. Bei Bedarf wiederherstellen.'**
  String get workDeletedHint;

  /// No description provided for @workRestore.
  ///
  /// In de, this message translates to:
  /// **'Wiederherstellen'**
  String get workRestore;

  /// No description provided for @workRestoredSnack.
  ///
  /// In de, this message translates to:
  /// **'Arbeit wiederhergestellt'**
  String get workRestoredSnack;

  /// No description provided for @workChangedHint.
  ///
  /// In de, this message translates to:
  /// **'Geändert – frühere Fassung ansehen'**
  String get workChangedHint;

  /// No description provided for @workRestoredHint.
  ///
  /// In de, this message translates to:
  /// **'Wiederhergestellt – gelöschte Fassung ansehen'**
  String get workRestoredHint;

  /// No description provided for @workReplacedHint.
  ///
  /// In de, this message translates to:
  /// **'Frühere Fassung, ersetzt – aktuelle ansehen'**
  String get workReplacedHint;

  /// No description provided for @adminCanLeadCrew.
  ///
  /// In de, this message translates to:
  /// **'Darf Kolonne führen'**
  String get adminCanLeadCrew;

  /// No description provided for @adminCanLeadCrewHint.
  ///
  /// In de, this message translates to:
  /// **'Darf Arbeit auch für andere Personen eintragen.'**
  String get adminCanLeadCrewHint;

  /// No description provided for @tasksTitle.
  ///
  /// In de, this message translates to:
  /// **'Aufgaben'**
  String get tasksTitle;

  /// No description provided for @tasksEmpty.
  ///
  /// In de, this message translates to:
  /// **'Keine Aufgaben.'**
  String get tasksEmpty;

  /// No description provided for @tasksAllDone.
  ///
  /// In de, this message translates to:
  /// **'Alle Aufgaben erledigt.'**
  String get tasksAllDone;

  /// No description provided for @taskAdd.
  ///
  /// In de, this message translates to:
  /// **'Aufgabe anlegen'**
  String get taskAdd;

  /// No description provided for @taskEdit.
  ///
  /// In de, this message translates to:
  /// **'Aufgabe bearbeiten'**
  String get taskEdit;

  /// No description provided for @taskSaved.
  ///
  /// In de, this message translates to:
  /// **'Aufgabe gespeichert'**
  String get taskSaved;

  /// No description provided for @taskTitleLabel.
  ///
  /// In de, this message translates to:
  /// **'Titel (optional)'**
  String get taskTitleLabel;

  /// No description provided for @taskTitleHint.
  ///
  /// In de, this message translates to:
  /// **'Leer: Name der Arbeitsart'**
  String get taskTitleHint;

  /// No description provided for @taskFromPlanHint.
  ///
  /// In de, this message translates to:
  /// **'Arbeitsart, Schläge und Datum stammen aus einem Plan auf dem Server. Ändern lassen sie sich erst, wenn der Server aktualisiert ist.'**
  String get taskFromPlanHint;

  /// No description provided for @taskDue.
  ///
  /// In de, this message translates to:
  /// **'fällig {date}'**
  String taskDue(String date);

  /// No description provided for @taskDueLabel.
  ///
  /// In de, this message translates to:
  /// **'Fällig'**
  String get taskDueLabel;

  /// No description provided for @taskDoneSwitch.
  ///
  /// In de, this message translates to:
  /// **'Schon erledigt'**
  String get taskDoneSwitch;

  /// No description provided for @taskPlanned.
  ///
  /// In de, this message translates to:
  /// **'Steht noch an'**
  String get taskPlanned;

  /// No description provided for @taskMoreContents.
  ///
  /// In de, this message translates to:
  /// **'Titel, Priorität, Notiz'**
  String get taskMoreContents;

  /// No description provided for @taskMoreContentsDone.
  ///
  /// In de, this message translates to:
  /// **'Titel, Notiz'**
  String get taskMoreContentsDone;

  /// No description provided for @taskDueDay.
  ///
  /// In de, this message translates to:
  /// **'Fällig am (optional)'**
  String get taskDueDay;

  /// No description provided for @taskDueOn.
  ///
  /// In de, this message translates to:
  /// **'Fällig am {date}'**
  String taskDueOn(String date);

  /// No description provided for @taskDoneOnDay.
  ///
  /// In de, this message translates to:
  /// **'Erledigt: {date}'**
  String taskDoneOnDay(String date);

  /// No description provided for @taskStateOpen.
  ///
  /// In de, this message translates to:
  /// **'Noch nicht begonnen · {area}'**
  String taskStateOpen(String area);

  /// No description provided for @taskStateStarted.
  ///
  /// In de, this message translates to:
  /// **'Begonnen · {done} fertig'**
  String taskStateStarted(String done);

  /// No description provided for @taskStateCancelled.
  ///
  /// In de, this message translates to:
  /// **'Abgebrochen'**
  String get taskStateCancelled;

  /// No description provided for @taskStateUrgent.
  ///
  /// In de, this message translates to:
  /// **'Dringend'**
  String get taskStateUrgent;

  /// No description provided for @tasksSoon.
  ///
  /// In de, this message translates to:
  /// **'Heute und in den nächsten Tagen'**
  String get tasksSoon;

  /// No description provided for @tasksLater.
  ///
  /// In de, this message translates to:
  /// **'Später'**
  String get tasksLater;

  /// No description provided for @tasksNoDate.
  ///
  /// In de, this message translates to:
  /// **'Ohne Termin'**
  String get tasksNoDate;

  /// No description provided for @taskDescription.
  ///
  /// In de, this message translates to:
  /// **'Angaben zur Aufgabe'**
  String get taskDescription;

  /// No description provided for @taskAddDone.
  ///
  /// In de, this message translates to:
  /// **'Erledigte Aufgabe erfassen'**
  String get taskAddDone;

  /// No description provided for @taskDoneOn.
  ///
  /// In de, this message translates to:
  /// **'erledigt am {date}'**
  String taskDoneOn(String date);

  /// No description provided for @taskDoneOnLabel.
  ///
  /// In de, this message translates to:
  /// **'Erledigt am'**
  String get taskDoneOnLabel;

  /// No description provided for @taskDoneTime.
  ///
  /// In de, this message translates to:
  /// **'Arbeitszeit'**
  String get taskDoneTime;

  /// No description provided for @taskDoneTimeOptional.
  ///
  /// In de, this message translates to:
  /// **'Kann leer bleiben. Dann ist die Aufgabe erledigt, die Stunden bleiben unbekannt.'**
  String get taskDoneTimeOptional;

  /// No description provided for @taskDoneTimeOptionalRecord.
  ///
  /// In de, this message translates to:
  /// **'Kann leer bleiben. Ohne Zeit werden Personen und Maschine nicht als Arbeit gebucht, die Aufzeichnung bleibt vollständig.'**
  String get taskDoneTimeOptionalRecord;

  /// No description provided for @taskDoneTimeSpan.
  ///
  /// In de, this message translates to:
  /// **'Von – bis'**
  String get taskDoneTimeSpan;

  /// No description provided for @taskDoneTimeHours.
  ///
  /// In de, this message translates to:
  /// **'Stundenzahl'**
  String get taskDoneTimeHours;

  /// No description provided for @taskDoneTimeSplit.
  ///
  /// In de, this message translates to:
  /// **'gleichmäßig auf die Schläge verteilt'**
  String get taskDoneTimeSplit;

  /// No description provided for @taskDoneSpanIncomplete.
  ///
  /// In de, this message translates to:
  /// **'Bitte Beginn und Ende angeben oder beides leeren.'**
  String get taskDoneSpanIncomplete;

  /// No description provided for @taskDoneFuture.
  ///
  /// In de, this message translates to:
  /// **'Das liegt in der Zukunft.'**
  String get taskDoneFuture;

  /// No description provided for @doneHoursPerPerson.
  ///
  /// In de, this message translates to:
  /// **'Stunden je Person'**
  String get doneHoursPerPerson;

  /// No description provided for @doneHoursInvalid.
  ///
  /// In de, this message translates to:
  /// **'Mehr als 0 und höchstens 24 Stunden, z. B. 1,5'**
  String get doneHoursInvalid;

  /// No description provided for @workHoursOnly.
  ///
  /// In de, this message translates to:
  /// **'nur Stundenzahl, keine Uhrzeit'**
  String get workHoursOnly;

  /// No description provided for @taskDoneNext.
  ///
  /// In de, this message translates to:
  /// **'Weiter'**
  String get taskDoneNext;

  /// No description provided for @taskDoneNextSpray.
  ///
  /// In de, this message translates to:
  /// **'Als Nächstes folgt die Aufzeichnung: BBCH, Beginn und was sonst noch fehlt. Erst damit wird die Aufgabe gespeichert.'**
  String get taskDoneNextSpray;

  /// No description provided for @taskDoneNextFertiliser.
  ///
  /// In de, this message translates to:
  /// **'Als Nächstes folgt die Aufzeichnung. Was Sie hier eintragen, steht dort schon. Erst damit wird die Aufgabe gespeichert.'**
  String get taskDoneNextFertiliser;

  /// No description provided for @taskDoneSaved.
  ///
  /// In de, this message translates to:
  /// **'Aufgabe als erledigt gespeichert'**
  String get taskDoneSaved;

  /// No description provided for @taskDoneOffline.
  ///
  /// In de, this message translates to:
  /// **'Keine Verbindung zum Server. Die Eingaben bleiben hier; bitte später noch einmal speichern, doppelt wird dabei nichts.'**
  String get taskDoneOffline;

  /// No description provided for @taskDoneConflict.
  ///
  /// In de, this message translates to:
  /// **'Diese Aufgabe ist schon mit anderen Angaben gespeichert. Bitte in der Aufgabenliste nachsehen.'**
  String get taskDoneConflict;

  /// No description provided for @taskDoneRecordRequired.
  ///
  /// In de, this message translates to:
  /// **'Zu dieser Arbeit gehört eine Aufzeichnung. Bitte die Aufgabe neu öffnen und die Aufzeichnung ausfüllen.'**
  String get taskDoneRecordRequired;

  /// No description provided for @taskPlotDoneByRecord.
  ///
  /// In de, this message translates to:
  /// **'fertig (Aufzeichnung erfasst)'**
  String get taskPlotDoneByRecord;

  /// No description provided for @taskNeedsRecordHint.
  ///
  /// In de, this message translates to:
  /// **'Hier zählt nur die Aufzeichnung: Ein Schlag ist fertig, sobald sie für ihn erfasst ist. Wird sie storniert, ist er wieder offen.'**
  String get taskNeedsRecordHint;

  /// No description provided for @applStartRequired.
  ///
  /// In de, this message translates to:
  /// **'Der Beginn der Anwendung gehört in die Aufzeichnung. Bitte die Uhrzeit angeben.'**
  String get applStartRequired;

  /// No description provided for @applOpenTask.
  ///
  /// In de, this message translates to:
  /// **'Zur Aufgabe'**
  String get applOpenTask;

  /// No description provided for @fertMore.
  ///
  /// In de, this message translates to:
  /// **'Weiterer Dünger'**
  String get fertMore;

  /// No description provided for @fertPlotRemove.
  ///
  /// In de, this message translates to:
  /// **'{plot} entfernen'**
  String fertPlotRemove(String plot);

  /// No description provided for @fertMoreRemove.
  ///
  /// In de, this message translates to:
  /// **'Dünger entfernen'**
  String get fertMoreRemove;

  /// No description provided for @fertTwice.
  ///
  /// In de, this message translates to:
  /// **'Dieser Dünger ist schon dabei.'**
  String get fertTwice;

  /// No description provided for @recordDueTitle.
  ///
  /// In de, this message translates to:
  /// **'Dazu gehört eine Aufzeichnung'**
  String get recordDueTitle;

  /// No description provided for @recordDueSpray.
  ///
  /// In de, this message translates to:
  /// **'Was schon bekannt ist, wird eingetragen. BBCH-Stadium und Beginn geben Sie selbst an, wenn sie fehlen.'**
  String get recordDueSpray;

  /// No description provided for @recordDueFert.
  ///
  /// In de, this message translates to:
  /// **'Was schon bekannt ist, wird eingetragen. Dünger und Menge geben Sie an.'**
  String get recordDueFert;

  /// No description provided for @recordForPlots.
  ///
  /// In de, this message translates to:
  /// **'Aufzeichnung erfassen: {plots}'**
  String recordForPlots(String plots);

  /// No description provided for @recordWithoutHint.
  ///
  /// In de, this message translates to:
  /// **'Zum Beispiel, wenn sie schon woanders steht. An der Aufgabe steht dann „Aufzeichnung fehlt“.'**
  String get recordWithoutHint;

  /// No description provided for @recordLater.
  ///
  /// In de, this message translates to:
  /// **'Später erfassen'**
  String get recordLater;

  /// No description provided for @recordWithoutTask.
  ///
  /// In de, this message translates to:
  /// **'Aufzeichnung ohne Aufgabe'**
  String get recordWithoutTask;

  /// No description provided for @recordTaskHint.
  ///
  /// In de, this message translates to:
  /// **'Steht etwas an? Legen Sie eine Aufgabe mit Mittel, Menge und Schlägen an. Beim Erledigen entsteht daraus die Aufzeichnung.'**
  String get recordTaskHint;

  /// No description provided for @recordMissing.
  ///
  /// In de, this message translates to:
  /// **'Aufzeichnung fehlt'**
  String get recordMissing;

  /// No description provided for @recordMissingFor.
  ///
  /// In de, this message translates to:
  /// **'Noch nicht aufgezeichnet: {plots}'**
  String recordMissingFor(String plots);

  /// No description provided for @recordAddMissing.
  ///
  /// In de, this message translates to:
  /// **'Aufzeichnung nachtragen'**
  String get recordAddMissing;

  /// No description provided for @recordMaybeThere.
  ///
  /// In de, this message translates to:
  /// **'Am {day} gibt es schon eine Aufzeichnung ohne Aufgabe für: {plots}. Bitte nicht doppelt erfassen.'**
  String recordMaybeThere(String day, String plots);

  /// No description provided for @recordTickHint.
  ///
  /// In de, this message translates to:
  /// **'Beim Abhaken geht es gleich zur Aufzeichnung.'**
  String get recordTickHint;

  /// No description provided for @recordMoreDetails.
  ///
  /// In de, this message translates to:
  /// **'Weitere Angaben'**
  String get recordMoreDetails;

  /// No description provided for @formTranslations.
  ///
  /// In de, this message translates to:
  /// **'Übersetzungen'**
  String get formTranslations;

  /// No description provided for @formTranslationsHint.
  ///
  /// In de, this message translates to:
  /// **'Leer: der deutsche Name'**
  String get formTranslationsHint;

  /// No description provided for @formClear.
  ///
  /// In de, this message translates to:
  /// **'{field}: Eingabe leeren'**
  String formClear(String field);

  /// No description provided for @formWhatWhere.
  ///
  /// In de, this message translates to:
  /// **'Was und wo'**
  String get formWhatWhere;

  /// No description provided for @formWhat.
  ///
  /// In de, this message translates to:
  /// **'Was'**
  String get formWhat;

  /// No description provided for @formWhereWhen.
  ///
  /// In de, this message translates to:
  /// **'Wo und wann'**
  String get formWhereWhen;

  /// No description provided for @formWhere.
  ///
  /// In de, this message translates to:
  /// **'Wo'**
  String get formWhere;

  /// No description provided for @formWho.
  ///
  /// In de, this message translates to:
  /// **'Wer'**
  String get formWho;

  /// No description provided for @formWithWhat.
  ///
  /// In de, this message translates to:
  /// **'Womit'**
  String get formWithWhat;

  /// No description provided for @formHow.
  ///
  /// In de, this message translates to:
  /// **'Wie'**
  String get formHow;

  /// No description provided for @workPlotsNone.
  ///
  /// In de, this message translates to:
  /// **'Noch kein Schlag gewählt'**
  String get workPlotsNone;

  /// No description provided for @workPlotsPick.
  ///
  /// In de, this message translates to:
  /// **'Schläge wählen'**
  String get workPlotsPick;

  /// No description provided for @workRemovePlot.
  ///
  /// In de, this message translates to:
  /// **'{name} entfernen'**
  String workRemovePlot(String name);

  /// No description provided for @timeFrom.
  ///
  /// In de, this message translates to:
  /// **'Von'**
  String get timeFrom;

  /// No description provided for @timeTo.
  ///
  /// In de, this message translates to:
  /// **'Bis'**
  String get timeTo;

  /// No description provided for @noteLabel.
  ///
  /// In de, this message translates to:
  /// **'Notiz'**
  String get noteLabel;

  /// No description provided for @taskPriority.
  ///
  /// In de, this message translates to:
  /// **'Priorität'**
  String get taskPriority;

  /// No description provided for @taskPriorityLow.
  ///
  /// In de, this message translates to:
  /// **'niedrig'**
  String get taskPriorityLow;

  /// No description provided for @taskPriorityNormal.
  ///
  /// In de, this message translates to:
  /// **'normal'**
  String get taskPriorityNormal;

  /// No description provided for @taskPriorityHigh.
  ///
  /// In de, this message translates to:
  /// **'dringend'**
  String get taskPriorityHigh;

  /// No description provided for @taskStatusOpen.
  ///
  /// In de, this message translates to:
  /// **'offen'**
  String get taskStatusOpen;

  /// No description provided for @taskStatusInProgress.
  ///
  /// In de, this message translates to:
  /// **'in Arbeit'**
  String get taskStatusInProgress;

  /// No description provided for @taskStatusDone.
  ///
  /// In de, this message translates to:
  /// **'erledigt'**
  String get taskStatusDone;

  /// No description provided for @taskStatusCancelled.
  ///
  /// In de, this message translates to:
  /// **'abgebrochen'**
  String get taskStatusCancelled;

  /// No description provided for @taskAssigned.
  ///
  /// In de, this message translates to:
  /// **'Zugewiesen'**
  String get taskAssigned;

  /// No description provided for @taskAssignedNobody.
  ///
  /// In de, this message translates to:
  /// **'niemand bestimmtes'**
  String get taskAssignedNobody;

  /// No description provided for @taskAssignedHint.
  ///
  /// In de, this message translates to:
  /// **'Saisonkräfte sehen nur Aufgaben, denen sie zugewiesen sind. Betriebsleitung und feste Mitarbeiter sehen alle.'**
  String get taskAssignedHint;

  /// No description provided for @taskAreaDone.
  ///
  /// In de, this message translates to:
  /// **'{done} von {total} ha'**
  String taskAreaDone(String done, String total);

  /// No description provided for @taskTickHint.
  ///
  /// In de, this message translates to:
  /// **'Ein Schlag ist fertig, sobald die ganze Fläche erfasst ist. Sie können ihn auch von Hand abhaken.'**
  String get taskTickHint;

  /// No description provided for @taskPlotOpen.
  ///
  /// In de, this message translates to:
  /// **'offen'**
  String get taskPlotOpen;

  /// No description provided for @taskPlotStarted.
  ///
  /// In de, this message translates to:
  /// **'begonnen (Teilfläche)'**
  String get taskPlotStarted;

  /// No description provided for @taskPlotDoneByWork.
  ///
  /// In de, this message translates to:
  /// **'fertig (Arbeit erfasst)'**
  String get taskPlotDoneByWork;

  /// No description provided for @taskPlotDoneByApplication.
  ///
  /// In de, this message translates to:
  /// **'fertig (Anwendung erfasst)'**
  String get taskPlotDoneByApplication;

  /// No description provided for @taskPlotDoneByHand.
  ///
  /// In de, this message translates to:
  /// **'von Hand abgehakt: {name}'**
  String taskPlotDoneByHand(String name);

  /// No description provided for @taskComment.
  ///
  /// In de, this message translates to:
  /// **'Kommentar'**
  String get taskComment;

  /// No description provided for @taskCommentLabel.
  ///
  /// In de, this message translates to:
  /// **'Text'**
  String get taskCommentLabel;

  /// No description provided for @taskComments.
  ///
  /// In de, this message translates to:
  /// **'Kommentare'**
  String get taskComments;

  /// No description provided for @taskMarkDone.
  ///
  /// In de, this message translates to:
  /// **'Als erledigt markieren'**
  String get taskMarkDone;

  /// No description provided for @taskCancel.
  ///
  /// In de, this message translates to:
  /// **'Abbrechen (Aufgabe)'**
  String get taskCancel;

  /// No description provided for @taskReopen.
  ///
  /// In de, this message translates to:
  /// **'Wieder öffnen'**
  String get taskReopen;

  /// No description provided for @taskDelete.
  ///
  /// In de, this message translates to:
  /// **'Aufgabe löschen'**
  String get taskDelete;

  /// No description provided for @taskDeleteConfirm.
  ///
  /// In de, this message translates to:
  /// **'Aufgabe löschen? Bereits erfasste Arbeit bleibt erhalten.'**
  String get taskDeleteConfirm;

  /// No description provided for @taskProvisional.
  ///
  /// In de, this message translates to:
  /// **'Unter Vorbehalt'**
  String get taskProvisional;

  /// No description provided for @taskProvisionalHint.
  ///
  /// In de, this message translates to:
  /// **'Angelegt von {name}. Die Betriebsleitung kann die Aufgabe bis {until} ganz löschen, danach steht sie fest.'**
  String taskProvisionalHint(String name, String until);

  /// No description provided for @taskProvisionalUntil.
  ///
  /// In de, this message translates to:
  /// **'löschbar bis {until}'**
  String taskProvisionalUntil(String until);

  /// No description provided for @taskProvisionalFormHint.
  ///
  /// In de, this message translates to:
  /// **'Ihre Aufgabe steht 7 Tage unter Vorbehalt. So lange kann die Betriebsleitung sie ganz löschen, danach steht sie fest.'**
  String get taskProvisionalFormHint;

  /// No description provided for @taskProvisionalBlockHint.
  ///
  /// In de, this message translates to:
  /// **'Von Mitarbeitern angelegt. Nach 7 Tagen stehen sie fest und lassen sich nicht mehr löschen.'**
  String get taskProvisionalBlockHint;

  /// No description provided for @taskEraseConfirm.
  ///
  /// In de, this message translates to:
  /// **'Aufgabe ganz löschen? Alles dazu wird mitgelöscht: Arbeitszeiten{count, plural, =0{} =1{ (1 Eintrag)} other{ ({count} Einträge)}}, Aufzeichnungen und Lagerbuchungen. Das lässt sich nicht rückgängig machen.'**
  String taskEraseConfirm(int count);

  /// No description provided for @taskFixed.
  ///
  /// In de, this message translates to:
  /// **'Die 7 Tage sind vorbei: Die Aufgabe steht fest und lässt sich nicht mehr löschen, nur noch abbrechen.'**
  String get taskFixed;

  /// No description provided for @workNeedsRecordHint.
  ///
  /// In de, this message translates to:
  /// **'Hierzu gehört eine Aufzeichnung. Als erledigte Aufgabe erfassen Sie Arbeitszeit und Aufzeichnung zusammen.'**
  String get workNeedsRecordHint;

  /// No description provided for @workForTask.
  ///
  /// In de, this message translates to:
  /// **'Zur Aufgabe: {task}'**
  String workForTask(String task);

  /// No description provided for @liveTitle.
  ///
  /// In de, this message translates to:
  /// **'Arbeit läuft'**
  String get liveTitle;

  /// No description provided for @liveStart.
  ///
  /// In de, this message translates to:
  /// **'Arbeit starten'**
  String get liveStart;

  /// No description provided for @liveStartButton.
  ///
  /// In de, this message translates to:
  /// **'Starten'**
  String get liveStartButton;

  /// No description provided for @liveHint.
  ///
  /// In de, this message translates to:
  /// **'Nach dem Start sehen Sie die Karte. Tippen Sie auf den Schlag, den Sie bearbeiten, und beim Wechsel auf den nächsten; die Uhrzeiten werden dabei gesetzt. Die Zeit dazwischen zählt als Wegzeit.'**
  String get liveHint;

  /// No description provided for @liveAlreadyRunning.
  ///
  /// In de, this message translates to:
  /// **'Auf diesem Gerät läuft schon eine Arbeit.'**
  String get liveAlreadyRunning;

  /// No description provided for @liveOpen.
  ///
  /// In de, this message translates to:
  /// **'Laufende Arbeit öffnen'**
  String get liveOpen;

  /// No description provided for @liveNone.
  ///
  /// In de, this message translates to:
  /// **'Keine laufende Arbeit.'**
  String get liveNone;

  /// No description provided for @livePickPlot.
  ///
  /// In de, this message translates to:
  /// **'Schlag wählen'**
  String get livePickPlot;

  /// No description provided for @liveOtherPlot.
  ///
  /// In de, this message translates to:
  /// **'Anderer Schlag …'**
  String get liveOtherPlot;

  /// No description provided for @livePaused.
  ///
  /// In de, this message translates to:
  /// **'Pause'**
  String get livePaused;

  /// No description provided for @livePause.
  ///
  /// In de, this message translates to:
  /// **'Pause'**
  String get livePause;

  /// No description provided for @liveResume.
  ///
  /// In de, this message translates to:
  /// **'Weiter'**
  String get liveResume;

  /// No description provided for @liveFinish.
  ///
  /// In de, this message translates to:
  /// **'Beenden'**
  String get liveFinish;

  /// No description provided for @liveCheck.
  ///
  /// In de, this message translates to:
  /// **'Bitte prüfen und speichern'**
  String get liveCheck;

  /// No description provided for @liveTooShort.
  ///
  /// In de, this message translates to:
  /// **'Auf keinem Schlag wurde mindestens eine Minute erfasst, deshalb gibt es nichts zu speichern. Sie können weiterarbeiten oder die Arbeit verwerfen.'**
  String get liveTooShort;

  /// No description provided for @liveContinue.
  ///
  /// In de, this message translates to:
  /// **'Weiterarbeiten'**
  String get liveContinue;

  /// No description provided for @liveDiscard.
  ///
  /// In de, this message translates to:
  /// **'Verwerfen'**
  String get liveDiscard;

  /// No description provided for @liveBlockedLegend.
  ///
  /// In de, this message translates to:
  /// **'Rot gestrichelt: Sperrfläche, nicht Teil dieser Aufgabe'**
  String get liveBlockedLegend;

  /// No description provided for @taskBranch.
  ///
  /// In de, this message translates to:
  /// **'Aufgabe für'**
  String get taskBranch;

  /// No description provided for @liveCrewChange.
  ///
  /// In de, this message translates to:
  /// **'Personen ändern'**
  String get liveCrewChange;

  /// No description provided for @liveShowTracks.
  ///
  /// In de, this message translates to:
  /// **'Fahrlinien anzeigen'**
  String get liveShowTracks;

  /// No description provided for @taskTracks.
  ///
  /// In de, this message translates to:
  /// **'Fahrlinien'**
  String get taskTracks;

  /// No description provided for @taskTracksNone.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Fahrlinien. Sie entstehen, wenn jemand mit GPS für diese Aufgabe arbeitet.'**
  String get taskTracksNone;

  /// No description provided for @taskTracksCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Fahrlinie} other{{count} Fahrlinien}}'**
  String taskTracksCount(int count);

  /// No description provided for @taskTracksNow.
  ///
  /// In de, this message translates to:
  /// **'Gerade unterwegs: {names}'**
  String taskTracksNow(String names);

  /// No description provided for @liveCrewChangeHint.
  ///
  /// In de, this message translates to:
  /// **'Neue Personen zählen ab jetzt, herausgenommene bis jetzt. Beim Speichern wird die Arbeit dafür in mehrere Einträge geteilt.'**
  String get liveCrewChangeHint;

  /// No description provided for @liveDiscardConfirm.
  ///
  /// In de, this message translates to:
  /// **'Laufende Arbeit verwerfen? Die Zeiten gehen verloren.'**
  String get liveDiscardConfirm;

  /// No description provided for @machineAnnualHours.
  ///
  /// In de, this message translates to:
  /// **'Stunden pro Jahr (optional)'**
  String get machineAnnualHours;

  /// No description provided for @machineAnnualHoursHint.
  ///
  /// In de, this message translates to:
  /// **'Geschätzte Einsatzstunden je Jahr. Mit Kaufpreis und Nutzungsdauer ergibt sich ein Maschinensatz, falls keiner eingetragen ist.'**
  String get machineAnnualHoursHint;

  /// No description provided for @costRatesTitle.
  ///
  /// In de, this message translates to:
  /// **'Stundensätze'**
  String get costRatesTitle;

  /// No description provided for @costRatesRoles.
  ///
  /// In de, this message translates to:
  /// **'Rollen'**
  String get costRatesRoles;

  /// No description provided for @costRatesRolesHint.
  ///
  /// In de, this message translates to:
  /// **'Gilt für alle Personen der Rolle ohne eigenen Satz.'**
  String get costRatesRolesHint;

  /// No description provided for @costRatesPeople.
  ///
  /// In de, this message translates to:
  /// **'Personen'**
  String get costRatesPeople;

  /// No description provided for @costRatesPeopleHint.
  ///
  /// In de, this message translates to:
  /// **'Ein eigener Satz geht dem Satz der Rolle vor.'**
  String get costRatesPeopleHint;

  /// No description provided for @costRatesMachines.
  ///
  /// In de, this message translates to:
  /// **'Maschinen'**
  String get costRatesMachines;

  /// No description provided for @costRatesMachinesHint.
  ///
  /// In de, this message translates to:
  /// **'Ohne Satz wird aus Kaufpreis ÷ Nutzungsdauer ÷ Stunden pro Jahr gerechnet.'**
  String get costRatesMachinesHint;

  /// No description provided for @costRatesNone.
  ///
  /// In de, this message translates to:
  /// **'Noch kein Satz'**
  String get costRatesNone;

  /// No description provided for @costRateFrom.
  ///
  /// In de, this message translates to:
  /// **'{rate} €/h ab {date}'**
  String costRateFrom(String rate, String date);

  /// No description provided for @costRateAdd.
  ///
  /// In de, this message translates to:
  /// **'Satz anlegen'**
  String get costRateAdd;

  /// No description provided for @costRateEdit.
  ///
  /// In de, this message translates to:
  /// **'Satz bearbeiten'**
  String get costRateEdit;

  /// No description provided for @costRateDelete.
  ///
  /// In de, this message translates to:
  /// **'Löschen'**
  String get costRateDelete;

  /// No description provided for @costSubjectRole.
  ///
  /// In de, this message translates to:
  /// **'Rolle'**
  String get costSubjectRole;

  /// No description provided for @costSubjectPerson.
  ///
  /// In de, this message translates to:
  /// **'Person'**
  String get costSubjectPerson;

  /// No description provided for @costSubjectMachine.
  ///
  /// In de, this message translates to:
  /// **'Maschine'**
  String get costSubjectMachine;

  /// No description provided for @costSubjectHelper.
  ///
  /// In de, this message translates to:
  /// **'Aushilfe'**
  String get costSubjectHelper;

  /// No description provided for @costRatesHelpers.
  ///
  /// In de, this message translates to:
  /// **'Aushilfen ohne Namen'**
  String get costRatesHelpers;

  /// No description provided for @costRatesHelpersHint.
  ///
  /// In de, this message translates to:
  /// **'Gilt für alle Helfer, die beim Erfassen nur gezählt werden.'**
  String get costRatesHelpersHint;

  /// No description provided for @costRateSubject.
  ///
  /// In de, this message translates to:
  /// **'Für'**
  String get costRateSubject;

  /// No description provided for @costRateSubjectRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte auswählen'**
  String get costRateSubjectRequired;

  /// No description provided for @costRatePerHour.
  ///
  /// In de, this message translates to:
  /// **'Euro je Stunde'**
  String get costRatePerHour;

  /// No description provided for @costRateValidFrom.
  ///
  /// In de, this message translates to:
  /// **'Gültig ab {date}'**
  String costRateValidFrom(String date);

  /// No description provided for @costRateValidFromLabel.
  ///
  /// In de, this message translates to:
  /// **'Gültig ab'**
  String get costRateValidFromLabel;

  /// No description provided for @costRateExists.
  ///
  /// In de, this message translates to:
  /// **'Für diesen Tag gibt es schon einen Satz.'**
  String get costRateExists;

  /// No description provided for @reportsTitle.
  ///
  /// In de, this message translates to:
  /// **'Auswertungen'**
  String get reportsTitle;

  /// No description provided for @reportSeason.
  ///
  /// In de, this message translates to:
  /// **'Saison {season}'**
  String reportSeason(int season);

  /// No description provided for @reportSeasonHint.
  ///
  /// In de, this message translates to:
  /// **'{from} bis {to}'**
  String reportSeasonHint(String from, String to);

  /// No description provided for @reportPeriod.
  ///
  /// In de, this message translates to:
  /// **'Zeitraum wählen'**
  String get reportPeriod;

  /// No description provided for @reportIncludeTransit.
  ///
  /// In de, this message translates to:
  /// **'Wegzeit in Kosten'**
  String get reportIncludeTransit;

  /// No description provided for @reportExportCsv.
  ///
  /// In de, this message translates to:
  /// **'Als CSV speichern'**
  String get reportExportCsv;

  /// No description provided for @reportEmpty.
  ///
  /// In de, this message translates to:
  /// **'Keine Einträge in diesem Zeitraum.'**
  String get reportEmpty;

  /// No description provided for @reportTableMore.
  ///
  /// In de, this message translates to:
  /// **'Weitere Spalten: nach rechts wischen'**
  String get reportTableMore;

  /// No description provided for @reportEnterRates.
  ///
  /// In de, this message translates to:
  /// **'Stundensätze eintragen'**
  String get reportEnterRates;

  /// No description provided for @reportViewPlots.
  ///
  /// In de, this message translates to:
  /// **'Schläge'**
  String get reportViewPlots;

  /// No description provided for @reportViewVarieties.
  ///
  /// In de, this message translates to:
  /// **'Sorten'**
  String get reportViewVarieties;

  /// No description provided for @reportViewWorkTypes.
  ///
  /// In de, this message translates to:
  /// **'Arbeitsarten'**
  String get reportViewWorkTypes;

  /// No description provided for @reportViewMachines.
  ///
  /// In de, this message translates to:
  /// **'Maschinen'**
  String get reportViewMachines;

  /// No description provided for @reportViewMaterial.
  ///
  /// In de, this message translates to:
  /// **'Mittel'**
  String get reportViewMaterial;

  /// No description provided for @reportNoVariety.
  ///
  /// In de, this message translates to:
  /// **'ohne Sorte'**
  String get reportNoVariety;

  /// No description provided for @reportAreaHa.
  ///
  /// In de, this message translates to:
  /// **'Fläche'**
  String get reportAreaHa;

  /// No description provided for @reportHours.
  ///
  /// In de, this message translates to:
  /// **'Arbeitsstunden'**
  String get reportHours;

  /// No description provided for @reportTransitHours.
  ///
  /// In de, this message translates to:
  /// **'Wegzeit'**
  String get reportTransitHours;

  /// No description provided for @reportTransitShare.
  ///
  /// In de, this message translates to:
  /// **'Wegzeitanteil'**
  String get reportTransitShare;

  /// No description provided for @reportWorkedAreaHa.
  ///
  /// In de, this message translates to:
  /// **'Bearbeitet'**
  String get reportWorkedAreaHa;

  /// No description provided for @reportAkhPerHa.
  ///
  /// In de, this message translates to:
  /// **'AKh/ha'**
  String get reportAkhPerHa;

  /// No description provided for @reportMachineHours.
  ///
  /// In de, this message translates to:
  /// **'Maschinenstunden'**
  String get reportMachineHours;

  /// No description provided for @reportQuantity.
  ///
  /// In de, this message translates to:
  /// **'Menge'**
  String get reportQuantity;

  /// No description provided for @reportUnit.
  ///
  /// In de, this message translates to:
  /// **'Einheit'**
  String get reportUnit;

  /// No description provided for @reportLabourCost.
  ///
  /// In de, this message translates to:
  /// **'Arbeitskosten'**
  String get reportLabourCost;

  /// No description provided for @reportMachineCost.
  ///
  /// In de, this message translates to:
  /// **'Maschinenkosten'**
  String get reportMachineCost;

  /// No description provided for @reportMaterialCost.
  ///
  /// In de, this message translates to:
  /// **'Mittelkosten'**
  String get reportMaterialCost;

  /// No description provided for @reportTotalCost.
  ///
  /// In de, this message translates to:
  /// **'Kosten gesamt'**
  String get reportTotalCost;

  /// No description provided for @reportCostPerHa.
  ///
  /// In de, this message translates to:
  /// **'Kosten/ha'**
  String get reportCostPerHa;

  /// No description provided for @reportHoursWithoutRate.
  ///
  /// In de, this message translates to:
  /// **'{hours} Arbeitsstunden ohne Stundensatz – Kosten unvollständig'**
  String reportHoursWithoutRate(String hours);

  /// No description provided for @reportMachineHoursWithoutRate.
  ///
  /// In de, this message translates to:
  /// **'{hours} Maschinenstunden ohne Satz – Kosten unvollständig'**
  String reportMachineHoursWithoutRate(String hours);

  /// No description provided for @reportProductsWithoutPrice.
  ///
  /// In de, this message translates to:
  /// **'{count} Mittel ohne Preis – Kosten unvollständig'**
  String reportProductsWithoutPrice(int count);

  /// No description provided for @reportChartTop.
  ///
  /// In de, this message translates to:
  /// **'Die {shown} größten von {total}'**
  String reportChartTop(int shown, int total);

  /// No description provided for @reportPerPlotHint.
  ///
  /// In de, this message translates to:
  /// **'AKh/ha und Kosten/ha je Hektar Schlagfläche im Zeitraum. Arbeiten ohne Schlag (z. B. Werkstatt) zählen nur bei Arbeitsarten und Maschinen.'**
  String get reportPerPlotHint;

  /// No description provided for @reportPerPassHint.
  ///
  /// In de, this message translates to:
  /// **'AKh/ha je bearbeitetem Hektar, also je Durchgang.'**
  String get reportPerPassHint;

  /// No description provided for @gpsNotificationTitle.
  ///
  /// In de, this message translates to:
  /// **'Schlagkartei: Arbeit läuft'**
  String get gpsNotificationTitle;

  /// No description provided for @gpsNotificationText.
  ///
  /// In de, this message translates to:
  /// **'Standort wird für diese Arbeit erfasst.'**
  String get gpsNotificationText;

  /// No description provided for @gpsServiceOff.
  ///
  /// In de, this message translates to:
  /// **'Der Standort ist auf dem Gerät ausgeschaltet. Bitte einschalten.'**
  String get gpsServiceOff;

  /// No description provided for @gpsDenied.
  ///
  /// In de, this message translates to:
  /// **'Ohne Standortfreigabe geht es nur ohne GPS. Freigabe in den Geräte-Einstellungen erteilen oder GPS ausschalten.'**
  String get gpsDenied;

  /// No description provided for @gpsUse.
  ///
  /// In de, this message translates to:
  /// **'Mit GPS erfassen'**
  String get gpsUse;

  /// No description provided for @gpsUseHint.
  ///
  /// In de, this message translates to:
  /// **'Die App erkennt die Schläge selbst.'**
  String get gpsUseHint;

  /// No description provided for @gpsLiveHint.
  ///
  /// In de, this message translates to:
  /// **'Der Standort wird nur erfasst, solange diese Arbeit läuft, nicht in Pausen und nicht danach. Ein Schlag zählt ab einer kurzen Zeit darin; die Zeit an mehreren Schlägen zugleich wird geteilt.'**
  String get gpsLiveHint;

  /// No description provided for @gpsNoPlots.
  ///
  /// In de, this message translates to:
  /// **'GPS hat Sie in keinem Schlag erkannt, deshalb gibt es nichts zu speichern. Sie können weiterarbeiten oder die Arbeit verwerfen.'**
  String get gpsNoPlots;

  /// No description provided for @gpsVisitTimes.
  ///
  /// In de, this message translates to:
  /// **'Feldzeit {field}, Weg {transit}'**
  String gpsVisitTimes(String field, String transit);

  /// No description provided for @gpsNoPlotNow.
  ///
  /// In de, this message translates to:
  /// **'Kein Schlag'**
  String get gpsNoPlotNow;

  /// No description provided for @gpsWaiting.
  ///
  /// In de, this message translates to:
  /// **'Warte auf GPS …'**
  String get gpsWaiting;

  /// No description provided for @gpsStatus.
  ///
  /// In de, this message translates to:
  /// **'{count} Punkte · ± {accuracy} m · {time}'**
  String gpsStatus(int count, int accuracy, String time);

  /// No description provided for @gpsSettingsTitle.
  ///
  /// In de, this message translates to:
  /// **'GPS-Einstellungen'**
  String get gpsSettingsTitle;

  /// No description provided for @gpsSettingsHint.
  ///
  /// In de, this message translates to:
  /// **'Gelten für alle Geräte nach dem nächsten Abgleich. Zum Kalibrieren gegen Stoppuhr-Messungen anpassen.'**
  String get gpsSettingsHint;

  /// No description provided for @gpsMaxAccuracy.
  ///
  /// In de, this message translates to:
  /// **'Punkte verwerfen ab Ungenauigkeit (m)'**
  String get gpsMaxAccuracy;

  /// No description provided for @gpsBuffer.
  ///
  /// In de, this message translates to:
  /// **'Puffer um den Schlag (m)'**
  String get gpsBuffer;

  /// No description provided for @gpsEnterPoints.
  ///
  /// In de, this message translates to:
  /// **'Hinein: Punkte am Stück'**
  String get gpsEnterPoints;

  /// No description provided for @gpsEnterDwell.
  ///
  /// In de, this message translates to:
  /// **'Hinein: mindestens Sekunden'**
  String get gpsEnterDwell;

  /// No description provided for @gpsExitAfter.
  ///
  /// In de, this message translates to:
  /// **'Heraus: Sekunden ohne Punkt'**
  String get gpsExitAfter;

  /// No description provided for @gpsInterval.
  ///
  /// In de, this message translates to:
  /// **'Aufnahme: alle Sekunden'**
  String get gpsInterval;

  /// No description provided for @gpsDistance.
  ///
  /// In de, this message translates to:
  /// **'Aufnahme: alle Meter'**
  String get gpsDistance;

  /// No description provided for @gpsStudy.
  ///
  /// In de, this message translates to:
  /// **'Studienaufzeichnung'**
  String get gpsStudy;

  /// No description provided for @gpsStudyHint.
  ///
  /// In de, this message translates to:
  /// **'Jede Sekunde ein Punkt, dazu Drehrate und Vibration aus den Handysensoren. Diese Punkte werden nicht nach 90 Tagen gelöscht, sondern für die Auswertung aufbewahrt, bis Sie sie freigeben. Bitte die Mitarbeiter vorher informieren. Braucht mehr Akku.'**
  String get gpsStudyHint;

  /// No description provided for @gpsStudyRunning.
  ///
  /// In de, this message translates to:
  /// **'Studienaufzeichnung'**
  String get gpsStudyRunning;

  /// No description provided for @gpsStudyKept.
  ///
  /// In de, this message translates to:
  /// **'Aufbewahrt: {sessions} Arbeitsgänge, {points} Punkte'**
  String gpsStudyKept(int sessions, int points);

  /// No description provided for @gpsStudyExport.
  ///
  /// In de, this message translates to:
  /// **'Als CSV exportieren'**
  String get gpsStudyExport;

  /// No description provided for @gpsStudyRelease.
  ///
  /// In de, this message translates to:
  /// **'Nicht mehr aufbewahren'**
  String get gpsStudyRelease;

  /// No description provided for @gpsStudyReleaseConfirm.
  ///
  /// In de, this message translates to:
  /// **'Die Studienpunkte fallen dann wieder unter die normale Löschfrist: Punkte älter als 90 Tage werden in der nächsten Nacht gelöscht. Vorher exportieren?'**
  String get gpsStudyReleaseConfirm;

  /// No description provided for @gpsRange.
  ///
  /// In de, this message translates to:
  /// **'Zwischen {min} und {max}'**
  String gpsRange(String min, String max);

  /// No description provided for @liveNowOn.
  ///
  /// In de, this message translates to:
  /// **'Jetzt: {plot}'**
  String liveNowOn(String plot);

  /// No description provided for @liveTapPlot.
  ///
  /// In de, this message translates to:
  /// **'Auf den Schlag tippen, den Sie bearbeiten'**
  String get liveTapPlot;

  /// No description provided for @liveCenterMe.
  ///
  /// In de, this message translates to:
  /// **'Zu meinem Standort'**
  String get liveCenterMe;

  /// No description provided for @liveList.
  ///
  /// In de, this message translates to:
  /// **'Liste'**
  String get liveList;

  /// No description provided for @liveOnTheWay.
  ///
  /// In de, this message translates to:
  /// **'Unterwegs'**
  String get liveOnTheWay;

  /// No description provided for @workTrack.
  ///
  /// In de, this message translates to:
  /// **'GPS-Spur'**
  String get workTrack;

  /// No description provided for @workTrackGone.
  ///
  /// In de, this message translates to:
  /// **'Die GPS-Spur ist nicht mehr gespeichert (Löschfrist) oder wurde nie hochgeladen.'**
  String get workTrackGone;

  /// No description provided for @workTrackPoints.
  ///
  /// In de, this message translates to:
  /// **'{count} Punkte, Genauigkeit im Mittel {meters} m'**
  String workTrackPoints(int count, int meters);

  /// No description provided for @workAlreadyBookedTitle.
  ///
  /// In de, this message translates to:
  /// **'Schon erfasst?'**
  String get workAlreadyBookedTitle;

  /// No description provided for @workAlreadyBooked.
  ///
  /// In de, this message translates to:
  /// **'Für {names} ist in dieser Zeit schon andere Arbeit erfasst. Möglicherweise wurde dieselbe Arbeit doppelt eingetragen. Trotzdem speichern?'**
  String workAlreadyBooked(String names);

  /// No description provided for @workSaveAnyway.
  ///
  /// In de, this message translates to:
  /// **'Trotzdem speichern'**
  String get workSaveAnyway;

  /// No description provided for @enrollOtherServer.
  ///
  /// In de, this message translates to:
  /// **'Dieser Code gehört zu einem anderen Server. Bitte scannen Sie einen Code aus Ihrer Schlagkartei.'**
  String get enrollOtherServer;

  /// No description provided for @enrollConfirmTitle.
  ///
  /// In de, this message translates to:
  /// **'Mit diesem Server verbinden?'**
  String get enrollConfirmTitle;

  /// No description provided for @enrollConfirmBody.
  ///
  /// In de, this message translates to:
  /// **'Der Code meldet dieses Gerät an bei:\n{server}\n\nVerbinden Sie sich nur, wenn das der Server Ihres Betriebs ist.'**
  String enrollConfirmBody(String server);

  /// No description provided for @enrollConfirmAction.
  ///
  /// In de, this message translates to:
  /// **'Verbinden'**
  String get enrollConfirmAction;

  /// No description provided for @navAlerts.
  ///
  /// In de, this message translates to:
  /// **'Hinweise'**
  String get navAlerts;

  /// No description provided for @alertsTitle.
  ///
  /// In de, this message translates to:
  /// **'Hinweise'**
  String get alertsTitle;

  /// No description provided for @alertsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Keine offenen Hinweise. Wenn Ihnen draußen etwas auffällt, können Sie es hier eintragen.'**
  String get alertsEmpty;

  /// No description provided for @alertsAsList.
  ///
  /// In de, this message translates to:
  /// **'Als Liste'**
  String get alertsAsList;

  /// No description provided for @alertsOnMap.
  ///
  /// In de, this message translates to:
  /// **'Auf der Karte'**
  String get alertsOnMap;

  /// No description provided for @alertsShowResolved.
  ///
  /// In de, this message translates to:
  /// **'Erledigte zeigen'**
  String get alertsShowResolved;

  /// No description provided for @alertNew.
  ///
  /// In de, this message translates to:
  /// **'Neuer Hinweis'**
  String get alertNew;

  /// No description provided for @alertDetailsPhotos.
  ///
  /// In de, this message translates to:
  /// **'Beschreibung und Fotos'**
  String get alertDetailsPhotos;

  /// No description provided for @liveAlert.
  ///
  /// In de, this message translates to:
  /// **'Hinweis'**
  String get liveAlert;

  /// No description provided for @alertCategoryDisease.
  ///
  /// In de, this message translates to:
  /// **'Krankheit'**
  String get alertCategoryDisease;

  /// No description provided for @alertCategoryPest.
  ///
  /// In de, this message translates to:
  /// **'Schädling'**
  String get alertCategoryPest;

  /// No description provided for @alertCategoryDamage.
  ///
  /// In de, this message translates to:
  /// **'Schaden'**
  String get alertCategoryDamage;

  /// No description provided for @alertCategoryInfrastructure.
  ///
  /// In de, this message translates to:
  /// **'Anlage'**
  String get alertCategoryInfrastructure;

  /// No description provided for @alertCategoryOther.
  ///
  /// In de, this message translates to:
  /// **'Sonstiges'**
  String get alertCategoryOther;

  /// No description provided for @alertStatusOpen.
  ///
  /// In de, this message translates to:
  /// **'Offen'**
  String get alertStatusOpen;

  /// No description provided for @alertStatusSeen.
  ///
  /// In de, this message translates to:
  /// **'Gesehen'**
  String get alertStatusSeen;

  /// No description provided for @alertStatusResolved.
  ///
  /// In de, this message translates to:
  /// **'Erledigt'**
  String get alertStatusResolved;

  /// No description provided for @alertRejected.
  ///
  /// In de, this message translates to:
  /// **'Vom Server abgelehnt: {reason}'**
  String alertRejected(String reason);

  /// No description provided for @alertPhotoNotJpeg.
  ///
  /// In de, this message translates to:
  /// **'Das Foto ist kein JPEG-Bild.'**
  String get alertPhotoNotJpeg;

  /// No description provided for @alertSeverityShort.
  ///
  /// In de, this message translates to:
  /// **'Stufe {severity}'**
  String alertSeverityShort(int severity);

  /// No description provided for @alertTapMap.
  ///
  /// In de, this message translates to:
  /// **'Tippen Sie auf die Karte, wo Ihnen etwas aufgefallen ist. Ohne Punkt zählt der ganze Schlag.'**
  String get alertTapMap;

  /// No description provided for @alertPlot.
  ///
  /// In de, this message translates to:
  /// **'Schlag'**
  String get alertPlot;

  /// No description provided for @alertPlaceMissing.
  ///
  /// In de, this message translates to:
  /// **'Bitte einen Punkt auf der Karte oder einen Schlag wählen.'**
  String get alertPlaceMissing;

  /// No description provided for @alertNoPlot.
  ///
  /// In de, this message translates to:
  /// **'Kein Schlag'**
  String get alertNoPlot;

  /// No description provided for @alertCategory.
  ///
  /// In de, this message translates to:
  /// **'Art'**
  String get alertCategory;

  /// No description provided for @alertCategoryMissing.
  ///
  /// In de, this message translates to:
  /// **'Bitte die Art wählen.'**
  String get alertCategoryMissing;

  /// No description provided for @alertSubtype.
  ///
  /// In de, this message translates to:
  /// **'Was genau?'**
  String get alertSubtype;

  /// No description provided for @alertSubtypeNone.
  ///
  /// In de, this message translates to:
  /// **'Nicht angegeben'**
  String get alertSubtypeNone;

  /// No description provided for @alertSubtypeOther.
  ///
  /// In de, this message translates to:
  /// **'Anderes (selbst eingeben)'**
  String get alertSubtypeOther;

  /// No description provided for @alertSubtypeText.
  ///
  /// In de, this message translates to:
  /// **'Was ist es?'**
  String get alertSubtypeText;

  /// No description provided for @alertSubtypeTextMissing.
  ///
  /// In de, this message translates to:
  /// **'Bitte kurz eingeben, was es ist.'**
  String get alertSubtypeTextMissing;

  /// No description provided for @alertSeverity.
  ///
  /// In de, this message translates to:
  /// **'Stärke (optional)'**
  String get alertSeverity;

  /// No description provided for @alertSeverityHint.
  ///
  /// In de, this message translates to:
  /// **'0 = kein, 5 = sehr stark'**
  String get alertSeverityHint;

  /// No description provided for @alertIncidence.
  ///
  /// In de, this message translates to:
  /// **'Befall (optional)'**
  String get alertIncidence;

  /// No description provided for @alertIncidenceHint.
  ///
  /// In de, this message translates to:
  /// **'Anteil befallener Stöcke oder Trauben'**
  String get alertIncidenceHint;

  /// No description provided for @alertIncidenceInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte eine Zahl von 0 bis 100 eingeben.'**
  String get alertIncidenceInvalid;

  /// No description provided for @alertDescription.
  ///
  /// In de, this message translates to:
  /// **'Beschreibung (optional)'**
  String get alertDescription;

  /// No description provided for @alertPhotos.
  ///
  /// In de, this message translates to:
  /// **'Fotos'**
  String get alertPhotos;

  /// No description provided for @alertPhotoRemove.
  ///
  /// In de, this message translates to:
  /// **'Foto entfernen'**
  String get alertPhotoRemove;

  /// No description provided for @alertPhotoCamera.
  ///
  /// In de, this message translates to:
  /// **'Foto aufnehmen'**
  String get alertPhotoCamera;

  /// No description provided for @alertPhotoGallery.
  ///
  /// In de, this message translates to:
  /// **'Aus der Galerie'**
  String get alertPhotoGallery;

  /// No description provided for @alertPhotosOnMobileData.
  ///
  /// In de, this message translates to:
  /// **'Fotos auch über mobile Daten hochladen'**
  String get alertPhotosOnMobileData;

  /// No description provided for @alertSaved.
  ///
  /// In de, this message translates to:
  /// **'Hinweis gespeichert.'**
  String get alertSaved;

  /// No description provided for @alertComment.
  ///
  /// In de, this message translates to:
  /// **'Kommentar'**
  String get alertComment;

  /// No description provided for @alertCommentLabel.
  ///
  /// In de, this message translates to:
  /// **'Ihr Kommentar'**
  String get alertCommentLabel;

  /// No description provided for @alertReverseConfirm.
  ///
  /// In de, this message translates to:
  /// **'Diesen Hinweis stornieren? Er bleibt im Verlauf erhalten.'**
  String get alertReverseConfirm;

  /// No description provided for @alertReversed.
  ///
  /// In de, this message translates to:
  /// **'Hinweis storniert.'**
  String get alertReversed;

  /// No description provided for @alertWhen.
  ///
  /// In de, this message translates to:
  /// **'Wann'**
  String get alertWhen;

  /// No description provided for @alertMarkSeen.
  ///
  /// In de, this message translates to:
  /// **'Gesehen'**
  String get alertMarkSeen;

  /// No description provided for @alertMarkResolved.
  ///
  /// In de, this message translates to:
  /// **'Erledigt'**
  String get alertMarkResolved;

  /// No description provided for @alertUndoStatus.
  ///
  /// In de, this message translates to:
  /// **'„{status}“ zurücknehmen'**
  String alertUndoStatus(String status);

  /// No description provided for @alertHistory.
  ///
  /// In de, this message translates to:
  /// **'Verlauf'**
  String get alertHistory;

  /// No description provided for @alertSubtypesTitle.
  ///
  /// In de, this message translates to:
  /// **'Hinweis-Auswahl'**
  String get alertSubtypesTitle;

  /// No description provided for @alertSubtypesHint.
  ///
  /// In de, this message translates to:
  /// **'Diese Auswahl sehen alle beim Eintragen eines Hinweises. Deaktivierte Einträge bleiben bei alten Hinweisen sichtbar.'**
  String get alertSubtypesHint;

  /// No description provided for @alertSubtypeAdd.
  ///
  /// In de, this message translates to:
  /// **'Eintrag hinzufügen'**
  String get alertSubtypeAdd;

  /// No description provided for @alertSubtypeEdit.
  ///
  /// In de, this message translates to:
  /// **'Eintrag bearbeiten'**
  String get alertSubtypeEdit;

  /// No description provided for @alertPhotoPending.
  ///
  /// In de, this message translates to:
  /// **'Foto wird noch übertragen'**
  String get alertPhotoPending;

  /// No description provided for @machinesMasterData.
  ///
  /// In de, this message translates to:
  /// **'Stammdaten bearbeiten'**
  String get machinesMasterData;

  /// No description provided for @machineReading.
  ///
  /// In de, this message translates to:
  /// **'Zählerstand'**
  String get machineReading;

  /// No description provided for @machineReadingAdd.
  ///
  /// In de, this message translates to:
  /// **'Zählerstand eintragen'**
  String get machineReadingAdd;

  /// No description provided for @machineMaintenanceDone.
  ///
  /// In de, this message translates to:
  /// **'Wartung erledigt'**
  String get machineMaintenanceDone;

  /// No description provided for @machineDefect.
  ///
  /// In de, this message translates to:
  /// **'Defekt'**
  String get machineDefect;

  /// No description provided for @machineDefectResolved.
  ///
  /// In de, this message translates to:
  /// **'Defekt behoben'**
  String get machineDefectResolved;

  /// No description provided for @machineDefectReport.
  ///
  /// In de, this message translates to:
  /// **'Defekt melden'**
  String get machineDefectReport;

  /// No description provided for @machineDefectResolve.
  ///
  /// In de, this message translates to:
  /// **'Behoben'**
  String get machineDefectResolve;

  /// No description provided for @machineDefectSaved.
  ///
  /// In de, this message translates to:
  /// **'Defekt gemeldet.'**
  String get machineDefectSaved;

  /// No description provided for @machineDefectText.
  ///
  /// In de, this message translates to:
  /// **'Was ist kaputt?'**
  String get machineDefectText;

  /// No description provided for @machineDefectTextHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. Hydraulik verliert Öl'**
  String get machineDefectTextHint;

  /// No description provided for @machineDefectTextMissing.
  ///
  /// In de, this message translates to:
  /// **'Bitte kurz beschreiben, was kaputt ist.'**
  String get machineDefectTextMissing;

  /// No description provided for @machineDefectWarning.
  ///
  /// In de, this message translates to:
  /// **'{machine} hat einen offenen Defekt: {text}'**
  String machineDefectWarning(String machine, String text);

  /// No description provided for @machineEventReverseConfirm.
  ///
  /// In de, this message translates to:
  /// **'Diesen Eintrag stornieren? Er bleibt im Verlauf erhalten.'**
  String get machineEventReverseConfirm;

  /// No description provided for @machineHourMeter.
  ///
  /// In de, this message translates to:
  /// **'Zählerstand'**
  String get machineHourMeter;

  /// No description provided for @machineHourMeterOptional.
  ///
  /// In de, this message translates to:
  /// **'Zählerstand (optional)'**
  String get machineHourMeterOptional;

  /// No description provided for @machineHoursEstimateHint.
  ///
  /// In de, this message translates to:
  /// **'Vorgeschlagen ist der Stand laut Arbeitseinträgen.'**
  String get machineHoursEstimateHint;

  /// No description provided for @machineHoursInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte eine Zahl größer als 0 eingeben.'**
  String get machineHoursInvalid;

  /// No description provided for @machineHoursNow.
  ///
  /// In de, this message translates to:
  /// **'Betriebsstunden ca. {hours}'**
  String machineHoursNow(String hours);

  /// No description provided for @machineLastReading.
  ///
  /// In de, this message translates to:
  /// **'Zuletzt abgelesen: {hours} am {date}'**
  String machineLastReading(String hours, String date);

  /// No description provided for @machineNoReading.
  ///
  /// In de, this message translates to:
  /// **'Noch kein Zählerstand eingetragen; geschätzt aus Anfangsstand und Arbeitseinträgen.'**
  String get machineNoReading;

  /// No description provided for @machineNote.
  ///
  /// In de, this message translates to:
  /// **'Bemerkung (optional)'**
  String get machineNote;

  /// No description provided for @machineOpenDefects.
  ///
  /// In de, this message translates to:
  /// **'Offene Defekte'**
  String get machineOpenDefects;

  /// No description provided for @machineDefectsCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 offener Defekt} other{{count} offene Defekte}}'**
  String machineDefectsCount(int count);

  /// No description provided for @machineMaintenanceDueCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Wartung fällig} other{{count} Wartungen fällig}}'**
  String machineMaintenanceDueCount(int count);

  /// No description provided for @machineMaintenanceSoonCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Wartung bald fällig} other{{count} Wartungen bald fällig}}'**
  String machineMaintenanceSoonCount(int count);

  /// No description provided for @machineNoDefects.
  ///
  /// In de, this message translates to:
  /// **'Keine offenen Defekte.'**
  String get machineNoDefects;

  /// No description provided for @machineNoEvents.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Einträge.'**
  String get machineNoEvents;

  /// No description provided for @maintenanceTitle.
  ///
  /// In de, this message translates to:
  /// **'Wartung'**
  String get maintenanceTitle;

  /// No description provided for @maintenanceEmpty.
  ///
  /// In de, this message translates to:
  /// **'Keine Wartungspunkte angelegt.'**
  String get maintenanceEmpty;

  /// No description provided for @maintenanceAdd.
  ///
  /// In de, this message translates to:
  /// **'Wartungspunkt hinzufügen'**
  String get maintenanceAdd;

  /// No description provided for @maintenanceEdit.
  ///
  /// In de, this message translates to:
  /// **'Wartungspunkt bearbeiten'**
  String get maintenanceEdit;

  /// No description provided for @maintenanceItemTitle.
  ///
  /// In de, this message translates to:
  /// **'Bezeichnung'**
  String get maintenanceItemTitle;

  /// No description provided for @maintenanceItemTitleHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. Ölwechsel'**
  String get maintenanceItemTitleHint;

  /// No description provided for @maintenanceIntervalHours.
  ///
  /// In de, this message translates to:
  /// **'Alle … Stunden'**
  String get maintenanceIntervalHours;

  /// No description provided for @maintenanceIntervalDays.
  ///
  /// In de, this message translates to:
  /// **'Alle … Tage'**
  String get maintenanceIntervalDays;

  /// No description provided for @maintenanceIntervalHint.
  ///
  /// In de, this message translates to:
  /// **'Stunden, Tage oder beides; fällig ist, was zuerst erreicht ist.'**
  String get maintenanceIntervalHint;

  /// No description provided for @maintenanceIntervalMissing.
  ///
  /// In de, this message translates to:
  /// **'Bitte Stunden oder Tage angeben.'**
  String get maintenanceIntervalMissing;

  /// No description provided for @maintenanceEvery.
  ///
  /// In de, this message translates to:
  /// **'alle {interval}'**
  String maintenanceEvery(String interval);

  /// No description provided for @maintenanceDays.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Tag} other{{count} Tage}}'**
  String maintenanceDays(int count);

  /// No description provided for @maintenanceDue.
  ///
  /// In de, this message translates to:
  /// **'fällig'**
  String get maintenanceDue;

  /// No description provided for @maintenanceSoon.
  ///
  /// In de, this message translates to:
  /// **'bald fällig'**
  String get maintenanceSoon;

  /// No description provided for @maintenanceOk.
  ///
  /// In de, this message translates to:
  /// **'in Ordnung'**
  String get maintenanceOk;

  /// No description provided for @maintenanceNotRecorded.
  ///
  /// In de, this message translates to:
  /// **'noch nie eingetragen'**
  String get maintenanceNotRecorded;

  /// No description provided for @maintenanceHoursLeft.
  ///
  /// In de, this message translates to:
  /// **'noch {hours} h'**
  String maintenanceHoursLeft(String hours);

  /// No description provided for @maintenanceHoursOver.
  ///
  /// In de, this message translates to:
  /// **'{hours} h drüber'**
  String maintenanceHoursOver(String hours);

  /// No description provided for @maintenanceDaysLeft.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{noch 1 Tag} other{noch {count} Tage}}'**
  String maintenanceDaysLeft(int count);

  /// No description provided for @maintenanceDaysOver.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Tag drüber} other{{count} Tage drüber}}'**
  String maintenanceDaysOver(int count);

  /// No description provided for @maintenanceLast.
  ///
  /// In de, this message translates to:
  /// **'zuletzt {date}'**
  String maintenanceLast(String date);

  /// No description provided for @menuLanguage.
  ///
  /// In de, this message translates to:
  /// **'Sprache'**
  String get menuLanguage;

  /// No description provided for @languageNeedsNetwork.
  ///
  /// In de, this message translates to:
  /// **'Die Sprache lässt sich nur mit Netz umstellen.'**
  String get languageNeedsNetwork;

  /// No description provided for @menuPlotNaming.
  ///
  /// In de, this message translates to:
  /// **'Schläge nach Gewanne benennen'**
  String get menuPlotNaming;

  /// No description provided for @menuPlotNamingHint.
  ///
  /// In de, this message translates to:
  /// **'Statt des Einheitsnamens, z. B. „Bierkeller Riesling“'**
  String get menuPlotNamingHint;

  /// No description provided for @plotNamingNeedsNetwork.
  ///
  /// In de, this message translates to:
  /// **'Die Schlagnamen lassen sich nur mit Netz umstellen.'**
  String get plotNamingNeedsNetwork;

  /// No description provided for @nameInLanguage.
  ///
  /// In de, this message translates to:
  /// **'Name ({language}, optional)'**
  String nameInLanguage(String language);

  /// No description provided for @farmTitle.
  ///
  /// In de, this message translates to:
  /// **'Betrieb'**
  String get farmTitle;

  /// No description provided for @farmHint.
  ///
  /// In de, this message translates to:
  /// **'Erscheint im Pflanzenschutz-Export.'**
  String get farmHint;

  /// No description provided for @farmName.
  ///
  /// In de, this message translates to:
  /// **'Name des Betriebs'**
  String get farmName;

  /// No description provided for @farmAddress.
  ///
  /// In de, this message translates to:
  /// **'Anschrift'**
  String get farmAddress;

  /// No description provided for @navSpray.
  ///
  /// In de, this message translates to:
  /// **'Pflanzenschutz'**
  String get navSpray;

  /// No description provided for @sprayAreaTitle.
  ///
  /// In de, this message translates to:
  /// **'Pflanzenschutz'**
  String get sprayAreaTitle;

  /// No description provided for @navMore.
  ///
  /// In de, this message translates to:
  /// **'Mehr'**
  String get navMore;

  /// No description provided for @sourcesTitle.
  ///
  /// In de, this message translates to:
  /// **'Datenquellen'**
  String get sourcesTitle;

  /// No description provided for @sourcesIntro.
  ///
  /// In de, this message translates to:
  /// **'Die App nutzt offene Daten von Behörden. Deren Lizenzen verlangen diese Quellenvermerke.'**
  String get sourcesIntro;

  /// No description provided for @sourceLvermgeo.
  ///
  /// In de, this message translates to:
  /// **'Luftbilder (DOP20), Flurstücke und Gewannen (ALKIS) – Landesamt für Vermessung und Geobasisinformation Rheinland-Pfalz'**
  String get sourceLvermgeo;

  /// No description provided for @sourceBasemap.
  ///
  /// In de, this message translates to:
  /// **'Grundkarte basemap.de – Bundesamt für Kartographie und Geodäsie'**
  String get sourceBasemap;

  /// No description provided for @sourceGn250.
  ///
  /// In de, this message translates to:
  /// **'Ortsnamen GN250 – Bundesamt für Kartographie und Geodäsie'**
  String get sourceGn250;

  /// No description provided for @sourceFertiliser.
  ///
  /// In de, this message translates to:
  /// **'Belastete Gebiete nach Düngeverordnung – Landesamt für Umwelt Rheinland-Pfalz'**
  String get sourceFertiliser;

  /// No description provided for @sourceBvl.
  ///
  /// In de, this message translates to:
  /// **'Zugelassene Pflanzenschutzmittel – Bundesamt für Verbraucherschutz und Lebensmittelsicherheit'**
  String get sourceBvl;

  /// No description provided for @sourcesSoftware.
  ///
  /// In de, this message translates to:
  /// **'Software-Lizenzen'**
  String get sourcesSoftware;

  /// No description provided for @done.
  ///
  /// In de, this message translates to:
  /// **'Fertig'**
  String get done;

  /// No description provided for @adminActive.
  ///
  /// In de, this message translates to:
  /// **'Aktiv'**
  String get adminActive;

  /// No description provided for @adminActiveHint.
  ///
  /// In de, this message translates to:
  /// **'Nur aktive Personen können sich anmelden.'**
  String get adminActiveHint;

  /// No description provided for @adminDeactivateConfirm.
  ///
  /// In de, this message translates to:
  /// **'{name} deaktivieren? Alle Geräte der Person werden abgemeldet.'**
  String adminDeactivateConfirm(String name);

  /// No description provided for @adminDeactivate.
  ///
  /// In de, this message translates to:
  /// **'Deaktivieren'**
  String get adminDeactivate;

  /// No description provided for @adminDelete.
  ///
  /// In de, this message translates to:
  /// **'Person löschen'**
  String get adminDelete;

  /// No description provided for @adminDeleteConfirm.
  ///
  /// In de, this message translates to:
  /// **'{name} löschen? Die Person kann sich nicht mehr anmelden und verschwindet aus der Liste. Bisherige Einträge behalten ihren Namen.'**
  String adminDeleteConfirm(String name);

  /// No description provided for @adminDeleteButton.
  ///
  /// In de, this message translates to:
  /// **'Löschen'**
  String get adminDeleteButton;

  /// No description provided for @adminDeleted.
  ///
  /// In de, this message translates to:
  /// **'Person gelöscht'**
  String get adminDeleted;

  /// No description provided for @plotsWhereAmI.
  ///
  /// In de, this message translates to:
  /// **'Wo bin ich?'**
  String get plotsWhereAmI;

  /// No description provided for @plotsHideMe.
  ///
  /// In de, this message translates to:
  /// **'Standort ausblenden'**
  String get plotsHideMe;

  /// No description provided for @liveCannotSave.
  ///
  /// In de, this message translates to:
  /// **'Noch nicht speicherbar – bitte die rot markierten Angaben prüfen.'**
  String get liveCannotSave;

  /// No description provided for @liveProgress.
  ///
  /// In de, this message translates to:
  /// **'{done} von {total}'**
  String liveProgress(String done, String total);

  /// No description provided for @checkMode.
  ///
  /// In de, this message translates to:
  /// **'Nur abhaken'**
  String get checkMode;

  /// No description provided for @checkModeHint.
  ///
  /// In de, this message translates to:
  /// **'Ohne Zeiten: Sie tippen die erledigten Schläge an. Zählt bei Aufgaben, aber nicht in der Auswertung.'**
  String get checkModeHint;

  /// No description provided for @checkTapPlot.
  ///
  /// In de, this message translates to:
  /// **'Erledigte Schläge antippen'**
  String get checkTapPlot;

  /// No description provided for @checkCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Schlag abgehakt} other{{count} Schläge abgehakt}}'**
  String checkCount(int count);

  /// No description provided for @checkOn.
  ///
  /// In de, this message translates to:
  /// **'{name} abgehakt'**
  String checkOn(String name);

  /// No description provided for @checkOff.
  ///
  /// In de, this message translates to:
  /// **'{name} nicht mehr abgehakt'**
  String checkOff(String name);

  /// No description provided for @checkFinish.
  ///
  /// In de, this message translates to:
  /// **'Fertig'**
  String get checkFinish;

  /// No description provided for @checkNone.
  ///
  /// In de, this message translates to:
  /// **'Noch kein Schlag abgehakt.'**
  String get checkNone;

  /// No description provided for @checkTickedAt.
  ///
  /// In de, this message translates to:
  /// **'abgehakt {time}'**
  String checkTickedAt(String time);

  /// No description provided for @checkTicked.
  ///
  /// In de, this message translates to:
  /// **'Abgehakt – ohne Zeiten'**
  String get checkTicked;

  /// No description provided for @checkNotInReports.
  ///
  /// In de, this message translates to:
  /// **'Nur abgehakt: ohne Zeiten, nicht in der Auswertung.'**
  String get checkNotInReports;

  /// No description provided for @workCheckOnly.
  ///
  /// In de, this message translates to:
  /// **'Ohne Zeiten – nur abhaken'**
  String get workCheckOnly;

  /// No description provided for @workCheckOnlyHint.
  ///
  /// In de, this message translates to:
  /// **'Zählt bei Aufgaben, aber nicht in der Auswertung.'**
  String get workCheckOnlyHint;

  /// No description provided for @plotImportAction.
  ///
  /// In de, this message translates to:
  /// **'Schläge aus Antrag übernehmen'**
  String get plotImportAction;

  /// No description provided for @plotFillFieldNames.
  ///
  /// In de, this message translates to:
  /// **'Gewannen ergänzen'**
  String get plotFillFieldNames;

  /// No description provided for @plotFillFieldNamesRunning.
  ///
  /// In de, this message translates to:
  /// **'Gewannen werden beim Kataster abgefragt …'**
  String get plotFillFieldNamesRunning;

  /// No description provided for @plotFillFieldNamesDone.
  ///
  /// In de, this message translates to:
  /// **'Bei {count, plural, =1{1 Schlag} other{{count} Schlägen}} die Gewanne ergänzt'**
  String plotFillFieldNamesDone(int count);

  /// No description provided for @plotFillFieldNamesNone.
  ///
  /// In de, this message translates to:
  /// **'Keine Gewannen zu ergänzen: alle Schläge haben eine, oder ihre Flurstücke sind nicht im Kataster von Rheinland-Pfalz.'**
  String get plotFillFieldNamesNone;

  /// No description provided for @plotFillFieldNamesFailed.
  ///
  /// In de, this message translates to:
  /// **'Der Kataster-Dienst ist gerade nicht erreichbar. Bitte später erneut versuchen.'**
  String get plotFillFieldNamesFailed;

  /// No description provided for @plotImportTitle.
  ///
  /// In de, this message translates to:
  /// **'Aus Antrag übernehmen'**
  String get plotImportTitle;

  /// No description provided for @plotImportHint.
  ///
  /// In de, this message translates to:
  /// **'Laden Sie den Flächen- und Nutzungsnachweis (FNN) des Agrarantrags und das Rebflächenverzeichnis der Weinbaukartei als PDF hoch. Die Schlagkartei schlägt daraus Schläge vor; Flurstücke, die schon zu einem Schlag gehören, werden übersprungen.'**
  String get plotImportHint;

  /// No description provided for @plotImportFnn.
  ///
  /// In de, this message translates to:
  /// **'Flächen- und Nutzungsnachweis (FNN)'**
  String get plotImportFnn;

  /// No description provided for @plotImportWip.
  ///
  /// In de, this message translates to:
  /// **'Weinbaukartei: Rebflächenverzeichnis'**
  String get plotImportWip;

  /// No description provided for @plotImportChoose.
  ///
  /// In de, this message translates to:
  /// **'PDF wählen'**
  String get plotImportChoose;

  /// No description provided for @plotImportPrivacy.
  ///
  /// In de, this message translates to:
  /// **'Die PDFs werden nur ausgelesen und nicht gespeichert. Das funktioniert mit den Formularen aus Rheinland-Pfalz.'**
  String get plotImportPrivacy;

  /// No description provided for @plotImportRead.
  ///
  /// In de, this message translates to:
  /// **'Auslesen'**
  String get plotImportRead;

  /// No description provided for @plotImportReading.
  ///
  /// In de, this message translates to:
  /// **'PDFs werden ausgelesen …'**
  String get plotImportReading;

  /// No description provided for @plotImportVineyards.
  ///
  /// In de, this message translates to:
  /// **'Weinberge'**
  String get plotImportVineyards;

  /// No description provided for @plotImportArable.
  ///
  /// In de, this message translates to:
  /// **'Acker'**
  String get plotImportArable;

  /// No description provided for @plotImportExisting.
  ///
  /// In de, this message translates to:
  /// **'Schon vorhanden: {count}'**
  String plotImportExisting(int count);

  /// No description provided for @plotImportNothing.
  ///
  /// In de, this message translates to:
  /// **'Keine neuen Schläge gefunden.'**
  String get plotImportNothing;

  /// No description provided for @plotImportSkipped.
  ///
  /// In de, this message translates to:
  /// **'Nicht übernommen: {uses}'**
  String plotImportSkipped(String uses);

  /// No description provided for @plotImportDistrictsLoaded.
  ///
  /// In de, this message translates to:
  /// **'Flurstücke beim Vermessungsamt geladen: {names}'**
  String plotImportDistrictsLoaded(String names);

  /// No description provided for @plotImportDistrictsFailed.
  ///
  /// In de, this message translates to:
  /// **'Flurstücke nicht geladen für Gemarkung {numbers}. Später erneut auslesen.'**
  String plotImportDistrictsFailed(String numbers);

  /// No description provided for @plotImportSelected.
  ///
  /// In de, this message translates to:
  /// **'Ausgewählt: {count} Schläge, {area}'**
  String plotImportSelected(int count, String area);

  /// No description provided for @plotImportCreate.
  ///
  /// In de, this message translates to:
  /// **'Schläge anlegen: {count}'**
  String plotImportCreate(int count);

  /// No description provided for @plotImportCreated.
  ///
  /// In de, this message translates to:
  /// **'Angelegte Schläge: {count}'**
  String plotImportCreated(int count);

  /// No description provided for @plotImportParcels.
  ///
  /// In de, this message translates to:
  /// **'Flurstücke {parcels}'**
  String plotImportParcels(String parcels);

  /// No description provided for @plotImportNewVariety.
  ///
  /// In de, this message translates to:
  /// **'neue Sorte'**
  String get plotImportNewVariety;

  /// No description provided for @plotImportWarnParcelNotInCadastre.
  ///
  /// In de, this message translates to:
  /// **'Flurstück nicht im Kataster'**
  String get plotImportWarnParcelNotInCadastre;

  /// No description provided for @plotImportWarnPartialParcel.
  ///
  /// In de, this message translates to:
  /// **'nur Teil eines Flurstücks, Umriss prüfen'**
  String get plotImportWarnPartialParcel;

  /// No description provided for @plotImportWarnParcelTaken.
  ///
  /// In de, this message translates to:
  /// **'Flurstück gehört schon zu einem Schlag'**
  String get plotImportWarnParcelTaken;

  /// No description provided for @plotImportWarnVarietyColourUnknown.
  ///
  /// In de, this message translates to:
  /// **'Farbe der Sorte unbekannt, als weiß angelegt'**
  String get plotImportWarnVarietyColourUnknown;

  /// No description provided for @plotImportWarnVarietyMissing.
  ///
  /// In de, this message translates to:
  /// **'ohne Sorte, bitte nachtragen'**
  String get plotImportWarnVarietyMissing;

  /// No description provided for @plotImportWarnCropUnknown.
  ///
  /// In de, this message translates to:
  /// **'Kultur unbekannt, bitte nachtragen'**
  String get plotImportWarnCropUnknown;

  /// No description provided for @plotImportWarnNoGeometry.
  ///
  /// In de, this message translates to:
  /// **'kein Umriss im Kataster, wird nicht angelegt'**
  String get plotImportWarnNoGeometry;

  /// No description provided for @plotImportWarnVineCleared.
  ///
  /// In de, this message translates to:
  /// **'laut Weinbaukartei gerodet'**
  String get plotImportWarnVineCleared;

  /// No description provided for @plotImportPdfUnreadable.
  ///
  /// In de, this message translates to:
  /// **'Die Datei lässt sich nicht als PDF lesen.'**
  String get plotImportPdfUnreadable;

  /// No description provided for @plotImportPdfTooLarge.
  ///
  /// In de, this message translates to:
  /// **'Die Datei ist zu groß (höchstens 30 MB).'**
  String get plotImportPdfTooLarge;

  /// No description provided for @plotImportNotFnn.
  ///
  /// In de, this message translates to:
  /// **'Das ist kein Flächen- und Nutzungsnachweis.'**
  String get plotImportNotFnn;

  /// No description provided for @plotImportNotWip.
  ///
  /// In de, this message translates to:
  /// **'Das ist kein Rebflächenverzeichnis der Weinbaukartei.'**
  String get plotImportNotWip;

  /// No description provided for @plotImportParcelTaken.
  ///
  /// In de, this message translates to:
  /// **'Ein Flurstück ist inzwischen schon einem Schlag zugeordnet. Bitte neu auslesen.'**
  String get plotImportParcelTaken;

  /// No description provided for @researchTitle.
  ///
  /// In de, this message translates to:
  /// **'Betriebsvergleich'**
  String get researchTitle;

  /// No description provided for @researchPromptTitle.
  ///
  /// In de, this message translates to:
  /// **'Am Betriebsvergleich teilnehmen?'**
  String get researchPromptTitle;

  /// No description provided for @researchPromptIntro.
  ///
  /// In de, this message translates to:
  /// **'Beim Betriebsvergleich sehen Sie, wie Ihre Arbeitszeiten je Hektar im Vergleich zu anderen Weinbaubetrieben liegen. Dafür sendet Ihr Server Daten Ihrer Schlagkartei ohne Namen an den Vergleichsdienst von {researcher}. Andere Betriebe sehen nie Ihre Daten, nur zusammengefasste Werte. Ohne Ihre Zustimmung wird nichts gesendet.'**
  String researchPromptIntro(String researcher);

  /// No description provided for @researchWhatTitle.
  ///
  /// In de, this message translates to:
  /// **'Was gesendet wird'**
  String get researchWhatTitle;

  /// No description provided for @researchWhat.
  ///
  /// In de, this message translates to:
  /// **'• Arbeitszeiten: Arbeitsart, Datum, Feld- und Wegzeit, Fläche, Art der Maschine und Rolle der Person (Betriebsleitung, fest, Saison)\n• Schläge: Fläche gerundet, Sorte, Unterlage, Pflanzjahr, Abstände, Kultur; je Weinjahr Erziehung, Bodenpflege bzw. Bodenbearbeitung und Zwischenfrucht\n• Betrieb: Landkreis und Größenklasse'**
  String get researchWhat;

  /// No description provided for @researchNotTitle.
  ///
  /// In de, this message translates to:
  /// **'Was nie gesendet wird'**
  String get researchNotTitle;

  /// No description provided for @researchNot.
  ///
  /// In de, this message translates to:
  /// **'Namen von Personen, Betrieb und Schlägen, Anschrift, Flurstücke, Karten und GPS-Spuren, Notizen und der Pflanzenschutz.'**
  String get researchNot;

  /// No description provided for @researchSecurityTitle.
  ///
  /// In de, this message translates to:
  /// **'So sind Ihre Daten geschützt'**
  String get researchSecurityTitle;

  /// No description provided for @researchSecurity.
  ///
  /// In de, this message translates to:
  /// **'• Ohne Namen (pseudonymisiert): Betrieb, Schläge und Einträge erscheinen nur unter Zufallskennungen. Den Schlüssel dazu behält Ihr eigener Server, beim Vergleichsdienst kann niemand die Daten Ihrem Betrieb zuordnen.\n• Verschlüsselt übertragen (HTTPS) und nur an den Vergleichsdienst von {researcher}.\n• Nur für den Betriebsvergleich und die Forschung genutzt, nicht verkauft und nicht an Dritte weitergegeben.\n• Sie können jederzeit unter Betriebsvergleich aufhören. Dann wird alles bereits Gesendete beim Vergleichsdienst gelöscht.'**
  String researchSecurity(String researcher);

  /// No description provided for @researchWhenTitle.
  ///
  /// In de, this message translates to:
  /// **'Wann gesendet wird'**
  String get researchWhenTitle;

  /// No description provided for @researchWhen.
  ///
  /// In de, this message translates to:
  /// **'Einmal im Quartal automatisch, nachts an einem festen Tag Ihres Betriebs. Beim ersten Mal auch die bisher erfassten Arbeitszeiten.'**
  String get researchWhen;

  /// No description provided for @researchPurpose.
  ///
  /// In de, this message translates to:
  /// **'Zweck: {purpose}'**
  String researchPurpose(String purpose);

  /// No description provided for @researchContact.
  ///
  /// In de, this message translates to:
  /// **'Kontakt: {contact}'**
  String researchContact(String contact);

  /// No description provided for @researchJoin.
  ///
  /// In de, this message translates to:
  /// **'Ja, mitmachen'**
  String get researchJoin;

  /// No description provided for @researchDecline.
  ///
  /// In de, this message translates to:
  /// **'Nein, danke'**
  String get researchDecline;

  /// No description provided for @researchStatusJoined.
  ///
  /// In de, this message translates to:
  /// **'Ihr Betrieb nimmt am Betriebsvergleich teil.'**
  String get researchStatusJoined;

  /// No description provided for @researchStatusDeclined.
  ///
  /// In de, this message translates to:
  /// **'Ihr Betrieb nimmt nicht teil.'**
  String get researchStatusDeclined;

  /// No description provided for @researchStatusWithdrawn.
  ///
  /// In de, this message translates to:
  /// **'Ihr Betrieb hat die Teilnahme beendet.'**
  String get researchStatusWithdrawn;

  /// No description provided for @researchStatusUndecided.
  ///
  /// In de, this message translates to:
  /// **'Noch nicht entschieden.'**
  String get researchStatusUndecided;

  /// No description provided for @researchDecided.
  ///
  /// In de, this message translates to:
  /// **'Entschieden am {date} von {name}'**
  String researchDecided(String date, String name);

  /// No description provided for @researchNextSend.
  ///
  /// In de, this message translates to:
  /// **'Nächste Sendung: {date}'**
  String researchNextSend(String date);

  /// No description provided for @researchLastError.
  ///
  /// In de, this message translates to:
  /// **'Letzter Versuch am {date} fehlgeschlagen, wird wiederholt: {error}'**
  String researchLastError(String date, String error);

  /// No description provided for @researchDeletePending.
  ///
  /// In de, this message translates to:
  /// **'Die Löschung beim Vergleichsdienst steht noch aus und wird wiederholt.'**
  String get researchDeletePending;

  /// No description provided for @researchParticipant.
  ///
  /// In de, this message translates to:
  /// **'Kennung Ihres Betriebs: {id}'**
  String researchParticipant(String id);

  /// No description provided for @researchParticipantHint.
  ///
  /// In de, this message translates to:
  /// **'Unter dieser Kennung liegen Ihre Daten beim Vergleichsdienst. Mit ihr lassen sie sich auf Wunsch auch von Hand löschen.'**
  String get researchParticipantHint;

  /// No description provided for @researchWithdraw.
  ///
  /// In de, this message translates to:
  /// **'Teilnahme beenden'**
  String get researchWithdraw;

  /// No description provided for @researchWithdrawBody.
  ///
  /// In de, this message translates to:
  /// **'Es wird nichts mehr gesendet, und alles bereits Gesendete wird beim Vergleichsdienst gelöscht. Den Vergleich mit anderen Betrieben sehen Sie dann nicht mehr.'**
  String get researchWithdrawBody;

  /// No description provided for @researchSent.
  ///
  /// In de, this message translates to:
  /// **'Gesendet'**
  String get researchSent;

  /// No description provided for @researchSentRow.
  ///
  /// In de, this message translates to:
  /// **'Arbeitsgänge: {count}'**
  String researchSentRow(int count);

  /// No description provided for @researchDeleted.
  ///
  /// In de, this message translates to:
  /// **'Beim Vergleichsdienst gelöscht'**
  String get researchDeleted;

  /// No description provided for @researchNothingSent.
  ///
  /// In de, this message translates to:
  /// **'Noch nichts gesendet.'**
  String get researchNothingSent;

  /// No description provided for @researchPreview.
  ///
  /// In de, this message translates to:
  /// **'Vorschau des Datensatzes'**
  String get researchPreview;

  /// No description provided for @researchPreviewTitle.
  ///
  /// In de, this message translates to:
  /// **'Datensatz {quarter}'**
  String researchPreviewTitle(String quarter);

  /// No description provided for @researchPreviewRows.
  ///
  /// In de, this message translates to:
  /// **'Zeilen: {count}'**
  String researchPreviewRows(int count);

  /// No description provided for @researchPreviewHint.
  ///
  /// In de, this message translates to:
  /// **'So sieht der Datensatz des letzten Quartals aus, die ersten Zeilen je Datei.'**
  String get researchPreviewHint;

  /// No description provided for @researchUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Auf diesem Server ist der Betriebsvergleich nicht eingerichtet.'**
  String get researchUnavailable;

  /// No description provided for @researchUnreachable.
  ///
  /// In de, this message translates to:
  /// **'Der Vergleichsdienst ist gerade nicht erreichbar. Bitte später noch einmal versuchen.'**
  String get researchUnreachable;

  /// No description provided for @researchConsentOutdated.
  ///
  /// In de, this message translates to:
  /// **'Der Einwilligungstext wurde geändert. Bitte die Seite neu laden.'**
  String get researchConsentOutdated;

  /// No description provided for @researchDeleteStillPending.
  ///
  /// In de, this message translates to:
  /// **'Die Löschung der früheren Daten läuft noch. Bitte später erneut mitmachen.'**
  String get researchDeleteStillPending;

  /// No description provided for @benchmarkTitle.
  ///
  /// In de, this message translates to:
  /// **'Betriebsvergleich'**
  String get benchmarkTitle;

  /// No description provided for @benchmarkHint.
  ///
  /// In de, this message translates to:
  /// **'Arbeitskraftstunden je Hektar und Durchgang (AKh/ha), nur Feldzeit ohne Wegzeit. Die KTBL-Werte gelten für Standardbedingungen: Zeilenlänge 100 m, Schlag 0,2 ha, Stockabstand 1 m, 1 km zum Hof.'**
  String get benchmarkHint;

  /// No description provided for @benchmarkOwn.
  ///
  /// In de, this message translates to:
  /// **'Ihr Betrieb'**
  String get benchmarkOwn;

  /// No description provided for @benchmarkOwnNone.
  ///
  /// In de, this message translates to:
  /// **'keine Einträge'**
  String get benchmarkOwnNone;

  /// No description provided for @benchmarkOwnDetail.
  ///
  /// In de, this message translates to:
  /// **'{hours} h auf {area} ha'**
  String benchmarkOwnDetail(String hours, String area);

  /// No description provided for @benchmarkOthers.
  ///
  /// In de, this message translates to:
  /// **'Andere Betriebe'**
  String get benchmarkOthers;

  /// No description provided for @benchmarkOthersValue.
  ///
  /// In de, this message translates to:
  /// **'Median {median}, mittlere Hälfte {p25}–{p75} · Betriebe: {farms}'**
  String benchmarkOthersValue(String median, String p25, String p75, int farms);

  /// No description provided for @benchmarkOthersTooFew.
  ///
  /// In de, this message translates to:
  /// **'noch zu wenige Betriebe'**
  String get benchmarkOthersTooFew;

  /// No description provided for @benchmarkThesis.
  ///
  /// In de, this message translates to:
  /// **'Masterarbeit (2 Betriebe Südpfalz)'**
  String get benchmarkThesis;

  /// No description provided for @benchmarkKtbl.
  ///
  /// In de, this message translates to:
  /// **'KTBL'**
  String get benchmarkKtbl;

  /// No description provided for @benchmarkBelow.
  ///
  /// In de, this message translates to:
  /// **'unter KTBL'**
  String get benchmarkBelow;

  /// No description provided for @benchmarkWithin.
  ///
  /// In de, this message translates to:
  /// **'im KTBL-Bereich'**
  String get benchmarkWithin;

  /// No description provided for @benchmarkAbove.
  ///
  /// In de, this message translates to:
  /// **'über KTBL'**
  String get benchmarkAbove;

  /// No description provided for @benchmarkJoinHint.
  ///
  /// In de, this message translates to:
  /// **'Den Vergleich mit anderen Betrieben sehen nur Betriebe, die selbst mitmachen (in der Web-Version unter Einstellungen → Betriebsvergleich).'**
  String get benchmarkJoinHint;

  /// No description provided for @benchmarkUnreachable.
  ///
  /// In de, this message translates to:
  /// **'Die Werte anderer Betriebe sind gerade nicht erreichbar.'**
  String get benchmarkUnreachable;

  /// No description provided for @benchmarkPrivacy.
  ///
  /// In de, this message translates to:
  /// **'Von anderen Betrieben gibt es nur Median und mittlere Hälfte, erst ab {count} Betrieben, sodass kein einzelner Betrieb erkennbar ist.'**
  String benchmarkPrivacy(int count);

  /// No description provided for @researchBenefit.
  ///
  /// In de, this message translates to:
  /// **'Unter Auswertungen → Betriebsvergleich stehen Ihre Werte neben Median und mittlerer Hälfte der anderen Betriebe und den KTBL-Werten. Von anderen Betrieben gibt es nur zusammengefasste Werte ab fünf Betrieben, sodass kein einzelner Betrieb erkennbar ist.'**
  String get researchBenefit;

  /// No description provided for @loginLocked.
  ///
  /// In de, this message translates to:
  /// **'Zu viele Fehlversuche. Die Anmeldung ist für diesen Namen 15 Minuten gesperrt.'**
  String get loginLocked;

  /// No description provided for @benchmarkAwaitingApproval.
  ///
  /// In de, this message translates to:
  /// **'Ihr Betrieb nimmt teil. Die Werte anderer Betriebe sehen Sie, sobald Ihr Betrieb für den Vergleich freigegeben ist.'**
  String get benchmarkAwaitingApproval;

  /// No description provided for @farmSetupTitle.
  ///
  /// In de, this message translates to:
  /// **'Wofür nutzen Sie die Schlagkartei?'**
  String get farmSetupTitle;

  /// No description provided for @farmSetupHint.
  ///
  /// In de, this message translates to:
  /// **'Danach zeigt die Schlagkartei nur, was Sie brauchen. Sie können das später unter Einstellungen → Module ändern.'**
  String get farmSetupHint;

  /// No description provided for @farmTypeVineyard.
  ///
  /// In de, this message translates to:
  /// **'Weinbau'**
  String get farmTypeVineyard;

  /// No description provided for @farmTypeArable.
  ///
  /// In de, this message translates to:
  /// **'Ackerbau'**
  String get farmTypeArable;

  /// No description provided for @farmTypeBoth.
  ///
  /// In de, this message translates to:
  /// **'Beides'**
  String get farmTypeBoth;

  /// No description provided for @farmTypeVineyardHint.
  ///
  /// In de, this message translates to:
  /// **'Weinberge mit Rebsorte, Unterlage und Pflanzjahr'**
  String get farmTypeVineyardHint;

  /// No description provided for @farmTypeArableHint.
  ///
  /// In de, this message translates to:
  /// **'Äcker mit der Kultur je Jahr'**
  String get farmTypeArableHint;

  /// No description provided for @farmTypeBothHint.
  ///
  /// In de, this message translates to:
  /// **'Weinberge und Äcker'**
  String get farmTypeBothHint;

  /// No description provided for @farmSetupDetails.
  ///
  /// In de, this message translates to:
  /// **'Ihr Betrieb'**
  String get farmSetupDetails;

  /// No description provided for @farmSetupStart.
  ///
  /// In de, this message translates to:
  /// **'Los geht’s'**
  String get farmSetupStart;

  /// No description provided for @farmSetupTypeMissing.
  ///
  /// In de, this message translates to:
  /// **'Bitte wählen Sie Weinbau, Ackerbau oder beides.'**
  String get farmSetupTypeMissing;

  /// No description provided for @farmTypeLabel.
  ///
  /// In de, this message translates to:
  /// **'Der Betrieb nutzt die Schlagkartei für'**
  String get farmTypeLabel;

  /// No description provided for @farmTypeChangeHint.
  ///
  /// In de, this message translates to:
  /// **'Bestehende Schläge und Einträge bleiben erhalten, sie werden nur ein- oder ausgeblendet.'**
  String get farmTypeChangeHint;

  /// No description provided for @navOverview.
  ///
  /// In de, this message translates to:
  /// **'Übersicht'**
  String get navOverview;

  /// No description provided for @overviewSeenAlerts.
  ///
  /// In de, this message translates to:
  /// **'Gesehen, nicht erledigt: {count}'**
  String overviewSeenAlerts(int count);

  /// No description provided for @overviewReportAlert.
  ///
  /// In de, this message translates to:
  /// **'Hinweis melden'**
  String get overviewReportAlert;

  /// No description provided for @overviewAllTasks.
  ///
  /// In de, this message translates to:
  /// **'Alle offenen Aufgaben ({count})'**
  String overviewAllTasks(int count);

  /// No description provided for @overviewStockNegative.
  ///
  /// In de, this message translates to:
  /// **'Bestand {available}: bitte Buchungen prüfen'**
  String overviewStockNegative(String available);

  /// No description provided for @overviewStockShort.
  ///
  /// In de, this message translates to:
  /// **'Bestand {available}, für offene Aufgaben nötig {needed}'**
  String overviewStockShort(String available, String needed);

  /// No description provided for @overviewMaintenanceDue.
  ///
  /// In de, this message translates to:
  /// **'Wartung fällig: {count}'**
  String overviewMaintenanceDue(int count);

  /// No description provided for @overviewMaintenanceSoon.
  ///
  /// In de, this message translates to:
  /// **'Wartung bald fällig: {count}'**
  String overviewMaintenanceSoon(int count);

  /// No description provided for @overviewOpenDefects.
  ///
  /// In de, this message translates to:
  /// **'Offene Mängel: {count}'**
  String overviewOpenDefects(int count);

  /// No description provided for @overviewSeasonSoFar.
  ///
  /// In de, this message translates to:
  /// **'Saison {season} bis heute'**
  String overviewSeasonSoFar(int season);

  /// No description provided for @overviewIncomplete.
  ///
  /// In de, this message translates to:
  /// **'Kosten unvollständig: Stundensätze oder Preise fehlen'**
  String get overviewIncomplete;

  /// No description provided for @overviewOnlineOnly.
  ///
  /// In de, this message translates to:
  /// **'Die Zahlen der Saison gibt es nur mit Verbindung zum Server.'**
  String get overviewOnlineOnly;

  /// No description provided for @overviewToReports.
  ///
  /// In de, this message translates to:
  /// **'Zu den Auswertungen'**
  String get overviewToReports;

  /// No description provided for @overviewAttention.
  ///
  /// In de, this message translates to:
  /// **'Das steht an'**
  String get overviewAttention;

  /// No description provided for @overviewNothingDue.
  ///
  /// In de, this message translates to:
  /// **'Gerade ist nichts fällig'**
  String get overviewNothingDue;

  /// No description provided for @overviewChecked.
  ///
  /// In de, this message translates to:
  /// **'Geprüft: {areas}'**
  String overviewChecked(String areas);

  /// No description provided for @overviewNotLoaded.
  ///
  /// In de, this message translates to:
  /// **'Nicht geladen: {areas}'**
  String overviewNotLoaded(String areas);

  /// No description provided for @overviewNotLoadedHint.
  ///
  /// In de, this message translates to:
  /// **'Hier kann deshalb etwas fehlen.'**
  String get overviewNotLoadedHint;

  /// No description provided for @overviewRetry.
  ///
  /// In de, this message translates to:
  /// **'Erneut versuchen'**
  String get overviewRetry;

  /// No description provided for @overviewNeverSynced.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Daten vom Server'**
  String get overviewNeverSynced;

  /// No description provided for @overviewNeverSyncedHint.
  ///
  /// In de, this message translates to:
  /// **'Sie kommen, sobald dieses Gerät einmal Internet hat.'**
  String get overviewNeverSyncedHint;

  /// No description provided for @overviewOverdueSince.
  ///
  /// In de, this message translates to:
  /// **'{days, plural, =1{Seit gestern überfällig} other{Seit {days} Tagen überfällig}}'**
  String overviewOverdueSince(int days);

  /// No description provided for @overviewDueNow.
  ///
  /// In de, this message translates to:
  /// **'Heute fällig'**
  String get overviewDueNow;

  /// No description provided for @overviewDueIn.
  ///
  /// In de, this message translates to:
  /// **'{days, plural, =1{Morgen fällig} other{In {days} Tagen fällig}}'**
  String overviewDueIn(int days);

  /// No description provided for @overviewKindOverdue.
  ///
  /// In de, this message translates to:
  /// **'Überfällig'**
  String get overviewKindOverdue;

  /// No description provided for @overviewKindDueSoon.
  ///
  /// In de, this message translates to:
  /// **'In den nächsten Tagen fällig'**
  String get overviewKindDueSoon;

  /// No description provided for @overviewAlertOpen.
  ///
  /// In de, this message translates to:
  /// **'Offener Hinweis'**
  String get overviewAlertOpen;

  /// No description provided for @overviewAlertNew.
  ///
  /// In de, this message translates to:
  /// **'Neuer Hinweis'**
  String get overviewAlertNew;

  /// No description provided for @overviewStockTooLow.
  ///
  /// In de, this message translates to:
  /// **'Bestand reicht nicht'**
  String get overviewStockTooLow;

  /// No description provided for @overviewStockBelowZero.
  ///
  /// In de, this message translates to:
  /// **'Bestand unter null'**
  String get overviewStockBelowZero;

  /// No description provided for @overviewMore.
  ///
  /// In de, this message translates to:
  /// **'Noch {count} weitere'**
  String overviewMore(int count);

  /// No description provided for @overviewShowAll.
  ///
  /// In de, this message translates to:
  /// **'Alle anzeigen ({count})'**
  String overviewShowAll(int count);

  /// No description provided for @overviewShowLess.
  ///
  /// In de, this message translates to:
  /// **'Weniger anzeigen'**
  String get overviewShowLess;

  /// No description provided for @overviewOtherTasks.
  ///
  /// In de, this message translates to:
  /// **'Weitere Aufgaben'**
  String get overviewOtherTasks;

  /// No description provided for @overviewRecords.
  ///
  /// In de, this message translates to:
  /// **'Aufzeichnungen'**
  String get overviewRecords;

  /// No description provided for @overviewSetupAll.
  ///
  /// In de, this message translates to:
  /// **'Alle Schritte anzeigen'**
  String get overviewSetupAll;

  /// No description provided for @mapDownloadTitle.
  ///
  /// In de, this message translates to:
  /// **'Karten offline speichern'**
  String get mapDownloadTitle;

  /// No description provided for @mapDownloadIntro.
  ///
  /// In de, this message translates to:
  /// **'Lädt Luftbild und Karte rund um alle Schläge in allen Zoomstufen auf dieses Gerät. Danach erscheint die Karte dort sofort, auch ohne Netz. Am besten im WLAN.'**
  String get mapDownloadIntro;

  /// No description provided for @mapDownloadPlots.
  ///
  /// In de, this message translates to:
  /// **'Schläge mit Umriss'**
  String get mapDownloadPlots;

  /// No description provided for @mapDownloadTiles.
  ///
  /// In de, this message translates to:
  /// **'Kartenkacheln'**
  String get mapDownloadTiles;

  /// No description provided for @mapDownloadStored.
  ///
  /// In de, this message translates to:
  /// **'Schon gespeichert'**
  String get mapDownloadStored;

  /// No description provided for @mapDownloadSize.
  ///
  /// In de, this message translates to:
  /// **'Noch zu laden, etwa'**
  String get mapDownloadSize;

  /// No description provided for @mapDownloadCounting.
  ///
  /// In de, this message translates to:
  /// **'Wird berechnet …'**
  String get mapDownloadCounting;

  /// No description provided for @mapDownloadNoPlots.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Schläge mit Umriss.'**
  String get mapDownloadNoPlots;

  /// No description provided for @mapDownloadStart.
  ///
  /// In de, this message translates to:
  /// **'Herunterladen'**
  String get mapDownloadStart;

  /// No description provided for @mapDownloadCancel.
  ///
  /// In de, this message translates to:
  /// **'Anhalten'**
  String get mapDownloadCancel;

  /// No description provided for @mapDownloadProgress.
  ///
  /// In de, this message translates to:
  /// **'{done} von {total}'**
  String mapDownloadProgress(int done, int total);

  /// No description provided for @mapDownloadDone.
  ///
  /// In de, this message translates to:
  /// **'Die Karten rund um alle Schläge sind gespeichert.'**
  String get mapDownloadDone;

  /// No description provided for @mapDownloadFailed.
  ///
  /// In de, this message translates to:
  /// **'Nicht geladen: {count}. Später noch einmal herunterladen, dann werden nur diese geholt.'**
  String mapDownloadFailed(int count);

  /// No description provided for @mapDownloadNoWifi.
  ///
  /// In de, this message translates to:
  /// **'Sie sind nicht im WLAN. Trotzdem etwa {size} über mobile Daten laden?'**
  String mapDownloadNoWifi(String size);

  /// No description provided for @mapDownloadHint.
  ///
  /// In de, this message translates to:
  /// **'Die gespeicherten Karten werden beim Abmelden mit gelöscht. Quellen: LVermGeo RLP (Luftbild), BKG (Karte).'**
  String get mapDownloadHint;

  /// Switch on fertilising maps for the nitrate- and phosphate-polluted areas (DüV §13a)
  ///
  /// In de, this message translates to:
  /// **'Rote und gelbe Gebiete (DüV)'**
  String get fertiliserAreas;

  /// No description provided for @fertiliserAreasNitrate.
  ///
  /// In de, this message translates to:
  /// **'Nitrat (rot)'**
  String get fertiliserAreasNitrate;

  /// No description provided for @fertiliserAreasPhosphate.
  ///
  /// In de, this message translates to:
  /// **'Phosphat (gelb)'**
  String get fertiliserAreasPhosphate;

  /// No description provided for @updateAvailable.
  ///
  /// In de, this message translates to:
  /// **'Neue Version verfügbar'**
  String get updateAvailable;

  /// No description provided for @updateAvailableText.
  ///
  /// In de, this message translates to:
  /// **'Version {version} liegt auf der Webseite. Herunterladen und über die alte installieren; Anmeldung und Einträge bleiben erhalten.'**
  String updateAvailableText(String version);

  /// No description provided for @updateDownload.
  ///
  /// In de, this message translates to:
  /// **'Herunterladen'**
  String get updateDownload;

  /// No description provided for @updateLater.
  ///
  /// In de, this message translates to:
  /// **'Später'**
  String get updateLater;

  /// No description provided for @farmManager.
  ///
  /// In de, this message translates to:
  /// **'Betriebsleitung'**
  String get farmManager;

  /// No description provided for @farmManagerHint.
  ///
  /// In de, this message translates to:
  /// **'Steht als Verantwortliche/r bei jeder Pflanzenschutz-Anwendung.'**
  String get farmManagerHint;

  /// No description provided for @applPlantHeight.
  ///
  /// In de, this message translates to:
  /// **'Pflanzenhöhe in cm (optional)'**
  String get applPlantHeight;

  /// No description provided for @applPlantHeightInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte eine Höhe zwischen 0 und 1000 cm eingeben.'**
  String get applPlantHeightInvalid;

  /// No description provided for @applPlantHeightShort.
  ///
  /// In de, this message translates to:
  /// **'Pflanzenhöhe'**
  String get applPlantHeightShort;

  /// No description provided for @machineCostsSection.
  ///
  /// In de, this message translates to:
  /// **'Kosten je Stunde'**
  String get machineCostsSection;

  /// No description provided for @machineCostsHint.
  ///
  /// In de, this message translates to:
  /// **'Leere Felder rechnet die App mit den Standardwerten (Kosten → Standardwerte).'**
  String get machineCostsHint;

  /// No description provided for @machineResidualValue.
  ///
  /// In de, this message translates to:
  /// **'Restwert am Ende in €'**
  String get machineResidualValue;

  /// No description provided for @machineFuel.
  ///
  /// In de, this message translates to:
  /// **'Dieselverbrauch in l/h'**
  String get machineFuel;

  /// No description provided for @machineRepair.
  ///
  /// In de, this message translates to:
  /// **'Reparatur in €/h'**
  String get machineRepair;

  /// No description provided for @machineHousing.
  ///
  /// In de, this message translates to:
  /// **'Unterbringung in €/Jahr'**
  String get machineHousing;

  /// No description provided for @machineInsurance.
  ///
  /// In de, this message translates to:
  /// **'Versicherung in €/Jahr'**
  String get machineInsurance;

  /// No description provided for @machineDefaultValue.
  ///
  /// In de, this message translates to:
  /// **'Leer: {value}'**
  String machineDefaultValue(String value);

  /// No description provided for @machineRateDepreciation.
  ///
  /// In de, this message translates to:
  /// **'Abschreibung'**
  String get machineRateDepreciation;

  /// No description provided for @machineRateInterest.
  ///
  /// In de, this message translates to:
  /// **'Zinsansatz'**
  String get machineRateInterest;

  /// No description provided for @machineRateHousing.
  ///
  /// In de, this message translates to:
  /// **'Unterbringung'**
  String get machineRateHousing;

  /// No description provided for @machineRateInsurance.
  ///
  /// In de, this message translates to:
  /// **'Versicherung'**
  String get machineRateInsurance;

  /// No description provided for @machineRateFixed.
  ///
  /// In de, this message translates to:
  /// **'Feste Kosten je Jahr'**
  String get machineRateFixed;

  /// No description provided for @machineRateFixedPerHour.
  ///
  /// In de, this message translates to:
  /// **'Feste Kosten je Stunde (bei {hours} h/Jahr)'**
  String machineRateFixedPerHour(String hours);

  /// No description provided for @machineRateRepair.
  ///
  /// In de, this message translates to:
  /// **'Reparatur je Stunde'**
  String get machineRateRepair;

  /// No description provided for @machineRateFuel.
  ///
  /// In de, this message translates to:
  /// **'Diesel und Öl je Stunde ({litres} l/h)'**
  String machineRateFuel(String litres);

  /// No description provided for @machineRateTotal.
  ///
  /// In de, this message translates to:
  /// **'Maschinenkosten je Stunde'**
  String get machineRateTotal;

  /// No description provided for @machineRateEntered.
  ///
  /// In de, this message translates to:
  /// **'Eingetragener Satz {rate} geht der Berechnung vor.'**
  String machineRateEntered(String rate);

  /// No description provided for @machineRateMissing.
  ///
  /// In de, this message translates to:
  /// **'Für einen Satz fehlen Kaufpreis, Nutzungsdauer oder Stunden pro Jahr.'**
  String get machineRateMissing;

  /// No description provided for @costDefaultsTitle.
  ///
  /// In de, this message translates to:
  /// **'Standardwerte für Maschinen'**
  String get costDefaultsTitle;

  /// No description provided for @costDefaultsHint.
  ///
  /// In de, this message translates to:
  /// **'Gelten für jede Maschine ohne eigene Angabe. Ein neuer Stand gilt für Arbeiten ab seinem Datum.'**
  String get costDefaultsHint;

  /// No description provided for @costDefaultsEdit.
  ///
  /// In de, this message translates to:
  /// **'Standardwerte ändern'**
  String get costDefaultsEdit;

  /// No description provided for @costDefaultsFrom.
  ///
  /// In de, this message translates to:
  /// **'gültig ab {date}'**
  String costDefaultsFrom(String date);

  /// No description provided for @costDefaultDieselPrice.
  ///
  /// In de, this message translates to:
  /// **'Dieselpreis in €/l'**
  String get costDefaultDieselPrice;

  /// No description provided for @costDefaultOilShare.
  ///
  /// In de, this message translates to:
  /// **'Schmieröl in % vom Diesel'**
  String get costDefaultOilShare;

  /// No description provided for @costDefaultOilPrice.
  ///
  /// In de, this message translates to:
  /// **'Ölpreis in €/l'**
  String get costDefaultOilPrice;

  /// No description provided for @costDefaultInterest.
  ///
  /// In de, this message translates to:
  /// **'Zinssatz in %'**
  String get costDefaultInterest;

  /// No description provided for @costDefaultHousing.
  ///
  /// In de, this message translates to:
  /// **'Unterbringung in % vom Neuwert'**
  String get costDefaultHousing;

  /// No description provided for @costDefaultInsurance.
  ///
  /// In de, this message translates to:
  /// **'Versicherung in % vom Neuwert'**
  String get costDefaultInsurance;

  /// No description provided for @costDefaultTractorFuel.
  ///
  /// In de, this message translates to:
  /// **'Schlepper: Dieselverbrauch in l/h'**
  String get costDefaultTractorFuel;

  /// No description provided for @costDefaultTractorRepair.
  ///
  /// In de, this message translates to:
  /// **'Schlepper: Reparatur in €/h'**
  String get costDefaultTractorRepair;

  /// No description provided for @reportUsageTitle.
  ///
  /// In de, this message translates to:
  /// **'Auslastung der Maschinen'**
  String get reportUsageTitle;

  /// No description provided for @reportUsageHours.
  ///
  /// In de, this message translates to:
  /// **'Geplant {planned} · erfasst {recorded} · nachgetragen {added}'**
  String reportUsageHours(String planned, String recorded, String added);

  /// No description provided for @reportUsageMeter.
  ///
  /// In de, this message translates to:
  /// **'Betriebsstundenzähler: {hours}'**
  String reportUsageMeter(String hours);

  /// No description provided for @reportUsageRates.
  ///
  /// In de, this message translates to:
  /// **'Je Stunde verrechnet {rate}, tatsächlich {actual}'**
  String reportUsageRates(String rate, String actual);

  /// No description provided for @reportUsageUnder.
  ///
  /// In de, this message translates to:
  /// **'Unterdeckung {amount}: Die Arbeiten tragen weniger, als die Maschine kostet.'**
  String reportUsageUnder(String amount);

  /// No description provided for @reportUsageOver.
  ///
  /// In de, this message translates to:
  /// **'Überdeckung {amount}: Die Arbeiten tragen mehr, als die Maschine kostet.'**
  String reportUsageOver(String amount);

  /// No description provided for @reportUsageEntered.
  ///
  /// In de, this message translates to:
  /// **'Eingetragener Satz: ohne Aufteilung in feste und variable Kosten.'**
  String get reportUsageEntered;

  /// No description provided for @reportUsageHint.
  ///
  /// In de, this message translates to:
  /// **'Feste Kosten fallen an, egal wie viel die Maschine läuft. Läuft sie weniger als geplant, kostet jede Stunde mehr.'**
  String get reportUsageHint;

  /// No description provided for @reportAddedHours.
  ///
  /// In de, this message translates to:
  /// **'nachgetragen'**
  String get reportAddedHours;

  /// No description provided for @machineHoursAdd.
  ///
  /// In de, this message translates to:
  /// **'Stunden nachtragen'**
  String get machineHoursAdd;

  /// No description provided for @machineHoursAddGap.
  ///
  /// In de, this message translates to:
  /// **'{hours} laut Zähler nachtragen'**
  String machineHoursAddGap(String hours);

  /// No description provided for @machineHoursAddHint.
  ///
  /// In de, this message translates to:
  /// **'Z. B. Arbeiten, die nicht erfasst wurden. Die Stunden zählen zu den Maschinenkosten, aber zu keinem Schlag.'**
  String get machineHoursAddHint;

  /// No description provided for @machineHoursField.
  ///
  /// In de, this message translates to:
  /// **'Stunden'**
  String get machineHoursField;

  /// No description provided for @machineHoursNote.
  ///
  /// In de, this message translates to:
  /// **'Bemerkung (optional)'**
  String get machineHoursNote;

  /// No description provided for @machineHoursRemove.
  ///
  /// In de, this message translates to:
  /// **'Nachgetragene Stunden entfernen'**
  String get machineHoursRemove;

  /// No description provided for @machineDefaultPercent.
  ///
  /// In de, this message translates to:
  /// **'{pct} % vom Neuwert'**
  String machineDefaultPercent(String pct);

  /// No description provided for @exportApplications.
  ///
  /// In de, this message translates to:
  /// **'Anwendungen'**
  String get exportApplications;

  /// No description provided for @exportAllApplications.
  ///
  /// In de, this message translates to:
  /// **'Alle im Zeitraum ({count})'**
  String exportAllApplications(int count);

  /// No description provided for @exportApplicationsCount.
  ///
  /// In de, this message translates to:
  /// **'{count} ausgewählt'**
  String exportApplicationsCount(int count);

  /// No description provided for @exportChooseApplications.
  ///
  /// In de, this message translates to:
  /// **'Anwendungen auswählen'**
  String get exportChooseApplications;

  /// No description provided for @exportSelectAll.
  ///
  /// In de, this message translates to:
  /// **'Alle'**
  String get exportSelectAll;

  /// No description provided for @exportSelectNone.
  ///
  /// In de, this message translates to:
  /// **'Keine'**
  String get exportSelectNone;

  /// No description provided for @exportApply.
  ///
  /// In de, this message translates to:
  /// **'Übernehmen'**
  String get exportApply;

  /// No description provided for @backupFailingSince.
  ///
  /// In de, this message translates to:
  /// **'Datensicherung schlägt fehl seit {date}'**
  String backupFailingSince(String date);

  /// No description provided for @backupLastSuccess.
  ///
  /// In de, this message translates to:
  /// **'Letzte erfolgreiche Sicherung: {date}'**
  String backupLastSuccess(String date);

  /// No description provided for @backupNeverSucceeded.
  ///
  /// In de, this message translates to:
  /// **'Noch keine erfolgreiche Sicherung'**
  String get backupNeverSucceeded;

  /// No description provided for @workPlotsMore.
  ///
  /// In de, this message translates to:
  /// **'+{count} weitere'**
  String workPlotsMore(int count);

  /// No description provided for @reportEstimatedHint.
  ///
  /// In de, this message translates to:
  /// **'* Enthält geschätzte Kosten für nur abgehakte Arbeit, nach der erfassten Zeit der Aufgabe.'**
  String get reportEstimatedHint;

  /// No description provided for @landTitle.
  ///
  /// In de, this message translates to:
  /// **'Pacht'**
  String get landTitle;

  /// No description provided for @landModule.
  ///
  /// In de, this message translates to:
  /// **'Pacht und Pflugtausch'**
  String get landModule;

  /// No description provided for @landModuleHint.
  ///
  /// In de, this message translates to:
  /// **'Karte mit Eigentum, Pacht und Pflugtausch je Flurstück, mit Verträgen und der Pacht zum 11.11. Nur für die Betriebsleitung. Ausschalten blendet nur aus, die Daten bleiben.'**
  String get landModuleHint;

  /// No description provided for @landRefresh.
  ///
  /// In de, this message translates to:
  /// **'Neu laden'**
  String get landRefresh;

  /// No description provided for @landAdd.
  ///
  /// In de, this message translates to:
  /// **'Hinzufügen'**
  String get landAdd;

  /// No description provided for @landAddParcels.
  ///
  /// In de, this message translates to:
  /// **'Flurstücke hinzufügen'**
  String get landAddParcels;

  /// No description provided for @landAddParcelsHint.
  ///
  /// In de, this message translates to:
  /// **'Gemarkung suchen und Flurstücksnummern eingeben, mehrere mit Komma. Fehlende Gemarkungen lädt der Server nach.'**
  String get landAddParcelsHint;

  /// No description provided for @landAddLessor.
  ///
  /// In de, this message translates to:
  /// **'Verpächter anlegen'**
  String get landAddLessor;

  /// No description provided for @landEditLessor.
  ///
  /// In de, this message translates to:
  /// **'Verpächter bearbeiten'**
  String get landEditLessor;

  /// No description provided for @landAddLease.
  ///
  /// In de, this message translates to:
  /// **'Pacht eintragen'**
  String get landAddLease;

  /// No description provided for @landEditLease.
  ///
  /// In de, this message translates to:
  /// **'Pacht bearbeiten'**
  String get landEditLease;

  /// No description provided for @landAddSwap.
  ///
  /// In de, this message translates to:
  /// **'Pflugtausch eintragen'**
  String get landAddSwap;

  /// No description provided for @landEditSwap.
  ///
  /// In de, this message translates to:
  /// **'Pflugtausch bearbeiten'**
  String get landEditSwap;

  /// No description provided for @landAddOral.
  ///
  /// In de, this message translates to:
  /// **'Mündliche Vereinbarung'**
  String get landAddOral;

  /// No description provided for @landUploadContract.
  ///
  /// In de, this message translates to:
  /// **'Vertrag hochladen'**
  String get landUploadContract;

  /// No description provided for @landAgreement.
  ///
  /// In de, this message translates to:
  /// **'Vereinbarung'**
  String get landAgreement;

  /// No description provided for @landWritten.
  ///
  /// In de, this message translates to:
  /// **'Schriftlich'**
  String get landWritten;

  /// No description provided for @landOral.
  ///
  /// In de, this message translates to:
  /// **'Mündlich'**
  String get landOral;

  /// No description provided for @landViewMap.
  ///
  /// In de, this message translates to:
  /// **'Karte'**
  String get landViewMap;

  /// No description provided for @landViewList.
  ///
  /// In de, this message translates to:
  /// **'Liste'**
  String get landViewList;

  /// No description provided for @landViewPayday.
  ///
  /// In de, this message translates to:
  /// **'11.11.'**
  String get landViewPayday;

  /// No description provided for @landLegend.
  ///
  /// In de, this message translates to:
  /// **'Legende'**
  String get landLegend;

  /// No description provided for @landEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Flurstücke. Über + Flurstücke hinzufügen.'**
  String get landEmpty;

  /// No description provided for @landTenure.
  ///
  /// In de, this message translates to:
  /// **'Art'**
  String get landTenure;

  /// No description provided for @landEditTenure.
  ///
  /// In de, this message translates to:
  /// **'Art und Notiz ändern'**
  String get landEditTenure;

  /// No description provided for @landTenureOwned.
  ///
  /// In de, this message translates to:
  /// **'Eigentum'**
  String get landTenureOwned;

  /// No description provided for @landTenureLeased.
  ///
  /// In de, this message translates to:
  /// **'Pacht'**
  String get landTenureLeased;

  /// No description provided for @landTenureSwappedIn.
  ///
  /// In de, this message translates to:
  /// **'Pflugtausch (bewirtschaftet)'**
  String get landTenureSwappedIn;

  /// No description provided for @landTenureOther.
  ///
  /// In de, this message translates to:
  /// **'Sonstiges'**
  String get landTenureOther;

  /// No description provided for @landStateLeased.
  ///
  /// In de, this message translates to:
  /// **'Pacht mit Vertrag'**
  String get landStateLeased;

  /// No description provided for @landStateEnding.
  ///
  /// In de, this message translates to:
  /// **'Pacht läuft bald aus'**
  String get landStateEnding;

  /// No description provided for @landStateNoContract.
  ///
  /// In de, this message translates to:
  /// **'Pacht ohne Vertrag'**
  String get landStateNoContract;

  /// No description provided for @landStateNoLease.
  ///
  /// In de, this message translates to:
  /// **'Pacht fehlt'**
  String get landStateNoLease;

  /// No description provided for @landStateSwappedOut.
  ///
  /// In de, this message translates to:
  /// **'Weggetauscht'**
  String get landStateSwappedOut;

  /// No description provided for @landLeaseUpcoming.
  ///
  /// In de, this message translates to:
  /// **'beginnt später'**
  String get landLeaseUpcoming;

  /// No description provided for @landLeaseRunning.
  ///
  /// In de, this message translates to:
  /// **'läuft'**
  String get landLeaseRunning;

  /// No description provided for @landLeaseEnding.
  ///
  /// In de, this message translates to:
  /// **'läuft bald aus'**
  String get landLeaseEnding;

  /// No description provided for @landLeaseRenewed.
  ///
  /// In de, this message translates to:
  /// **'stillschweigend verlängert'**
  String get landLeaseRenewed;

  /// No description provided for @landLeaseEnded.
  ///
  /// In de, this message translates to:
  /// **'abgelaufen'**
  String get landLeaseEnded;

  /// No description provided for @landRentPerYear.
  ///
  /// In de, this message translates to:
  /// **'Pacht im Jahr'**
  String get landRentPerYear;

  /// No description provided for @landRentTitle.
  ///
  /// In de, this message translates to:
  /// **'Pachtpreis'**
  String get landRentTitle;

  /// No description provided for @landRentPerYearEuro.
  ///
  /// In de, this message translates to:
  /// **'Pacht im Jahr (€)'**
  String get landRentPerYearEuro;

  /// No description provided for @landRentPerA.
  ///
  /// In de, this message translates to:
  /// **'Pacht je Ar (€/a)'**
  String get landRentPerA;

  /// No description provided for @landRentHint.
  ///
  /// In de, this message translates to:
  /// **'Entweder je Ar oder im Jahr; die Summe rechnet die Schlagkartei.'**
  String get landRentHint;

  /// No description provided for @landLeasedArea.
  ///
  /// In de, this message translates to:
  /// **'Gepachtete Teilfläche (m²)'**
  String get landLeasedArea;

  /// No description provided for @landLeasedAreaHint.
  ///
  /// In de, this message translates to:
  /// **'Leer lassen, wenn das ganze Flurstück gepachtet ist.'**
  String get landLeasedAreaHint;

  /// No description provided for @landRenews.
  ///
  /// In de, this message translates to:
  /// **'Verlängert sich um Jahre'**
  String get landRenews;

  /// No description provided for @landRenewsHint.
  ///
  /// In de, this message translates to:
  /// **'Stillschweigende Verlängerung, wenn niemand kündigt; leer = endet.'**
  String get landRenewsHint;

  /// No description provided for @landNoticeMonths.
  ///
  /// In de, this message translates to:
  /// **'Kündigungsfrist (Monate)'**
  String get landNoticeMonths;

  /// No description provided for @landStart.
  ///
  /// In de, this message translates to:
  /// **'Beginn'**
  String get landStart;

  /// No description provided for @landEnd.
  ///
  /// In de, this message translates to:
  /// **'Ende'**
  String get landEnd;

  /// No description provided for @landNote.
  ///
  /// In de, this message translates to:
  /// **'Notiz'**
  String get landNote;

  /// No description provided for @landFreeTextHint.
  ///
  /// In de, this message translates to:
  /// **'Freitext, z. B. was genau abgesprochen ist'**
  String get landFreeTextHint;

  /// No description provided for @landParcel.
  ///
  /// In de, this message translates to:
  /// **'Flurstück'**
  String get landParcel;

  /// No description provided for @landParcelShort.
  ///
  /// In de, this message translates to:
  /// **'Fl.'**
  String get landParcelShort;

  /// No description provided for @landParcelUnknown.
  ///
  /// In de, this message translates to:
  /// **'Flurstück nicht gefunden'**
  String get landParcelUnknown;

  /// No description provided for @landDistrict.
  ///
  /// In de, this message translates to:
  /// **'Gemarkung'**
  String get landDistrict;

  /// No description provided for @landFlur.
  ///
  /// In de, this message translates to:
  /// **'Flur'**
  String get landFlur;

  /// No description provided for @landArea.
  ///
  /// In de, this message translates to:
  /// **'Fläche'**
  String get landArea;

  /// No description provided for @landPlots.
  ///
  /// In de, this message translates to:
  /// **'Schläge'**
  String get landPlots;

  /// No description provided for @landLeases.
  ///
  /// In de, this message translates to:
  /// **'Pacht'**
  String get landLeases;

  /// No description provided for @landTerm.
  ///
  /// In de, this message translates to:
  /// **'Laufzeit'**
  String get landTerm;

  /// No description provided for @landPartContents.
  ///
  /// In de, this message translates to:
  /// **'Teilfläche und Notiz'**
  String get landPartContents;

  /// No description provided for @landSwapParcels.
  ///
  /// In de, this message translates to:
  /// **'Flurstücke'**
  String get landSwapParcels;

  /// No description provided for @landSwapWhom.
  ///
  /// In de, this message translates to:
  /// **'Mit wem und seit wann'**
  String get landSwapWhom;

  /// No description provided for @landSwapMore.
  ///
  /// In de, this message translates to:
  /// **'Teilflächen, Ausgleich, Notiz'**
  String get landSwapMore;

  /// No description provided for @landContact.
  ///
  /// In de, this message translates to:
  /// **'Kontakt'**
  String get landContact;

  /// No description provided for @landSwaps.
  ///
  /// In de, this message translates to:
  /// **'Pflugtausch'**
  String get landSwaps;

  /// No description provided for @landSwapsHint.
  ///
  /// In de, this message translates to:
  /// **'Gegeben → bewirtschaftet. Wird ein getauschtes Flurstück weitergetauscht, zeigt die Kette alle Schritte.'**
  String get landSwapsHint;

  /// No description provided for @landSwapFormHint.
  ///
  /// In de, this message translates to:
  /// **'Wir geben ein Flurstück ab und bewirtschaften dafür ein anderes. Eins von beiden genügt, wenn das andere nicht in der Schlagkartei steht.'**
  String get landSwapFormHint;

  /// No description provided for @landGiven.
  ///
  /// In de, this message translates to:
  /// **'Abgegeben (unser Flurstück)'**
  String get landGiven;

  /// No description provided for @landReceived.
  ///
  /// In de, this message translates to:
  /// **'Bewirtschaftet dafür'**
  String get landReceived;

  /// No description provided for @landGivenArea.
  ///
  /// In de, this message translates to:
  /// **'Abgegeben m²'**
  String get landGivenArea;

  /// No description provided for @landReceivedArea.
  ///
  /// In de, this message translates to:
  /// **'Bewirtschaftet m²'**
  String get landReceivedArea;

  /// No description provided for @landPartner.
  ///
  /// In de, this message translates to:
  /// **'Mit wem'**
  String get landPartner;

  /// No description provided for @landPartnerHint.
  ///
  /// In de, this message translates to:
  /// **'Name, auch mehrere'**
  String get landPartnerHint;

  /// No description provided for @landCompensation.
  ///
  /// In de, this message translates to:
  /// **'Ausgleich im Jahr (€)'**
  String get landCompensation;

  /// No description provided for @landWePay.
  ///
  /// In de, this message translates to:
  /// **'Wir zahlen'**
  String get landWePay;

  /// No description provided for @landPartnerPays.
  ///
  /// In de, this message translates to:
  /// **'Wir bekommen'**
  String get landPartnerPays;

  /// No description provided for @landLessor.
  ///
  /// In de, this message translates to:
  /// **'Verpächter'**
  String get landLessor;

  /// No description provided for @landLessors.
  ///
  /// In de, this message translates to:
  /// **'Verpächter'**
  String get landLessors;

  /// No description provided for @landNoLessor.
  ///
  /// In de, this message translates to:
  /// **'Ohne Verpächter'**
  String get landNoLessor;

  /// No description provided for @landNone.
  ///
  /// In de, this message translates to:
  /// **'Keins'**
  String get landNone;

  /// No description provided for @landName.
  ///
  /// In de, this message translates to:
  /// **'Name (Nachname Vorname)'**
  String get landName;

  /// No description provided for @landNameRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte einen Namen eingeben.'**
  String get landNameRequired;

  /// No description provided for @landAddress.
  ///
  /// In de, this message translates to:
  /// **'Anschrift'**
  String get landAddress;

  /// No description provided for @landPhone.
  ///
  /// In de, this message translates to:
  /// **'Telefon'**
  String get landPhone;

  /// No description provided for @landEmail.
  ///
  /// In de, this message translates to:
  /// **'E-Mail'**
  String get landEmail;

  /// No description provided for @landEdit.
  ///
  /// In de, this message translates to:
  /// **'Bearbeiten'**
  String get landEdit;

  /// No description provided for @landDelete.
  ///
  /// In de, this message translates to:
  /// **'Löschen'**
  String get landDelete;

  /// No description provided for @landDeleteParcel.
  ///
  /// In de, this message translates to:
  /// **'Flurstück entfernen'**
  String get landDeleteParcel;

  /// No description provided for @landDeleteLeaseAsk.
  ///
  /// In de, this message translates to:
  /// **'Diese Pacht löschen?'**
  String get landDeleteLeaseAsk;

  /// No description provided for @landDeleteSwapAsk.
  ///
  /// In de, this message translates to:
  /// **'Diesen Pflugtausch löschen?'**
  String get landDeleteSwapAsk;

  /// No description provided for @landTitleField.
  ///
  /// In de, this message translates to:
  /// **'Bezeichnung'**
  String get landTitleField;

  /// No description provided for @landTitleRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte eine Bezeichnung eingeben.'**
  String get landTitleRequired;

  /// No description provided for @landSignedOn.
  ///
  /// In de, this message translates to:
  /// **'Unterschrieben am'**
  String get landSignedOn;

  /// No description provided for @landAgreedOn.
  ///
  /// In de, this message translates to:
  /// **'Abgesprochen am'**
  String get landAgreedOn;

  /// No description provided for @landWhatAgreed.
  ///
  /// In de, this message translates to:
  /// **'Was abgesprochen ist'**
  String get landWhatAgreed;

  /// No description provided for @landSuperseded.
  ///
  /// In de, this message translates to:
  /// **'Abgelöst'**
  String get landSuperseded;

  /// No description provided for @landSupersededHint.
  ///
  /// In de, this message translates to:
  /// **'Durch eine neuere Vereinbarung ersetzt; bleibt zum Nachlesen.'**
  String get landSupersededHint;

  /// No description provided for @landFilesTitle.
  ///
  /// In de, this message translates to:
  /// **'Dateien'**
  String get landFilesTitle;

  /// No description provided for @landUploadFile.
  ///
  /// In de, this message translates to:
  /// **'Datei hochladen'**
  String get landUploadFile;

  /// No description provided for @landTakePhoto.
  ///
  /// In de, this message translates to:
  /// **'Foto aufnehmen'**
  String get landTakePhoto;

  /// No description provided for @landUploadHint.
  ///
  /// In de, this message translates to:
  /// **'PDF, JPEG, PNG oder HEIC, bis 40 MB.'**
  String get landUploadHint;

  /// No description provided for @landUploaded.
  ///
  /// In de, this message translates to:
  /// **'Hochgeladen'**
  String get landUploaded;

  /// No description provided for @landPickParcels.
  ///
  /// In de, this message translates to:
  /// **'Bitte erst Flurstücke suchen.'**
  String get landPickParcels;

  /// No description provided for @landPickParcel.
  ///
  /// In de, this message translates to:
  /// **'Bitte ein Flurstück wählen.'**
  String get landPickParcel;

  /// No description provided for @landFilterAll.
  ///
  /// In de, this message translates to:
  /// **'Alle'**
  String get landFilterAll;

  /// No description provided for @landFilterNoContract.
  ///
  /// In de, this message translates to:
  /// **'Ohne Vertrag'**
  String get landFilterNoContract;

  /// No description provided for @landFilterSwaps.
  ///
  /// In de, this message translates to:
  /// **'Pflugtausch'**
  String get landFilterSwaps;

  /// No description provided for @landOpenEnded.
  ///
  /// In de, this message translates to:
  /// **'unbefristet'**
  String get landOpenEnded;

  /// No description provided for @landEnded.
  ///
  /// In de, this message translates to:
  /// **'beendet'**
  String get landEnded;

  /// No description provided for @landPaydayDay.
  ///
  /// In de, this message translates to:
  /// **'Stichtag'**
  String get landPaydayDay;

  /// No description provided for @landPaydayHint.
  ///
  /// In de, this message translates to:
  /// **'Was jeder Verpächter an diesem Tag bekommen würde, aus den laufenden Pachten. Zahlungen werden nicht gebucht.'**
  String get landPaydayHint;

  /// No description provided for @landPaydayWho.
  ///
  /// In de, this message translates to:
  /// **'Wer bekommt wie viel'**
  String get landPaydayWho;

  /// No description provided for @landPaydayTotal.
  ///
  /// In de, this message translates to:
  /// **'Zusammen'**
  String get landPaydayTotal;

  /// No description provided for @landErrorParcelInUse.
  ///
  /// In de, this message translates to:
  /// **'An dem Flurstück hängen noch Pacht oder Pflugtausch.'**
  String get landErrorParcelInUse;

  /// No description provided for @landErrorLessorInUse.
  ///
  /// In de, this message translates to:
  /// **'Der Verpächter hat noch Pachten.'**
  String get landErrorLessorInUse;

  /// No description provided for @landErrorParcelExists.
  ///
  /// In de, this message translates to:
  /// **'Das Flurstück ist schon eingetragen.'**
  String get landErrorParcelExists;

  /// No description provided for @landErrorParcelNotFound.
  ///
  /// In de, this message translates to:
  /// **'Flurstück nicht im Kataster gefunden.'**
  String get landErrorParcelNotFound;

  /// No description provided for @landErrorFileType.
  ///
  /// In de, this message translates to:
  /// **'Nur PDF, JPEG, PNG oder HEIC.'**
  String get landErrorFileType;

  /// No description provided for @landErrorFileTooLarge.
  ///
  /// In de, this message translates to:
  /// **'Die Datei ist größer als 40 MB.'**
  String get landErrorFileTooLarge;

  /// No description provided for @landErrorModuleOff.
  ///
  /// In de, this message translates to:
  /// **'Pacht ist ausgeschaltet (Einstellungen → Module).'**
  String get landErrorModuleOff;

  /// No description provided for @landDeleteAsk.
  ///
  /// In de, this message translates to:
  /// **'„{name}“ löschen?'**
  String landDeleteAsk(String name);

  /// No description provided for @landDeleteParcelAsk.
  ///
  /// In de, this message translates to:
  /// **'Flurstück {name} entfernen? Es verschwindet nur aus der Pacht-Übersicht.'**
  String landDeleteParcelAsk(String name);

  /// No description provided for @landUntil.
  ///
  /// In de, this message translates to:
  /// **'bis {date}'**
  String landUntil(String date);

  /// No description provided for @landSince.
  ///
  /// In de, this message translates to:
  /// **'seit {date}'**
  String landSince(String date);

  /// No description provided for @landWith.
  ///
  /// In de, this message translates to:
  /// **'mit {name}'**
  String landWith(String name);

  /// No description provided for @landNoticeBy.
  ///
  /// In de, this message translates to:
  /// **'kündigen bis {date}'**
  String landNoticeBy(String date);

  /// No description provided for @landPartArea.
  ///
  /// In de, this message translates to:
  /// **'Teilfläche {area}'**
  String landPartArea(String area);

  /// No description provided for @landPerYear.
  ///
  /// In de, this message translates to:
  /// **'{amount}/Jahr'**
  String landPerYear(String amount);

  /// No description provided for @landCompensationOut.
  ///
  /// In de, this message translates to:
  /// **'wir zahlen {amount}/Jahr'**
  String landCompensationOut(String amount);

  /// No description provided for @landCompensationIn.
  ///
  /// In de, this message translates to:
  /// **'wir bekommen {amount}/Jahr'**
  String landCompensationIn(String amount);

  /// No description provided for @landChain.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Schritt} other{Kette mit {count} Schritten}}'**
  String landChain(int count);

  /// No description provided for @landFiles.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{keine Datei} =1{1 Datei} other{{count} Dateien}}'**
  String landFiles(int count);

  /// No description provided for @landLessorLeases.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{keine Pacht} =1{1 Pacht} other{{count} Pachten}}'**
  String landLessorLeases(int count);

  /// No description provided for @landParcelsAdded.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Flurstück hinzugefügt} other{{count} Flurstücke hinzugefügt}}'**
  String landParcelsAdded(int count);

  /// No description provided for @landWithoutRent.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 ohne Pachtzins} other{{count} ohne Pachtzins}}'**
  String landWithoutRent(int count);

  /// No description provided for @landRenewsYears.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{verlängert sich um 1 Jahr} other{verlängert sich um {count} Jahre}}'**
  String landRenewsYears(int count);

  /// No description provided for @guidanceTitle.
  ///
  /// In de, this message translates to:
  /// **'Fläche für Lenksysteme exportieren'**
  String get guidanceTitle;

  /// No description provided for @guidanceHint.
  ///
  /// In de, this message translates to:
  /// **'Flurstücksgrenzen als Datei für das RTK-Lenksystem auf dem Traktor'**
  String get guidanceHint;

  /// No description provided for @guidanceFormat.
  ///
  /// In de, this message translates to:
  /// **'Dateiformat'**
  String get guidanceFormat;

  /// No description provided for @guidanceFormatFendt.
  ///
  /// In de, this message translates to:
  /// **'FendtONE – Feld je Schlag (USB-Stick am Terminal)'**
  String get guidanceFormatFendt;

  /// No description provided for @guidanceFormatIsoxml.
  ///
  /// In de, this message translates to:
  /// **'ISO-XML – Claas, Müller, Topcon, andere ISOBUS-Terminals'**
  String get guidanceFormatIsoxml;

  /// No description provided for @guidanceFormatShapefile.
  ///
  /// In de, this message translates to:
  /// **'Shapefile – John Deere Operations Center, allgemein'**
  String get guidanceFormatShapefile;

  /// No description provided for @guidanceFormatTrimble.
  ///
  /// In de, this message translates to:
  /// **'Shapefile für Trimble (Ordner AgGPS)'**
  String get guidanceFormatTrimble;

  /// No description provided for @guidanceFormatCnh.
  ///
  /// In de, this message translates to:
  /// **'Shapefile für Case IH / New Holland (Ordner Shapefile)'**
  String get guidanceFormatCnh;

  /// No description provided for @guidanceFormatKml.
  ///
  /// In de, this message translates to:
  /// **'KML – Google Earth, Raven, Apps'**
  String get guidanceFormatKml;

  /// No description provided for @guidanceTapHint.
  ///
  /// In de, this message translates to:
  /// **'Schläge auf der Karte antippen, die exportiert werden sollen. Exportiert werden die amtlichen Flurstücksgrenzen, nicht die gezeichneten Schlaggrenzen.'**
  String get guidanceTapHint;

  /// No description provided for @guidanceUsbHint.
  ///
  /// In de, this message translates to:
  /// **'Den Inhalt der ZIP-Datei direkt auf einen leeren USB-Stick entpacken. FendtONE: auf dem Stick liegt dann je Schlag eine Datei Field_….zip – diese nicht weiter entpacken, sondern am Terminal als Feld importieren. John Deere: die ZIP im Operations Center unter Grenzen hochladen.'**
  String get guidanceUsbHint;

  /// No description provided for @guidanceSelectAll.
  ///
  /// In de, this message translates to:
  /// **'Alle auswählen'**
  String get guidanceSelectAll;

  /// No description provided for @guidanceSelectNone.
  ///
  /// In de, this message translates to:
  /// **'Auswahl aufheben'**
  String get guidanceSelectNone;

  /// No description provided for @guidanceExport.
  ///
  /// In de, this message translates to:
  /// **'Exportieren'**
  String get guidanceExport;

  /// No description provided for @guidanceNothingChosen.
  ///
  /// In de, this message translates to:
  /// **'Noch kein Schlag ausgewählt'**
  String get guidanceNothingChosen;

  /// No description provided for @guidanceNoParcels.
  ///
  /// In de, this message translates to:
  /// **'{name}: Kein Flurstück hinterlegt. Ohne Flurstück kann die Grenze nicht exportiert werden.'**
  String guidanceNoParcels(String name);

  /// No description provided for @guidanceNotInCadastre.
  ///
  /// In de, this message translates to:
  /// **'{name}: Ein Flurstück fehlt im Kataster. Ohne amtliche Grenze kann der Schlag nicht exportiert werden.'**
  String guidanceNotInCadastre(String name);

  /// No description provided for @guidancePartial.
  ///
  /// In de, this message translates to:
  /// **'{name} hat nur einen Teil von Flurstück {parcels}. Exportiert wird das ganze Flurstück.'**
  String guidancePartial(String name, String parcels);

  /// No description provided for @guidancePartOnly.
  ///
  /// In de, this message translates to:
  /// **'Nur den Teil des Schlags exportieren'**
  String get guidancePartOnly;

  /// No description provided for @guidanceBlocked.
  ///
  /// In de, this message translates to:
  /// **'Ohne Flurstück, nicht exportiert: {names}'**
  String guidanceBlocked(String names);

  /// No description provided for @fertTitle.
  ///
  /// In de, this message translates to:
  /// **'Düngung'**
  String get fertTitle;

  /// No description provided for @fertModule.
  ///
  /// In de, this message translates to:
  /// **'Düngung'**
  String get fertModule;

  /// No description provided for @fertModuleHint.
  ///
  /// In de, this message translates to:
  /// **'Düngebedarf, Aufzeichnung, Auswertung und Export nach DüV, mit roten und gelben Gebieten'**
  String get fertModuleHint;

  /// No description provided for @fertSeasonShort.
  ///
  /// In de, this message translates to:
  /// **'Erntejahr {year}'**
  String fertSeasonShort(int year);

  /// No description provided for @fertSeasonLabel.
  ///
  /// In de, this message translates to:
  /// **'Erntejahr'**
  String get fertSeasonLabel;

  /// No description provided for @fertRecords.
  ///
  /// In de, this message translates to:
  /// **'Aufzeichnung'**
  String get fertRecords;

  /// No description provided for @fertNeeds.
  ///
  /// In de, this message translates to:
  /// **'Bedarf'**
  String get fertNeeds;

  /// No description provided for @fertEvaluation.
  ///
  /// In de, this message translates to:
  /// **'Auswertung'**
  String get fertEvaluation;

  /// No description provided for @fertFertilisers.
  ///
  /// In de, this message translates to:
  /// **'Dünger'**
  String get fertFertilisers;

  /// No description provided for @fertZones.
  ///
  /// In de, this message translates to:
  /// **'Rote und gelbe Gebiete'**
  String get fertZones;

  /// No description provided for @fertRules.
  ///
  /// In de, this message translates to:
  /// **'Regeln und Fristen'**
  String get fertRules;

  /// No description provided for @fertExportPdf.
  ///
  /// In de, this message translates to:
  /// **'Export als PDF'**
  String get fertExportPdf;

  /// No description provided for @fertExportXlsx.
  ///
  /// In de, this message translates to:
  /// **'Export als Excel'**
  String get fertExportXlsx;

  /// No description provided for @fertRecordAdd.
  ///
  /// In de, this message translates to:
  /// **'Düngung aufzeichnen'**
  String get fertRecordAdd;

  /// No description provided for @fertRecordEdit.
  ///
  /// In de, this message translates to:
  /// **'Aufzeichnung ändern'**
  String get fertRecordEdit;

  /// No description provided for @fertRecordEditHint.
  ///
  /// In de, this message translates to:
  /// **'Die alte Aufzeichnung bleibt als Storno erhalten.'**
  String get fertRecordEditHint;

  /// No description provided for @fertRecordGone.
  ///
  /// In de, this message translates to:
  /// **'Diese Aufzeichnung wurde schon geändert oder gelöscht.'**
  String get fertRecordGone;

  /// No description provided for @fertRecordDelete.
  ///
  /// In de, this message translates to:
  /// **'Aufzeichnung löschen'**
  String get fertRecordDelete;

  /// No description provided for @fertRecordDeleteHint.
  ///
  /// In de, this message translates to:
  /// **'Die Aufzeichnung wird storniert und zählt nicht mehr.'**
  String get fertRecordDeleteHint;

  /// No description provided for @fertRecordsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Düngung in diesem Erntejahr aufgezeichnet.'**
  String get fertRecordsEmpty;

  /// No description provided for @fertRecordsHeader.
  ///
  /// In de, this message translates to:
  /// **'{count} Aufzeichnungen · {total}'**
  String fertRecordsHeader(int count, String total);

  /// No description provided for @fertRejected.
  ///
  /// In de, this message translates to:
  /// **'Vom Server abgelehnt: {reason}'**
  String fertRejected(String reason);

  /// No description provided for @fertDate.
  ///
  /// In de, this message translates to:
  /// **'Datum'**
  String get fertDate;

  /// No description provided for @fertFertiliser.
  ///
  /// In de, this message translates to:
  /// **'Dünger'**
  String get fertFertiliser;

  /// No description provided for @fertWhat.
  ///
  /// In de, this message translates to:
  /// **'Dünger und Menge'**
  String get fertWhat;

  /// No description provided for @fertFertiliserRequired.
  ///
  /// In de, this message translates to:
  /// **'Dünger wählen'**
  String get fertFertiliserRequired;

  /// No description provided for @fertNoFertilisers.
  ///
  /// In de, this message translates to:
  /// **'Die Betriebsleitung legt Dünger unter Düngung → Dünger an.'**
  String get fertNoFertilisers;

  /// No description provided for @fertAmountPerHa.
  ///
  /// In de, this message translates to:
  /// **'Menge je ha'**
  String get fertAmountPerHa;

  /// No description provided for @fertAmountRequired.
  ///
  /// In de, this message translates to:
  /// **'Menge in kg/ha eingeben'**
  String get fertAmountRequired;

  /// No description provided for @fertAmountTotal.
  ///
  /// In de, this message translates to:
  /// **'Menge gesamt'**
  String get fertAmountTotal;

  /// No description provided for @fertAreaHa.
  ///
  /// In de, this message translates to:
  /// **'Fläche'**
  String get fertAreaHa;

  /// No description provided for @fertAreaInvalid.
  ///
  /// In de, this message translates to:
  /// **'Fläche größer als 0 eingeben oder leer lassen für den ganzen Schlag'**
  String get fertAreaInvalid;

  /// No description provided for @fertApplicator.
  ///
  /// In de, this message translates to:
  /// **'Ausgebracht von'**
  String get fertApplicator;

  /// No description provided for @fertNeedAdd.
  ///
  /// In de, this message translates to:
  /// **'Bedarf ermitteln'**
  String get fertNeedAdd;

  /// No description provided for @fertNeedInputs.
  ///
  /// In de, this message translates to:
  /// **'Angaben zur Berechnung'**
  String get fertNeedInputs;

  /// No description provided for @fertNeedResult.
  ///
  /// In de, this message translates to:
  /// **'Ergebnis'**
  String get fertNeedResult;

  /// No description provided for @fertNeedDelete.
  ///
  /// In de, this message translates to:
  /// **'Bedarfsermittlung löschen'**
  String get fertNeedDelete;

  /// No description provided for @fertNeedDeleteHint.
  ///
  /// In de, this message translates to:
  /// **'„{name}“ wird gelöscht.'**
  String fertNeedDeleteHint(String name);

  /// No description provided for @fertNeedsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Für dieses Erntejahr ist noch kein Düngebedarf ermittelt.'**
  String get fertNeedsEmpty;

  /// No description provided for @fertNeedsCopy.
  ///
  /// In de, this message translates to:
  /// **'Aus Erntejahr {year} übernehmen'**
  String fertNeedsCopy(int year);

  /// No description provided for @fertSkippedTitle.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Einheit neu eintragen} other{{count} Einheiten neu eintragen}}'**
  String fertSkippedTitle(int count);

  /// No description provided for @fertSkippedHint.
  ///
  /// In de, this message translates to:
  /// **'Diese Einheiten wurden nicht übernommen, weil die Kulturen für das neue Jahr nicht eindeutig sind:'**
  String get fertSkippedHint;

  /// No description provided for @fertSkippedMissing.
  ///
  /// In de, this message translates to:
  /// **'{field}: nicht bei allen Schlägen eingetragen'**
  String fertSkippedMissing(String field);

  /// No description provided for @fertSkippedDifferent.
  ///
  /// In de, this message translates to:
  /// **'{field}: die Schläge unterscheiden sich'**
  String fertSkippedDifferent(String field);

  /// No description provided for @fertSkippedChoose.
  ///
  /// In de, this message translates to:
  /// **'{field}: bitte genauer auswählen'**
  String fertSkippedChoose(String field);

  /// No description provided for @fertSkippedKind.
  ///
  /// In de, this message translates to:
  /// **'Die Schläge gehören jetzt in eine andere Ermittlung'**
  String get fertSkippedKind;

  /// No description provided for @fertSkippedYearly.
  ///
  /// In de, this message translates to:
  /// **'Zweit- und Zwischenfrüchte werden jedes Jahr neu eingetragen'**
  String get fertSkippedYearly;

  /// No description provided for @fertNeedsHeader.
  ///
  /// In de, this message translates to:
  /// **'{count} Einheiten · {area}'**
  String fertNeedsHeader(int count, String area);

  /// No description provided for @fertNeedsHint.
  ///
  /// In de, this message translates to:
  /// **'Mehrere Schläge mit gleicher Kultur und Bewirtschaftung dürfen eine Bewirtschaftungseinheit bilden. Aufgezeichnet wird je Schlag.'**
  String get fertNeedsHint;

  /// No description provided for @fertDeterminedOn.
  ///
  /// In de, this message translates to:
  /// **'Ermittelt am {date}'**
  String fertDeterminedOn(String date);

  /// No description provided for @fertDeterminedLabel.
  ///
  /// In de, this message translates to:
  /// **'Ermittelt am (optional)'**
  String get fertDeterminedLabel;

  /// No description provided for @fertUnitName.
  ///
  /// In de, this message translates to:
  /// **'Bewirtschaftungseinheit / Schlag'**
  String get fertUnitName;

  /// No description provided for @fertKind.
  ///
  /// In de, this message translates to:
  /// **'Nutzung'**
  String get fertKind;

  /// No description provided for @fertKindVineyard.
  ///
  /// In de, this message translates to:
  /// **'Weinbau'**
  String get fertKindVineyard;

  /// No description provided for @fertKindArable.
  ///
  /// In de, this message translates to:
  /// **'Ackerbau'**
  String get fertKindArable;

  /// No description provided for @fertKindGrassland.
  ///
  /// In de, this message translates to:
  /// **'Grünland'**
  String get fertKindGrassland;

  /// No description provided for @fertKindFieldForage.
  ///
  /// In de, this message translates to:
  /// **'Feldfutter'**
  String get fertKindFieldForage;

  /// No description provided for @fertKindCatchCrop.
  ///
  /// In de, this message translates to:
  /// **'Zweit- und Zwischenfrucht'**
  String get fertKindCatchCrop;

  /// No description provided for @fertFieldYieldClass.
  ///
  /// In de, this message translates to:
  /// **'Traubenertrag'**
  String get fertFieldYieldClass;

  /// No description provided for @fertFieldSoil.
  ///
  /// In de, this message translates to:
  /// **'Bodenart und Humusgehalt'**
  String get fertFieldSoil;

  /// No description provided for @fertFieldGrowth.
  ///
  /// In de, this message translates to:
  /// **'Rebenwachstum'**
  String get fertFieldGrowth;

  /// No description provided for @fertFieldSoilCare.
  ///
  /// In de, this message translates to:
  /// **'Bodenpflege'**
  String get fertFieldSoilCare;

  /// No description provided for @fertFieldAlleys.
  ///
  /// In de, this message translates to:
  /// **'Gassen'**
  String get fertFieldAlleys;

  /// No description provided for @fertFieldOrganicPrev.
  ///
  /// In de, this message translates to:
  /// **'N aus organischer Düngung des Vorjahres'**
  String get fertFieldOrganicPrev;

  /// No description provided for @fertFieldP2o5Removal.
  ///
  /// In de, this message translates to:
  /// **'P2O5-Abfuhr'**
  String get fertFieldP2o5Removal;

  /// No description provided for @fertFieldCrop.
  ///
  /// In de, this message translates to:
  /// **'Kultur'**
  String get fertFieldCrop;

  /// No description provided for @fertFieldTargetYield.
  ///
  /// In de, this message translates to:
  /// **'Ertragsziel (leer: Basisertrag)'**
  String get fertFieldTargetYield;

  /// No description provided for @fertFieldPreviousCrop.
  ///
  /// In de, this message translates to:
  /// **'Vorfrucht'**
  String get fertFieldPreviousCrop;

  /// No description provided for @fertFieldCatchCrop.
  ///
  /// In de, this message translates to:
  /// **'Zwischenfrucht'**
  String get fertFieldCatchCrop;

  /// No description provided for @fertFieldNmin.
  ///
  /// In de, this message translates to:
  /// **'Nmin'**
  String get fertFieldNmin;

  /// No description provided for @fertFieldHumus.
  ///
  /// In de, this message translates to:
  /// **'Humusgehalt'**
  String get fertFieldHumus;

  /// No description provided for @fertFieldPasture24.
  ///
  /// In de, this message translates to:
  /// **'Anteil 24-Stunden-Weide'**
  String get fertFieldPasture24;

  /// No description provided for @fertFieldPasture12.
  ///
  /// In de, this message translates to:
  /// **'Anteil 12-Stunden-Weide'**
  String get fertFieldPasture12;

  /// No description provided for @fertFieldYieldDm.
  ///
  /// In de, this message translates to:
  /// **'Ertrag (Trockenmasse)'**
  String get fertFieldYieldDm;

  /// No description provided for @fertFieldProtein.
  ///
  /// In de, this message translates to:
  /// **'Rohprotein in der Trockenmasse'**
  String get fertFieldProtein;

  /// No description provided for @fertFieldLegumes.
  ///
  /// In de, this message translates to:
  /// **'Leguminosen'**
  String get fertFieldLegumes;

  /// No description provided for @fertFieldSoilSupply.
  ///
  /// In de, this message translates to:
  /// **'Nachlieferung aus dem Boden'**
  String get fertFieldSoilSupply;

  /// No description provided for @fertFieldPureStand.
  ///
  /// In de, this message translates to:
  /// **'Leguminosen-Reinbestand'**
  String get fertFieldPureStand;

  /// No description provided for @fertStepBase.
  ///
  /// In de, this message translates to:
  /// **'N-Bedarfswert'**
  String get fertStepBase;

  /// No description provided for @fertStepYield.
  ///
  /// In de, this message translates to:
  /// **'Ertrag'**
  String get fertStepYield;

  /// No description provided for @fertStepCap.
  ///
  /// In de, this message translates to:
  /// **'Begrenzung'**
  String get fertStepCap;

  /// No description provided for @fertNLimit.
  ///
  /// In de, this message translates to:
  /// **'N-Obergrenze'**
  String get fertNLimit;

  /// No description provided for @fertP2o5Removal.
  ///
  /// In de, this message translates to:
  /// **'P2O5-Abfuhr'**
  String get fertP2o5Removal;

  /// No description provided for @fertNminDepth.
  ///
  /// In de, this message translates to:
  /// **'Nmin bis {depth} cm Tiefe'**
  String fertNminDepth(int depth);

  /// No description provided for @fertForArea.
  ///
  /// In de, this message translates to:
  /// **'Auf der Fläche höchstens {amount} N'**
  String fertForArea(String amount);

  /// No description provided for @fertOverrides.
  ///
  /// In de, this message translates to:
  /// **'Von Hand festlegen'**
  String get fertOverrides;

  /// No description provided for @fertOverridesHint.
  ///
  /// In de, this message translates to:
  /// **'Leer lassen, um den berechneten Wert zu nehmen.'**
  String get fertOverridesHint;

  /// No description provided for @fertPlotsInOtherUnit.
  ///
  /// In de, this message translates to:
  /// **'Schon in einer anderen Einheit: {plots}'**
  String fertPlotsInOtherUnit(String plots);

  /// No description provided for @fertRequired.
  ///
  /// In de, this message translates to:
  /// **'Pflichtfeld'**
  String get fertRequired;

  /// No description provided for @fertSuggestValue.
  ///
  /// In de, this message translates to:
  /// **'Vom Schlag übernommen: {found}'**
  String fertSuggestValue(String found);

  /// No description provided for @fertSuggestKind.
  ///
  /// In de, this message translates to:
  /// **'Nach den gewählten Schlägen vorgeschlagen'**
  String get fertSuggestKind;

  /// No description provided for @fertSuggestChoose.
  ///
  /// In de, this message translates to:
  /// **'Am Schlag steht „{found}“. Bitte hier genauer auswählen.'**
  String fertSuggestChoose(String found);

  /// No description provided for @fertSuggestDifferent.
  ///
  /// In de, this message translates to:
  /// **'Die Schläge unterscheiden sich: {found}. Bitte auswählen oder getrennt ermitteln.'**
  String fertSuggestDifferent(String found);

  /// No description provided for @fertSuggestIncomplete.
  ///
  /// In de, this message translates to:
  /// **'Nicht bei allen Schlägen eingetragen (sonst: {found}). Bitte auswählen.'**
  String fertSuggestIncomplete(String found);

  /// No description provided for @fertSuggestMissing.
  ///
  /// In de, this message translates to:
  /// **'Am Schlag nicht eingetragen'**
  String get fertSuggestMissing;

  /// No description provided for @fertSuggestMixed.
  ///
  /// In de, this message translates to:
  /// **'Die gewählten Schläge gehören nicht in dieselbe Ermittlung, deshalb wird nichts vorgeschlagen.'**
  String get fertSuggestMixed;

  /// No description provided for @fertChooseFirst.
  ///
  /// In de, this message translates to:
  /// **'Zuerst die markierten Angaben auswählen.'**
  String get fertChooseFirst;

  /// No description provided for @fertNumber.
  ///
  /// In de, this message translates to:
  /// **'Keine gültige Zahl'**
  String get fertNumber;

  /// No description provided for @fertNLine.
  ///
  /// In de, this message translates to:
  /// **'N verfügbar: {before} + {planned} von {limit}'**
  String fertNLine(String before, String planned, String limit);

  /// No description provided for @fertRemaining.
  ///
  /// In de, this message translates to:
  /// **'Danach noch {amount}'**
  String fertRemaining(String amount);

  /// No description provided for @fertPlotRecorded.
  ///
  /// In de, this message translates to:
  /// **'Schon aufgezeichnet'**
  String get fertPlotRecorded;

  /// No description provided for @fertNoContent.
  ///
  /// In de, this message translates to:
  /// **'Nährstoffgehalt fehlt – bitte unter Dünger eintragen'**
  String get fertNoContent;

  /// No description provided for @fertWarnings.
  ///
  /// In de, this message translates to:
  /// **'Hinweise'**
  String get fertWarnings;

  /// No description provided for @fertFarm.
  ///
  /// In de, this message translates to:
  /// **'Betrieb'**
  String get fertFarm;

  /// No description provided for @fertAreaWithNeed.
  ///
  /// In de, this message translates to:
  /// **'Fläche mit Bedarfsermittlung'**
  String get fertAreaWithNeed;

  /// No description provided for @fertOrganicAverage.
  ///
  /// In de, this message translates to:
  /// **'N aus organischen Düngern im Schnitt'**
  String get fertOrganicAverage;

  /// No description provided for @fertAtMost.
  ///
  /// In de, this message translates to:
  /// **'höchstens {value}'**
  String fertAtMost(String value);

  /// No description provided for @fertSummaryDeadline.
  ///
  /// In de, this message translates to:
  /// **'Jahressumme aufzeichnen bis'**
  String get fertSummaryDeadline;

  /// No description provided for @fertRedAreas.
  ///
  /// In de, this message translates to:
  /// **'Rote Gebiete (Nitrat)'**
  String get fertRedAreas;

  /// No description provided for @fertArea.
  ///
  /// In de, this message translates to:
  /// **'Fläche'**
  String get fertArea;

  /// No description provided for @fertLimitSum.
  ///
  /// In de, this message translates to:
  /// **'Summe der N-Obergrenzen'**
  String get fertLimitSum;

  /// No description provided for @fertAllowed.
  ///
  /// In de, this message translates to:
  /// **'Erlaubt (minus {pct} %)'**
  String fertAllowed(String pct);

  /// No description provided for @fertAppliedAvailable.
  ///
  /// In de, this message translates to:
  /// **'Gedüngt (verfügbarer N)'**
  String get fertAppliedAvailable;

  /// No description provided for @fertAlternative.
  ///
  /// In de, this message translates to:
  /// **'Oder im Schnitt höchstens {mineral} Mineral-N / {total} Gesamt-N je ha'**
  String fertAlternative(String mineral, String total);

  /// No description provided for @fertResult.
  ///
  /// In de, this message translates to:
  /// **'Ergebnis'**
  String get fertResult;

  /// No description provided for @fertResultOk.
  ///
  /// In de, this message translates to:
  /// **'eingehalten'**
  String get fertResultOk;

  /// No description provided for @fertResultExceeded.
  ///
  /// In de, this message translates to:
  /// **'nicht eingehalten'**
  String get fertResultExceeded;

  /// No description provided for @fertUnits.
  ///
  /// In de, this message translates to:
  /// **'Bewirtschaftungseinheiten'**
  String get fertUnits;

  /// No description provided for @fertNAvailable.
  ///
  /// In de, this message translates to:
  /// **'N verfügbar'**
  String get fertNAvailable;

  /// No description provided for @fertP2o5.
  ///
  /// In de, this message translates to:
  /// **'P2O5'**
  String get fertP2o5;

  /// No description provided for @fertK2o.
  ///
  /// In de, this message translates to:
  /// **'K2O'**
  String get fertK2o;

  /// No description provided for @fertN.
  ///
  /// In de, this message translates to:
  /// **'N gesamt'**
  String get fertN;

  /// No description provided for @fertEffect.
  ///
  /// In de, this message translates to:
  /// **'N-Wirksamkeit'**
  String get fertEffect;

  /// No description provided for @fertName.
  ///
  /// In de, this message translates to:
  /// **'Name'**
  String get fertName;

  /// No description provided for @fertContent.
  ///
  /// In de, this message translates to:
  /// **'Gehalte'**
  String get fertContent;

  /// No description provided for @fertFertiliserAdd.
  ///
  /// In de, this message translates to:
  /// **'Eigenen Dünger anlegen'**
  String get fertFertiliserAdd;

  /// No description provided for @fertFertilisersEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Dünger. Eigene anlegen oder aus der RLP-Liste übernehmen.'**
  String get fertFertilisersEmpty;

  /// No description provided for @fertFromCatalog.
  ///
  /// In de, this message translates to:
  /// **'Aus RLP-Liste übernehmen'**
  String get fertFromCatalog;

  /// No description provided for @fertAddCount.
  ///
  /// In de, this message translates to:
  /// **'{count} übernehmen'**
  String fertAddCount(int count);

  /// No description provided for @fertContentLine.
  ///
  /// In de, this message translates to:
  /// **'N {n} % · Wirkung {effect} % · P2O5 {p} % · K2O {k} %'**
  String fertContentLine(String n, String effect, String p, String k);

  /// No description provided for @fertContentHint.
  ///
  /// In de, this message translates to:
  /// **'Gehalte in kg je dt (= %). Wirksamkeit 100 % = mineralisch, weniger = organisch.'**
  String get fertContentHint;

  /// No description provided for @fertSolid.
  ///
  /// In de, this message translates to:
  /// **'Festmist oder Kompost'**
  String get fertSolid;

  /// No description provided for @fertSolidHint.
  ///
  /// In de, this message translates to:
  /// **'Hat eine eigene, kürzere Sperrfrist.'**
  String get fertSolidHint;

  /// No description provided for @fertActive.
  ///
  /// In de, this message translates to:
  /// **'Aktiv'**
  String get fertActive;

  /// No description provided for @fertApplyToSeason.
  ///
  /// In de, this message translates to:
  /// **'Aufzeichnungen im Erntejahr {year} anpassen'**
  String fertApplyToSeason(int year);

  /// No description provided for @fertApplyToSeasonHint.
  ///
  /// In de, this message translates to:
  /// **'Jede betroffene Aufzeichnung wird storniert und mit dem neuen Gehalt neu angelegt.'**
  String get fertApplyToSeasonHint;

  /// No description provided for @fertCorrected.
  ///
  /// In de, this message translates to:
  /// **'{count} Aufzeichnungen angepasst'**
  String fertCorrected(int count);

  /// No description provided for @fertRed.
  ///
  /// In de, this message translates to:
  /// **'Rot'**
  String get fertRed;

  /// No description provided for @fertYellow.
  ///
  /// In de, this message translates to:
  /// **'Gelb'**
  String get fertYellow;

  /// No description provided for @fertByHand.
  ///
  /// In de, this message translates to:
  /// **'von Hand'**
  String get fertByHand;

  /// No description provided for @fertZonesRefresh.
  ///
  /// In de, this message translates to:
  /// **'Mit Landeskarte abgleichen'**
  String get fertZonesRefresh;

  /// No description provided for @fertZonesNever.
  ///
  /// In de, this message translates to:
  /// **'Noch nicht abgeglichen'**
  String get fertZonesNever;

  /// No description provided for @fertZonesChecked.
  ///
  /// In de, this message translates to:
  /// **'Abgeglichen am {date}'**
  String fertZonesChecked(String date);

  /// No description provided for @fertZonesHint.
  ///
  /// In de, this message translates to:
  /// **'Ab der Hälfte der Fläche gilt ein Schlag als im Gebiet. Antippen, um es von Hand festzulegen.'**
  String get fertZonesHint;

  /// No description provided for @fertZoneAuto.
  ///
  /// In de, this message translates to:
  /// **'Nach Landeskarte'**
  String get fertZoneAuto;

  /// No description provided for @fertZoneInside.
  ///
  /// In de, this message translates to:
  /// **'Im Gebiet'**
  String get fertZoneInside;

  /// No description provided for @fertZoneOutside.
  ///
  /// In de, this message translates to:
  /// **'Nicht im Gebiet'**
  String get fertZoneOutside;

  /// No description provided for @fertRulesHint.
  ///
  /// In de, this message translates to:
  /// **'Vorgaben nach DüV und Landesdüngeverordnung RLP. Jeder Wert lässt sich je Erntejahr ändern; die Auswertung rechnet immer mit den aktuellen Werten, auch rückwirkend.'**
  String get fertRulesHint;

  /// No description provided for @fertRulesReset.
  ///
  /// In de, this message translates to:
  /// **'Auf Vorgaben zurücksetzen'**
  String get fertRulesReset;

  /// No description provided for @fertRuleDefault.
  ///
  /// In de, this message translates to:
  /// **'Vorgabe: {value}'**
  String fertRuleDefault(String value);

  /// No description provided for @fertRuleChanged.
  ///
  /// In de, this message translates to:
  /// **'Geändert, Vorgabe: {value}'**
  String fertRuleChanged(String value);

  /// No description provided for @fertRuleVineCap.
  ///
  /// In de, this message translates to:
  /// **'Höchste N-Obergrenze im Weinbau'**
  String get fertRuleVineCap;

  /// No description provided for @fertRuleRedReduction.
  ///
  /// In de, this message translates to:
  /// **'Rote Gebiete: Abschlag'**
  String get fertRuleRedReduction;

  /// No description provided for @fertRuleRedMineral.
  ///
  /// In de, this message translates to:
  /// **'Rote Gebiete: oder Mineral-N im Schnitt höchstens'**
  String get fertRuleRedMineral;

  /// No description provided for @fertRuleRedTotal.
  ///
  /// In de, this message translates to:
  /// **'Rote Gebiete: und Gesamt-N im Schnitt höchstens'**
  String get fertRuleRedTotal;

  /// No description provided for @fertRuleOrganic.
  ///
  /// In de, this message translates to:
  /// **'N aus organischen Düngern höchstens'**
  String get fertRuleOrganic;

  /// No description provided for @fertRuleRecordDays.
  ///
  /// In de, this message translates to:
  /// **'Aufzeichnen innerhalb von'**
  String get fertRuleRecordDays;

  /// No description provided for @fertRuleNeedDeadline.
  ///
  /// In de, this message translates to:
  /// **'Rote Gebiete: Bedarf ermittelt bis'**
  String get fertRuleNeedDeadline;

  /// No description provided for @fertRuleSummary.
  ///
  /// In de, this message translates to:
  /// **'Jahressumme bis (Folgejahr)'**
  String get fertRuleSummary;

  /// No description provided for @fertClosedPeriods.
  ///
  /// In de, this message translates to:
  /// **'Sperrfristen für N-Dünger'**
  String get fertClosedPeriods;

  /// No description provided for @fertLimits.
  ///
  /// In de, this message translates to:
  /// **'Grenzwerte'**
  String get fertLimits;

  /// No description provided for @fertDeadlines.
  ///
  /// In de, this message translates to:
  /// **'Fristen'**
  String get fertDeadlines;

  /// No description provided for @fertRuleClosedArable.
  ///
  /// In de, this message translates to:
  /// **'Ackerland'**
  String get fertRuleClosedArable;

  /// No description provided for @fertRuleClosedVineyard.
  ///
  /// In de, this message translates to:
  /// **'Weinberg'**
  String get fertRuleClosedVineyard;

  /// No description provided for @fertRuleClosedGrassland.
  ///
  /// In de, this message translates to:
  /// **'Grünland und Feldfutter'**
  String get fertRuleClosedGrassland;

  /// No description provided for @fertRuleClosedGrasslandRed.
  ///
  /// In de, this message translates to:
  /// **'Grünland im roten Gebiet'**
  String get fertRuleClosedGrasslandRed;

  /// No description provided for @fertRuleClosedSolid.
  ///
  /// In de, this message translates to:
  /// **'Festmist und Kompost'**
  String get fertRuleClosedSolid;

  /// No description provided for @fertFrom.
  ///
  /// In de, this message translates to:
  /// **'von'**
  String get fertFrom;

  /// No description provided for @fertTo.
  ///
  /// In de, this message translates to:
  /// **'bis'**
  String get fertTo;

  /// No description provided for @fertDays.
  ///
  /// In de, this message translates to:
  /// **'Tagen'**
  String get fertDays;

  /// No description provided for @fertMonthDay.
  ///
  /// In de, this message translates to:
  /// **'Tage als TT.MM. eingeben, z. B. 31.03.'**
  String get fertMonthDay;

  /// No description provided for @fertWarnNoNeed.
  ///
  /// In de, this message translates to:
  /// **'Keine Bedarfsermittlung'**
  String get fertWarnNoNeed;

  /// No description provided for @fertWarnNLimit.
  ///
  /// In de, this message translates to:
  /// **'N-Obergrenze überschritten: {applied} von {limit} kg N/ha'**
  String fertWarnNLimit(String applied, String limit);

  /// No description provided for @fertWarnP2o5.
  ///
  /// In de, this message translates to:
  /// **'P2O5-Abfuhr im gelben Gebiet überschritten: {applied} von {limit} kg/ha'**
  String fertWarnP2o5(String applied, String limit);

  /// No description provided for @fertWarnClosed.
  ///
  /// In de, this message translates to:
  /// **'In der Sperrfrist ({start} bis {end})'**
  String fertWarnClosed(String start, String end);

  /// No description provided for @fertWarnInputs.
  ///
  /// In de, this message translates to:
  /// **'Angaben unvollständig'**
  String get fertWarnInputs;

  /// No description provided for @fertWarnPartlyRed.
  ///
  /// In de, this message translates to:
  /// **'Nur teilweise im roten Gebiet'**
  String get fertWarnPartlyRed;

  /// No description provided for @fertWarnUndated.
  ///
  /// In de, this message translates to:
  /// **'Datum der Bedarfsermittlung fehlt'**
  String get fertWarnUndated;

  /// No description provided for @fertWarnAfterDeadline.
  ///
  /// In de, this message translates to:
  /// **'Bedarf erst nach dem {deadline} ermittelt'**
  String fertWarnAfterDeadline(String deadline);

  /// No description provided for @fertWarnAfterFirstDose.
  ///
  /// In de, this message translates to:
  /// **'Bedarf erst nach der ersten Düngung am {first} ermittelt'**
  String fertWarnAfterFirstDose(String first);

  /// No description provided for @fertWarnMissingDeadline.
  ///
  /// In de, this message translates to:
  /// **'Bedarfsermittlung fehlt, Frist war der {deadline}'**
  String fertWarnMissingDeadline(String deadline);

  /// No description provided for @fertWarnOrganicPlot.
  ///
  /// In de, this message translates to:
  /// **'{plot}: {applied} kg N/ha aus organischen Düngern, erlaubt {limit}'**
  String fertWarnOrganicPlot(String plot, String applied, String limit);

  /// No description provided for @fertWarnLate.
  ///
  /// In de, this message translates to:
  /// **'Erst {days} Tage nach der Düngung aufgezeichnet'**
  String fertWarnLate(String days);

  /// No description provided for @fertWarnRecordsWithoutNeed.
  ///
  /// In de, this message translates to:
  /// **'Gedüngt ohne Bedarfsermittlung: {plots}'**
  String fertWarnRecordsWithoutNeed(String plots);

  /// No description provided for @fertWarnPlotsWithoutNeed.
  ///
  /// In de, this message translates to:
  /// **'Schläge ohne Bedarfsermittlung: {plots}'**
  String fertWarnPlotsWithoutNeed(String plots);

  /// No description provided for @fertWarnZonesUnchecked.
  ///
  /// In de, this message translates to:
  /// **'{count} Schläge nicht mit roten/gelben Gebieten abgeglichen'**
  String fertWarnZonesUnchecked(String count);

  /// No description provided for @fertWarnTwoUnits.
  ///
  /// In de, this message translates to:
  /// **'{plot} steht in zwei Einheiten: {units}'**
  String fertWarnTwoUnits(String plot, String units);

  /// No description provided for @fertWarnRed.
  ///
  /// In de, this message translates to:
  /// **'Rote Gebiete: {applied} kg verfügbarer N gedüngt, erlaubt {allowed} kg'**
  String fertWarnRed(String applied, String allowed);

  /// No description provided for @fertWarnOrganicFarm.
  ///
  /// In de, this message translates to:
  /// **'{applied} kg N/ha aus organischen Düngern im Betrieb, erlaubt {limit}'**
  String fertWarnOrganicFarm(String applied, String limit);

  /// No description provided for @fertLiveLine.
  ///
  /// In de, this message translates to:
  /// **'{perHa} · hier {total}'**
  String fertLiveLine(String perHa, String total);

  /// No description provided for @setupTitle.
  ///
  /// In de, this message translates to:
  /// **'Schlagkartei einrichten'**
  String get setupTitle;

  /// No description provided for @setupIntro.
  ///
  /// In de, this message translates to:
  /// **'Legen Sie die Betriebsleitung an. Damit melden Sie sich künftig im Browser an und richten alles Weitere ein.'**
  String get setupIntro;

  /// No description provided for @setupCode.
  ///
  /// In de, this message translates to:
  /// **'Einrichtungscode'**
  String get setupCode;

  /// No description provided for @setupCodeHint.
  ///
  /// In de, this message translates to:
  /// **'Steht im Link, den das Einrichtungsskript angezeigt hat, oder ist der Code aus Ihrer cloud-init-Vorlage.'**
  String get setupCodeHint;

  /// No description provided for @setupRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte ausfüllen'**
  String get setupRequired;

  /// No description provided for @setupDisplayName.
  ///
  /// In de, this message translates to:
  /// **'Vollständiger Name'**
  String get setupDisplayName;

  /// No description provided for @setupUsernameHint.
  ///
  /// In de, this message translates to:
  /// **'Nur Buchstaben, Ziffern, Punkt, Minus und Unterstrich'**
  String get setupUsernameHint;

  /// No description provided for @setupPasswordShort.
  ///
  /// In de, this message translates to:
  /// **'Mindestens {count} Zeichen'**
  String setupPasswordShort(int count);

  /// No description provided for @setupPasswordRepeat.
  ///
  /// In de, this message translates to:
  /// **'Passwort wiederholen'**
  String get setupPasswordRepeat;

  /// No description provided for @setupPasswordMismatch.
  ///
  /// In de, this message translates to:
  /// **'Die Passwörter stimmen nicht überein'**
  String get setupPasswordMismatch;

  /// No description provided for @setupButton.
  ///
  /// In de, this message translates to:
  /// **'Betriebsleitung anlegen'**
  String get setupButton;

  /// No description provided for @setupCodeInvalid.
  ///
  /// In de, this message translates to:
  /// **'Der Einrichtungscode stimmt nicht oder ist abgelaufen. Einen neuen Link zeigt: sudo /opt/schlagkartei/infra/install.sh'**
  String get setupCodeInvalid;

  /// No description provided for @setupLocked.
  ///
  /// In de, this message translates to:
  /// **'Zu viele falsche Versuche. Bitte in 15 Minuten erneut versuchen.'**
  String get setupLocked;

  /// No description provided for @setupClosed.
  ///
  /// In de, this message translates to:
  /// **'Diese Schlagkartei ist schon eingerichtet. Bitte normal anmelden.'**
  String get setupClosed;

  /// No description provided for @setupToLogin.
  ///
  /// In de, this message translates to:
  /// **'Zur Anmeldung'**
  String get setupToLogin;

  /// No description provided for @setupUsernameTaken.
  ///
  /// In de, this message translates to:
  /// **'Dieser Benutzername ist schon vergeben.'**
  String get setupUsernameTaken;

  /// No description provided for @setupLoginHint.
  ///
  /// In de, this message translates to:
  /// **'Neue Schlagkartei: zuerst die Betriebsleitung mit dem Einrichtungscode anlegen'**
  String get setupLoginHint;

  /// No description provided for @setupChecklistTitle.
  ///
  /// In de, this message translates to:
  /// **'Einrichtung: {done} von {total} erledigt'**
  String setupChecklistTitle(int done, int total);

  /// No description provided for @setupChecklistHide.
  ///
  /// In de, this message translates to:
  /// **'Ausblenden'**
  String get setupChecklistHide;

  /// No description provided for @setupChecklistShow.
  ///
  /// In de, this message translates to:
  /// **'Einrichtungs-Checkliste anzeigen'**
  String get setupChecklistShow;

  /// No description provided for @setupStepFarm.
  ///
  /// In de, this message translates to:
  /// **'Betrieb und Anschrift eintragen'**
  String get setupStepFarm;

  /// No description provided for @setupStepFarmHint.
  ///
  /// In de, this message translates to:
  /// **'Erscheinen auf Exporten und Aufzeichnungen'**
  String get setupStepFarmHint;

  /// No description provided for @setupStepPlots.
  ///
  /// In de, this message translates to:
  /// **'Schläge aus dem Antrag übernehmen'**
  String get setupStepPlots;

  /// No description provided for @setupStepPlotsHint.
  ///
  /// In de, this message translates to:
  /// **'Flächen- und Nutzungsnachweis oder Rebflächenverzeichnis als PDF hochladen'**
  String get setupStepPlotsHint;

  /// No description provided for @setupStepOutlines.
  ///
  /// In de, this message translates to:
  /// **'Umrisse prüfen'**
  String get setupStepOutlines;

  /// No description provided for @setupStepOutlinesOpen.
  ///
  /// In de, this message translates to:
  /// **'Umrisse prüfen: noch {count} Schläge'**
  String setupStepOutlinesOpen(int count);

  /// No description provided for @setupStepOutlinesHint.
  ///
  /// In de, this message translates to:
  /// **'Schläge mit nur einem Teil eines Flurstücks auf der Karte nachzeichnen'**
  String get setupStepOutlinesHint;

  /// No description provided for @setupStepProducts.
  ///
  /// In de, this message translates to:
  /// **'Mittel anlegen'**
  String get setupStepProducts;

  /// No description provided for @setupStepProductsHint.
  ///
  /// In de, this message translates to:
  /// **'Pflanzenschutzmittel aus der BVL-Liste wählen, Dünger und Sonstiges anlegen'**
  String get setupStepProductsHint;

  /// No description provided for @setupStepMachines.
  ///
  /// In de, this message translates to:
  /// **'Maschinen anlegen'**
  String get setupStepMachines;

  /// No description provided for @setupStepMachinesHint.
  ///
  /// In de, this message translates to:
  /// **'Schlepper, Anbaugeräte und Spritzen'**
  String get setupStepMachinesHint;

  /// No description provided for @setupStepDevices.
  ///
  /// In de, this message translates to:
  /// **'Handys anmelden'**
  String get setupStepDevices;

  /// No description provided for @setupStepDevicesHint.
  ///
  /// In de, this message translates to:
  /// **'Personen anlegen, Anmeldecode erzeugen und mit der App scannen'**
  String get setupStepDevicesHint;

  /// No description provided for @setupStepBackup.
  ///
  /// In de, this message translates to:
  /// **'Sicherung einrichten'**
  String get setupStepBackup;

  /// No description provided for @setupStepBackupHint.
  ///
  /// In de, this message translates to:
  /// **'Ziel an einem anderen Ort eintragen und eine Probesicherung machen'**
  String get setupStepBackupHint;

  /// No description provided for @serverTitle.
  ///
  /// In de, this message translates to:
  /// **'Server und Sicherung'**
  String get serverTitle;

  /// No description provided for @serverHint.
  ///
  /// In de, this message translates to:
  /// **'Sicherungsziel, Probesicherung, automatische Updates, Sicherungspasswort'**
  String get serverHint;

  /// No description provided for @serverHelperMissing.
  ///
  /// In de, this message translates to:
  /// **'Der Server-Helfer fehlt noch. Einmal am Server ausführen:'**
  String get serverHelperMissing;

  /// No description provided for @serverRunning.
  ///
  /// In de, this message translates to:
  /// **'Läuft auf dem Server …'**
  String get serverRunning;

  /// No description provided for @serverPasswordTitle.
  ///
  /// In de, this message translates to:
  /// **'Sicherungspasswort'**
  String get serverPasswordTitle;

  /// No description provided for @serverPasswordHint.
  ///
  /// In de, this message translates to:
  /// **'Ohne dieses Passwort lässt sich keine Sicherung wiederherstellen. Notfallblatt ausdrucken oder abschreiben und im Büro aufbewahren, nicht auf dem Server.'**
  String get serverPasswordHint;

  /// No description provided for @serverEmergencySheet.
  ///
  /// In de, this message translates to:
  /// **'Notfallblatt (PDF)'**
  String get serverEmergencySheet;

  /// No description provided for @serverPasswordNoted.
  ///
  /// In de, this message translates to:
  /// **'Passwort notiert'**
  String get serverPasswordNoted;

  /// No description provided for @serverPasswordNotedConfirm.
  ///
  /// In de, this message translates to:
  /// **'Danach zeigt die Schlagkartei das Sicherungspasswort nicht mehr an. Es steht dann nur noch in infra/.env auf dem Server.'**
  String get serverPasswordNotedConfirm;

  /// No description provided for @serverBackupTitle.
  ///
  /// In de, this message translates to:
  /// **'Sicherung'**
  String get serverBackupTitle;

  /// No description provided for @serverBackupNone.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Sicherung eingerichtet.'**
  String get serverBackupNone;

  /// No description provided for @serverTarget.
  ///
  /// In de, this message translates to:
  /// **'Sicherungsziel'**
  String get serverTarget;

  /// No description provided for @serverTargetHint.
  ///
  /// In de, this message translates to:
  /// **'An einem anderen Ort als dieser Server, z. B.\nsftp://u12345@u12345.your-storagebox.de:23//schlagkartei (Hetzner Storage Box)\nsftp:benutzer@nas.example.de:/schlagkartei (NAS)\ns3:https://s3.anbieter.de/eimer/schlagkartei · b2:eimer:schlagkartei'**
  String get serverTargetHint;

  /// No description provided for @serverKeyId.
  ///
  /// In de, this message translates to:
  /// **'Zugangsschlüssel (Key ID)'**
  String get serverKeyId;

  /// No description provided for @serverKeySecret.
  ///
  /// In de, this message translates to:
  /// **'Geheimer Schlüssel'**
  String get serverKeySecret;

  /// No description provided for @serverRegion.
  ///
  /// In de, this message translates to:
  /// **'Region (falls nötig)'**
  String get serverRegion;

  /// No description provided for @serverOwnPassword.
  ///
  /// In de, this message translates to:
  /// **'Ihr Passwort'**
  String get serverOwnPassword;

  /// No description provided for @serverOwnPasswordHint.
  ///
  /// In de, this message translates to:
  /// **'Zur Sicherheit, damit niemand mit einer fremden Sitzung das Ziel umlenkt'**
  String get serverOwnPasswordHint;

  /// No description provided for @serverPasswordWrong.
  ///
  /// In de, this message translates to:
  /// **'Das Passwort stimmt nicht.'**
  String get serverPasswordWrong;

  /// No description provided for @serverTargetSave.
  ///
  /// In de, this message translates to:
  /// **'Ziel speichern'**
  String get serverTargetSave;

  /// No description provided for @serverBackupTest.
  ///
  /// In de, this message translates to:
  /// **'Probesicherung starten'**
  String get serverBackupTest;

  /// No description provided for @serverPublicKey.
  ///
  /// In de, this message translates to:
  /// **'Schlüssel für das Sicherungsziel'**
  String get serverPublicKey;

  /// No description provided for @serverPublicKeyHint.
  ///
  /// In de, this message translates to:
  /// **'Beim Ziel hinterlegen (authorized_keys bzw. SSH-Schlüssel der Storage Box), dann die Probesicherung starten.'**
  String get serverPublicKeyHint;

  /// No description provided for @serverCopy.
  ///
  /// In de, this message translates to:
  /// **'Kopieren'**
  String get serverCopy;

  /// No description provided for @serverCopied.
  ///
  /// In de, this message translates to:
  /// **'Kopiert'**
  String get serverCopied;

  /// No description provided for @serverAutoUpdate.
  ///
  /// In de, this message translates to:
  /// **'Automatische Updates'**
  String get serverAutoUpdate;

  /// No description provided for @serverAutoUpdateHint.
  ///
  /// In de, this message translates to:
  /// **'Neue freigegebene Versionen sonntags um 4 Uhr, mit Sicherung vorher'**
  String get serverAutoUpdateHint;

  /// No description provided for @navProductsStock.
  ///
  /// In de, this message translates to:
  /// **'Mittel und Lager'**
  String get navProductsStock;

  /// No description provided for @modulesTitle.
  ///
  /// In de, this message translates to:
  /// **'Module'**
  String get modulesTitle;

  /// No description provided for @modulesHint.
  ///
  /// In de, this message translates to:
  /// **'Was der Betrieb nutzt. Ausschalten blendet nur aus, die Daten bleiben.'**
  String get modulesHint;

  /// No description provided for @farmSetupModules.
  ///
  /// In de, this message translates to:
  /// **'Was möchten Sie nutzen?'**
  String get farmSetupModules;

  /// No description provided for @moduleSpray.
  ///
  /// In de, this message translates to:
  /// **'Pflanzenschutz'**
  String get moduleSpray;

  /// No description provided for @moduleSprayHint.
  ///
  /// In de, this message translates to:
  /// **'Mittel mit BVL-Zulassung, Mittel und Tankfüllungen in der Aufgabe, Anwendungen und Export für die Aufzeichnung'**
  String get moduleSprayHint;

  /// No description provided for @moduleStock.
  ///
  /// In de, this message translates to:
  /// **'Lager'**
  String get moduleStock;

  /// No description provided for @moduleStockHint.
  ///
  /// In de, this message translates to:
  /// **'Bestand der Mittel mit Zugängen und Inventur; ausgeschaltet wird der Verbrauch trotzdem mitgebucht'**
  String get moduleStockHint;

  /// No description provided for @moduleMachines.
  ///
  /// In de, this message translates to:
  /// **'Maschinen und Maschinenpflege'**
  String get moduleMachines;

  /// No description provided for @moduleMachinesHint.
  ///
  /// In de, this message translates to:
  /// **'Maschinen und Anbaugeräte bei der Arbeit, Betriebsstunden, Wartung und Mängel'**
  String get moduleMachinesHint;

  /// No description provided for @moduleAlerts.
  ///
  /// In de, this message translates to:
  /// **'Hinweise'**
  String get moduleAlerts;

  /// No description provided for @moduleAlertsHint.
  ///
  /// In de, this message translates to:
  /// **'Krankheit, Schädling, Schaden oder Anlage mit Foto und Standort melden'**
  String get moduleAlertsHint;

  /// No description provided for @moduleGps.
  ///
  /// In de, this message translates to:
  /// **'GPS und Fahrlinien'**
  String get moduleGps;

  /// No description provided for @moduleGpsHint.
  ///
  /// In de, this message translates to:
  /// **'Schläge beim Arbeiten per GPS zuordnen, Fahrlinien und Standort der Kollegen; ausgeschaltet wird per Antippen gebucht'**
  String get moduleGpsHint;

  /// No description provided for @moduleCosts.
  ///
  /// In de, this message translates to:
  /// **'Kosten'**
  String get moduleCosts;

  /// No description provided for @moduleCostsHint.
  ///
  /// In de, this message translates to:
  /// **'Kostensätze für Personen und Maschinen, Maschinensatz nach Kurs, Kosten in den Auswertungen'**
  String get moduleCostsHint;

  /// No description provided for @moduleResearch.
  ///
  /// In de, this message translates to:
  /// **'Betriebsvergleich'**
  String get moduleResearch;

  /// No description provided for @moduleResearchHint.
  ///
  /// In de, this message translates to:
  /// **'Arbeitszeiten je Hektar ohne Namen mit anderen Betrieben vergleichen; die Daten werden zusätzlich für die Forschung aufbewahrt. Gesendet wird erst nach Zustimmung (nur Weinbau, in der Web-App)'**
  String get moduleResearchHint;

  /// No description provided for @moduleWeingut.
  ///
  /// In de, this message translates to:
  /// **'Abgleich mit Weingut.db'**
  String get moduleWeingut;

  /// No description provided for @moduleWeingutHint.
  ///
  /// In de, this message translates to:
  /// **'Schläge, Maschinen und Pacht mit der Weingut-Datenbank vom iMac abgleichen'**
  String get moduleWeingutHint;

  /// No description provided for @researchAlsoTitle.
  ///
  /// In de, this message translates to:
  /// **'Zusätzlich: Forschung'**
  String get researchAlsoTitle;

  /// No description provided for @researchAlso.
  ///
  /// In de, this message translates to:
  /// **'{researcher} bewahrt die gesendeten Daten außerdem auf, um sie später wissenschaftlich auszuwerten, etwa zum Arbeitszeitbedarf im Weinbau. Auch dafür bleiben sie ohne Namen, veröffentlicht werden nur zusammengefasste Ergebnisse.'**
  String researchAlso(String researcher);

  /// No description provided for @researchOpenComparison.
  ///
  /// In de, this message translates to:
  /// **'Vergleich ansehen'**
  String get researchOpenComparison;

  /// No description provided for @researchOpenComparisonHint.
  ///
  /// In de, this message translates to:
  /// **'Ihre Arbeitszeiten je Hektar neben denen anderer Betriebe und den KTBL-Werten'**
  String get researchOpenComparisonHint;

  /// No description provided for @moduleAssistant.
  ///
  /// In de, this message translates to:
  /// **'KI-Assistent'**
  String get moduleAssistant;

  /// No description provided for @moduleAssistantHint.
  ///
  /// In de, this message translates to:
  /// **'Fragen zu Ihren Daten stellen und Einträge vorschlagen lassen, mit eigenem API-Schlüssel bei Anthropic (Claude) oder OpenAI (ChatGPT). Die Daten verlassen dabei den Server; gesendet wird erst nach Ihrer Bestätigung'**
  String get moduleAssistantHint;

  /// No description provided for @assistantTitle.
  ///
  /// In de, this message translates to:
  /// **'KI-Assistent'**
  String get assistantTitle;

  /// No description provided for @assistantSettingsHint.
  ///
  /// In de, this message translates to:
  /// **'Anbieter, API-Schlüssel, wer fragen darf, Monatsgrenze'**
  String get assistantSettingsHint;

  /// No description provided for @assistantSettingsIntro.
  ///
  /// In de, this message translates to:
  /// **'Der KI-Assistent beantwortet Fragen zu Schlägen, Arbeit, Aufgaben, Pflanzenschutz, Lager und Meldungen und schlägt neue Einträge vor. Gespeichert wird nie von selbst: ein Vorschlag öffnet das normale Formular. Dafür brauchen Sie einen eigenen API-Schlüssel; die Kosten rechnet der Anbieter direkt mit Ihnen ab.'**
  String get assistantSettingsIntro;

  /// No description provided for @assistantProvider.
  ///
  /// In de, this message translates to:
  /// **'Anbieter'**
  String get assistantProvider;

  /// No description provided for @assistantModel.
  ///
  /// In de, this message translates to:
  /// **'Modell'**
  String get assistantModel;

  /// No description provided for @assistantModelHint.
  ///
  /// In de, this message translates to:
  /// **'Kleinere Modelle sind günstiger und schneller, größere antworten gründlicher.'**
  String get assistantModelHint;

  /// No description provided for @assistantKey.
  ///
  /// In de, this message translates to:
  /// **'API-Schlüssel'**
  String get assistantKey;

  /// No description provided for @assistantKeyHint.
  ///
  /// In de, this message translates to:
  /// **'Aus der Konsole des Anbieters (console.anthropic.com bzw. platform.openai.com). Er wird verschlüsselt auf dem Server gespeichert und nie wieder angezeigt.'**
  String get assistantKeyHint;

  /// No description provided for @assistantKeyStored.
  ///
  /// In de, this message translates to:
  /// **'Gespeichert ({hint}). Leer lassen, um ihn zu behalten.'**
  String assistantKeyStored(String hint);

  /// No description provided for @assistantKeyUnreadable.
  ///
  /// In de, this message translates to:
  /// **'Der gespeicherte Schlüssel lässt sich nicht mehr lesen (geänderte Server-Einstellung). Bitte neu eingeben.'**
  String get assistantKeyUnreadable;

  /// No description provided for @assistantKeyRemove.
  ///
  /// In de, this message translates to:
  /// **'Schlüssel löschen'**
  String get assistantKeyRemove;

  /// No description provided for @assistantTest.
  ///
  /// In de, this message translates to:
  /// **'Verbindung testen'**
  String get assistantTest;

  /// No description provided for @assistantTestOk.
  ///
  /// In de, this message translates to:
  /// **'Verbindung klappt.'**
  String get assistantTestOk;

  /// No description provided for @assistantWho.
  ///
  /// In de, this message translates to:
  /// **'Wer darf fragen?'**
  String get assistantWho;

  /// No description provided for @assistantAllowStaff.
  ///
  /// In de, this message translates to:
  /// **'Feste Mitarbeiter'**
  String get assistantAllowStaff;

  /// No description provided for @assistantAllowSeasonal.
  ///
  /// In de, this message translates to:
  /// **'Saisonkräfte'**
  String get assistantAllowSeasonal;

  /// No description provided for @assistantLimit.
  ///
  /// In de, this message translates to:
  /// **'Anfragen je Monat'**
  String get assistantLimit;

  /// No description provided for @assistantLimitHint.
  ///
  /// In de, this message translates to:
  /// **'Für den ganzen Betrieb. Ist die Grenze erreicht, antwortet der Assistent bis zum Monatsende nicht mehr.'**
  String get assistantLimitHint;

  /// No description provided for @assistantLimitInvalid.
  ///
  /// In de, this message translates to:
  /// **'Eine Zahl von 1 bis 100000'**
  String get assistantLimitInvalid;

  /// No description provided for @assistantUsage.
  ///
  /// In de, this message translates to:
  /// **'Diesen Monat: {used} von {limit} Anfragen ({input} Token gesendet, {output} Token Antwort).'**
  String assistantUsage(int used, int limit, int input, int output);

  /// No description provided for @assistantCheckFields.
  ///
  /// In de, this message translates to:
  /// **'Bitte Modell und Monatsgrenze prüfen.'**
  String get assistantCheckFields;

  /// No description provided for @assistantNoticeTitle.
  ///
  /// In de, this message translates to:
  /// **'Hinweis zur Datenübertragung'**
  String get assistantNoticeTitle;

  /// No description provided for @assistantNoticeTransfer.
  ///
  /// In de, this message translates to:
  /// **'Für jede Frage sendet der Server Daten Ihres Betriebs an {provider} (USA), damit das Modell antworten kann.'**
  String assistantNoticeTransfer(String provider);

  /// No description provided for @assistantNoticeWhat.
  ///
  /// In de, this message translates to:
  /// **'Gesendet wird die Frage und, was das Modell dafür nachschlägt: Schläge mit Namen und Flächen, gebuchte Arbeit, Aufgaben, Pflanzenschutz-Anwendungen, Lagerbestand und Meldungen. Kosten, Pacht und Zugangsdaten werden nie gesendet.'**
  String get assistantNoticeWhat;

  /// No description provided for @assistantNoticeNames.
  ///
  /// In de, this message translates to:
  /// **'Namen von Personen werden vor dem Senden durch Kürzel wie „Person 3“ ersetzt und erst in der Antwort wieder eingesetzt. Was Sie selbst in Freitexte schreiben, kann trotzdem Namen enthalten.'**
  String get assistantNoticeNames;

  /// No description provided for @assistantNoticeTraining.
  ///
  /// In de, this message translates to:
  /// **'Nach den Bedingungen von {provider} werden Daten, die über die API kommen, nicht zum Training genutzt. Prüfen Sie die aktuellen Bedingungen in Ihrem Konto.'**
  String assistantNoticeTraining(String provider);

  /// No description provided for @assistantNoticeContract.
  ///
  /// In de, this message translates to:
  /// **'Werden Daten von Mitarbeitern verarbeitet, braucht Ihr Betrieb in der Regel einen Vertrag zur Auftragsverarbeitung (AVV) mit {provider}; die Anbieter stellen ihn im Konto bereit.'**
  String assistantNoticeContract(String provider);

  /// No description provided for @assistantNoticeSaving.
  ///
  /// In de, this message translates to:
  /// **'Der Assistent speichert nichts selbst. Auf Ihrem Server wird je Anfrage nur festgehalten, wer gefragt hat und wie viele Token es waren, nicht der Inhalt.'**
  String get assistantNoticeSaving;

  /// No description provided for @assistantNoticeAccept.
  ///
  /// In de, this message translates to:
  /// **'Verstanden, senden erlauben'**
  String get assistantNoticeAccept;

  /// No description provided for @assistantIntro.
  ///
  /// In de, this message translates to:
  /// **'Fragen Sie nach Ihren Daten oder erzählen Sie, was erledigt wurde. Vorschläge öffnen das normale Formular; gespeichert wird erst dort.'**
  String get assistantIntro;

  /// No description provided for @assistantExample1.
  ///
  /// In de, this message translates to:
  /// **'Was wurde letzte Woche gemacht?'**
  String get assistantExample1;

  /// No description provided for @assistantExample2.
  ///
  /// In de, this message translates to:
  /// **'Welche Aufgaben sind diese Woche fällig?'**
  String get assistantExample2;

  /// No description provided for @assistantExample3.
  ///
  /// In de, this message translates to:
  /// **'Ich habe heute 3 Stunden gemulcht'**
  String get assistantExample3;

  /// No description provided for @assistantInputHint.
  ///
  /// In de, this message translates to:
  /// **'Frage oder was erledigt wurde …'**
  String get assistantInputHint;

  /// No description provided for @assistantSend.
  ///
  /// In de, this message translates to:
  /// **'Senden'**
  String get assistantSend;

  /// No description provided for @assistantNewChat.
  ///
  /// In de, this message translates to:
  /// **'Neues Gespräch'**
  String get assistantNewChat;

  /// No description provided for @assistantCloudNote.
  ///
  /// In de, this message translates to:
  /// **'Antworten kommen vom Anbieter in der Cloud und können Fehler enthalten.'**
  String get assistantCloudNote;

  /// No description provided for @assistantRemaining.
  ///
  /// In de, this message translates to:
  /// **'Noch {count} Anfragen diesen Monat.'**
  String assistantRemaining(int count);

  /// No description provided for @assistantProposalWork.
  ///
  /// In de, this message translates to:
  /// **'Vorschlag: Arbeitseintrag'**
  String get assistantProposalWork;

  /// No description provided for @assistantProposalTask.
  ///
  /// In de, this message translates to:
  /// **'Vorschlag: Aufgabe'**
  String get assistantProposalTask;

  /// No description provided for @assistantProposalAlert.
  ///
  /// In de, this message translates to:
  /// **'Vorschlag: Meldung'**
  String get assistantProposalAlert;

  /// No description provided for @assistantProposalHint.
  ///
  /// In de, this message translates to:
  /// **'Noch nicht gespeichert.'**
  String get assistantProposalHint;

  /// No description provided for @assistantProposalOpen.
  ///
  /// In de, this message translates to:
  /// **'Im Formular öffnen'**
  String get assistantProposalOpen;

  /// No description provided for @assistantHours.
  ///
  /// In de, this message translates to:
  /// **'{hours} h'**
  String assistantHours(double hours);

  /// No description provided for @assistantLimitReached.
  ///
  /// In de, this message translates to:
  /// **'Die Monatsgrenze für den KI-Assistenten ist erreicht.'**
  String get assistantLimitReached;

  /// No description provided for @assistantNotAllowed.
  ///
  /// In de, this message translates to:
  /// **'Die Betriebsleitung hat den KI-Assistenten für Ihre Rolle nicht freigegeben.'**
  String get assistantNotAllowed;

  /// No description provided for @assistantNotConfigured.
  ///
  /// In de, this message translates to:
  /// **'Der KI-Assistent ist noch nicht eingerichtet (Einstellungen → KI-Assistent).'**
  String get assistantNotConfigured;

  /// No description provided for @assistantKeyInvalid.
  ///
  /// In de, this message translates to:
  /// **'Der API-Schlüssel wurde abgelehnt. Bitte in den Einstellungen prüfen.'**
  String get assistantKeyInvalid;

  /// No description provided for @assistantNoCredit.
  ///
  /// In de, this message translates to:
  /// **'Beim Anbieter ist kein Guthaben mehr vorhanden.'**
  String get assistantNoCredit;

  /// No description provided for @assistantModelUnknown.
  ///
  /// In de, this message translates to:
  /// **'Dieses Modell kennt der Anbieter nicht. Bitte ein anderes wählen.'**
  String get assistantModelUnknown;

  /// No description provided for @assistantProviderBusy.
  ///
  /// In de, this message translates to:
  /// **'Der Anbieter ist gerade ausgelastet. Bitte gleich noch einmal versuchen.'**
  String get assistantProviderBusy;

  /// No description provided for @assistantProviderUnreachable.
  ///
  /// In de, this message translates to:
  /// **'Der Anbieter ist nicht erreichbar.'**
  String get assistantProviderUnreachable;

  /// No description provided for @assistantRefused.
  ///
  /// In de, this message translates to:
  /// **'Diese Anfrage hat das Modell abgelehnt.'**
  String get assistantRefused;

  /// No description provided for @assistantTooManySteps.
  ///
  /// In de, this message translates to:
  /// **'Die Frage war zu umfangreich. Bitte enger fassen, etwa mit Zeitraum oder Schlag.'**
  String get assistantTooManySteps;

  /// No description provided for @assistantProviderError.
  ///
  /// In de, this message translates to:
  /// **'Beim Anbieter ist ein Fehler aufgetreten.'**
  String get assistantProviderError;

  /// No description provided for @workGroupPruning.
  ///
  /// In de, this message translates to:
  /// **'Rebschnitt & Holz'**
  String get workGroupPruning;

  /// No description provided for @workGroupCanopy.
  ///
  /// In de, this message translates to:
  /// **'Laubarbeit'**
  String get workGroupCanopy;

  /// No description provided for @workGroupVintage.
  ///
  /// In de, this message translates to:
  /// **'Ertrag & Lese'**
  String get workGroupVintage;

  /// No description provided for @workGroupSoil.
  ///
  /// In de, this message translates to:
  /// **'Bodenbearbeitung'**
  String get workGroupSoil;

  /// No description provided for @workGroupSowing.
  ///
  /// In de, this message translates to:
  /// **'Aussaat & Pflege'**
  String get workGroupSowing;

  /// No description provided for @workGroupProtection.
  ///
  /// In de, this message translates to:
  /// **'Pflanzenschutz'**
  String get workGroupProtection;

  /// No description provided for @workGroupFertilising.
  ///
  /// In de, this message translates to:
  /// **'Düngung'**
  String get workGroupFertilising;

  /// No description provided for @workGroupEstablishment.
  ///
  /// In de, this message translates to:
  /// **'Anlage'**
  String get workGroupEstablishment;

  /// No description provided for @workGroupHarvest.
  ///
  /// In de, this message translates to:
  /// **'Ernte'**
  String get workGroupHarvest;

  /// No description provided for @workGroupGeneral.
  ///
  /// In de, this message translates to:
  /// **'Allgemein'**
  String get workGroupGeneral;

  /// No description provided for @workGroupOwn.
  ///
  /// In de, this message translates to:
  /// **'Eigene'**
  String get workGroupOwn;

  /// No description provided for @workTypeGroup.
  ///
  /// In de, this message translates to:
  /// **'Gruppe'**
  String get workTypeGroup;

  /// No description provided for @workTypeBranch.
  ///
  /// In de, this message translates to:
  /// **'Sparte'**
  String get workTypeBranch;

  /// No description provided for @connectorTitle.
  ///
  /// In de, this message translates to:
  /// **'KI-Verbindungen'**
  String get connectorTitle;

  /// No description provided for @connectorIntro.
  ///
  /// In de, this message translates to:
  /// **'Mit einem eigenen Abo bei Claude oder ChatGPT können Sie dort Fragen zur Schlagkartei stellen. Die Schlagkartei antwortet mit Ihren Rechten; Personen erscheinen nur als Kürzel, und gespeichert wird nichts.'**
  String get connectorIntro;

  /// No description provided for @connectorAddress.
  ///
  /// In de, this message translates to:
  /// **'Adresse für den Connector'**
  String get connectorAddress;

  /// No description provided for @connectorCopy.
  ///
  /// In de, this message translates to:
  /// **'Kopieren'**
  String get connectorCopy;

  /// No description provided for @connectorCopied.
  ///
  /// In de, this message translates to:
  /// **'Adresse kopiert'**
  String get connectorCopied;

  /// No description provided for @connectorStepsClaude.
  ///
  /// In de, this message translates to:
  /// **'Claude: Einstellungen → Connectors → eigenen Connector hinzufügen, Adresse einfügen, dann „Verbinden“.'**
  String get connectorStepsClaude;

  /// No description provided for @connectorStepsChatgpt.
  ///
  /// In de, this message translates to:
  /// **'ChatGPT: Einstellungen → Apps und Connectors → eigenen Connector anlegen (je nach Abo im Entwicklermodus), Adresse einfügen.'**
  String get connectorStepsChatgpt;

  /// No description provided for @connectorEnterCode.
  ///
  /// In de, this message translates to:
  /// **'Code eingeben'**
  String get connectorEnterCode;

  /// No description provided for @connectorCodeHint.
  ///
  /// In de, this message translates to:
  /// **'Den Code zeigt die Anmeldeseite, die Claude oder ChatGPT beim Verbinden öffnet.'**
  String get connectorCodeHint;

  /// No description provided for @connectorCheck.
  ///
  /// In de, this message translates to:
  /// **'Weiter'**
  String get connectorCheck;

  /// No description provided for @connectorConfirmTitle.
  ///
  /// In de, this message translates to:
  /// **'{name} verbinden?'**
  String connectorConfirmTitle(String name);

  /// No description provided for @connectorConfirmText.
  ///
  /// In de, this message translates to:
  /// **'{name} bekommt mit Ihren Rechten Lesezugriff auf die Schlagkartei. Die Antwort geht an {host}. Nur zulassen, wenn Sie die Verbindung gerade selbst gestartet haben.'**
  String connectorConfirmText(String name, String host);

  /// No description provided for @connectorDeny.
  ///
  /// In de, this message translates to:
  /// **'Ablehnen'**
  String get connectorDeny;

  /// No description provided for @connectorAllow.
  ///
  /// In de, this message translates to:
  /// **'Zulassen'**
  String get connectorAllow;

  /// No description provided for @connectorAllowed.
  ///
  /// In de, this message translates to:
  /// **'Verbunden. Die Anmeldeseite geht von selbst weiter.'**
  String get connectorAllowed;

  /// No description provided for @connectorDenied.
  ///
  /// In de, this message translates to:
  /// **'Abgelehnt.'**
  String get connectorDenied;

  /// No description provided for @connectorRevokeTitle.
  ///
  /// In de, this message translates to:
  /// **'Verbindung zu {name} trennen?'**
  String connectorRevokeTitle(String name);

  /// No description provided for @connectorRevokeText.
  ///
  /// In de, this message translates to:
  /// **'Danach hat diese Verbindung keinen Zugriff mehr. Zum erneuten Verbinden in Claude oder ChatGPT neu anmelden.'**
  String get connectorRevokeText;

  /// No description provided for @connectorRevoke.
  ///
  /// In de, this message translates to:
  /// **'Trennen'**
  String get connectorRevoke;

  /// No description provided for @connectorSince.
  ///
  /// In de, this message translates to:
  /// **'verbunden am {since} · zuletzt genutzt {last}'**
  String connectorSince(String since, String last);

  /// No description provided for @connectorMine.
  ///
  /// In de, this message translates to:
  /// **'Meine Verbindungen'**
  String get connectorMine;

  /// No description provided for @connectorNone.
  ///
  /// In de, this message translates to:
  /// **'Keine Verbindungen.'**
  String get connectorNone;

  /// No description provided for @connectorEveryone.
  ///
  /// In de, this message translates to:
  /// **'Alle Verbindungen im Betrieb'**
  String get connectorEveryone;

  /// No description provided for @connectorPeople.
  ///
  /// In de, this message translates to:
  /// **'Personenkürzel'**
  String get connectorPeople;

  /// No description provided for @connectorPeopleHint.
  ///
  /// In de, this message translates to:
  /// **'Claude und ChatGPT sehen keine Namen. So lesen Sie deren Antworten:'**
  String get connectorPeopleHint;

  /// No description provided for @connectorInactive.
  ///
  /// In de, this message translates to:
  /// **'nicht mehr aktiv'**
  String get connectorInactive;

  /// No description provided for @connectorCodeUnknown.
  ///
  /// In de, this message translates to:
  /// **'Diesen Code gibt es nicht oder er ist abgelaufen.'**
  String get connectorCodeUnknown;

  /// No description provided for @connectorTooManyAttempts.
  ///
  /// In de, this message translates to:
  /// **'Zu viele Versuche. Bitte eine Minute warten.'**
  String get connectorTooManyAttempts;

  /// No description provided for @connectorOff.
  ///
  /// In de, this message translates to:
  /// **'Die KI-Verbindung ist ausgeschaltet.'**
  String get connectorOff;

  /// No description provided for @connectorDraftBroken.
  ///
  /// In de, this message translates to:
  /// **'Dieser Link ist unvollständig. Bitte in Claude oder ChatGPT einen neuen Vorschlag anfordern.'**
  String get connectorDraftBroken;

  /// No description provided for @connectorDraftHome.
  ///
  /// In de, this message translates to:
  /// **'Zur Übersicht'**
  String get connectorDraftHome;

  /// No description provided for @connectorSettingsTitle.
  ///
  /// In de, this message translates to:
  /// **'Connector für Claude und ChatGPT'**
  String get connectorSettingsTitle;

  /// No description provided for @connectorSettingsIntro.
  ///
  /// In de, this message translates to:
  /// **'Damit nutzt jede Person ihr eigenes Abo bei Claude oder ChatGPT, ganz ohne API-Schlüssel. Wer fragen darf, gilt wie oben.'**
  String get connectorSettingsIntro;

  /// No description provided for @connectorNoHttps.
  ///
  /// In de, this message translates to:
  /// **'Der Server ist nicht über HTTPS erreichbar; der Connector geht nur mit einer öffentlichen HTTPS-Adresse.'**
  String get connectorNoHttps;

  /// No description provided for @connectorSwitch.
  ///
  /// In de, this message translates to:
  /// **'Connector erlauben'**
  String get connectorSwitch;

  /// No description provided for @connectorSwitchHint.
  ///
  /// In de, this message translates to:
  /// **'Ausschalten sperrt alle Verbindungen sofort; sie bleiben gelistet.'**
  String get connectorSwitchHint;

  /// No description provided for @connectorNoticeTitle.
  ///
  /// In de, this message translates to:
  /// **'Hinweis zum Connector'**
  String get connectorNoticeTitle;

  /// No description provided for @connectorNoticeTransfer.
  ///
  /// In de, this message translates to:
  /// **'Wer verbindet, nutzt sein eigenes Abo bei Anthropic (Claude) oder OpenAI (ChatGPT). Was die Schlagkartei für eine Frage liefert, geht an diesen Anbieter, meist in die USA.'**
  String get connectorNoticeTransfer;

  /// No description provided for @connectorNoticeWhat.
  ///
  /// In de, this message translates to:
  /// **'Abgerufen wird nur, was für eine Frage nötig ist: Schläge, Arbeiten, Aufgaben, Lager, Hinweise, mit den Rechten der Person, die verbunden hat. Kosten, Pacht und Zugangsdaten nie.'**
  String get connectorNoticeWhat;

  /// No description provided for @connectorNoticeNames.
  ///
  /// In de, this message translates to:
  /// **'Namen gehen nie hinaus: Personen heißen dort „Person 3“. Wer wer ist, steht in der App unter KI-Verbindungen.'**
  String get connectorNoticeNames;

  /// No description provided for @connectorNoticeTraining.
  ///
  /// In de, this message translates to:
  /// **'Achtung: Bei privaten Abos können die Anbieter Gespräche zum Training ihrer Modelle verwenden, wenn man das in deren Einstellungen nicht abschaltet. Beim API-Schlüssel oben ist das nicht so.'**
  String get connectorNoticeTraining;

  /// No description provided for @connectorNoticeContract.
  ///
  /// In de, this message translates to:
  /// **'Über ein privates Abo gibt es in der Regel keinen Vertrag zur Auftragsverarbeitung zwischen Betrieb und Anbieter. Erlauben Sie den Connector nur, wenn das für Ihren Betrieb in Ordnung ist.'**
  String get connectorNoticeContract;

  /// No description provided for @connectorNoticeSaving.
  ///
  /// In de, this message translates to:
  /// **'Gespeichert wird nichts: Vorschläge kommen als Link, der das normale Formular öffnet. Jede Verbindung lässt sich in der App jederzeit trennen.'**
  String get connectorNoticeSaving;

  /// No description provided for @moduleDescription.
  ///
  /// In de, this message translates to:
  /// **'Schlagbeschreibung'**
  String get moduleDescription;

  /// No description provided for @moduleDescriptionHint.
  ///
  /// In de, this message translates to:
  /// **'Unterlage, Zeilen und geschätzte Zeilenlängen; je Jahr Erziehung und Bodenpflege, auf Äckern Kultur, Zwischenfrucht und Bodenbearbeitung'**
  String get moduleDescriptionHint;

  /// No description provided for @descWineYear.
  ///
  /// In de, this message translates to:
  /// **'Weinjahr {year}'**
  String descWineYear(int year);

  /// No description provided for @descCropYear.
  ///
  /// In de, this message translates to:
  /// **'Erntejahr {year}'**
  String descCropYear(int year);

  /// No description provided for @descTraining.
  ///
  /// In de, this message translates to:
  /// **'Erziehung'**
  String get descTraining;

  /// No description provided for @descCanes.
  ///
  /// In de, this message translates to:
  /// **'Ruten'**
  String get descCanes;

  /// No description provided for @descSoil.
  ///
  /// In de, this message translates to:
  /// **'Bodenpflege'**
  String get descSoil;

  /// No description provided for @descTillage.
  ///
  /// In de, this message translates to:
  /// **'Bodenbearbeitung'**
  String get descTillage;

  /// No description provided for @descCatchCrop.
  ///
  /// In de, this message translates to:
  /// **'Zwischenfrucht vor der Kultur'**
  String get descCatchCrop;

  /// No description provided for @descNotEntered.
  ///
  /// In de, this message translates to:
  /// **'Noch nicht eingetragen'**
  String get descNotEntered;

  /// No description provided for @descEnter.
  ///
  /// In de, this message translates to:
  /// **'Eintragen'**
  String get descEnter;

  /// No description provided for @descChange.
  ///
  /// In de, this message translates to:
  /// **'Ändern'**
  String get descChange;

  /// No description provided for @descEarlier.
  ///
  /// In de, this message translates to:
  /// **'Frühere Jahre'**
  String get descEarlier;

  /// No description provided for @descOwn.
  ///
  /// In de, this message translates to:
  /// **'Eigene Angabe …'**
  String get descOwn;

  /// No description provided for @descOwnLabel.
  ///
  /// In de, this message translates to:
  /// **'Eigene Angabe'**
  String get descOwnLabel;

  /// No description provided for @descNone.
  ///
  /// In de, this message translates to:
  /// **'keine Angabe'**
  String get descNone;

  /// No description provided for @trainingFlatBow.
  ///
  /// In de, this message translates to:
  /// **'Flachbogen'**
  String get trainingFlatBow;

  /// No description provided for @trainingHalfBow.
  ///
  /// In de, this message translates to:
  /// **'Halbbogen'**
  String get trainingHalfBow;

  /// No description provided for @trainingFlatBowCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Flachbogen} other{{count} Flachbögen}}'**
  String trainingFlatBowCount(int count);

  /// No description provided for @trainingHalfBowCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Halbbogen} other{{count} Halbbögen}}'**
  String trainingHalfBowCount(int count);

  /// No description provided for @trainingCordon.
  ///
  /// In de, this message translates to:
  /// **'Kordon'**
  String get trainingCordon;

  /// No description provided for @trainingMinimal.
  ///
  /// In de, this message translates to:
  /// **'Minimalschnitt'**
  String get trainingMinimal;

  /// No description provided for @trainingReverse.
  ///
  /// In de, this message translates to:
  /// **'Umkehrerziehung'**
  String get trainingReverse;

  /// No description provided for @soilAllGreen.
  ///
  /// In de, this message translates to:
  /// **'Alle Gassen begrünt'**
  String get soilAllGreen;

  /// No description provided for @soilAlternateGreen.
  ///
  /// In de, this message translates to:
  /// **'Jede 2. Gasse begrünt'**
  String get soilAlternateGreen;

  /// No description provided for @soilAllOpen.
  ///
  /// In de, this message translates to:
  /// **'Alle Gassen offen'**
  String get soilAllOpen;

  /// No description provided for @tillagePlough.
  ///
  /// In de, this message translates to:
  /// **'Pflug'**
  String get tillagePlough;

  /// No description provided for @tillageMulch.
  ///
  /// In de, this message translates to:
  /// **'Mulchsaat'**
  String get tillageMulch;

  /// No description provided for @tillageDirect.
  ///
  /// In de, this message translates to:
  /// **'Direktsaat'**
  String get tillageDirect;

  /// No description provided for @shapeTitle.
  ///
  /// In de, this message translates to:
  /// **'Geschätzt aus der Karte'**
  String get shapeTitle;

  /// No description provided for @shapeHint.
  ///
  /// In de, this message translates to:
  /// **'Schätzwerte aus Umriss, Zeilenrichtung und Zeilenzahl; je Zeilenende sind {metres} m Vorgewende abgezogen.'**
  String shapeHint(String metres);

  /// No description provided for @shapeWidth.
  ///
  /// In de, this message translates to:
  /// **'Schlagbreite'**
  String get shapeWidth;

  /// No description provided for @shapeLength.
  ///
  /// In de, this message translates to:
  /// **'Schlaglänge'**
  String get shapeLength;

  /// No description provided for @shapeRowLength.
  ///
  /// In de, this message translates to:
  /// **'Zeilenlänge'**
  String get shapeRowLength;

  /// No description provided for @shapeRowRange.
  ///
  /// In de, this message translates to:
  /// **'{min} bis {max} m, im Schnitt {mean} m'**
  String shapeRowRange(String min, String max, String mean);

  /// No description provided for @shapeRowMetres.
  ///
  /// In de, this message translates to:
  /// **'Zeilenmeter'**
  String get shapeRowMetres;

  /// No description provided for @shapeVines.
  ///
  /// In de, this message translates to:
  /// **'Stöcke'**
  String get shapeVines;

  /// No description provided for @shapeDirection.
  ///
  /// In de, this message translates to:
  /// **'Zeilenrichtung'**
  String get shapeDirection;

  /// No description provided for @shapeFromEntered.
  ///
  /// In de, this message translates to:
  /// **'eingetragen'**
  String get shapeFromEntered;

  /// No description provided for @shapeFromTracks.
  ///
  /// In de, this message translates to:
  /// **'aus GPS-Fahrten'**
  String get shapeFromTracks;

  /// No description provided for @shapeFromOutline.
  ///
  /// In de, this message translates to:
  /// **'aus dem Umriss'**
  String get shapeFromOutline;

  /// No description provided for @shapeRowCount.
  ///
  /// In de, this message translates to:
  /// **'Zeilen'**
  String get shapeRowCount;

  /// No description provided for @shapeFromSpacing.
  ///
  /// In de, this message translates to:
  /// **'aus dem Zeilenabstand'**
  String get shapeFromSpacing;

  /// No description provided for @shapeNoRows.
  ///
  /// In de, this message translates to:
  /// **'Zeilenzahl eintragen, dann schätzt die App Zeilenlängen und Spitze.'**
  String get shapeNoRows;

  /// No description provided for @shapeTaper.
  ///
  /// In de, this message translates to:
  /// **'Läuft spitz zu'**
  String get shapeTaper;

  /// No description provided for @shapeTaperValue.
  ///
  /// In de, this message translates to:
  /// **'nach {side}: {rows} kürzere Zeilen, die kürzeste {metres} m'**
  String shapeTaperValue(String side, int rows, String metres);

  /// No description provided for @shapeNoTaper.
  ///
  /// In de, this message translates to:
  /// **'nein'**
  String get shapeNoTaper;

  /// No description provided for @shapeUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Die Schätzung braucht eine Verbindung zum Server.'**
  String get shapeUnavailable;

  /// No description provided for @compassN.
  ///
  /// In de, this message translates to:
  /// **'Norden'**
  String get compassN;

  /// No description provided for @compassNE.
  ///
  /// In de, this message translates to:
  /// **'Nordosten'**
  String get compassNE;

  /// No description provided for @compassE.
  ///
  /// In de, this message translates to:
  /// **'Osten'**
  String get compassE;

  /// No description provided for @compassSE.
  ///
  /// In de, this message translates to:
  /// **'Südosten'**
  String get compassSE;

  /// No description provided for @compassS.
  ///
  /// In de, this message translates to:
  /// **'Süden'**
  String get compassS;

  /// No description provided for @compassSW.
  ///
  /// In de, this message translates to:
  /// **'Südwesten'**
  String get compassSW;

  /// No description provided for @compassW.
  ///
  /// In de, this message translates to:
  /// **'Westen'**
  String get compassW;

  /// No description provided for @compassNW.
  ///
  /// In de, this message translates to:
  /// **'Nordwesten'**
  String get compassNW;

  /// No description provided for @surveyTitle.
  ///
  /// In de, this message translates to:
  /// **'Schlagbeschreibung {year}'**
  String surveyTitle(int year);

  /// No description provided for @surveyMenu.
  ///
  /// In de, this message translates to:
  /// **'Jahresabfrage'**
  String get surveyMenu;

  /// No description provided for @surveyIntro.
  ///
  /// In de, this message translates to:
  /// **'Erziehung und Bodenpflege gelten für das Weinjahr {year}. Vorgeschlagen ist jeweils der letzte Eintrag.'**
  String surveyIntro(int year);

  /// No description provided for @surveyOpen.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Alle Schläge eingetragen} =1{1 Schlag offen} other{{count} Schläge offen}}'**
  String surveyOpen(int count);

  /// No description provided for @surveyCopyAll.
  ///
  /// In de, this message translates to:
  /// **'Alle offenen wie im Vorjahr'**
  String get surveyCopyAll;

  /// No description provided for @surveyCopied.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Nichts zu übernehmen} =1{1 Schlag übernommen} other{{count} Schläge übernommen}}'**
  String surveyCopied(int count);

  /// No description provided for @surveySelected.
  ///
  /// In de, this message translates to:
  /// **'{count} ausgewählt'**
  String surveySelected(int count);

  /// No description provided for @surveySetTraining.
  ///
  /// In de, this message translates to:
  /// **'Erziehung setzen'**
  String get surveySetTraining;

  /// No description provided for @surveySetSoil.
  ///
  /// In de, this message translates to:
  /// **'Bodenpflege setzen'**
  String get surveySetSoil;

  /// No description provided for @surveyLastYear.
  ///
  /// In de, this message translates to:
  /// **'zuletzt {year}: {value}'**
  String surveyLastYear(int year, String value);

  /// No description provided for @surveyNoPrevious.
  ///
  /// In de, this message translates to:
  /// **'noch nie eingetragen'**
  String get surveyNoPrevious;

  /// No description provided for @surveyCropMissing.
  ///
  /// In de, this message translates to:
  /// **'Kultur fehlt'**
  String get surveyCropMissing;

  /// No description provided for @surveyCardTitle.
  ///
  /// In de, this message translates to:
  /// **'Jahr {year}: Schläge beschreiben'**
  String surveyCardTitle(int year);

  /// No description provided for @surveyCardBody.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Erziehung und Bodenpflege für 1 Schlag eintragen} other{Erziehung und Bodenpflege für {count} Schläge eintragen}}'**
  String surveyCardBody(int count);

  /// No description provided for @surveyCardBodyArable.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Kultur und Zwischenfrucht für 1 Schlag eintragen} other{Kultur und Zwischenfrucht für {count} Schläge eintragen}}'**
  String surveyCardBodyArable(int count);

  /// No description provided for @surveyCardBodyBoth.
  ///
  /// In de, this message translates to:
  /// **'Offen: Weinbau {vineyards}, Ackerbau {fields}'**
  String surveyCardBodyBoth(int vineyards, int fields);

  /// No description provided for @surveyIntroArable.
  ///
  /// In de, this message translates to:
  /// **'Kultur, Zwischenfrucht und Bodenbearbeitung für die Ernte {year}. Gemeint ist die Zwischenfrucht, die vor dieser Kultur stand, also im Winter davor. Fertig ist ein Schlag, sobald Kultur und Zwischenfrucht eingetragen sind; auch „Keine Zwischenfrucht“ ist eine Angabe.'**
  String surveyIntroArable(int year);

  /// No description provided for @surveyCopyTillage.
  ///
  /// In de, this message translates to:
  /// **'Bodenbearbeitung wie im Vorjahr'**
  String get surveyCopyTillage;

  /// No description provided for @surveySetCrop.
  ///
  /// In de, this message translates to:
  /// **'Kultur setzen'**
  String get surveySetCrop;

  /// No description provided for @surveySetCatchCrop.
  ///
  /// In de, this message translates to:
  /// **'Zwischenfrucht setzen'**
  String get surveySetCatchCrop;

  /// No description provided for @surveySetTillage.
  ///
  /// In de, this message translates to:
  /// **'Bodenbearbeitung setzen'**
  String get surveySetTillage;

  /// No description provided for @surveyCatchCropMissing.
  ///
  /// In de, this message translates to:
  /// **'Zwischenfrucht fehlt'**
  String get surveyCatchCropMissing;

  /// No description provided for @surveyPreviousCrop.
  ///
  /// In de, this message translates to:
  /// **'Vorfrucht {year}: {crop}'**
  String surveyPreviousCrop(int year, String crop);

  /// No description provided for @surveyAsLastYear.
  ///
  /// In de, this message translates to:
  /// **'Wie im Vorjahr'**
  String get surveyAsLastYear;

  /// No description provided for @surveyClear.
  ///
  /// In de, this message translates to:
  /// **'Auswahl aufheben'**
  String get surveyClear;

  /// No description provided for @surveyShortcutOpen.
  ///
  /// In de, this message translates to:
  /// **'Offene'**
  String get surveyShortcutOpen;

  /// No description provided for @surveyShortcut.
  ///
  /// In de, this message translates to:
  /// **'{name} · {chosen}/{total}'**
  String surveyShortcut(String name, int chosen, int total);

  /// No description provided for @surveyShortcutWithOpen.
  ///
  /// In de, this message translates to:
  /// **'{name} · {chosen}/{total} · {open} offen'**
  String surveyShortcutWithOpen(String name, int chosen, int total, int open);

  /// No description provided for @surveyShortcutHint.
  ///
  /// In de, this message translates to:
  /// **'{chosen} von {total} Schlägen gewählt, {open} noch offen'**
  String surveyShortcutHint(int chosen, int total, int open);

  /// No description provided for @surveyMarkOpen.
  ///
  /// In de, this message translates to:
  /// **'offen'**
  String get surveyMarkOpen;

  /// No description provided for @surveyMarkDone.
  ///
  /// In de, this message translates to:
  /// **'eingetragen'**
  String get surveyMarkDone;

  /// No description provided for @surveyMarkChosen.
  ///
  /// In de, this message translates to:
  /// **'ausgewählt'**
  String get surveyMarkChosen;

  /// No description provided for @surveyNoOutline.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Schlag fehlt auf der Karte. In der Liste zeigen} other{{count} Schläge fehlen auf der Karte. In der Liste zeigen}}'**
  String surveyNoOutline(int count);

  /// No description provided for @surveyNoOutlineFilter.
  ///
  /// In de, this message translates to:
  /// **'Nur Schläge ohne Umriss'**
  String get surveyNoOutlineFilter;

  /// No description provided for @surveyOverwriteTitle.
  ///
  /// In de, this message translates to:
  /// **'Schon etwas eingetragen'**
  String get surveyOverwriteTitle;

  /// No description provided for @surveyOverwriteBody.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Bei 1 von {total} Schlägen steht schon etwas anderes. „Überschreiben“ ersetzt es durch „{value}“.} other{Bei {count} von {total} Schlägen steht schon etwas anderes. „Überschreiben“ ersetzt es durch „{value}“.}}'**
  String surveyOverwriteBody(int count, int total, String value);

  /// No description provided for @surveyOverwrite.
  ///
  /// In de, this message translates to:
  /// **'Überschreiben'**
  String get surveyOverwrite;

  /// No description provided for @surveyOnlyEmpty.
  ///
  /// In de, this message translates to:
  /// **'Nur leere füllen ({count})'**
  String surveyOnlyEmpty(int count);

  /// No description provided for @surveyNothingToChange.
  ///
  /// In de, this message translates to:
  /// **'Das steht dort schon überall.'**
  String get surveyNothingToChange;

  /// No description provided for @surveyCropsNeedUpdate.
  ///
  /// In de, this message translates to:
  /// **'Die Kultur lässt sich hier erst nach einem Update des Servers eintragen, bis dahin im Schlag selbst.'**
  String get surveyCropsNeedUpdate;

  /// No description provided for @catchCropNone.
  ///
  /// In de, this message translates to:
  /// **'Keine Zwischenfrucht'**
  String get catchCropNone;

  /// No description provided for @catchCropFrozen.
  ///
  /// In de, this message translates to:
  /// **'abgefrorene Nichtleguminose'**
  String get catchCropFrozen;

  /// No description provided for @catchCropAutumn.
  ///
  /// In de, this message translates to:
  /// **'Herbst-eingearb. Nichtlegumin.'**
  String get catchCropAutumn;

  /// No description provided for @catchCropSpring.
  ///
  /// In de, this message translates to:
  /// **'Frühjahr-eingearb. Nichtlegumin.'**
  String get catchCropSpring;

  /// No description provided for @catchCropLegumeFrozen.
  ///
  /// In de, this message translates to:
  /// **'abgefrorene Leguminose'**
  String get catchCropLegumeFrozen;

  /// No description provided for @catchCropLegumeAutumn.
  ///
  /// In de, this message translates to:
  /// **'Herbst-eingearb. Leguminose'**
  String get catchCropLegumeAutumn;

  /// No description provided for @catchCropHalfLegumeSpring.
  ///
  /// In de, this message translates to:
  /// **'Frühjahr-eingearb. 50%-Leguminose'**
  String get catchCropHalfLegumeSpring;

  /// No description provided for @catchCropLegumeSpring.
  ///
  /// In de, this message translates to:
  /// **'Frühjahr-eingearb. Leguminose'**
  String get catchCropLegumeSpring;

  /// No description provided for @catchCropFodder.
  ///
  /// In de, this message translates to:
  /// **'Futter-Nichtleguminose'**
  String get catchCropFodder;

  /// No description provided for @catchCropLegumeFodder.
  ///
  /// In de, this message translates to:
  /// **'Futterleguminose'**
  String get catchCropLegumeFodder;

  /// No description provided for @trainingBow.
  ///
  /// In de, this message translates to:
  /// **'Bogen (Flach- und Halbbogen)'**
  String get trainingBow;

  /// No description provided for @benchmarkOnlyTraining.
  ///
  /// In de, this message translates to:
  /// **'nur {training}'**
  String benchmarkOnlyTraining(String training);

  /// No description provided for @benchmarkOthersShort.
  ///
  /// In de, this message translates to:
  /// **'andere Median {median} ({farms} Betriebe)'**
  String benchmarkOthersShort(String median, int farms);

  /// No description provided for @benchmarkTrainingHint.
  ///
  /// In de, this message translates to:
  /// **'Die Zeilen „nur …“ zählen die Schläge mit dieser Erziehung im Weinjahr (Schlagbeschreibung).'**
  String get benchmarkTrainingHint;

  /// No description provided for @cadastreTitle.
  ///
  /// In de, this message translates to:
  /// **'Flurstücke'**
  String get cadastreTitle;

  /// No description provided for @cadastreHint.
  ///
  /// In de, this message translates to:
  /// **'Gemarkungen laden oder nach Teilungen neu laden'**
  String get cadastreHint;

  /// No description provided for @cadastreIntro.
  ///
  /// In de, this message translates to:
  /// **'Flurstücke mit Umriss kommen vom Vermessungsamt Rheinland-Pfalz. Gemarkungen aus dem Agrarantrag lädt die Schlagkartei von selbst. Hier laden Sie weitere oder holen nach Teilungen den neuen Stand.'**
  String get cadastreIntro;

  /// No description provided for @cadastreSearch.
  ///
  /// In de, this message translates to:
  /// **'Gemarkung suchen'**
  String get cadastreSearch;

  /// No description provided for @cadastreSearchHint.
  ///
  /// In de, this message translates to:
  /// **'Namen eintippen und aus der Liste wählen'**
  String get cadastreSearchHint;

  /// No description provided for @cadastreLoad.
  ///
  /// In de, this message translates to:
  /// **'Laden'**
  String get cadastreLoad;

  /// No description provided for @cadastreReload.
  ///
  /// In de, this message translates to:
  /// **'Neu laden'**
  String get cadastreReload;

  /// No description provided for @cadastreNone.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Gemarkung geladen.'**
  String get cadastreNone;

  /// No description provided for @cadastreStored.
  ///
  /// In de, this message translates to:
  /// **'{count} Flurstücke · Stand {date}'**
  String cadastreStored(int count, String date);

  /// No description provided for @cadastreResult.
  ///
  /// In de, this message translates to:
  /// **'{name}: {parcels} Flurstücke geladen, {removed} weggefallen'**
  String cadastreResult(String name, int parcels, int removed);

  /// No description provided for @cadastreNotFound.
  ///
  /// In de, this message translates to:
  /// **'Diese Gemarkung kennt das Vermessungsamt nicht.'**
  String get cadastreNotFound;

  /// No description provided for @cadastreUnreachable.
  ///
  /// In de, this message translates to:
  /// **'Das Vermessungsamt ist gerade nicht erreichbar. Bitte später noch einmal versuchen.'**
  String get cadastreUnreachable;

  /// No description provided for @serverStorageBox.
  ///
  /// In de, this message translates to:
  /// **'Hetzner Storage Box'**
  String get serverStorageBox;

  /// No description provided for @serverOtherTarget.
  ///
  /// In de, this message translates to:
  /// **'Anderes Ziel'**
  String get serverOtherTarget;

  /// No description provided for @serverBoxUser.
  ///
  /// In de, this message translates to:
  /// **'Benutzerkennung der Storage Box'**
  String get serverBoxUser;

  /// No description provided for @serverBoxUserHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. u12345, steht im Hetzner-Kundenkonto bei der Storage Box'**
  String get serverBoxUserHint;

  /// No description provided for @serverBoxPassword.
  ///
  /// In de, this message translates to:
  /// **'Passwort der Storage Box'**
  String get serverBoxPassword;

  /// No description provided for @serverBoxHint.
  ///
  /// In de, this message translates to:
  /// **'Vorher im Hetzner-Kundenkonto bei der Storage Box „SSH-Unterstützung“ und „Externe Erreichbarkeit“ einschalten. Das Passwort der Box braucht der Server nur einmal, um seinen Schlüssel dort zu hinterlegen. Gespeichert wird es nicht.'**
  String get serverBoxHint;

  /// No description provided for @serverBoxConnect.
  ///
  /// In de, this message translates to:
  /// **'Verbinden und Probesicherung'**
  String get serverBoxConnect;

  /// No description provided for @serverBoxMissing.
  ///
  /// In de, this message translates to:
  /// **'Tragen Sie Benutzerkennung und Passwort der Storage Box ein.'**
  String get serverBoxMissing;

  /// No description provided for @serverUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Geht erst, wenn der Helfer auf dem Server läuft (siehe oben).'**
  String get serverUnavailable;

  /// No description provided for @serverRefresh.
  ///
  /// In de, this message translates to:
  /// **'Neu laden'**
  String get serverRefresh;

  /// No description provided for @farmSwitchTitle.
  ///
  /// In de, this message translates to:
  /// **'Betrieb'**
  String get farmSwitchTitle;

  /// No description provided for @farmAdd.
  ///
  /// In de, this message translates to:
  /// **'Weiteren Betrieb hinzufügen'**
  String get farmAdd;

  /// No description provided for @farmAddHint.
  ///
  /// In de, this message translates to:
  /// **'Scannen Sie den Anmeldecode des anderen Betriebs. Der bisherige Betrieb bleibt auf diesem Gerät angemeldet.'**
  String get farmAddHint;

  /// No description provided for @farmPending.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Eintrag nicht gesendet} other{{count} Einträge nicht gesendet}}'**
  String farmPending(int count);

  /// No description provided for @farmSwitching.
  ///
  /// In de, this message translates to:
  /// **'Betrieb wird gewechselt …'**
  String get farmSwitching;

  /// No description provided for @farmSwitchBlocked.
  ///
  /// In de, this message translates to:
  /// **'Bitte zuerst die laufende Arbeit beenden, dann den Betrieb wechseln.'**
  String get farmSwitchBlocked;

  /// No description provided for @farmAlreadyAdded.
  ///
  /// In de, this message translates to:
  /// **'{farm} ist auf diesem Gerät schon angemeldet. Wechseln Sie unter Mehr → Betrieb.'**
  String farmAlreadyAdded(String farm);

  /// No description provided for @farmRemovedRevoked.
  ///
  /// In de, this message translates to:
  /// **'{farm} hat dieses Gerät abgemeldet. Die Daten dieses Betriebs wurden vom Gerät gelöscht.'**
  String farmRemovedRevoked(String farm);

  /// No description provided for @farmRemovedLoggedOut.
  ///
  /// In de, this message translates to:
  /// **'Von {farm} abgemeldet.'**
  String farmRemovedLoggedOut(String farm);

  /// No description provided for @logoutFarmBody.
  ///
  /// In de, this message translates to:
  /// **'Die Daten von {farm} auf diesem Gerät werden gelöscht. Die anderen Betriebe bleiben angemeldet.'**
  String logoutFarmBody(String farm);

  /// No description provided for @entryNotFound.
  ///
  /// In de, this message translates to:
  /// **'Nicht gefunden. Vielleicht wurde der Eintrag gelöscht oder der Link ist veraltet.'**
  String get entryNotFound;

  /// No description provided for @entryNotFoundBack.
  ///
  /// In de, this message translates to:
  /// **'Zurück'**
  String get entryNotFoundBack;

  /// No description provided for @errorInvalidInput.
  ///
  /// In de, this message translates to:
  /// **'Der Server hat die Eingabe nicht angenommen. Bitte prüfen, ob ein Feld zu lang ist oder eine Zahl nicht passt.'**
  String get errorInvalidInput;

  /// No description provided for @errorModuleOff.
  ///
  /// In de, this message translates to:
  /// **'Dieser Bereich ist ausgeschaltet (Einstellungen → Module).'**
  String get errorModuleOff;

  /// No description provided for @errorDemoLocked.
  ///
  /// In de, this message translates to:
  /// **'In der öffentlichen Demo ist das gesperrt.'**
  String get errorDemoLocked;

  /// No description provided for @errorDemoFull.
  ///
  /// In de, this message translates to:
  /// **'Die Demo nimmt heute nichts mehr an. Morgen geht es weiter.'**
  String get errorDemoFull;

  /// No description provided for @demoNotice.
  ///
  /// In de, this message translates to:
  /// **'Öffentliche Demo: Bitte keine echten Daten eintragen. Alle Besucher sehen sie, nachts wird alles zurückgesetzt.'**
  String get demoNotice;

  /// No description provided for @discardTitle.
  ///
  /// In de, this message translates to:
  /// **'Eingaben verwerfen?'**
  String get discardTitle;

  /// No description provided for @discardBody.
  ///
  /// In de, this message translates to:
  /// **'Was Sie eingegeben haben, ist noch nicht gespeichert.'**
  String get discardBody;

  /// No description provided for @discardKeep.
  ///
  /// In de, this message translates to:
  /// **'Weiter bearbeiten'**
  String get discardKeep;

  /// No description provided for @discardConfirm.
  ///
  /// In de, this message translates to:
  /// **'Verwerfen'**
  String get discardConfirm;

  /// No description provided for @plotYearInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte ein Jahr zwischen 1900 und 2100 eingeben.'**
  String get plotYearInvalid;

  /// No description provided for @plotRowCountInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte eine ganze Zahl ab 1 eingeben.'**
  String get plotRowCountInvalid;

  /// No description provided for @plotSpacingInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte eine Zahl in Metern eingeben, z. B. 2,0.'**
  String get plotSpacingInvalid;

  /// No description provided for @plotAzimuthInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte eine Gradzahl von 0 bis unter 360 eingeben.'**
  String get plotAzimuthInvalid;

  /// No description provided for @plotParcelsMissing.
  ///
  /// In de, this message translates to:
  /// **'Bitte mindestens ein Flurstück wählen.'**
  String get plotParcelsMissing;

  /// No description provided for @sprayValueTooLarge.
  ///
  /// In de, this message translates to:
  /// **'Der Wert ist sehr groß. Bitte prüfen.'**
  String get sprayValueTooLarge;

  /// No description provided for @liveNoTaskHint.
  ///
  /// In de, this message translates to:
  /// **'Ohne Aufgabe. Die Betriebsleitung kann die Aufgabe später dazu anlegen.'**
  String get liveNoTaskHint;

  /// No description provided for @liveWhichTask.
  ///
  /// In de, this message translates to:
  /// **'Woran arbeiten Sie?'**
  String get liveWhichTask;

  /// No description provided for @workWithoutTask.
  ///
  /// In de, this message translates to:
  /// **'Ohne Aufgabe'**
  String get workWithoutTask;

  /// No description provided for @liveNeedsRecordHint.
  ///
  /// In de, this message translates to:
  /// **'Zu dieser Arbeit gehört eine Aufzeichnung. Wählen Sie eine Aufgabe oder legen Sie nach der Arbeit eine dazu an.'**
  String get liveNeedsRecordHint;

  /// No description provided for @workAddTask.
  ///
  /// In de, this message translates to:
  /// **'Aufgabe dazu anlegen'**
  String get workAddTask;

  /// No description provided for @workBookedToTask.
  ///
  /// In de, this message translates to:
  /// **'Aufgabe angelegt und die Arbeit ihr zugeordnet.'**
  String get workBookedToTask;

  /// No description provided for @productAddNew.
  ///
  /// In de, this message translates to:
  /// **'Neu hinzufügen'**
  String get productAddNew;

  /// No description provided for @productAddOffline.
  ///
  /// In de, this message translates to:
  /// **'Neue Mittel lassen sich nur mit Verbindung zum Server anlegen. Ihre Eingaben bleiben erhalten.'**
  String get productAddOffline;

  /// No description provided for @productDensity.
  ///
  /// In de, this message translates to:
  /// **'Dichte (kg je Liter)'**
  String get productDensity;

  /// No description provided for @productDensityHint.
  ///
  /// In de, this message translates to:
  /// **'Steht auf dem Datenblatt, z. B. 1,28 für AHL. Damit wird die Menge in kg in Liter umgerechnet.'**
  String get productDensityHint;

  /// No description provided for @productDensityMissing.
  ///
  /// In de, this message translates to:
  /// **'Dichte fehlt: kg lassen sich nicht in Liter umrechnen, der Verbrauch geht nicht vom Lager ab.'**
  String get productDensityMissing;

  /// No description provided for @productDensityEnter.
  ///
  /// In de, this message translates to:
  /// **'Dichte eintragen'**
  String get productDensityEnter;

  /// No description provided for @productDensityShort.
  ///
  /// In de, this message translates to:
  /// **'Dichte fehlt'**
  String get productDensityShort;

  /// No description provided for @productPiecesNoStock.
  ///
  /// In de, this message translates to:
  /// **'In Stück geführt: kg lassen sich nicht umrechnen, der Verbrauch geht nicht vom Lager ab.'**
  String get productPiecesNoStock;

  /// No description provided for @needTitle.
  ///
  /// In de, this message translates to:
  /// **'Materialbedarf'**
  String get needTitle;

  /// No description provided for @needOpenPlots.
  ///
  /// In de, this message translates to:
  /// **'Für alle Schläge, die noch keine Aufzeichnung haben.'**
  String get needOpenPlots;

  /// No description provided for @needNeeded.
  ///
  /// In de, this message translates to:
  /// **'Gebraucht'**
  String get needNeeded;

  /// No description provided for @needStock.
  ///
  /// In de, this message translates to:
  /// **'Im Lager'**
  String get needStock;

  /// No description provided for @needOthers.
  ///
  /// In de, this message translates to:
  /// **'Für andere offene Aufgaben'**
  String get needOthers;

  /// No description provided for @needToBuy.
  ///
  /// In de, this message translates to:
  /// **'Noch zu kaufen'**
  String get needToBuy;

  /// No description provided for @needEnough.
  ///
  /// In de, this message translates to:
  /// **'Nichts, Bestand reicht'**
  String get needEnough;

  /// No description provided for @needOthersIncomplete.
  ///
  /// In de, this message translates to:
  /// **'Der Bedarf anderer Düngungen fehlt hier, weil die Dichte fehlt.'**
  String get needOthersIncomplete;

  /// No description provided for @fertStockUnit.
  ///
  /// In de, this message translates to:
  /// **'Einheit im Lager'**
  String get fertStockUnit;

  /// No description provided for @stockFromFertRecord.
  ///
  /// In de, this message translates to:
  /// **'aus Düngeaufzeichnung'**
  String get stockFromFertRecord;

  /// No description provided for @priceTitle.
  ///
  /// In de, this message translates to:
  /// **'Feste Preise'**
  String get priceTitle;

  /// No description provided for @priceHint.
  ///
  /// In de, this message translates to:
  /// **'Gilt, solange für das Mittel noch kein Einkauf mit Preis gebucht ist. Ein Einkaufspreis geht immer vor.'**
  String get priceHint;

  /// No description provided for @priceNone.
  ///
  /// In de, this message translates to:
  /// **'Kein fester Preis hinterlegt'**
  String get priceNone;

  /// No description provided for @priceMissing.
  ///
  /// In de, this message translates to:
  /// **'Preis fehlt'**
  String get priceMissing;

  /// No description provided for @priceMissingHint.
  ///
  /// In de, this message translates to:
  /// **'Ohne Preis fehlt dieses Mittel in den Kosten. Tragen Sie einen festen Preis ein oder buchen Sie den Einkauf mit Preis.'**
  String get priceMissingHint;

  /// No description provided for @priceAdd.
  ///
  /// In de, this message translates to:
  /// **'Preis hinzufügen'**
  String get priceAdd;

  /// No description provided for @priceEdit.
  ///
  /// In de, this message translates to:
  /// **'Preis ändern'**
  String get priceEdit;

  /// No description provided for @priceExists.
  ///
  /// In de, this message translates to:
  /// **'Für diesen Tag gibt es schon einen Preis.'**
  String get priceExists;

  /// No description provided for @needPackages.
  ///
  /// In de, this message translates to:
  /// **'{quantity} ({count} × {size})'**
  String needPackages(String quantity, int count, String size);

  /// No description provided for @priceLabel.
  ///
  /// In de, this message translates to:
  /// **'Preis (€ je {unit})'**
  String priceLabel(String unit);

  /// No description provided for @reportProductsWithoutDensity.
  ///
  /// In de, this message translates to:
  /// **'{count} Dünger ohne Dichte: Menge und Kosten fehlen – Kosten unvollständig'**
  String reportProductsWithoutDensity(int count);

  /// No description provided for @treatBranch.
  ///
  /// In de, this message translates to:
  /// **'Wofür?'**
  String get treatBranch;

  /// No description provided for @treatHarvest.
  ///
  /// In de, this message translates to:
  /// **'Ernte {year}'**
  String treatHarvest(int year);

  /// No description provided for @treatMoreCrops.
  ///
  /// In de, this message translates to:
  /// **'Weitere Kultur …'**
  String get treatMoreCrops;

  /// No description provided for @treatNoneGrown.
  ///
  /// In de, this message translates to:
  /// **'Für die Ernte {year} ist auf keinem Acker eine Kultur eingetragen.'**
  String treatNoneGrown(int year);

  /// No description provided for @treatNoCrop.
  ///
  /// In de, this message translates to:
  /// **'Ohne Kultur für die Ernte {year} und deshalb nicht in der Auswahl: {plots}'**
  String treatNoCrop(int year, String plots);

  /// No description provided for @treatEnterCrops.
  ///
  /// In de, this message translates to:
  /// **'Kulturen eintragen'**
  String get treatEnterCrops;

  /// No description provided for @treatPlotMismatch.
  ///
  /// In de, this message translates to:
  /// **'Passt nicht zur Auswahl oben: {plots}'**
  String treatPlotMismatch(String plots);

  /// No description provided for @treatProductMismatch.
  ///
  /// In de, this message translates to:
  /// **'Für die gewählte Kultur nicht zugelassen: {products}'**
  String treatProductMismatch(String products);

  /// No description provided for @treatRemove.
  ///
  /// In de, this message translates to:
  /// **'Entfernen'**
  String get treatRemove;

  /// No description provided for @treatCropChanged.
  ///
  /// In de, this message translates to:
  /// **'{plot}: Geplant war {planned}, jetzt gilt {crop}. Bitte prüfen.'**
  String treatCropChanged(String plot, String planned, String crop);

  /// No description provided for @pickFitting.
  ///
  /// In de, this message translates to:
  /// **'Nur zugelassen für {crops}'**
  String pickFitting(String crops);

  /// No description provided for @pickSome.
  ///
  /// In de, this message translates to:
  /// **'nicht für jede gewählte Kultur zugelassen'**
  String get pickSome;

  /// No description provided for @pickNone.
  ///
  /// In de, this message translates to:
  /// **'für die gewählte Kultur nicht zugelassen'**
  String get pickNone;

  /// No description provided for @pickUnknown.
  ///
  /// In de, this message translates to:
  /// **'Zulassung für die Kultur nicht geprüft'**
  String get pickUnknown;

  /// No description provided for @bbchPlanned.
  ///
  /// In de, this message translates to:
  /// **'BBCH erwartet (optional)'**
  String get bbchPlanned;

  /// No description provided for @bbchPick.
  ///
  /// In de, this message translates to:
  /// **'BBCH-Stadium wählen'**
  String get bbchPick;

  /// No description provided for @bbchScaleVine.
  ///
  /// In de, this message translates to:
  /// **'Weinrebe'**
  String get bbchScaleVine;

  /// No description provided for @bbchScaleBeet.
  ///
  /// In de, this message translates to:
  /// **'Rübe'**
  String get bbchScaleBeet;

  /// No description provided for @bbchScaleRape.
  ///
  /// In de, this message translates to:
  /// **'Raps'**
  String get bbchScaleRape;

  /// No description provided for @bbchScalePotato.
  ///
  /// In de, this message translates to:
  /// **'Kartoffel'**
  String get bbchScalePotato;

  /// No description provided for @bbchScaleGeneral.
  ///
  /// In de, this message translates to:
  /// **'Allgemeine Skala'**
  String get bbchScaleGeneral;

  /// No description provided for @bbchScaleLabel.
  ///
  /// In de, this message translates to:
  /// **'Skala: {scale}'**
  String bbchScaleLabel(String scale);

  /// No description provided for @bbchNotListed.
  ///
  /// In de, this message translates to:
  /// **'{code} ist in der Skala „{scale}“ nicht beschrieben.'**
  String bbchNotListed(String code, String scale);

  /// No description provided for @bbchSeveral.
  ///
  /// In de, this message translates to:
  /// **'Skala nach der größten Fläche ({crop}). Das Stadium gilt für alle Schläge; bei verschiedenen Stadien bitte getrennt erfassen.'**
  String bbchSeveral(String crop);

  /// No description provided for @bbchSource.
  ///
  /// In de, this message translates to:
  /// **'Nach der BBCH-Monografie (JKI 2018), gekürzt'**
  String get bbchSource;

  /// No description provided for @rulesCrop.
  ///
  /// In de, this message translates to:
  /// **'Zulassung für {crop}'**
  String rulesCrop(String crop);

  /// No description provided for @rulesPick.
  ///
  /// In de, this message translates to:
  /// **'Anwendung gegen'**
  String get rulesPick;

  /// No description provided for @rulesPickNone.
  ///
  /// In de, this message translates to:
  /// **'nicht gewählt'**
  String get rulesPickNone;

  /// No description provided for @rulesDiffer.
  ///
  /// In de, this message translates to:
  /// **'Je nach Schaderreger verschieden, bitte wählen:'**
  String get rulesDiffer;

  /// No description provided for @rulesMoreUses.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{und 1 weitere Anwendung} other{und {count} weitere Anwendungen}}'**
  String rulesMoreUses(int count);

  /// No description provided for @rulesConditions.
  ///
  /// In de, this message translates to:
  /// **'Anwendungsbestimmungen'**
  String get rulesConditions;

  /// No description provided for @rulesConditionsMore.
  ///
  /// In de, this message translates to:
  /// **'Je nach Anwendung kommen weitere hinzu.'**
  String get rulesConditionsMore;

  /// No description provided for @rulesOther.
  ///
  /// In de, this message translates to:
  /// **'Weitere Auflagen ({count})'**
  String rulesOther(int count);

  /// No description provided for @rulesDetails.
  ///
  /// In de, this message translates to:
  /// **'Alle Angaben'**
  String get rulesDetails;

  /// No description provided for @rulesNoUse.
  ///
  /// In de, this message translates to:
  /// **'Für {crop} ist keine Anwendung zugelassen.'**
  String rulesNoUse(String crop);

  /// No description provided for @rulesUnchecked.
  ///
  /// In de, this message translates to:
  /// **'Nicht geprüft: {what}'**
  String rulesUnchecked(String what);

  /// No description provided for @rulesFooter.
  ///
  /// In de, this message translates to:
  /// **'Maßgeblich ist die Gebrauchsanleitung. Nie geprüft werden Abstände, Vorgaben zu Fruchtfolge und Wirkstoffen, sonstige Auflagen und Anwendungen, die nicht in der Schlagkartei stehen.'**
  String get rulesFooter;

  /// No description provided for @uncheckedUses.
  ///
  /// In de, this message translates to:
  /// **'Zulassung (keine BVL-Angaben zu den Anwendungen)'**
  String get uncheckedUses;

  /// No description provided for @uncheckedCrop.
  ///
  /// In de, this message translates to:
  /// **'Schläge ohne Kultur'**
  String get uncheckedCrop;

  /// No description provided for @uncheckedDose.
  ///
  /// In de, this message translates to:
  /// **'Aufwand (keine vergleichbare Angabe)'**
  String get uncheckedDose;

  /// No description provided for @uncheckedStage.
  ///
  /// In de, this message translates to:
  /// **'BBCH-Stadium (nicht eingetragen)'**
  String get uncheckedStage;

  /// No description provided for @uncheckedCount.
  ///
  /// In de, this message translates to:
  /// **'Zahl der Anwendungen (keine Höchstzahl in den Daten)'**
  String get uncheckedCount;

  /// No description provided for @uncheckedHistory.
  ///
  /// In de, this message translates to:
  /// **'Zahl und Abstand der Anwendungen (Aufzeichnungen hier nicht verfügbar)'**
  String get uncheckedHistory;

  /// No description provided for @uncheckedInterval.
  ///
  /// In de, this message translates to:
  /// **'Abstand der Anwendungen'**
  String get uncheckedInterval;

  /// No description provided for @uncheckedPerInfestation.
  ///
  /// In de, this message translates to:
  /// **'Höchstzahl je Befall'**
  String get uncheckedPerInfestation;

  /// No description provided for @uncheckedPerYear.
  ///
  /// In de, this message translates to:
  /// **'Höchstmenge je Kultur oder Jahr'**
  String get uncheckedPerYear;

  /// No description provided for @uncheckedDate.
  ///
  /// In de, this message translates to:
  /// **'Auflage mit Datum'**
  String get uncheckedDate;

  /// No description provided for @aspectDose.
  ///
  /// In de, this message translates to:
  /// **'Aufwand'**
  String get aspectDose;

  /// No description provided for @aspectStage.
  ///
  /// In de, this message translates to:
  /// **'BBCH'**
  String get aspectStage;

  /// No description provided for @aspectCount.
  ///
  /// In de, this message translates to:
  /// **'Zahl der Anwendungen'**
  String get aspectCount;

  /// No description provided for @aspectInterval.
  ///
  /// In de, this message translates to:
  /// **'Abstand'**
  String get aspectInterval;

  /// No description provided for @aspectCalendar.
  ///
  /// In de, this message translates to:
  /// **'Zeitraum'**
  String get aspectCalendar;

  /// No description provided for @warnCount.
  ///
  /// In de, this message translates to:
  /// **'{product}: Mit dieser sind es {count} Anwendungen, zugelassen sind höchstens {max} ({plots}). Gezählt ist nur, was in der Schlagkartei steht.'**
  String warnCount(String product, int count, int max, String plots);

  /// No description provided for @warnInterval.
  ///
  /// In de, this message translates to:
  /// **'{product}: Der Mindestabstand von {interval} zu einer anderen erfassten Anwendung ist nicht eingehalten ({plots}).'**
  String warnInterval(String product, String interval, String plots);

  /// No description provided for @warnClosed.
  ///
  /// In de, this message translates to:
  /// **'{product}: Der Tag liegt in der Sperrzeit. {code}: {text}'**
  String warnClosed(String product, String code, String text);

  /// No description provided for @warnConditional.
  ///
  /// In de, this message translates to:
  /// **'{product}: Bitte prüfen, ob das auf die Fläche zutrifft. {code}: {text}'**
  String warnConditional(String product, String code, String text);

  /// No description provided for @warnDepends.
  ///
  /// In de, this message translates to:
  /// **'{product}: Nicht für jeden Schaderreger so zugelassen ({aspects}). Bitte am Mittel die Anwendung wählen.'**
  String warnDepends(String product, String aspects);

  /// No description provided for @useCount.
  ///
  /// In de, this message translates to:
  /// **'max. {count} je Kultur oder Jahr'**
  String useCount(int count);

  /// No description provided for @usePerInfestation.
  ///
  /// In de, this message translates to:
  /// **'max. {count} je Befall'**
  String usePerInfestation(int count);

  /// No description provided for @useMaxAmount.
  ///
  /// In de, this message translates to:
  /// **'max. {amount} je Kultur oder Jahr'**
  String useMaxAmount(String amount);

  /// No description provided for @useAnyStage.
  ///
  /// In de, this message translates to:
  /// **'BBCH ohne Angabe'**
  String get useAnyStage;

  /// No description provided for @sourceBbch.
  ///
  /// In de, this message translates to:
  /// **'BBCH-Stadien'**
  String get sourceBbch;

  /// No description provided for @fertSkippedAsk.
  ///
  /// In de, this message translates to:
  /// **'Hier passen mehrere Einträge. Bitte auswählen und die Einheit anlegen:'**
  String get fertSkippedAsk;

  /// No description provided for @fertSkippedCreate.
  ///
  /// In de, this message translates to:
  /// **'Anlegen'**
  String get fertSkippedCreate;

  /// No description provided for @fertSkippedCreated.
  ///
  /// In de, this message translates to:
  /// **'Angelegt'**
  String get fertSkippedCreated;

  /// No description provided for @fertNeedsMissing.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Einheit aus Erntejahr {year} fehlt noch} other{{count} Einheiten aus Erntejahr {year} fehlen noch}}'**
  String fertNeedsMissing(int count, int year);

  /// No description provided for @fertNeedsMissingConfirm.
  ///
  /// In de, this message translates to:
  /// **'Diese Einheiten übernehmen? Vorhandene bleiben unverändert.'**
  String get fertNeedsMissingConfirm;

  /// No description provided for @purposeTitle.
  ///
  /// In de, this message translates to:
  /// **'Verwendungszweck'**
  String get purposeTitle;

  /// No description provided for @purposeNone.
  ///
  /// In de, this message translates to:
  /// **'Nicht angegeben'**
  String get purposeNone;

  /// No description provided for @purposeMissing.
  ///
  /// In de, this message translates to:
  /// **'Verwendungszweck nicht angegeben'**
  String get purposeMissing;

  /// No description provided for @purposeHint.
  ///
  /// In de, this message translates to:
  /// **'Manche Mittel sind nur für einen Zweck zugelassen. Ohne Angabe kann die App das nicht prüfen.'**
  String get purposeHint;

  /// No description provided for @purposeGrain.
  ///
  /// In de, this message translates to:
  /// **'Körnernutzung'**
  String get purposeGrain;

  /// No description provided for @purposeMaizeGrain.
  ///
  /// In de, this message translates to:
  /// **'Körnermais'**
  String get purposeMaizeGrain;

  /// No description provided for @purposeMaizeSilage.
  ///
  /// In de, this message translates to:
  /// **'Silomais'**
  String get purposeMaizeSilage;

  /// No description provided for @purposeMaizeFeed.
  ///
  /// In de, this message translates to:
  /// **'Futtermais'**
  String get purposeMaizeFeed;

  /// No description provided for @purposeSilage.
  ///
  /// In de, this message translates to:
  /// **'Silage'**
  String get purposeSilage;

  /// No description provided for @purposeCcm.
  ///
  /// In de, this message translates to:
  /// **'Corn-Cob-Mix (CCM)'**
  String get purposeCcm;

  /// No description provided for @purposeForage.
  ///
  /// In de, this message translates to:
  /// **'Futter'**
  String get purposeForage;

  /// No description provided for @purposeBiofuel.
  ///
  /// In de, this message translates to:
  /// **'Biokraftstoff'**
  String get purposeBiofuel;

  /// No description provided for @purposeSeed.
  ///
  /// In de, this message translates to:
  /// **'Saatguterzeugung'**
  String get purposeSeed;

  /// No description provided for @purposeSeedPotato.
  ///
  /// In de, this message translates to:
  /// **'Pflanzkartoffel'**
  String get purposeSeedPotato;

  /// No description provided for @purposeWare.
  ///
  /// In de, this message translates to:
  /// **'Speisekartoffel'**
  String get purposeWare;

  /// No description provided for @purposeProcessing.
  ///
  /// In de, this message translates to:
  /// **'Wirtschafts-/Industriekartoffel'**
  String get purposeProcessing;

  /// No description provided for @purposeStarch.
  ///
  /// In de, this message translates to:
  /// **'Stärkekartoffel'**
  String get purposeStarch;

  /// No description provided for @purposeQualityAb.
  ///
  /// In de, this message translates to:
  /// **'A-/B-Weizen'**
  String get purposeQualityAb;

  /// No description provided for @purposeQualityC.
  ///
  /// In de, this message translates to:
  /// **'C-Weizen'**
  String get purposeQualityC;

  /// No description provided for @purposeQualityE.
  ///
  /// In de, this message translates to:
  /// **'E-Weizen'**
  String get purposeQualityE;

  /// No description provided for @purposeBrewing.
  ///
  /// In de, this message translates to:
  /// **'Brauzwecke'**
  String get purposeBrewing;

  /// No description provided for @purposeWholecrop.
  ///
  /// In de, this message translates to:
  /// **'Ganzpflanzensilage (GPS)'**
  String get purposeWholecrop;

  /// No description provided for @purposeOil.
  ///
  /// In de, this message translates to:
  /// **'Samen-/Ölnutzung'**
  String get purposeOil;

  /// No description provided for @purposeFibre.
  ///
  /// In de, this message translates to:
  /// **'Fasernutzung'**
  String get purposeFibre;

  /// No description provided for @purposeWine.
  ///
  /// In de, this message translates to:
  /// **'Keltertraube'**
  String get purposeWine;

  /// No description provided for @usePurpose.
  ///
  /// In de, this message translates to:
  /// **'Zweck: {purposes}'**
  String usePurpose(String purposes);

  /// No description provided for @uncheckedPurpose.
  ///
  /// In de, this message translates to:
  /// **'Verwendungszweck (an der Kultur des Schlags nicht angegeben)'**
  String get uncheckedPurpose;

  /// No description provided for @uncheckedPurposeUnclear.
  ///
  /// In de, this message translates to:
  /// **'Verwendungszweck (die BVL-Angabe lässt offen, ob er passt)'**
  String get uncheckedPurposeUnclear;

  /// No description provided for @uncheckedPurposeData.
  ///
  /// In de, this message translates to:
  /// **'Verwendungszweck (in den Mitteldaten noch nicht enthalten)'**
  String get uncheckedPurposeData;

  /// No description provided for @warnPurpose.
  ///
  /// In de, this message translates to:
  /// **'{product}: für den Verwendungszweck auf {plots} nicht zugelassen. In den Daten steht: {limits}.'**
  String warnPurpose(String product, String plots, String limits);

  /// No description provided for @settingsTitle.
  ///
  /// In de, this message translates to:
  /// **'Einstellungen'**
  String get settingsTitle;

  /// No description provided for @settingsSectionAccount.
  ///
  /// In de, this message translates to:
  /// **'Mein Konto'**
  String get settingsSectionAccount;

  /// No description provided for @settingsSectionWork.
  ///
  /// In de, this message translates to:
  /// **'Arbeit und Auswahllisten'**
  String get settingsSectionWork;

  /// No description provided for @settingsSectionConnections.
  ///
  /// In de, this message translates to:
  /// **'Verbindungen und Server'**
  String get settingsSectionConnections;

  /// No description provided for @settingsFarm.
  ///
  /// In de, this message translates to:
  /// **'Betriebsdaten'**
  String get settingsFarm;

  /// No description provided for @settingsFarmHint.
  ///
  /// In de, this message translates to:
  /// **'Name, Anschrift, Weinbau oder Ackerbau'**
  String get settingsFarmHint;

  /// No description provided for @settingsModulesHint.
  ///
  /// In de, this message translates to:
  /// **'Bereiche ein- oder ausblenden, die der Betrieb nutzt'**
  String get settingsModulesHint;

  /// No description provided for @settingsUsersHint.
  ///
  /// In de, this message translates to:
  /// **'Mitarbeiter anlegen, Handys an- und abmelden'**
  String get settingsUsersHint;

  /// No description provided for @settingsWorkTypesHint.
  ///
  /// In de, this message translates to:
  /// **'Welche Arbeiten zur Auswahl stehen'**
  String get settingsWorkTypesHint;

  /// No description provided for @settingsAlertSubtypesHint.
  ///
  /// In de, this message translates to:
  /// **'Was beim Eintragen eines Hinweises zur Auswahl steht'**
  String get settingsAlertSubtypesHint;

  /// No description provided for @settingsCostRatesHint.
  ///
  /// In de, this message translates to:
  /// **'Kosten je Stunde für Personen und Maschinen'**
  String get settingsCostRatesHint;

  /// No description provided for @settingsResearchHint.
  ///
  /// In de, this message translates to:
  /// **'Mitmachen, ansehen oder beenden'**
  String get settingsResearchHint;

  /// No description provided for @settingsGuidance.
  ///
  /// In de, this message translates to:
  /// **'Lenksystem'**
  String get settingsGuidance;

  /// No description provided for @settingsMapsHint.
  ///
  /// In de, this message translates to:
  /// **'Für Schläge ohne Netz'**
  String get settingsMapsHint;

  /// No description provided for @settingsConnectorHint.
  ///
  /// In de, this message translates to:
  /// **'Claude oder ChatGPT mit eigenem Abo'**
  String get settingsConnectorHint;

  /// No description provided for @settingsSourcesHint.
  ///
  /// In de, this message translates to:
  /// **'Woher Karten und amtliche Daten kommen'**
  String get settingsSourcesHint;

  /// No description provided for @settingsChecklistHint.
  ///
  /// In de, this message translates to:
  /// **'Die ersten Schritte wieder auf der Übersicht'**
  String get settingsChecklistHint;

  /// No description provided for @settingsAdvanced.
  ///
  /// In de, this message translates to:
  /// **'Erweitert'**
  String get settingsAdvanced;

  /// No description provided for @settingsAdvancedHint.
  ///
  /// In de, this message translates to:
  /// **'Technische Werte, die kaum jemand braucht'**
  String get settingsAdvancedHint;

  /// No description provided for @settingsAdvancedNote.
  ///
  /// In de, this message translates to:
  /// **'Nur ändern, wenn Sie wissen, was Sie tun. Die Vorgaben passen für die meisten Betriebe.'**
  String get settingsAdvancedNote;

  /// No description provided for @settingsGpsHint.
  ///
  /// In de, this message translates to:
  /// **'Ab wann ein Schlag erkannt wird, Studienaufzeichnung'**
  String get settingsGpsHint;

  /// No description provided for @gpsMaxAccuracyHint.
  ///
  /// In de, this message translates to:
  /// **'Ungenauere Punkte zählen nicht. Größer: mehr Punkte, aber gröber.'**
  String get gpsMaxAccuracyHint;

  /// No description provided for @gpsBufferHint.
  ///
  /// In de, this message translates to:
  /// **'So weit über den Rand hinaus zählt es noch zum Schlag, z. B. beim Wenden.'**
  String get gpsBufferHint;

  /// No description provided for @gpsEnterPointsHint.
  ///
  /// In de, this message translates to:
  /// **'So viele Punkte hintereinander im Schlag, bis er erkannt ist.'**
  String get gpsEnterPointsHint;

  /// No description provided for @gpsEnterDwellHint.
  ///
  /// In de, this message translates to:
  /// **'So lange im Schlag, bis er erkannt ist. Verhindert, dass Vorbeifahren zählt.'**
  String get gpsEnterDwellHint;

  /// No description provided for @gpsExitAfterHint.
  ///
  /// In de, this message translates to:
  /// **'So lange außerhalb, bis der Schlag als verlassen gilt.'**
  String get gpsExitAfterHint;

  /// No description provided for @gpsIntervalHint.
  ///
  /// In de, this message translates to:
  /// **'Kürzer: genauere Fahrlinie, aber mehr Akku.'**
  String get gpsIntervalHint;

  /// No description provided for @gpsDistanceHint.
  ///
  /// In de, this message translates to:
  /// **'Spätestens nach diesem Weg kommt ein neuer Punkt. 0 schaltet das ab.'**
  String get gpsDistanceHint;

  /// No description provided for @gpsDefaultValue.
  ///
  /// In de, this message translates to:
  /// **'Vorgabe: {value}'**
  String gpsDefaultValue(String value);

  /// No description provided for @gpsDefaults.
  ///
  /// In de, this message translates to:
  /// **'Vorgaben eintragen'**
  String get gpsDefaults;

  /// No description provided for @gpsDefaultsEntered.
  ///
  /// In de, this message translates to:
  /// **'Vorgaben eingetragen. Zum Übernehmen noch speichern.'**
  String get gpsDefaultsEntered;

  /// No description provided for @listNoMatch.
  ///
  /// In de, this message translates to:
  /// **'Kein Eintrag passt zu dieser Auswahl.'**
  String get listNoMatch;

  /// No description provided for @plotsIntro.
  ///
  /// In de, this message translates to:
  /// **'Hier stehen Ihre Weinberge und Äcker mit Karte.'**
  String get plotsIntro;

  /// No description provided for @plotsIntroOthers.
  ///
  /// In de, this message translates to:
  /// **'Hier stehen die Schläge, sobald die Betriebsleitung sie anlegt.'**
  String get plotsIntroOthers;

  /// No description provided for @tasksIntro.
  ///
  /// In de, this message translates to:
  /// **'Hier planen Sie Arbeiten: was, auf welchem Schlag, bis wann und wer.'**
  String get tasksIntro;

  /// No description provided for @tasksIntroOthers.
  ///
  /// In de, this message translates to:
  /// **'Hier stehen Ihre Aufgaben, sobald die Betriebsleitung welche anlegt.'**
  String get tasksIntroOthers;

  /// No description provided for @workIntro.
  ///
  /// In de, this message translates to:
  /// **'Hier steht, was gemacht wurde: wer, wann und auf welchem Schlag.'**
  String get workIntro;

  /// No description provided for @applIntro.
  ///
  /// In de, this message translates to:
  /// **'Hier steht jede ausgebrachte Spritzung mit Mitteln, Menge und Schlägen.'**
  String get applIntro;

  /// No description provided for @productsIntro.
  ///
  /// In de, this message translates to:
  /// **'Hier stehen die Mittel und Dünger, die der Betrieb nutzt.'**
  String get productsIntro;

  /// No description provided for @machinesIntro.
  ///
  /// In de, this message translates to:
  /// **'Hier stehen Schlepper und Geräte mit Stunden, Mängeln und Wartung.'**
  String get machinesIntro;

  /// No description provided for @exportShort.
  ///
  /// In de, this message translates to:
  /// **'Exportieren'**
  String get exportShort;

  /// No description provided for @selectSearch.
  ///
  /// In de, this message translates to:
  /// **'Suchen'**
  String get selectSearch;

  /// No description provided for @selectNoMatch.
  ///
  /// In de, this message translates to:
  /// **'Nichts gefunden für „{query}“.'**
  String selectNoMatch(String query);

  /// No description provided for @selectMissing.
  ///
  /// In de, this message translates to:
  /// **'Nicht mehr in der Auswahl'**
  String get selectMissing;

  /// No description provided for @materialsTitle.
  ///
  /// In de, this message translates to:
  /// **'Mittel und Menge'**
  String get materialsTitle;

  /// No description provided for @materialsHint.
  ///
  /// In de, this message translates to:
  /// **'Kann leer bleiben. Was hier steht, sehen alle in der Aufgabe, und in der Aufzeichnung ist es schon eingetragen.'**
  String get materialsHint;

  /// No description provided for @materialsAddFertiliser.
  ///
  /// In de, this message translates to:
  /// **'Dünger hinzufügen'**
  String get materialsAddFertiliser;

  /// No description provided for @materialsLikeLast.
  ///
  /// In de, this message translates to:
  /// **'Wie letztes Mal ({date})'**
  String materialsLikeLast(String date);

  /// No description provided for @materialsSkipped.
  ///
  /// In de, this message translates to:
  /// **'Nicht übernommen, weil nicht mehr aktiv: {products}'**
  String materialsSkipped(String products);

  /// No description provided for @materialsInactive.
  ///
  /// In de, this message translates to:
  /// **'Dieses Mittel ist nicht mehr aktiv.'**
  String get materialsInactive;

  /// No description provided for @materialsNoCrop.
  ///
  /// In de, this message translates to:
  /// **'Keine Kultur eingetragen, deshalb nicht geprüft: {plots}'**
  String materialsNoCrop(String plots);

  /// No description provided for @materialsDropTitle.
  ///
  /// In de, this message translates to:
  /// **'Mittel entfernen?'**
  String get materialsDropTitle;

  /// No description provided for @materialsDropBody.
  ///
  /// In de, this message translates to:
  /// **'Zur neuen Arbeitsart passen die eingetragenen Mittel und Mengen nicht: {products}'**
  String materialsDropBody(String products);

  /// No description provided for @materialsDrop.
  ///
  /// In de, this message translates to:
  /// **'Entfernen und ändern'**
  String get materialsDrop;

  /// No description provided for @materialsErrorProduct.
  ///
  /// In de, this message translates to:
  /// **'Ein Mittel gibt es nicht mehr oder es ist nicht mehr aktiv. Bitte ein anderes wählen.'**
  String get materialsErrorProduct;

  /// No description provided for @materialsErrorFertiliser.
  ///
  /// In de, this message translates to:
  /// **'Zu einer Düngung gehören nur Dünger. Bitte das andere Mittel entfernen.'**
  String get materialsErrorFertiliser;

  /// No description provided for @materialsErrorWorkType.
  ///
  /// In de, this message translates to:
  /// **'Zu dieser Arbeitsart gehören keine Mittel. Bitte die Arbeitsart prüfen.'**
  String get materialsErrorWorkType;

  /// No description provided for @taskVersionConflict.
  ///
  /// In de, this message translates to:
  /// **'Jemand hat die Aufgabe inzwischen geändert. Bitte neu laden.'**
  String get taskVersionConflict;

  /// No description provided for @taskDraft.
  ///
  /// In de, this message translates to:
  /// **'Entwurf'**
  String get taskDraft;

  /// No description provided for @taskDraftHint.
  ///
  /// In de, this message translates to:
  /// **'Nur die Betriebsleitung sieht einen Entwurf. Erst nach dem Freigeben sehen ihn die anderen.'**
  String get taskDraftHint;

  /// No description provided for @taskDrafts.
  ///
  /// In de, this message translates to:
  /// **'Entwürfe'**
  String get taskDrafts;

  /// No description provided for @taskDraftsAll.
  ///
  /// In de, this message translates to:
  /// **'Alle {count} Entwürfe'**
  String taskDraftsAll(int count);

  /// No description provided for @taskReleased.
  ///
  /// In de, this message translates to:
  /// **'Aufgabe freigegeben'**
  String get taskReleased;

  /// No description provided for @taskMoreShareStage.
  ///
  /// In de, this message translates to:
  /// **'behandelter Anteil, BBCH'**
  String get taskMoreShareStage;

  /// No description provided for @taskMoreShare.
  ///
  /// In de, this message translates to:
  /// **'behandelter Anteil'**
  String get taskMoreShare;

  /// No description provided for @bbchExpected.
  ///
  /// In de, this message translates to:
  /// **'Erwartet war BBCH {stage}.'**
  String bbchExpected(String stage);

  /// No description provided for @reportSeasonLabel.
  ///
  /// In de, this message translates to:
  /// **'Saison'**
  String get reportSeasonLabel;

  /// No description provided for @taskFinish.
  ///
  /// In de, this message translates to:
  /// **'Erledigt'**
  String get taskFinish;

  /// No description provided for @finishPlotsPick.
  ///
  /// In de, this message translates to:
  /// **'Fertige Schläge wählen'**
  String get finishPlotsPick;

  /// No description provided for @finishPlotsNone.
  ///
  /// In de, this message translates to:
  /// **'Welche der {count} offenen Schläge sind fertig?'**
  String finishPlotsNone(int count);

  /// No description provided for @finishPlotsAll.
  ///
  /// In de, this message translates to:
  /// **'Alle {count} offenen Schläge'**
  String finishPlotsAll(int count);

  /// No description provided for @workTaskPlotsPick.
  ///
  /// In de, this message translates to:
  /// **'Aus {count} offenen Schlägen der Aufgabe wählen'**
  String workTaskPlotsPick(int count);

  /// No description provided for @finishTimesPerPlot.
  ///
  /// In de, this message translates to:
  /// **'Zeiten je Schlag eintragen'**
  String get finishTimesPerPlot;

  /// No description provided for @finishWithoutRecord.
  ///
  /// In de, this message translates to:
  /// **'Ohne Aufzeichnung speichern'**
  String get finishWithoutRecord;

  /// No description provided for @finishNextSpray.
  ///
  /// In de, this message translates to:
  /// **'Als Nächstes folgt die Aufzeichnung: BBCH, Beginn und was sonst noch fehlt.'**
  String get finishNextSpray;

  /// No description provided for @finishNextFertiliser.
  ///
  /// In de, this message translates to:
  /// **'Als Nächstes folgt die Aufzeichnung: Dünger und Menge.'**
  String get finishNextFertiliser;

  /// No description provided for @workTabOpen.
  ///
  /// In de, this message translates to:
  /// **'Offen'**
  String get workTabOpen;

  /// No description provided for @workTabDone.
  ///
  /// In de, this message translates to:
  /// **'Erledigt'**
  String get workTabDone;

  /// No description provided for @workTaskOf.
  ///
  /// In de, this message translates to:
  /// **'Aufgabe: {title}'**
  String workTaskOf(String title);

  /// No description provided for @harvestTitle.
  ///
  /// In de, this message translates to:
  /// **'Ernte'**
  String get harvestTitle;

  /// No description provided for @harvestModuleHint.
  ///
  /// In de, this message translates to:
  /// **'Fuhren mit Gewicht erfassen und sehen, was jeder Schlag gebracht hat'**
  String get harvestModuleHint;

  /// No description provided for @harvestAdd.
  ///
  /// In de, this message translates to:
  /// **'Fuhre eintragen'**
  String get harvestAdd;

  /// No description provided for @harvestEdit.
  ///
  /// In de, this message translates to:
  /// **'Fuhre ändern'**
  String get harvestEdit;

  /// No description provided for @harvestEditHint.
  ///
  /// In de, this message translates to:
  /// **'Die alte Fuhre bleibt als Storno erhalten.'**
  String get harvestEditHint;

  /// No description provided for @harvestGone.
  ///
  /// In de, this message translates to:
  /// **'Diese Fuhre wurde schon geändert oder gelöscht.'**
  String get harvestGone;

  /// No description provided for @harvestDelete.
  ///
  /// In de, this message translates to:
  /// **'Fuhre löschen'**
  String get harvestDelete;

  /// No description provided for @harvestDeleteHint.
  ///
  /// In de, this message translates to:
  /// **'Die Fuhre wird storniert und zählt nicht mehr mit.'**
  String get harvestDeleteHint;

  /// No description provided for @harvestLoads.
  ///
  /// In de, this message translates to:
  /// **'Fuhren'**
  String get harvestLoads;

  /// No description provided for @harvestLoadsCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Fuhre} other{{count} Fuhren}}'**
  String harvestLoadsCount(int count);

  /// No description provided for @harvestLoadNumber.
  ///
  /// In de, this message translates to:
  /// **'Fuhre {number}'**
  String harvestLoadNumber(int number);

  /// No description provided for @harvestEmpty.
  ///
  /// In de, this message translates to:
  /// **'Für dieses Erntejahr ist noch keine Fuhre eingetragen.'**
  String get harvestEmpty;

  /// No description provided for @harvestFrom.
  ///
  /// In de, this message translates to:
  /// **'Von welchen Schlägen'**
  String get harvestFrom;

  /// No description provided for @harvestSameAsLast.
  ///
  /// In de, this message translates to:
  /// **'Wie bei der letzten Fuhre: {plots}'**
  String harvestSameAsLast(String plots);

  /// No description provided for @harvestWhole.
  ///
  /// In de, this message translates to:
  /// **'Ganz'**
  String get harvestWhole;

  /// No description provided for @harvestPercent.
  ///
  /// In de, this message translates to:
  /// **'Prozent'**
  String get harvestPercent;

  /// No description provided for @harvestRows.
  ///
  /// In de, this message translates to:
  /// **'Zeilen'**
  String get harvestRows;

  /// No description provided for @harvestPercentOfPlot.
  ///
  /// In de, this message translates to:
  /// **'Anteil vom Schlag'**
  String get harvestPercentOfPlot;

  /// No description provided for @harvestRowsCount.
  ///
  /// In de, this message translates to:
  /// **'Zeilen geerntet'**
  String get harvestRowsCount;

  /// No description provided for @harvestRowsTotal.
  ///
  /// In de, this message translates to:
  /// **'Zeilen insgesamt'**
  String get harvestRowsTotal;

  /// No description provided for @harvestPercentInvalid.
  ///
  /// In de, this message translates to:
  /// **'Mehr als 0 bis 100'**
  String get harvestPercentInvalid;

  /// No description provided for @harvestRowsInvalid.
  ///
  /// In de, this message translates to:
  /// **'Mehr als 0, höchstens alle Zeilen'**
  String get harvestRowsInvalid;

  /// No description provided for @harvestRowsTotalInvalid.
  ///
  /// In de, this message translates to:
  /// **'Ganze Zahl eintragen'**
  String get harvestRowsTotalInvalid;

  /// No description provided for @harvestPartArea.
  ///
  /// In de, this message translates to:
  /// **'Geerntet: {area}'**
  String harvestPartArea(String area);

  /// No description provided for @harvestFinished.
  ///
  /// In de, this message translates to:
  /// **'Fertig abgeerntet'**
  String get harvestFinished;

  /// No description provided for @harvestFinishedHint.
  ///
  /// In de, this message translates to:
  /// **'Erst dann zählt der Ertrag je Hektar für den ganzen Schlag.'**
  String get harvestFinishedHint;

  /// No description provided for @harvestWeight.
  ///
  /// In de, this message translates to:
  /// **'Gewicht'**
  String get harvestWeight;

  /// No description provided for @harvestNetOnly.
  ///
  /// In de, this message translates to:
  /// **'Nur netto'**
  String get harvestNetOnly;

  /// No description provided for @harvestFullEmpty.
  ///
  /// In de, this message translates to:
  /// **'Voll und leer'**
  String get harvestFullEmpty;

  /// No description provided for @harvestNet.
  ///
  /// In de, this message translates to:
  /// **'Gewicht netto'**
  String get harvestNet;

  /// No description provided for @harvestGross.
  ///
  /// In de, this message translates to:
  /// **'Voll gewogen'**
  String get harvestGross;

  /// No description provided for @harvestTare.
  ///
  /// In de, this message translates to:
  /// **'Leer gewogen'**
  String get harvestTare;

  /// No description provided for @harvestNetIs.
  ///
  /// In de, this message translates to:
  /// **'Netto: {weight}'**
  String harvestNetIs(String weight);

  /// No description provided for @harvestWeightInvalid.
  ///
  /// In de, this message translates to:
  /// **'Gewicht in kg eintragen'**
  String get harvestWeightInvalid;

  /// No description provided for @harvestTareInvalid.
  ///
  /// In de, this message translates to:
  /// **'Muss kleiner sein als voll gewogen'**
  String get harvestTareInvalid;

  /// No description provided for @harvestMoreLoads.
  ///
  /// In de, this message translates to:
  /// **'Weitere Fuhre von denselben Schlägen'**
  String get harvestMoreLoads;

  /// No description provided for @harvestMoreLoadsHint.
  ///
  /// In de, this message translates to:
  /// **'Alle Fuhren hier kommen zusammen von den Schlägen und Teilen oben.'**
  String get harvestMoreLoadsHint;

  /// No description provided for @harvestLoadRemove.
  ///
  /// In de, this message translates to:
  /// **'Fuhre {number} entfernen'**
  String harvestLoadRemove(int number);

  /// No description provided for @harvestTotal.
  ///
  /// In de, this message translates to:
  /// **'Zusammen: {weight}'**
  String harvestTotal(String weight);

  /// No description provided for @harvestOechsle.
  ///
  /// In de, this message translates to:
  /// **'Oechsle'**
  String get harvestOechsle;

  /// No description provided for @harvestMoisture.
  ///
  /// In de, this message translates to:
  /// **'Feuchte'**
  String get harvestMoisture;

  /// No description provided for @harvestProtein.
  ///
  /// In de, this message translates to:
  /// **'Eiweiß'**
  String get harvestProtein;

  /// No description provided for @harvestSugar.
  ///
  /// In de, this message translates to:
  /// **'Zuckergehalt'**
  String get harvestSugar;

  /// No description provided for @harvestValueInvalid.
  ///
  /// In de, this message translates to:
  /// **'Zahl prüfen'**
  String get harvestValueInvalid;

  /// No description provided for @harvestSplit.
  ///
  /// In de, this message translates to:
  /// **'Aufteilung auf die Schläge'**
  String get harvestSplit;

  /// No description provided for @harvestSplitArea.
  ///
  /// In de, this message translates to:
  /// **'Nach Fläche'**
  String get harvestSplitArea;

  /// No description provided for @harvestSplitManual.
  ///
  /// In de, this message translates to:
  /// **'Selbst eintragen'**
  String get harvestSplitManual;

  /// No description provided for @harvestSplitAreaHint.
  ///
  /// In de, this message translates to:
  /// **'Geschätzt nach der geernteten Fläche. Der wirkliche Ertrag je Schlag kann abweichen.'**
  String get harvestSplitAreaHint;

  /// No description provided for @harvestSplitLeft.
  ///
  /// In de, this message translates to:
  /// **'Noch zu verteilen: {weight}'**
  String harvestSplitLeft(String weight);

  /// No description provided for @harvestSplitOver.
  ///
  /// In de, this message translates to:
  /// **'Zu viel verteilt: {weight}'**
  String harvestSplitOver(String weight);

  /// No description provided for @harvestDay.
  ///
  /// In de, this message translates to:
  /// **'Tag der Ernte'**
  String get harvestDay;

  /// No description provided for @harvestWhen.
  ///
  /// In de, this message translates to:
  /// **'Wann'**
  String get harvestWhen;

  /// No description provided for @harvestBuyer.
  ///
  /// In de, this message translates to:
  /// **'Abnehmer'**
  String get harvestBuyer;

  /// No description provided for @harvestTicket.
  ///
  /// In de, this message translates to:
  /// **'Lieferschein-Nr.'**
  String get harvestTicket;

  /// No description provided for @harvestMoreContents.
  ///
  /// In de, this message translates to:
  /// **'Abnehmer, Notiz'**
  String get harvestMoreContents;

  /// No description provided for @harvestSaveNext.
  ///
  /// In de, this message translates to:
  /// **'Speichern und nächste Fuhre'**
  String get harvestSaveNext;

  /// No description provided for @harvestSavedNext.
  ///
  /// In de, this message translates to:
  /// **'Gespeichert: {weight}. Nächste Fuhre eintragen.'**
  String harvestSavedNext(String weight);

  /// No description provided for @harvestYield.
  ///
  /// In de, this message translates to:
  /// **'Ertrag'**
  String get harvestYield;

  /// No description provided for @harvestAmount.
  ///
  /// In de, this message translates to:
  /// **'Menge'**
  String get harvestAmount;

  /// No description provided for @harvestArea.
  ///
  /// In de, this message translates to:
  /// **'Geerntete Fläche'**
  String get harvestArea;

  /// No description provided for @harvestProvisional.
  ///
  /// In de, this message translates to:
  /// **'vorläufig'**
  String get harvestProvisional;

  /// No description provided for @harvestEstimated.
  ///
  /// In de, this message translates to:
  /// **'geschätzt'**
  String get harvestEstimated;

  /// No description provided for @harvestLegend.
  ///
  /// In de, this message translates to:
  /// **'Vorläufig: Der Schlag ist noch nicht als abgeerntet vermerkt. Geschätzt: Eine Fuhre kam von mehreren Schlägen und wurde nach Fläche aufgeteilt.'**
  String get harvestLegend;

  /// No description provided for @harvestVineyards.
  ///
  /// In de, this message translates to:
  /// **'Weinberge'**
  String get harvestVineyards;

  /// No description provided for @harvestFields.
  ///
  /// In de, this message translates to:
  /// **'Ackerbau'**
  String get harvestFields;

  /// No description provided for @harvestNoVariety.
  ///
  /// In de, this message translates to:
  /// **'Ohne Rebsorte'**
  String get harvestNoVariety;

  /// No description provided for @harvestNoCrop.
  ///
  /// In de, this message translates to:
  /// **'Ohne Kultur'**
  String get harvestNoCrop;

  /// No description provided for @harvestAllYears.
  ///
  /// In de, this message translates to:
  /// **'Alle Jahre'**
  String get harvestAllYears;

  /// No description provided for @harvestSeasonHeader.
  ///
  /// In de, this message translates to:
  /// **'Ernte {year}'**
  String harvestSeasonHeader(String year);

  /// No description provided for @harvestOpen.
  ///
  /// In de, this message translates to:
  /// **'Alles zur Ernte'**
  String get harvestOpen;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['de', 'en', 'pl', 'ro'].contains(locale.languageCode);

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
    case 'pl':
      return AppLocalizationsPl();
    case 'ro':
      return AppLocalizationsRo();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
