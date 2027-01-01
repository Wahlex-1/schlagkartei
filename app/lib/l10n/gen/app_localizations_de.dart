// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'Open-Schlagkartei';

  @override
  String get loading => 'Wird geladen …';

  @override
  String get save => 'Speichern';

  @override
  String get formMore => 'Weitere Angaben';

  @override
  String get fertFertiliserMoreContents => 'Aktiv, Notiz';

  @override
  String get fertNeedMoreContents => 'Ermittelt am, eigene Werte, Notiz';

  @override
  String get applMoreContents => 'Schaderreger, Pflanzenhöhe, Notiz';

  @override
  String formCheck(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bitte noch $count Angaben prüfen, sie sind rot markiert.',
      one: 'Bitte noch eine Angabe prüfen, sie ist rot markiert.',
    );
    return '$_temp0';
  }

  @override
  String get formWhenWho => 'Wann und wer';

  @override
  String get formWhen => 'Wann';

  @override
  String get dayToday => 'Heute';

  @override
  String get dayYesterday => 'Gestern';

  @override
  String get dayTomorrow => 'Morgen';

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
  String get enrollHint => 'Scannen Sie den Anmeldecode, den Ihnen die Betriebsleitung zeigt.';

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
      'Kein Zugriff auf die Kamera. Sie können den Anmelde-Link auch einfügen.';

  @override
  String get loginTitle => 'Anmelden';

  @override
  String get loginUsername => 'Benutzername';

  @override
  String get loginPassword => 'Passwort';

  @override
  String get loginUsernameMissing => 'Bitte den Benutzernamen eingeben.';

  @override
  String get loginPasswordMissing => 'Bitte das Passwort eingeben.';

  @override
  String get passwordShow => 'Passwort anzeigen';

  @override
  String get passwordHide => 'Passwort verbergen';

  @override
  String get loginButton => 'Anmelden';

  @override
  String get loginFailed => 'Benutzername oder Passwort falsch.';

  @override
  String get deviceRevoked => 'Dieses Gerät wurde gesperrt. Alle lokalen Daten wurden gelöscht.';

  @override
  String get loggedOut => 'Sie wurden abgemeldet.';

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
  String get adminUsersTitle => 'Personen und Geräte';

  @override
  String get adminAddUser => 'Person anlegen';

  @override
  String get adminDisplayName => 'Name';

  @override
  String get adminNameRequired => 'Bitte einen Namen eingeben';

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
  String adminDeviceTokenReused(String time) {
    return 'Am $time wurde eine alte Anmeldung dieses Geräts benutzt. Wenn das Gerät verloren oder kopiert sein könnte: sperren und neu anmelden.';
  }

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

  @override
  String get mapStyleMap => 'Karte';

  @override
  String get mapStyleAerial => 'Luftbild';

  @override
  String get menuProbes => 'Testeinträge';

  @override
  String get plotsTitle => 'Schläge';

  @override
  String get plotsEmpty => 'Noch keine Schläge.';

  @override
  String plotsSummary(int count, String area) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Schläge',
      one: '1 Schlag',
    );
    return '$_temp0 · $area';
  }

  @override
  String get plotsFilterAll => 'Alle';

  @override
  String get plotsFilter => 'Filter';

  @override
  String get plotsFilterShow => 'Anzeigen';

  @override
  String get plotKindVineyard => 'Weinbau';

  @override
  String get plotKindArable => 'Ackerbau';

  @override
  String get plotsViewMap => 'Karte';

  @override
  String get plotsViewList => 'Liste';

  @override
  String get plotsShowParcels => 'Flurstücke anzeigen';

  @override
  String get plotsSearch => 'Schlag suchen';

  @override
  String get plotAdd => 'Schlag anlegen';

  @override
  String get plotNeedsReview => 'Umriss prüfen';

  @override
  String get plotNeedsReviewHint =>
      'Nur ein Teil eines Flurstücks gehört zu diesem Schlag. Bitte den Umriss auf der Karte nachzeichnen.';

  @override
  String get plotStatusCleared => 'Brache (gerodet)';

  @override
  String get plotFallow => 'Brache';

  @override
  String get plotFallowHint =>
      'Gerodet, aber noch nicht neu gepflanzt. Der Schlag bleibt auswählbar, fällt aber aus den Sorten- und Pflanzungs-Gruppen heraus.';

  @override
  String get plotName => 'Name';

  @override
  String get plotFieldName => 'Gewanne';

  @override
  String get plotFieldNameOptional => 'Gewanne (optional)';

  @override
  String get plotUnitName => 'Einheitsname';

  @override
  String get plotKind => 'Nutzung';

  @override
  String get plotVariety => 'Rebsorte';

  @override
  String get plotVarietyNone => 'keine';

  @override
  String get plotVarietySearch => 'Sorte suchen';

  @override
  String get plotVarietyOwn => 'Im Betrieb';

  @override
  String get plotVarietyMore => 'Weitere Sorten';

  @override
  String plotVarietyNewWhite(String name) {
    return '„$name“ als weiße Sorte anlegen';
  }

  @override
  String plotVarietyNewRed(String name) {
    return '„$name“ als rote Sorte anlegen';
  }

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
  String plotCropIn(int season) {
    return 'Kultur $season';
  }

  @override
  String get plotCropNone => 'nicht eingetragen';

  @override
  String get plotNotes => 'Notizen';

  @override
  String get plotMoreContents => 'Unterlage, Zeilen und Abstände';

  @override
  String get plotStatus => 'Status';

  @override
  String get plotAreaCalc => 'Fläche (gemessen)';

  @override
  String get plotAreaOfficial => 'Fläche (Kataster)';

  @override
  String get plotValidFrom => 'Gültig seit';

  @override
  String get plotParcels => 'Flurstücke';

  @override
  String get plotNoParcels => 'Keine Flurstücke zugeordnet.';

  @override
  String get plotCrops => 'Kulturen je Jahr';

  @override
  String get plotAddCrop => 'Kultur eintragen';

  @override
  String get plotCropSeason => 'Erntejahr';

  @override
  String get plotCropName => 'Kultur';

  @override
  String get cropSearch => 'Kultur oder EPPO-Code suchen';

  @override
  String get cropSearchBvl => 'Weitere Kulturen (BVL)';

  @override
  String get cropSearchBvlFailed => 'Weitere Kulturen lassen sich gerade nicht suchen.';

  @override
  String get cropSearchNone => 'Keine Kultur gefunden';

  @override
  String get cropGroupCereals => 'Getreide';

  @override
  String get cropGroupMaize => 'Mais';

  @override
  String get cropGroupRootCrops => 'Hackfrüchte';

  @override
  String get cropGroupOilseeds => 'Ölfrüchte';

  @override
  String get cropGroupLegumes => 'Leguminosen';

  @override
  String get cropGroupForage => 'Futterbau und Grünland';

  @override
  String get cropGroupOther => 'Sonstige Kulturen';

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
  String get parcelDistrict => 'Gemarkung';

  @override
  String get parcelDistrictSearch => 'Gemarkung suchen';

  @override
  String get parcelNumber => 'Flurstück';

  @override
  String get parcelNumbers => 'Flurstücksnummern';

  @override
  String get parcelNumbersHint => 'z. B. 447, 448, 1230/2';

  @override
  String get parcelLookup => 'Flurstücke suchen';

  @override
  String get parcelDistrictMissing => 'Bitte eine Gemarkung aus der Liste wählen.';

  @override
  String get parcelNumbersMissing => 'Bitte Flurstücksnummern eingeben.';

  @override
  String get parcelShareInvalid => 'Bitte eine Zahl größer als 0 eingeben.';

  @override
  String parcelShareOf(String share, String total) {
    return '$share von $total';
  }

  @override
  String parcelNotFound(String numbers) {
    return 'Nicht im Kataster gefunden: $numbers';
  }

  @override
  String get parcelShare => 'Anteil (m²)';

  @override
  String get parcelArea => 'Flurstück (m²)';

  @override
  String get parcelSite => 'Lage';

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
  String get plotGroupVersionConflict =>
      'Jemand hat die Gruppe inzwischen geändert. Bitte neu laden.';

  @override
  String get yes => 'ja';

  @override
  String get no => 'nein';

  @override
  String get productsTitle => 'Mittel';

  @override
  String get productsEmpty => 'Noch keine Mittel in der Liste.';

  @override
  String get productsSearch => 'Mittel suchen';

  @override
  String get productKind => 'Art';

  @override
  String get productKindPpp => 'Pflanzenschutz';

  @override
  String get productKindFertilizer => 'Dünger';

  @override
  String get productKindOther => 'Sonstiges';

  @override
  String get productUnit => 'Einheit';

  @override
  String get productUnitL => 'l';

  @override
  String get productUnitKg => 'kg';

  @override
  String get productUnitPcs => 'Stück';

  @override
  String get productName => 'Name';

  @override
  String get productRegistrationNumber => 'Zulassungsnummer';

  @override
  String get productManufacturer => 'Hersteller';

  @override
  String get productNotes => 'Notizen';

  @override
  String get productActiveSubstances => 'Wirkstoffe';

  @override
  String get productAdd => 'Mittel hinzufügen';

  @override
  String get productAddFromBvl => 'Aus der BVL-Datenbank';

  @override
  String get productAddManual => 'Eigenes Mittel anlegen';

  @override
  String get productEdit => 'Bearbeiten';

  @override
  String get productDeactivate => 'Aus der Liste entfernen';

  @override
  String productDeactivateConfirm(String name) {
    return '„$name“ aus der Liste entfernen? Bisherige Buchungen bleiben erhalten.';
  }

  @override
  String productAuthorizedUntil(String date) {
    return 'Zugelassen bis $date';
  }

  @override
  String productUseBy(String date) {
    return 'Zulassung beendet, Aufbrauchfrist bis $date';
  }

  @override
  String get productNotUsable => 'Darf nicht mehr angewendet werden';

  @override
  String get productUnknown => 'Nicht mehr in der BVL-Datenbank';

  @override
  String get productOwn => 'Eigenes Mittel';

  @override
  String get productUses => 'Anwendungen für Ihre Kulturen';

  @override
  String get productNoUses => 'Für Ihre Kulturen ist keine Anwendung zugelassen.';

  @override
  String get productRestrictions => 'Auflagen zum Mittel';

  @override
  String get productExists => 'Das Mittel ist schon in der Liste.';

  @override
  String get productRegistrationRequired =>
      'Für Pflanzenschutzmittel ist die Zulassungsnummer Pflicht.';

  @override
  String get productNameRequired => 'Bitte einen Namen eingeben.';

  @override
  String get productVersionConflict =>
      'Jemand hat das Mittel inzwischen geändert. Bitte neu laden.';

  @override
  String useStage(String from, String to) {
    return 'BBCH $from bis $to';
  }

  @override
  String get useDose => 'Aufwand';

  @override
  String useWater(String range) {
    return 'Wasser $range';
  }

  @override
  String useApplications(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'höchstens $count Anwendungen je Kultur oder Jahr',
      one: 'höchstens 1 Anwendung je Kultur oder Jahr',
    );
    return '$_temp0';
  }

  @override
  String useInterval(String range) {
    return 'Abstand $range';
  }

  @override
  String get useWaitingPeriod => 'Wartezeit';

  @override
  String useWaitingDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days Tage',
      one: '1 Tag',
    );
    return '$_temp0';
  }

  @override
  String useExcluded(String name) {
    return 'ohne $name';
  }

  @override
  String get usePests => 'Schaderreger';

  @override
  String get useRestrictions => 'Auflagen';

  @override
  String useDistance(String distance) {
    return '$distance m';
  }

  @override
  String get bvlSearchTitle => 'BVL-Datenbank';

  @override
  String get bvlSearchHint => 'Name oder Zulassungsnummer';

  @override
  String bvlStatus(String date) {
    return 'BVL-Stand vom $date';
  }

  @override
  String get bvlNotLoaded =>
      'Die BVL-Daten sind noch nicht geladen. Der Server holt sie in den nächsten Minuten.';

  @override
  String bvlFarmUses(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Anwendungen für Ihre Kulturen',
      one: '1 Anwendung für Ihre Kulturen',
      zero: 'keine Anwendung für Ihre Kulturen',
    );
    return '$_temp0';
  }

  @override
  String get bvlInList => 'In der Liste';

  @override
  String get bvlAdd => 'Zur Liste hinzufügen';

  @override
  String get bvlNoResults => 'Nichts gefunden.';

  @override
  String get bvlSource => 'Daten: Bundesamt für Verbraucherschutz und Lebensmittelsicherheit (BVL)';

  @override
  String get navPlots => 'Schläge';

  @override
  String get navProducts => 'Mittel';

  @override
  String productPackageSize(String unit) {
    return 'Gebindegröße ($unit, optional)';
  }

  @override
  String get productPackageSizeHint => 'z. B. 5 für einen 5-l-Kanister';

  @override
  String get stockTitle => 'Lager';

  @override
  String stockInStore(String quantity) {
    return '$quantity im Lager';
  }

  @override
  String get stockMovements => 'Buchungen';

  @override
  String stockQuantity(String quantity) {
    return 'Bestand: $quantity';
  }

  @override
  String get stockNegative => 'Bestand ist negativ – bitte Zugänge und Inventur prüfen.';

  @override
  String get stockPurchase => 'Zugang';

  @override
  String get stockConsumption => 'Verbrauch';

  @override
  String get stockInventory => 'Inventur';

  @override
  String get stockGiveBack => 'Rückgabe an Händler';

  @override
  String get stockDisposal => 'Entsorgung';

  @override
  String get stockEmpty => 'Noch keine Buchungen.';

  @override
  String get stockDate => 'Datum';

  @override
  String get stockPackageCount => 'Anzahl Gebinde';

  @override
  String stockPackageSize(String unit) {
    return 'Gebindegröße ($unit)';
  }

  @override
  String stockAmount(String unit) {
    return 'Menge ($unit)';
  }

  @override
  String stockTotal(String quantity) {
    return 'Menge: $quantity';
  }

  @override
  String stockUnitPrice(String unit) {
    return 'Preis je $unit in € (optional)';
  }

  @override
  String get stockNotes => 'Notiz (optional)';

  @override
  String stockCounted(String unit) {
    return 'Gezählter Bestand ($unit)';
  }

  @override
  String stockBooked(String quantity) {
    return 'Laut Buchungen: $quantity';
  }

  @override
  String stockDifference(String quantity) {
    return 'Korrektur: $quantity';
  }

  @override
  String get stockNoDifference => 'Bestand stimmt, es wird nichts gebucht.';

  @override
  String get stockInvalidNumber => 'Bitte eine Zahl größer 0 eingeben.';

  @override
  String get stockInvalidCount => 'Bitte eine ganze Zahl ab 1 eingeben.';

  @override
  String get stockInvalidPrice => 'Bitte einen Preis ab 0 eingeben.';

  @override
  String get stockBook => 'Buchen';

  @override
  String get stockBookedSnack => 'Gebucht.';

  @override
  String get stockReverse => 'Stornieren';

  @override
  String stockReverseConfirm(String text) {
    return 'Buchung „$text“ stornieren? Sie bleibt durchgestrichen sichtbar.';
  }

  @override
  String get stockReversal => 'Storno';

  @override
  String get stockReversed => 'storniert';

  @override
  String get stockPending => 'Noch nicht übertragen';

  @override
  String stockRejected(String reason) {
    return 'Vom Server abgelehnt: $reason';
  }

  @override
  String stockCountedText(String quantity) {
    return 'gezählt $quantity';
  }

  @override
  String stockPackagesText(int count, String size) {
    return '$count × $size';
  }

  @override
  String stockPriceText(String price, String unit) {
    return '$price €/$unit';
  }

  @override
  String get sprayRelease => 'Freigeben';

  @override
  String get sprayPlots => 'Schläge';

  @override
  String get sprayPlotsChoose => 'Schläge wählen';

  @override
  String sprayProductRemove(String product) {
    return '$product entfernen';
  }

  @override
  String sprayPlotsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Schläge',
      one: '1 Schlag',
    );
    return '$_temp0';
  }

  @override
  String get sprayPlotsRequired => 'Bitte mindestens einen Schlag wählen.';

  @override
  String get sprayShare => 'Behandelter Anteil (%)';

  @override
  String get sprayShareHint => 'z. B. 33 für den Unterstockstreifen';

  @override
  String get sprayShareInvalid => 'Bitte 1 bis 100 eingeben.';

  @override
  String get sprayWater => 'Wasser (l/ha)';

  @override
  String get sprayTank => 'Tankvolumen (l)';

  @override
  String get sprayProducts => 'Mittel';

  @override
  String get sprayProductAdd => 'Mittel hinzufügen';

  @override
  String get sprayProductsRequired => 'Bitte mindestens ein Mittel hinzufügen.';

  @override
  String sprayDose(String unit) {
    return 'Aufwand ($unit/ha)';
  }

  @override
  String get sprayAuthorisedDoses => 'Zugelassen:';

  @override
  String get sprayNotes => 'Notiz (optional)';

  @override
  String sprayTotalArea(String area) {
    return 'Behandelte Fläche: $area';
  }

  @override
  String sprayShareText(String pct) {
    return 'Anteil $pct %';
  }

  @override
  String sprayWaterTotal(String quantity) {
    return 'Wasser gesamt: $quantity';
  }

  @override
  String sprayProductTotal(String dose, String total) {
    return '$dose/ha · gesamt $total';
  }

  @override
  String sprayFills(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Füllungen',
      one: '1 Füllung',
      zero: 'Keine Füllung',
    );
    return '$_temp0';
  }

  @override
  String sprayFill(int n, String water) {
    return 'Füllung $n: $water Wasser';
  }

  @override
  String sprayFillRest(String water) {
    return 'Restfüllung: $water Wasser';
  }

  @override
  String get sprayWarnings => 'Hinweise';

  @override
  String sprayWarnNotUsable(String product) {
    return '$product: keine gültige Zulassung.';
  }

  @override
  String sprayWarnDose(String product, String dose, String max) {
    return '$product: Aufwand $dose liegt über der zugelassenen Höchstmenge $max.';
  }

  @override
  String sprayWarnCrop(String product, String plots) {
    return '$product: keine Zulassung für die Kultur von $plots.';
  }

  @override
  String sprayWarnStock(String product, String needed, String available) {
    return '$product: gebraucht $needed, im Lager $available.';
  }

  @override
  String get sprayPickProduct => 'Mittel wählen';

  @override
  String get sprayUnknown => 'Unbekannt';

  @override
  String get sprayDone => 'Fertig';

  @override
  String get sprayPlotsSearch => 'Schlag suchen';

  @override
  String get plotPickMap => 'Karte';

  @override
  String get plotPickList => 'Liste';

  @override
  String get plotPickTapHint => 'Schläge auf der Karte antippen';

  @override
  String get plotPickNone => 'Noch kein Schlag gewählt';

  @override
  String plotPickSummary(int count, String area) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Schläge · $area',
      one: '1 Schlag · $area',
    );
    return '$_temp0';
  }

  @override
  String get plotGroups => 'Gruppen';

  @override
  String get plotGroupsTitle => 'Schlaggruppen';

  @override
  String get plotGroupsEmpty => 'Noch keine Gruppen.';

  @override
  String get plotGroupAdd => 'Gruppe anlegen';

  @override
  String get plotGroupEdit => 'Gruppe bearbeiten';

  @override
  String get plotGroupName => 'Name';

  @override
  String get plotGroupNameRequired => 'Bitte einen Namen eingeben.';

  @override
  String get plotGroupColor => 'Farbe';

  @override
  String get plotGroupPlots => 'Schläge der Gruppe';

  @override
  String get plotGroupDelete => 'Gruppe löschen';

  @override
  String plotGroupDeleteConfirm(String name) {
    return 'Gruppe „$name“ löschen? Die Schläge bleiben erhalten.';
  }

  @override
  String get plotGroupExists => 'Es gibt schon eine Gruppe mit diesem Namen.';

  @override
  String get plotGroupFilterAll => 'Alle Gruppen';

  @override
  String get plotGroupsHint =>
      'Gruppe antippen wählt alle ihre Schläge, nochmal antippen nimmt sie heraus.';

  @override
  String plotGroupNewPlanting(String year) {
    return 'Pflanzung dieses Jahr ($year)';
  }

  @override
  String plotGroupLastPlanting(String year) {
    return 'Pflanzung letztes Jahr ($year)';
  }

  @override
  String get plotGroupsOwn => 'Eigene Gruppen';

  @override
  String get plotGroupsAuto => 'Automatische Gruppen';

  @override
  String get plotGroupsAutoHint =>
      'Ergeben sich aus Sorte und Pflanzjahr der Weinberge und halten sich selbst aktuell.';

  @override
  String get navApplications => 'Anwendungen';

  @override
  String get applTitle => 'Pflanzenschutz-Anwendungen';

  @override
  String get applEmpty => 'Noch keine Anwendungen erfasst.';

  @override
  String get applAdd => 'Anwendung erfassen';

  @override
  String get applStageWeather => 'Stadium und Wetter';

  @override
  String applWarningsOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Hinweise stehen oben bei den Mitteln.',
      one: '1 Hinweis steht oben beim Mittel.',
    );
    return '$_temp0';
  }

  @override
  String applTitleOne(String date) {
    return 'Anwendung vom $date';
  }

  @override
  String get applApplicator => 'Anwender';

  @override
  String get applStart => 'Beginn';

  @override
  String get applEnd => 'Ende';

  @override
  String get applEndNone => 'Ende (optional)';

  @override
  String get applEndBeforeStart => 'Das Ende liegt vor dem Beginn.';

  @override
  String get applBbch => 'BBCH-Stadium';

  @override
  String get applBbchHint => 'zweistellig, z. B. 61';

  @override
  String get applBbchInvalid => 'Bitte ein zweistelliges BBCH-Stadium eingeben.';

  @override
  String get applTarget => 'Schaderreger (optional)';

  @override
  String get applWeather => 'Wetter (optional)';

  @override
  String get applWater => 'Wasser in l/ha (optional)';

  @override
  String get applStartHint => 'Tag und Uhrzeit gehören in die Aufzeichnung.';

  @override
  String get applCrop => 'Kultur';

  @override
  String get applPlotRecorded => 'bereits erfasst';

  @override
  String applTotal(String unit) {
    return 'Verbrauch gesamt ($unit)';
  }

  @override
  String get applTotalHint => 'berechnet, änderbar';

  @override
  String get applTotalReset => 'Wieder berechnen';

  @override
  String get applTotalNoArea => 'Wird berechnet, sobald Schläge gewählt sind.';

  @override
  String applNoCrop(String plot) {
    return '$plot: Für diese Saison ist keine Kultur eingetragen. Bitte zuerst am Schlag die Kultur erfassen.';
  }

  @override
  String get applCropChoice => 'Für welche Kultur war die Behandlung?';

  @override
  String applCropOption(String crop, int season) {
    return '$crop (Ernte $season)';
  }

  @override
  String applCropNext(int year, String crop) {
    return 'Für $year ist keine Kultur eingetragen. Aufgezeichnet wird die Folgekultur $crop.';
  }

  @override
  String applNoRegistration(String product) {
    return '$product: Die Zulassungsnummer fehlt. Bitte am Mittel ergänzen.';
  }

  @override
  String get applSaved => 'Anwendung gespeichert';

  @override
  String applRejected(String reason) {
    return 'Vom Server abgelehnt: $reason';
  }

  @override
  String get applReverse => 'Stornieren';

  @override
  String applReverseConfirm(String date) {
    return 'Anwendung vom $date stornieren? Der Verbrauch wird dem Lager wieder gutgeschrieben.';
  }

  @override
  String get applReversedSnack => 'Anwendung storniert';

  @override
  String get applReversal => 'Storno';

  @override
  String get applReversed => 'storniert';

  @override
  String applWarnBbch(String product, String stage, String ranges) {
    return '$product: BBCH $stage liegt außerhalb des zugelassenen Bereichs ($ranges).';
  }

  @override
  String get exportTitle => 'Pflanzenschutz exportieren';

  @override
  String get exportPeriod => 'Zeitraum';

  @override
  String get exportAllPlots => 'Alle Schläge';

  @override
  String get exportFormat => 'Format';

  @override
  String get exportPdf => 'PDF für Kontrollen';

  @override
  String get exportCsv => 'CSV für Excel';

  @override
  String get exportOrder => 'PDF ordnen';

  @override
  String get exportByDate => 'nach Datum';

  @override
  String get exportByPlot => 'nach Schlag';

  @override
  String get exportHint =>
      'Eine Zeile je Anwendung, Schlag und Mittel. Stornierte Anwendungen sind nicht enthalten. Der Export braucht eine Internetverbindung.';

  @override
  String get exportStart => 'Exportieren';

  @override
  String get workTypesTitle => 'Arbeitsarten';

  @override
  String get workTypeAdd => 'Arbeitsart anlegen';

  @override
  String get workTypeEdit => 'Arbeitsart bearbeiten';

  @override
  String get workTypeNameDe => 'Name (Deutsch)';

  @override
  String get workTypeCategory => 'Bereich';

  @override
  String get workTypeCountsArea => 'Zählt Fläche';

  @override
  String get workTypeCountsAreaHint => 'Aus für Arbeiten ohne Schlagfläche, z. B. Werkstatt';

  @override
  String get workTypeNoArea => 'ohne Fläche';

  @override
  String get workCategoryManual => 'Handarbeit';

  @override
  String get workCategoryMachine => 'Maschinenarbeit';

  @override
  String get workCategorySpray => 'Pflanzenschutz';

  @override
  String get workCategoryHarvest => 'Ernte';

  @override
  String get workCategoryOther => 'Sonstiges';

  @override
  String get workActive => 'Aktiv';

  @override
  String get workInactive => 'deaktiviert';

  @override
  String get workNameRequired => 'Bitte einen Namen eingeben.';

  @override
  String get machinesTitle => 'Maschinen';

  @override
  String get machineAdd => 'Maschine anlegen';

  @override
  String get machineEdit => 'Maschine bearbeiten';

  @override
  String get machineName => 'Name';

  @override
  String get machineKind => 'Typ';

  @override
  String get machineMoreContents => 'Kauf, Nutzung und Kosten';

  @override
  String get machineOne => 'Maschine';

  @override
  String get machineKindNone => 'Typ nicht gesetzt';

  @override
  String get machineKindTractor => 'Schlepper';

  @override
  String get machineKindImplement => 'Anbaugerät';

  @override
  String get machineKindSprayer => 'Pflanzenschutzgerät';

  @override
  String get machineKindHarvester => 'Vollernter';

  @override
  String get machineKindVehicle => 'Fahrzeug';

  @override
  String get machineKindOther => 'Sonstiges Gerät';

  @override
  String get machineHourMeterStart => 'Betriebsstunden bei Übernahme (optional)';

  @override
  String get machinePurchaseDate => 'Kaufdatum';

  @override
  String get machinePurchasePrice => 'Kaufpreis in € (optional)';

  @override
  String get machineServiceLife => 'Nutzungsdauer in Jahren (optional)';

  @override
  String get navWork => 'Arbeit';

  @override
  String get workTitle => 'Arbeitsgänge';

  @override
  String get workAdd => 'Arbeit nachtragen';

  @override
  String get workChange => 'Arbeit ändern';

  @override
  String get workChangeHint =>
      'Beim Speichern wird der bisherige Eintrag storniert und der geänderte neu gebucht.';

  @override
  String workCrewCount(int count) {
    return '$count Personen';
  }

  @override
  String workRejected(String reason) {
    return 'Vom Server abgelehnt: $reason';
  }

  @override
  String get workType => 'Arbeitsart';

  @override
  String get workTypeRequired => 'Bitte eine Arbeitsart wählen.';

  @override
  String get workDay => 'Tag';

  @override
  String get workCrew => 'Personen';

  @override
  String get workCrewChoose => 'Personen wählen';

  @override
  String get workCrewHint => 'Alle Personen bekommen dieselben Schläge und Zeiten.';

  @override
  String get workHelpers => 'Helfer ohne Namen';

  @override
  String get workHelpersHint => 'Zählen in der Auswertung mit dem Satz „Aushilfe“.';

  @override
  String workHelpersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Helfer',
      one: '1 Helfer',
    );
    return '$_temp0';
  }

  @override
  String get workHelpersLess => 'Einer weniger';

  @override
  String get workHelpersMore => 'Einer mehr';

  @override
  String workCrewApply(int count) {
    return '$count übernehmen';
  }

  @override
  String get workTask => 'Aufgabe (optional)';

  @override
  String get workTaskPick => 'Aufgabe wählen';

  @override
  String get workTaskHint =>
      'Gehört die Arbeit zu einer geplanten Aufgabe? Dann zählt sie dort mit.';

  @override
  String get workBranch => 'Arbeit im';

  @override
  String workTaskPlots(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count offene Schläge der Aufgabe übernehmen',
      one: 'Offenen Schlag der Aufgabe übernehmen',
    );
    return '$_temp0';
  }

  @override
  String get workMachine => 'Maschine (optional)';

  @override
  String get workImplement => 'Anbaugerät (optional)';

  @override
  String get workMachineNone => 'keine';

  @override
  String get workSegments => 'Schläge und Zeiten';

  @override
  String get workAddTimeSpan => 'Zeitraum';

  @override
  String get workSegmentsRequired =>
      'Bitte mindestens einen Schlag mit Uhrzeit von–bis hinzufügen.';

  @override
  String get workNoPlot => 'ohne Schlag';

  @override
  String get workAreaFull => 'ganz';

  @override
  String get workAreaRows => 'Zeilen';

  @override
  String get workAreaShare => 'Prozent';

  @override
  String workRowsOf(int total) {
    return 'Zeilen (von $total)';
  }

  @override
  String get workSharePct => 'Anteil in %';

  @override
  String workRowsInvalid(int total) {
    return 'Bitte eine Zeilenzahl zwischen 1 und $total eingeben.';
  }

  @override
  String workRowsCount(int count) {
    return '$count Zeilen';
  }

  @override
  String get workEndNotAfterStart => 'Das Ende muss nach dem Beginn liegen.';

  @override
  String get workOverlap => 'Die Zeit überschneidet sich mit einem anderen Schlag.';

  @override
  String get workPlotMissing => 'Für diese Arbeitsart bitte einen Schlag wählen.';

  @override
  String workFieldTime(String time) {
    return 'Je Person $time';
  }

  @override
  String workCrewTime(String time) {
    return 'zusammen $time';
  }

  @override
  String get workSaved => 'Arbeit gespeichert';

  @override
  String get workTimes => 'Uhrzeit';

  @override
  String get workFieldTimeLabel => 'Zeit je Person';

  @override
  String get workCrewTimeLabel => 'Arbeitsstunden gesamt';

  @override
  String get workArea => 'Bearbeitete Fläche';

  @override
  String get workRecordedBy => 'Erfasst von';

  @override
  String workReverseConfirm(String date) {
    return 'Arbeit vom $date stornieren? Sie gilt dann für alle Personen als nicht erfasst.';
  }

  @override
  String get workReversedSnack =>
      'Arbeit storniert – wiederherstellbar unter ⋮ › Gelöschte Arbeiten';

  @override
  String get workDeleted => 'Gelöschte Arbeiten';

  @override
  String get workDeletedEmpty => 'Keine gelöschten Arbeiten.';

  @override
  String get workDeletedHint => 'Gelöscht – zählt nirgends mit. Bei Bedarf wiederherstellen.';

  @override
  String get workRestore => 'Wiederherstellen';

  @override
  String get workRestoredSnack => 'Arbeit wiederhergestellt';

  @override
  String get workChangedHint => 'Geändert – frühere Fassung ansehen';

  @override
  String get workRestoredHint => 'Wiederhergestellt – gelöschte Fassung ansehen';

  @override
  String get workReplacedHint => 'Frühere Fassung, ersetzt – aktuelle ansehen';

  @override
  String get adminCanLeadCrew => 'Darf Kolonne führen';

  @override
  String get adminCanLeadCrewHint => 'Darf Arbeit auch für andere Personen eintragen.';

  @override
  String get tasksTitle => 'Aufgaben';

  @override
  String get tasksEmpty => 'Keine Aufgaben.';

  @override
  String get tasksAllDone => 'Alle Aufgaben erledigt.';

  @override
  String get taskAdd => 'Aufgabe anlegen';

  @override
  String get taskEdit => 'Aufgabe bearbeiten';

  @override
  String get taskSaved => 'Aufgabe gespeichert';

  @override
  String get taskTitleLabel => 'Titel (optional)';

  @override
  String get taskTitleHint => 'Leer: Name der Arbeitsart';

  @override
  String get taskFromPlanHint =>
      'Arbeitsart, Schläge und Datum stammen aus einem Plan auf dem Server. Ändern lassen sie sich erst, wenn der Server aktualisiert ist.';

  @override
  String taskDue(String date) {
    return 'fällig $date';
  }

  @override
  String get taskDueLabel => 'Fällig';

  @override
  String get taskDoneSwitch => 'Schon erledigt';

  @override
  String get taskPlanned => 'Steht noch an';

  @override
  String get taskMoreContents => 'Titel, Priorität, Notiz';

  @override
  String get taskMoreContentsDone => 'Titel, Notiz';

  @override
  String get taskDueDay => 'Fällig am (optional)';

  @override
  String taskDueOn(String date) {
    return 'Fällig am $date';
  }

  @override
  String taskDoneOnDay(String date) {
    return 'Erledigt: $date';
  }

  @override
  String taskStateOpen(String area) {
    return 'Noch nicht begonnen · $area';
  }

  @override
  String taskStateStarted(String done) {
    return 'Begonnen · $done fertig';
  }

  @override
  String get taskStateCancelled => 'Abgebrochen';

  @override
  String get taskStateUrgent => 'Dringend';

  @override
  String get tasksSoon => 'Heute und in den nächsten Tagen';

  @override
  String get tasksLater => 'Später';

  @override
  String get tasksNoDate => 'Ohne Termin';

  @override
  String get taskDescription => 'Angaben zur Aufgabe';

  @override
  String get taskAddDone => 'Erledigte Aufgabe erfassen';

  @override
  String taskDoneOn(String date) {
    return 'erledigt am $date';
  }

  @override
  String get taskDoneOnLabel => 'Erledigt am';

  @override
  String get taskDoneTime => 'Arbeitszeit';

  @override
  String get taskDoneTimeOptional =>
      'Kann leer bleiben. Dann ist die Aufgabe erledigt, die Stunden bleiben unbekannt.';

  @override
  String get taskDoneTimeOptionalRecord =>
      'Kann leer bleiben. Ohne Zeit werden Personen und Maschine nicht als Arbeit gebucht, die Aufzeichnung bleibt vollständig.';

  @override
  String get taskDoneTimeSpan => 'Von – bis';

  @override
  String get taskDoneTimeHours => 'Stundenzahl';

  @override
  String get taskDoneTimeSplit => 'gleichmäßig auf die Schläge verteilt';

  @override
  String get taskDoneSpanIncomplete => 'Bitte Beginn und Ende angeben oder beides leeren.';

  @override
  String get taskDoneFuture => 'Das liegt in der Zukunft.';

  @override
  String get doneHoursPerPerson => 'Stunden je Person';

  @override
  String get doneHoursInvalid => 'Mehr als 0 und höchstens 24 Stunden, z. B. 1,5';

  @override
  String get workHoursOnly => 'nur Stundenzahl, keine Uhrzeit';

  @override
  String get taskDoneNext => 'Weiter';

  @override
  String get taskDoneNextSpray =>
      'Als Nächstes folgt die Aufzeichnung: BBCH, Beginn und was sonst noch fehlt. Erst damit wird die Aufgabe gespeichert.';

  @override
  String get taskDoneNextFertiliser =>
      'Als Nächstes folgt die Aufzeichnung. Was Sie hier eintragen, steht dort schon. Erst damit wird die Aufgabe gespeichert.';

  @override
  String get taskDoneSaved => 'Aufgabe als erledigt gespeichert';

  @override
  String get taskDoneOffline =>
      'Keine Verbindung zum Server. Die Eingaben bleiben hier; bitte später noch einmal speichern, doppelt wird dabei nichts.';

  @override
  String get taskDoneConflict =>
      'Diese Aufgabe ist schon mit anderen Angaben gespeichert. Bitte in der Aufgabenliste nachsehen.';

  @override
  String get taskDoneRecordRequired =>
      'Zu dieser Arbeit gehört eine Aufzeichnung. Bitte die Aufgabe neu öffnen und die Aufzeichnung ausfüllen.';

  @override
  String get taskPlotDoneByRecord => 'fertig (Aufzeichnung erfasst)';

  @override
  String get taskNeedsRecordHint =>
      'Hier zählt nur die Aufzeichnung: Ein Schlag ist fertig, sobald sie für ihn erfasst ist. Wird sie storniert, ist er wieder offen.';

  @override
  String get applStartRequired =>
      'Der Beginn der Anwendung gehört in die Aufzeichnung. Bitte die Uhrzeit angeben.';

  @override
  String get applOpenTask => 'Zur Aufgabe';

  @override
  String get fertMore => 'Weiterer Dünger';

  @override
  String fertPlotRemove(String plot) {
    return '$plot entfernen';
  }

  @override
  String get fertMoreRemove => 'Dünger entfernen';

  @override
  String get fertTwice => 'Dieser Dünger ist schon dabei.';

  @override
  String get recordDueTitle => 'Dazu gehört eine Aufzeichnung';

  @override
  String get recordDueSpray =>
      'Was schon bekannt ist, wird eingetragen. BBCH-Stadium und Beginn geben Sie selbst an, wenn sie fehlen.';

  @override
  String get recordDueFert =>
      'Was schon bekannt ist, wird eingetragen. Dünger und Menge geben Sie an.';

  @override
  String recordForPlots(String plots) {
    return 'Aufzeichnung erfassen: $plots';
  }

  @override
  String get recordWithoutHint =>
      'Zum Beispiel, wenn sie schon woanders steht. An der Aufgabe steht dann „Aufzeichnung fehlt“.';

  @override
  String get recordLater => 'Später erfassen';

  @override
  String get recordWithoutTask => 'Aufzeichnung ohne Aufgabe';

  @override
  String get recordTaskHint =>
      'Steht etwas an? Legen Sie eine Aufgabe mit Mittel, Menge und Schlägen an. Beim Erledigen entsteht daraus die Aufzeichnung.';

  @override
  String get recordMissing => 'Aufzeichnung fehlt';

  @override
  String recordMissingFor(String plots) {
    return 'Noch nicht aufgezeichnet: $plots';
  }

  @override
  String get recordAddMissing => 'Aufzeichnung nachtragen';

  @override
  String recordMaybeThere(String day, String plots) {
    return 'Am $day gibt es schon eine Aufzeichnung ohne Aufgabe für: $plots. Bitte nicht doppelt erfassen.';
  }

  @override
  String get recordTickHint => 'Beim Abhaken geht es gleich zur Aufzeichnung.';

  @override
  String get recordMoreDetails => 'Weitere Angaben';

  @override
  String get formTranslations => 'Übersetzungen';

  @override
  String get formTranslationsHint => 'Leer: der deutsche Name';

  @override
  String formClear(String field) {
    return '$field: Eingabe leeren';
  }

  @override
  String get formWhatWhere => 'Was und wo';

  @override
  String get formWhat => 'Was';

  @override
  String get formWhereWhen => 'Wo und wann';

  @override
  String get formWhere => 'Wo';

  @override
  String get formWho => 'Wer';

  @override
  String get formWithWhat => 'Womit';

  @override
  String get formHow => 'Wie';

  @override
  String get workPlotsNone => 'Noch kein Schlag gewählt';

  @override
  String get workPlotsPick => 'Schläge wählen';

  @override
  String workRemovePlot(String name) {
    return '$name entfernen';
  }

  @override
  String get timeFrom => 'Von';

  @override
  String get timeTo => 'Bis';

  @override
  String get noteLabel => 'Notiz';

  @override
  String get taskPriority => 'Priorität';

  @override
  String get taskPriorityLow => 'niedrig';

  @override
  String get taskPriorityNormal => 'normal';

  @override
  String get taskPriorityHigh => 'dringend';

  @override
  String get taskStatusOpen => 'offen';

  @override
  String get taskStatusInProgress => 'in Arbeit';

  @override
  String get taskStatusDone => 'erledigt';

  @override
  String get taskStatusCancelled => 'abgebrochen';

  @override
  String get taskAssigned => 'Zugewiesen';

  @override
  String get taskAssignedNobody => 'niemand bestimmtes';

  @override
  String get taskAssignedHint =>
      'Saisonkräfte sehen nur Aufgaben, denen sie zugewiesen sind. Betriebsleitung und feste Mitarbeiter sehen alle.';

  @override
  String taskAreaDone(String done, String total) {
    return '$done von $total ha';
  }

  @override
  String get taskTickHint =>
      'Ein Schlag ist fertig, sobald die ganze Fläche erfasst ist. Sie können ihn auch von Hand abhaken.';

  @override
  String get taskPlotOpen => 'offen';

  @override
  String get taskPlotStarted => 'begonnen (Teilfläche)';

  @override
  String get taskPlotDoneByWork => 'fertig (Arbeit erfasst)';

  @override
  String get taskPlotDoneByApplication => 'fertig (Anwendung erfasst)';

  @override
  String taskPlotDoneByHand(String name) {
    return 'von Hand abgehakt: $name';
  }

  @override
  String get taskComment => 'Kommentar';

  @override
  String get taskCommentLabel => 'Text';

  @override
  String get taskComments => 'Kommentare';

  @override
  String get taskMarkDone => 'Als erledigt markieren';

  @override
  String get taskCancel => 'Abbrechen (Aufgabe)';

  @override
  String get taskReopen => 'Wieder öffnen';

  @override
  String get taskDelete => 'Aufgabe löschen';

  @override
  String get taskDeleteConfirm => 'Aufgabe löschen? Bereits erfasste Arbeit bleibt erhalten.';

  @override
  String get taskProvisional => 'Unter Vorbehalt';

  @override
  String taskProvisionalHint(String name, String until) {
    return 'Angelegt von $name. Die Betriebsleitung kann die Aufgabe bis $until ganz löschen, danach steht sie fest.';
  }

  @override
  String taskProvisionalUntil(String until) {
    return 'löschbar bis $until';
  }

  @override
  String get taskProvisionalFormHint =>
      'Ihre Aufgabe steht 7 Tage unter Vorbehalt. So lange kann die Betriebsleitung sie ganz löschen, danach steht sie fest.';

  @override
  String get taskProvisionalBlockHint =>
      'Von Mitarbeitern angelegt. Nach 7 Tagen stehen sie fest und lassen sich nicht mehr löschen.';

  @override
  String taskEraseConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: ' ($count Einträge)',
      one: ' (1 Eintrag)',
      zero: '',
    );
    return 'Aufgabe ganz löschen? Alles dazu wird mitgelöscht: Arbeitszeiten$_temp0, Aufzeichnungen und Lagerbuchungen. Das lässt sich nicht rückgängig machen.';
  }

  @override
  String get taskFixed =>
      'Die 7 Tage sind vorbei: Die Aufgabe steht fest und lässt sich nicht mehr löschen, nur noch abbrechen.';

  @override
  String get workNeedsRecordHint =>
      'Hierzu gehört eine Aufzeichnung. Als erledigte Aufgabe erfassen Sie Arbeitszeit und Aufzeichnung zusammen.';

  @override
  String workForTask(String task) {
    return 'Zur Aufgabe: $task';
  }

  @override
  String get liveTitle => 'Arbeit läuft';

  @override
  String get liveStart => 'Arbeit starten';

  @override
  String get liveStartButton => 'Starten';

  @override
  String get liveHint =>
      'Nach dem Start sehen Sie die Karte. Tippen Sie auf den Schlag, den Sie bearbeiten, und beim Wechsel auf den nächsten; die Uhrzeiten werden dabei gesetzt. Die Zeit dazwischen zählt als Wegzeit.';

  @override
  String get liveAlreadyRunning => 'Auf diesem Gerät läuft schon eine Arbeit.';

  @override
  String get liveOpen => 'Laufende Arbeit öffnen';

  @override
  String get liveNone => 'Keine laufende Arbeit.';

  @override
  String get livePickPlot => 'Schlag wählen';

  @override
  String get liveOtherPlot => 'Anderer Schlag …';

  @override
  String get livePaused => 'Pause';

  @override
  String get livePause => 'Pause';

  @override
  String get liveResume => 'Weiter';

  @override
  String get liveFinish => 'Beenden';

  @override
  String get liveCheck => 'Bitte prüfen und speichern';

  @override
  String get liveTooShort =>
      'Auf keinem Schlag wurde mindestens eine Minute erfasst, deshalb gibt es nichts zu speichern. Sie können weiterarbeiten oder die Arbeit verwerfen.';

  @override
  String get liveContinue => 'Weiterarbeiten';

  @override
  String get liveDiscard => 'Verwerfen';

  @override
  String get liveBlockedLegend => 'Rot gestrichelt: Sperrfläche, nicht Teil dieser Aufgabe';

  @override
  String get taskBranch => 'Aufgabe für';

  @override
  String get liveCrewChange => 'Personen ändern';

  @override
  String get liveShowTracks => 'Fahrlinien anzeigen';

  @override
  String get taskTracks => 'Fahrlinien';

  @override
  String get taskTracksNone =>
      'Noch keine Fahrlinien. Sie entstehen, wenn jemand mit GPS für diese Aufgabe arbeitet.';

  @override
  String taskTracksCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Fahrlinien',
      one: '1 Fahrlinie',
    );
    return '$_temp0';
  }

  @override
  String taskTracksNow(String names) {
    return 'Gerade unterwegs: $names';
  }

  @override
  String get liveCrewChangeHint =>
      'Neue Personen zählen ab jetzt, herausgenommene bis jetzt. Beim Speichern wird die Arbeit dafür in mehrere Einträge geteilt.';

  @override
  String get liveDiscardConfirm => 'Laufende Arbeit verwerfen? Die Zeiten gehen verloren.';

  @override
  String get machineAnnualHours => 'Stunden pro Jahr (optional)';

  @override
  String get machineAnnualHoursHint =>
      'Geschätzte Einsatzstunden je Jahr. Mit Kaufpreis und Nutzungsdauer ergibt sich ein Maschinensatz, falls keiner eingetragen ist.';

  @override
  String get costRatesTitle => 'Stundensätze';

  @override
  String get costRatesRoles => 'Rollen';

  @override
  String get costRatesRolesHint => 'Gilt für alle Personen der Rolle ohne eigenen Satz.';

  @override
  String get costRatesPeople => 'Personen';

  @override
  String get costRatesPeopleHint => 'Ein eigener Satz geht dem Satz der Rolle vor.';

  @override
  String get costRatesMachines => 'Maschinen';

  @override
  String get costRatesMachinesHint =>
      'Ohne Satz wird aus Kaufpreis ÷ Nutzungsdauer ÷ Stunden pro Jahr gerechnet.';

  @override
  String get costRatesNone => 'Noch kein Satz';

  @override
  String costRateFrom(String rate, String date) {
    return '$rate €/h ab $date';
  }

  @override
  String get costRateAdd => 'Satz anlegen';

  @override
  String get costRateEdit => 'Satz bearbeiten';

  @override
  String get costRateDelete => 'Löschen';

  @override
  String get costSubjectRole => 'Rolle';

  @override
  String get costSubjectPerson => 'Person';

  @override
  String get costSubjectMachine => 'Maschine';

  @override
  String get costSubjectHelper => 'Aushilfe';

  @override
  String get costRatesHelpers => 'Aushilfen ohne Namen';

  @override
  String get costRatesHelpersHint => 'Gilt für alle Helfer, die beim Erfassen nur gezählt werden.';

  @override
  String get costRateSubject => 'Für';

  @override
  String get costRateSubjectRequired => 'Bitte auswählen';

  @override
  String get costRatePerHour => 'Euro je Stunde';

  @override
  String costRateValidFrom(String date) {
    return 'Gültig ab $date';
  }

  @override
  String get costRateValidFromLabel => 'Gültig ab';

  @override
  String get costRateExists => 'Für diesen Tag gibt es schon einen Satz.';

  @override
  String get reportsTitle => 'Auswertungen';

  @override
  String reportSeason(int season) {
    return 'Saison $season';
  }

  @override
  String reportSeasonHint(String from, String to) {
    return '$from bis $to';
  }

  @override
  String get reportPeriod => 'Zeitraum wählen';

  @override
  String get reportIncludeTransit => 'Wegzeit in Kosten';

  @override
  String get reportExportCsv => 'Als CSV speichern';

  @override
  String get reportEmpty => 'Keine Einträge in diesem Zeitraum.';

  @override
  String get reportTableMore => 'Weitere Spalten: nach rechts wischen';

  @override
  String get reportEnterRates => 'Stundensätze eintragen';

  @override
  String get reportViewPlots => 'Schläge';

  @override
  String get reportViewVarieties => 'Sorten';

  @override
  String get reportViewWorkTypes => 'Arbeitsarten';

  @override
  String get reportViewMachines => 'Maschinen';

  @override
  String get reportViewMaterial => 'Mittel';

  @override
  String get reportNoVariety => 'ohne Sorte';

  @override
  String get reportAreaHa => 'Fläche';

  @override
  String get reportHours => 'Arbeitsstunden';

  @override
  String get reportTransitHours => 'Wegzeit';

  @override
  String get reportTransitShare => 'Wegzeitanteil';

  @override
  String get reportWorkedAreaHa => 'Bearbeitet';

  @override
  String get reportAkhPerHa => 'AKh/ha';

  @override
  String get reportMachineHours => 'Maschinenstunden';

  @override
  String get reportQuantity => 'Menge';

  @override
  String get reportUnit => 'Einheit';

  @override
  String get reportLabourCost => 'Arbeitskosten';

  @override
  String get reportMachineCost => 'Maschinenkosten';

  @override
  String get reportMaterialCost => 'Mittelkosten';

  @override
  String get reportTotalCost => 'Kosten gesamt';

  @override
  String get reportCostPerHa => 'Kosten/ha';

  @override
  String reportHoursWithoutRate(String hours) {
    return '$hours Arbeitsstunden ohne Stundensatz – Kosten unvollständig';
  }

  @override
  String reportMachineHoursWithoutRate(String hours) {
    return '$hours Maschinenstunden ohne Satz – Kosten unvollständig';
  }

  @override
  String reportProductsWithoutPrice(int count) {
    return '$count Mittel ohne Preis – Kosten unvollständig';
  }

  @override
  String reportChartTop(int shown, int total) {
    return 'Die $shown größten von $total';
  }

  @override
  String get reportPerPlotHint =>
      'AKh/ha und Kosten/ha je Hektar Schlagfläche im Zeitraum. Arbeiten ohne Schlag (z. B. Werkstatt) zählen nur bei Arbeitsarten und Maschinen.';

  @override
  String get reportPerPassHint => 'AKh/ha je bearbeitetem Hektar, also je Durchgang.';

  @override
  String get gpsNotificationTitle => 'Schlagkartei: Arbeit läuft';

  @override
  String get gpsNotificationText => 'Standort wird für diese Arbeit erfasst.';

  @override
  String get gpsServiceOff => 'Der Standort ist auf dem Gerät ausgeschaltet. Bitte einschalten.';

  @override
  String get gpsDenied =>
      'Ohne Standortfreigabe geht es nur ohne GPS. Freigabe in den Geräte-Einstellungen erteilen oder GPS ausschalten.';

  @override
  String get gpsUse => 'Mit GPS erfassen';

  @override
  String get gpsUseHint => 'Die App erkennt die Schläge selbst.';

  @override
  String get gpsLiveHint =>
      'Der Standort wird nur erfasst, solange diese Arbeit läuft, nicht in Pausen und nicht danach. Ein Schlag zählt ab einer kurzen Zeit darin; die Zeit an mehreren Schlägen zugleich wird geteilt.';

  @override
  String get gpsNoPlots =>
      'GPS hat Sie in keinem Schlag erkannt, deshalb gibt es nichts zu speichern. Sie können weiterarbeiten oder die Arbeit verwerfen.';

  @override
  String gpsVisitTimes(String field, String transit) {
    return 'Feldzeit $field, Weg $transit';
  }

  @override
  String get gpsNoPlotNow => 'Kein Schlag';

  @override
  String get gpsWaiting => 'Warte auf GPS …';

  @override
  String gpsStatus(int count, int accuracy, String time) {
    return '$count Punkte · ± $accuracy m · $time';
  }

  @override
  String get gpsSettingsTitle => 'GPS-Einstellungen';

  @override
  String get gpsSettingsHint =>
      'Gelten für alle Geräte nach dem nächsten Abgleich. Zum Kalibrieren gegen Stoppuhr-Messungen anpassen.';

  @override
  String get gpsMaxAccuracy => 'Punkte verwerfen ab Ungenauigkeit (m)';

  @override
  String get gpsBuffer => 'Puffer um den Schlag (m)';

  @override
  String get gpsEnterPoints => 'Hinein: Punkte am Stück';

  @override
  String get gpsEnterDwell => 'Hinein: mindestens Sekunden';

  @override
  String get gpsExitAfter => 'Heraus: Sekunden ohne Punkt';

  @override
  String get gpsInterval => 'Aufnahme: alle Sekunden';

  @override
  String get gpsDistance => 'Aufnahme: alle Meter';

  @override
  String get gpsStudy => 'Studienaufzeichnung';

  @override
  String get gpsStudyHint =>
      'Jede Sekunde ein Punkt, dazu Drehrate und Vibration aus den Handysensoren. Diese Punkte werden nicht nach 90 Tagen gelöscht, sondern für die Auswertung aufbewahrt, bis Sie sie freigeben. Bitte die Mitarbeiter vorher informieren. Braucht mehr Akku.';

  @override
  String get gpsStudyRunning => 'Studienaufzeichnung';

  @override
  String gpsStudyKept(int sessions, int points) {
    return 'Aufbewahrt: $sessions Arbeitsgänge, $points Punkte';
  }

  @override
  String get gpsStudyExport => 'Als CSV exportieren';

  @override
  String get gpsStudyRelease => 'Nicht mehr aufbewahren';

  @override
  String get gpsStudyReleaseConfirm =>
      'Die Studienpunkte fallen dann wieder unter die normale Löschfrist: Punkte älter als 90 Tage werden in der nächsten Nacht gelöscht. Vorher exportieren?';

  @override
  String gpsRange(String min, String max) {
    return 'Zwischen $min und $max';
  }

  @override
  String liveNowOn(String plot) {
    return 'Jetzt: $plot';
  }

  @override
  String get liveTapPlot => 'Auf den Schlag tippen, den Sie bearbeiten';

  @override
  String get liveCenterMe => 'Zu meinem Standort';

  @override
  String get liveList => 'Liste';

  @override
  String get liveOnTheWay => 'Unterwegs';

  @override
  String get workTrack => 'GPS-Spur';

  @override
  String get workTrackGone =>
      'Die GPS-Spur ist nicht mehr gespeichert (Löschfrist) oder wurde nie hochgeladen.';

  @override
  String workTrackPoints(int count, int meters) {
    return '$count Punkte, Genauigkeit im Mittel $meters m';
  }

  @override
  String get workAlreadyBookedTitle => 'Schon erfasst?';

  @override
  String workAlreadyBooked(String names) {
    return 'Für $names ist in dieser Zeit schon andere Arbeit erfasst. Möglicherweise wurde dieselbe Arbeit doppelt eingetragen. Trotzdem speichern?';
  }

  @override
  String get workSaveAnyway => 'Trotzdem speichern';

  @override
  String get enrollOtherServer =>
      'Dieser Code gehört zu einem anderen Server. Bitte scannen Sie einen Code aus Ihrer Schlagkartei.';

  @override
  String get enrollConfirmTitle => 'Mit diesem Server verbinden?';

  @override
  String enrollConfirmBody(String server) {
    return 'Der Code meldet dieses Gerät an bei:\n$server\n\nVerbinden Sie sich nur, wenn das der Server Ihres Betriebs ist.';
  }

  @override
  String get enrollConfirmAction => 'Verbinden';

  @override
  String get navAlerts => 'Hinweise';

  @override
  String get alertsTitle => 'Hinweise';

  @override
  String get alertsEmpty =>
      'Keine offenen Hinweise. Wenn Ihnen draußen etwas auffällt, können Sie es hier eintragen.';

  @override
  String get alertsAsList => 'Als Liste';

  @override
  String get alertsOnMap => 'Auf der Karte';

  @override
  String get alertsShowResolved => 'Erledigte zeigen';

  @override
  String get alertNew => 'Neuer Hinweis';

  @override
  String get alertDetailsPhotos => 'Beschreibung und Fotos';

  @override
  String get liveAlert => 'Hinweis';

  @override
  String get alertCategoryDisease => 'Krankheit';

  @override
  String get alertCategoryPest => 'Schädling';

  @override
  String get alertCategoryDamage => 'Schaden';

  @override
  String get alertCategoryInfrastructure => 'Anlage';

  @override
  String get alertCategoryOther => 'Sonstiges';

  @override
  String get alertStatusOpen => 'Offen';

  @override
  String get alertStatusSeen => 'Gesehen';

  @override
  String get alertStatusResolved => 'Erledigt';

  @override
  String alertRejected(String reason) {
    return 'Vom Server abgelehnt: $reason';
  }

  @override
  String get alertPhotoNotJpeg => 'Das Foto ist kein JPEG-Bild.';

  @override
  String alertSeverityShort(int severity) {
    return 'Stufe $severity';
  }

  @override
  String get alertTapMap =>
      'Tippen Sie auf die Karte, wo Ihnen etwas aufgefallen ist. Ohne Punkt zählt der ganze Schlag.';

  @override
  String get alertPlot => 'Schlag';

  @override
  String get alertPlaceMissing => 'Bitte einen Punkt auf der Karte oder einen Schlag wählen.';

  @override
  String get alertNoPlot => 'Kein Schlag';

  @override
  String get alertCategory => 'Art';

  @override
  String get alertCategoryMissing => 'Bitte die Art wählen.';

  @override
  String get alertSubtype => 'Was genau?';

  @override
  String get alertSubtypeNone => 'Nicht angegeben';

  @override
  String get alertSubtypeOther => 'Anderes (selbst eingeben)';

  @override
  String get alertSubtypeText => 'Was ist es?';

  @override
  String get alertSubtypeTextMissing => 'Bitte kurz eingeben, was es ist.';

  @override
  String get alertSeverity => 'Stärke (optional)';

  @override
  String get alertSeverityHint => '0 = kein, 5 = sehr stark';

  @override
  String get alertIncidence => 'Befall (optional)';

  @override
  String get alertIncidenceHint => 'Anteil befallener Stöcke oder Trauben';

  @override
  String get alertIncidenceInvalid => 'Bitte eine Zahl von 0 bis 100 eingeben.';

  @override
  String get alertDescription => 'Beschreibung (optional)';

  @override
  String get alertPhotos => 'Fotos';

  @override
  String get alertPhotoRemove => 'Foto entfernen';

  @override
  String get alertPhotoCamera => 'Foto aufnehmen';

  @override
  String get alertPhotoGallery => 'Aus der Galerie';

  @override
  String get alertPhotosOnMobileData => 'Fotos auch über mobile Daten hochladen';

  @override
  String get alertSaved => 'Hinweis gespeichert.';

  @override
  String get alertComment => 'Kommentar';

  @override
  String get alertCommentLabel => 'Ihr Kommentar';

  @override
  String get alertReverseConfirm => 'Diesen Hinweis stornieren? Er bleibt im Verlauf erhalten.';

  @override
  String get alertReversed => 'Hinweis storniert.';

  @override
  String get alertWhen => 'Wann';

  @override
  String get alertMarkSeen => 'Gesehen';

  @override
  String get alertMarkResolved => 'Erledigt';

  @override
  String alertUndoStatus(String status) {
    return '„$status“ zurücknehmen';
  }

  @override
  String get alertHistory => 'Verlauf';

  @override
  String get alertSubtypesTitle => 'Hinweis-Auswahl';

  @override
  String get alertSubtypesHint =>
      'Diese Auswahl sehen alle beim Eintragen eines Hinweises. Deaktivierte Einträge bleiben bei alten Hinweisen sichtbar.';

  @override
  String get alertSubtypeAdd => 'Eintrag hinzufügen';

  @override
  String get alertSubtypeEdit => 'Eintrag bearbeiten';

  @override
  String get alertPhotoPending => 'Foto wird noch übertragen';

  @override
  String get machinesMasterData => 'Stammdaten bearbeiten';

  @override
  String get machineReading => 'Zählerstand';

  @override
  String get machineReadingAdd => 'Zählerstand eintragen';

  @override
  String get machineMaintenanceDone => 'Wartung erledigt';

  @override
  String get machineDefect => 'Defekt';

  @override
  String get machineDefectResolved => 'Defekt behoben';

  @override
  String get machineDefectReport => 'Defekt melden';

  @override
  String get machineDefectResolve => 'Behoben';

  @override
  String get machineDefectSaved => 'Defekt gemeldet.';

  @override
  String get machineDefectText => 'Was ist kaputt?';

  @override
  String get machineDefectTextHint => 'z. B. Hydraulik verliert Öl';

  @override
  String get machineDefectTextMissing => 'Bitte kurz beschreiben, was kaputt ist.';

  @override
  String machineDefectWarning(String machine, String text) {
    return '$machine hat einen offenen Defekt: $text';
  }

  @override
  String get machineEventReverseConfirm =>
      'Diesen Eintrag stornieren? Er bleibt im Verlauf erhalten.';

  @override
  String get machineHourMeter => 'Zählerstand';

  @override
  String get machineHourMeterOptional => 'Zählerstand (optional)';

  @override
  String get machineHoursEstimateHint => 'Vorgeschlagen ist der Stand laut Arbeitseinträgen.';

  @override
  String get machineHoursInvalid => 'Bitte eine Zahl größer als 0 eingeben.';

  @override
  String machineHoursNow(String hours) {
    return 'Betriebsstunden ca. $hours';
  }

  @override
  String machineLastReading(String hours, String date) {
    return 'Zuletzt abgelesen: $hours am $date';
  }

  @override
  String get machineNoReading =>
      'Noch kein Zählerstand eingetragen; geschätzt aus Anfangsstand und Arbeitseinträgen.';

  @override
  String get machineNote => 'Bemerkung (optional)';

  @override
  String get machineOpenDefects => 'Offene Defekte';

  @override
  String machineDefectsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count offene Defekte',
      one: '1 offener Defekt',
    );
    return '$_temp0';
  }

  @override
  String machineMaintenanceDueCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Wartungen fällig',
      one: '1 Wartung fällig',
    );
    return '$_temp0';
  }

  @override
  String machineMaintenanceSoonCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Wartungen bald fällig',
      one: '1 Wartung bald fällig',
    );
    return '$_temp0';
  }

  @override
  String get machineNoDefects => 'Keine offenen Defekte.';

  @override
  String get machineNoEvents => 'Noch keine Einträge.';

  @override
  String get maintenanceTitle => 'Wartung';

  @override
  String get maintenanceEmpty => 'Keine Wartungspunkte angelegt.';

  @override
  String get maintenanceAdd => 'Wartungspunkt hinzufügen';

  @override
  String get maintenanceEdit => 'Wartungspunkt bearbeiten';

  @override
  String get maintenanceItemTitle => 'Bezeichnung';

  @override
  String get maintenanceItemTitleHint => 'z. B. Ölwechsel';

  @override
  String get maintenanceIntervalHours => 'Alle … Stunden';

  @override
  String get maintenanceIntervalDays => 'Alle … Tage';

  @override
  String get maintenanceIntervalHint =>
      'Stunden, Tage oder beides; fällig ist, was zuerst erreicht ist.';

  @override
  String get maintenanceIntervalMissing => 'Bitte Stunden oder Tage angeben.';

  @override
  String maintenanceEvery(String interval) {
    return 'alle $interval';
  }

  @override
  String maintenanceDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Tage',
      one: '1 Tag',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceDue => 'fällig';

  @override
  String get maintenanceSoon => 'bald fällig';

  @override
  String get maintenanceOk => 'in Ordnung';

  @override
  String get maintenanceNotRecorded => 'noch nie eingetragen';

  @override
  String maintenanceHoursLeft(String hours) {
    return 'noch $hours h';
  }

  @override
  String maintenanceHoursOver(String hours) {
    return '$hours h drüber';
  }

  @override
  String maintenanceDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'noch $count Tage',
      one: 'noch 1 Tag',
    );
    return '$_temp0';
  }

  @override
  String maintenanceDaysOver(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Tage drüber',
      one: '1 Tag drüber',
    );
    return '$_temp0';
  }

  @override
  String maintenanceLast(String date) {
    return 'zuletzt $date';
  }

  @override
  String get menuLanguage => 'Sprache';

  @override
  String get languageNeedsNetwork => 'Die Sprache lässt sich nur mit Netz umstellen.';

  @override
  String get menuPlotNaming => 'Schläge nach Gewanne benennen';

  @override
  String get menuPlotNamingHint => 'Statt des Einheitsnamens, z. B. „Bierkeller Riesling“';

  @override
  String get plotNamingNeedsNetwork => 'Die Schlagnamen lassen sich nur mit Netz umstellen.';

  @override
  String nameInLanguage(String language) {
    return 'Name ($language, optional)';
  }

  @override
  String get farmTitle => 'Betrieb';

  @override
  String get farmHint => 'Erscheint im Pflanzenschutz-Export.';

  @override
  String get farmName => 'Name des Betriebs';

  @override
  String get farmAddress => 'Anschrift';

  @override
  String get navSpray => 'Pflanzenschutz';

  @override
  String get sprayAreaTitle => 'Pflanzenschutz';

  @override
  String get navMore => 'Mehr';

  @override
  String get sourcesTitle => 'Datenquellen';

  @override
  String get sourcesIntro =>
      'Die App nutzt offene Daten von Behörden. Deren Lizenzen verlangen diese Quellenvermerke.';

  @override
  String get sourceLvermgeo =>
      'Luftbilder (DOP20), Flurstücke und Gewannen (ALKIS) – Landesamt für Vermessung und Geobasisinformation Rheinland-Pfalz';

  @override
  String get sourceBasemap => 'Grundkarte basemap.de – Bundesamt für Kartographie und Geodäsie';

  @override
  String get sourceGn250 => 'Ortsnamen GN250 – Bundesamt für Kartographie und Geodäsie';

  @override
  String get sourceFertiliser =>
      'Belastete Gebiete nach Düngeverordnung – Landesamt für Umwelt Rheinland-Pfalz';

  @override
  String get sourceBvl =>
      'Zugelassene Pflanzenschutzmittel – Bundesamt für Verbraucherschutz und Lebensmittelsicherheit';

  @override
  String get sourcesSoftware => 'Software-Lizenzen';

  @override
  String get done => 'Fertig';

  @override
  String get adminActive => 'Aktiv';

  @override
  String get adminActiveHint => 'Nur aktive Personen können sich anmelden.';

  @override
  String adminDeactivateConfirm(String name) {
    return '$name deaktivieren? Alle Geräte der Person werden abgemeldet.';
  }

  @override
  String get adminDeactivate => 'Deaktivieren';

  @override
  String get adminDelete => 'Person löschen';

  @override
  String adminDeleteConfirm(String name) {
    return '$name löschen? Die Person kann sich nicht mehr anmelden und verschwindet aus der Liste. Bisherige Einträge behalten ihren Namen.';
  }

  @override
  String get adminDeleteButton => 'Löschen';

  @override
  String get adminDeleted => 'Person gelöscht';

  @override
  String get plotsWhereAmI => 'Wo bin ich?';

  @override
  String get plotsHideMe => 'Standort ausblenden';

  @override
  String get liveCannotSave => 'Noch nicht speicherbar – bitte die rot markierten Angaben prüfen.';

  @override
  String liveProgress(String done, String total) {
    return '$done von $total';
  }

  @override
  String get checkMode => 'Nur abhaken';

  @override
  String get checkModeHint =>
      'Ohne Zeiten: Sie tippen die erledigten Schläge an. Zählt bei Aufgaben, aber nicht in der Auswertung.';

  @override
  String get checkTapPlot => 'Erledigte Schläge antippen';

  @override
  String checkCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Schläge abgehakt',
      one: '1 Schlag abgehakt',
    );
    return '$_temp0';
  }

  @override
  String checkOn(String name) {
    return '$name abgehakt';
  }

  @override
  String checkOff(String name) {
    return '$name nicht mehr abgehakt';
  }

  @override
  String get checkFinish => 'Fertig';

  @override
  String get checkNone => 'Noch kein Schlag abgehakt.';

  @override
  String checkTickedAt(String time) {
    return 'abgehakt $time';
  }

  @override
  String get checkTicked => 'Abgehakt – ohne Zeiten';

  @override
  String get checkNotInReports => 'Nur abgehakt: ohne Zeiten, nicht in der Auswertung.';

  @override
  String get workCheckOnly => 'Ohne Zeiten – nur abhaken';

  @override
  String get workCheckOnlyHint => 'Zählt bei Aufgaben, aber nicht in der Auswertung.';

  @override
  String get plotImportAction => 'Schläge aus Antrag übernehmen';

  @override
  String get plotFillFieldNames => 'Gewannen ergänzen';

  @override
  String get plotFillFieldNamesRunning => 'Gewannen werden beim Kataster abgefragt …';

  @override
  String plotFillFieldNamesDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Schlägen',
      one: '1 Schlag',
    );
    return 'Bei $_temp0 die Gewanne ergänzt';
  }

  @override
  String get plotFillFieldNamesNone =>
      'Keine Gewannen zu ergänzen: alle Schläge haben eine, oder ihre Flurstücke sind nicht im Kataster von Rheinland-Pfalz.';

  @override
  String get plotFillFieldNamesFailed =>
      'Der Kataster-Dienst ist gerade nicht erreichbar. Bitte später erneut versuchen.';

  @override
  String get plotImportTitle => 'Aus Antrag übernehmen';

  @override
  String get plotImportHint =>
      'Laden Sie den Flächen- und Nutzungsnachweis (FNN) des Agrarantrags und das Rebflächenverzeichnis der Weinbaukartei als PDF hoch. Die Schlagkartei schlägt daraus Schläge vor; Flurstücke, die schon zu einem Schlag gehören, werden übersprungen.';

  @override
  String get plotImportFnn => 'Flächen- und Nutzungsnachweis (FNN)';

  @override
  String get plotImportWip => 'Weinbaukartei: Rebflächenverzeichnis';

  @override
  String get plotImportChoose => 'PDF wählen';

  @override
  String get plotImportPrivacy =>
      'Die PDFs werden nur ausgelesen und nicht gespeichert. Das funktioniert mit den Formularen aus Rheinland-Pfalz.';

  @override
  String get plotImportRead => 'Auslesen';

  @override
  String get plotImportReading => 'PDFs werden ausgelesen …';

  @override
  String get plotImportVineyards => 'Weinberge';

  @override
  String get plotImportArable => 'Acker';

  @override
  String plotImportExisting(int count) {
    return 'Schon vorhanden: $count';
  }

  @override
  String get plotImportNothing => 'Keine neuen Schläge gefunden.';

  @override
  String plotImportSkipped(String uses) {
    return 'Nicht übernommen: $uses';
  }

  @override
  String plotImportDistrictsLoaded(String names) {
    return 'Flurstücke beim Vermessungsamt geladen: $names';
  }

  @override
  String plotImportDistrictsFailed(String numbers) {
    return 'Flurstücke nicht geladen für Gemarkung $numbers. Später erneut auslesen.';
  }

  @override
  String plotImportSelected(int count, String area) {
    return 'Ausgewählt: $count Schläge, $area';
  }

  @override
  String plotImportCreate(int count) {
    return 'Schläge anlegen: $count';
  }

  @override
  String plotImportCreated(int count) {
    return 'Angelegte Schläge: $count';
  }

  @override
  String plotImportParcels(String parcels) {
    return 'Flurstücke $parcels';
  }

  @override
  String get plotImportNewVariety => 'neue Sorte';

  @override
  String get plotImportWarnParcelNotInCadastre => 'Flurstück nicht im Kataster';

  @override
  String get plotImportWarnPartialParcel => 'nur Teil eines Flurstücks, Umriss prüfen';

  @override
  String get plotImportWarnParcelTaken => 'Flurstück gehört schon zu einem Schlag';

  @override
  String get plotImportWarnVarietyColourUnknown => 'Farbe der Sorte unbekannt, als weiß angelegt';

  @override
  String get plotImportWarnVarietyMissing => 'ohne Sorte, bitte nachtragen';

  @override
  String get plotImportWarnCropUnknown => 'Kultur unbekannt, bitte nachtragen';

  @override
  String get plotImportWarnNoGeometry => 'kein Umriss im Kataster, wird nicht angelegt';

  @override
  String get plotImportWarnVineCleared => 'laut Weinbaukartei gerodet';

  @override
  String get plotImportPdfUnreadable => 'Die Datei lässt sich nicht als PDF lesen.';

  @override
  String get plotImportPdfTooLarge => 'Die Datei ist zu groß (höchstens 30 MB).';

  @override
  String get plotImportNotFnn => 'Das ist kein Flächen- und Nutzungsnachweis.';

  @override
  String get plotImportNotWip => 'Das ist kein Rebflächenverzeichnis der Weinbaukartei.';

  @override
  String get plotImportParcelTaken =>
      'Ein Flurstück ist inzwischen schon einem Schlag zugeordnet. Bitte neu auslesen.';

  @override
  String get researchTitle => 'Betriebsvergleich';

  @override
  String get researchPromptTitle => 'Am Betriebsvergleich teilnehmen?';

  @override
  String researchPromptIntro(String researcher) {
    return 'Beim Betriebsvergleich sehen Sie, wie Ihre Arbeitszeiten je Hektar im Vergleich zu anderen Weinbaubetrieben liegen. Dafür sendet Ihr Server Daten Ihrer Schlagkartei ohne Namen an den Vergleichsdienst von $researcher. Andere Betriebe sehen nie Ihre Daten, nur zusammengefasste Werte. Ohne Ihre Zustimmung wird nichts gesendet.';
  }

  @override
  String get researchWhatTitle => 'Was gesendet wird';

  @override
  String get researchWhat =>
      '• Arbeitszeiten: Arbeitsart, Datum, Feld- und Wegzeit, Fläche, Art der Maschine und Rolle der Person (Betriebsleitung, fest, Saison)\n• Schläge: Fläche gerundet, Sorte, Unterlage, Pflanzjahr, Abstände, Kultur; je Weinjahr Erziehung, Bodenpflege bzw. Bodenbearbeitung und Zwischenfrucht\n• Betrieb: Landkreis und Größenklasse';

  @override
  String get researchNotTitle => 'Was nie gesendet wird';

  @override
  String get researchNot =>
      'Namen von Personen, Betrieb und Schlägen, Anschrift, Flurstücke, Karten und GPS-Spuren, Notizen und der Pflanzenschutz.';

  @override
  String get researchSecurityTitle => 'So sind Ihre Daten geschützt';

  @override
  String researchSecurity(String researcher) {
    return '• Ohne Namen (pseudonymisiert): Betrieb, Schläge und Einträge erscheinen nur unter Zufallskennungen. Den Schlüssel dazu behält Ihr eigener Server, beim Vergleichsdienst kann niemand die Daten Ihrem Betrieb zuordnen.\n• Verschlüsselt übertragen (HTTPS) und nur an den Vergleichsdienst von $researcher.\n• Nur für den Betriebsvergleich und die Forschung genutzt, nicht verkauft und nicht an Dritte weitergegeben.\n• Sie können jederzeit unter Betriebsvergleich aufhören. Dann wird alles bereits Gesendete beim Vergleichsdienst gelöscht.';
  }

  @override
  String get researchWhenTitle => 'Wann gesendet wird';

  @override
  String get researchWhen =>
      'Einmal im Quartal automatisch, nachts an einem festen Tag Ihres Betriebs. Beim ersten Mal auch die bisher erfassten Arbeitszeiten.';

  @override
  String researchPurpose(String purpose) {
    return 'Zweck: $purpose';
  }

  @override
  String researchContact(String contact) {
    return 'Kontakt: $contact';
  }

  @override
  String get researchJoin => 'Ja, mitmachen';

  @override
  String get researchDecline => 'Nein, danke';

  @override
  String get researchStatusJoined => 'Ihr Betrieb nimmt am Betriebsvergleich teil.';

  @override
  String get researchStatusDeclined => 'Ihr Betrieb nimmt nicht teil.';

  @override
  String get researchStatusWithdrawn => 'Ihr Betrieb hat die Teilnahme beendet.';

  @override
  String get researchStatusUndecided => 'Noch nicht entschieden.';

  @override
  String researchDecided(String date, String name) {
    return 'Entschieden am $date von $name';
  }

  @override
  String researchNextSend(String date) {
    return 'Nächste Sendung: $date';
  }

  @override
  String researchLastError(String date, String error) {
    return 'Letzter Versuch am $date fehlgeschlagen, wird wiederholt: $error';
  }

  @override
  String get researchDeletePending =>
      'Die Löschung beim Vergleichsdienst steht noch aus und wird wiederholt.';

  @override
  String researchParticipant(String id) {
    return 'Kennung Ihres Betriebs: $id';
  }

  @override
  String get researchParticipantHint =>
      'Unter dieser Kennung liegen Ihre Daten beim Vergleichsdienst. Mit ihr lassen sie sich auf Wunsch auch von Hand löschen.';

  @override
  String get researchWithdraw => 'Teilnahme beenden';

  @override
  String get researchWithdrawBody =>
      'Es wird nichts mehr gesendet, und alles bereits Gesendete wird beim Vergleichsdienst gelöscht. Den Vergleich mit anderen Betrieben sehen Sie dann nicht mehr.';

  @override
  String get researchSent => 'Gesendet';

  @override
  String researchSentRow(int count) {
    return 'Arbeitsgänge: $count';
  }

  @override
  String get researchDeleted => 'Beim Vergleichsdienst gelöscht';

  @override
  String get researchNothingSent => 'Noch nichts gesendet.';

  @override
  String get researchPreview => 'Vorschau des Datensatzes';

  @override
  String researchPreviewTitle(String quarter) {
    return 'Datensatz $quarter';
  }

  @override
  String researchPreviewRows(int count) {
    return 'Zeilen: $count';
  }

  @override
  String get researchPreviewHint =>
      'So sieht der Datensatz des letzten Quartals aus, die ersten Zeilen je Datei.';

  @override
  String get researchUnavailable =>
      'Auf diesem Server ist der Betriebsvergleich nicht eingerichtet.';

  @override
  String get researchUnreachable =>
      'Der Vergleichsdienst ist gerade nicht erreichbar. Bitte später noch einmal versuchen.';

  @override
  String get researchConsentOutdated =>
      'Der Einwilligungstext wurde geändert. Bitte die Seite neu laden.';

  @override
  String get researchDeleteStillPending =>
      'Die Löschung der früheren Daten läuft noch. Bitte später erneut mitmachen.';

  @override
  String get benchmarkTitle => 'Betriebsvergleich';

  @override
  String get benchmarkHint =>
      'Arbeitskraftstunden je Hektar und Durchgang (AKh/ha), nur Feldzeit ohne Wegzeit. Die KTBL-Werte gelten für Standardbedingungen: Zeilenlänge 100 m, Schlag 0,2 ha, Stockabstand 1 m, 1 km zum Hof.';

  @override
  String get benchmarkOwn => 'Ihr Betrieb';

  @override
  String get benchmarkOwnNone => 'keine Einträge';

  @override
  String benchmarkOwnDetail(String hours, String area) {
    return '$hours h auf $area ha';
  }

  @override
  String get benchmarkOthers => 'Andere Betriebe';

  @override
  String benchmarkOthersValue(String median, String p25, String p75, int farms) {
    return 'Median $median, mittlere Hälfte $p25–$p75 · Betriebe: $farms';
  }

  @override
  String get benchmarkOthersTooFew => 'noch zu wenige Betriebe';

  @override
  String get benchmarkThesis => 'Masterarbeit (2 Betriebe Südpfalz)';

  @override
  String get benchmarkKtbl => 'KTBL';

  @override
  String get benchmarkBelow => 'unter KTBL';

  @override
  String get benchmarkWithin => 'im KTBL-Bereich';

  @override
  String get benchmarkAbove => 'über KTBL';

  @override
  String get benchmarkJoinHint =>
      'Den Vergleich mit anderen Betrieben sehen nur Betriebe, die selbst mitmachen (in der Web-Version unter Einstellungen → Betriebsvergleich).';

  @override
  String get benchmarkUnreachable => 'Die Werte anderer Betriebe sind gerade nicht erreichbar.';

  @override
  String benchmarkPrivacy(int count) {
    return 'Von anderen Betrieben gibt es nur Median und mittlere Hälfte, erst ab $count Betrieben, sodass kein einzelner Betrieb erkennbar ist.';
  }

  @override
  String get researchBenefit =>
      'Unter Auswertungen → Betriebsvergleich stehen Ihre Werte neben Median und mittlerer Hälfte der anderen Betriebe und den KTBL-Werten. Von anderen Betrieben gibt es nur zusammengefasste Werte ab fünf Betrieben, sodass kein einzelner Betrieb erkennbar ist.';

  @override
  String get loginLocked =>
      'Zu viele Fehlversuche. Die Anmeldung ist für diesen Namen 15 Minuten gesperrt.';

  @override
  String get benchmarkAwaitingApproval =>
      'Ihr Betrieb nimmt teil. Die Werte anderer Betriebe sehen Sie, sobald Ihr Betrieb für den Vergleich freigegeben ist.';

  @override
  String get farmSetupTitle => 'Wofür nutzen Sie die Schlagkartei?';

  @override
  String get farmSetupHint =>
      'Danach zeigt die Schlagkartei nur, was Sie brauchen. Sie können das später unter Einstellungen → Module ändern.';

  @override
  String get farmTypeVineyard => 'Weinbau';

  @override
  String get farmTypeArable => 'Ackerbau';

  @override
  String get farmTypeBoth => 'Beides';

  @override
  String get farmTypeVineyardHint => 'Weinberge mit Rebsorte, Unterlage und Pflanzjahr';

  @override
  String get farmTypeArableHint => 'Äcker mit der Kultur je Jahr';

  @override
  String get farmTypeBothHint => 'Weinberge und Äcker';

  @override
  String get farmSetupDetails => 'Ihr Betrieb';

  @override
  String get farmSetupStart => 'Los geht’s';

  @override
  String get farmSetupTypeMissing => 'Bitte wählen Sie Weinbau, Ackerbau oder beides.';

  @override
  String get farmTypeLabel => 'Der Betrieb nutzt die Schlagkartei für';

  @override
  String get farmTypeChangeHint =>
      'Bestehende Schläge und Einträge bleiben erhalten, sie werden nur ein- oder ausgeblendet.';

  @override
  String get navOverview => 'Übersicht';

  @override
  String overviewSeenAlerts(int count) {
    return 'Gesehen, nicht erledigt: $count';
  }

  @override
  String get overviewReportAlert => 'Hinweis melden';

  @override
  String overviewAllTasks(int count) {
    return 'Alle offenen Aufgaben ($count)';
  }

  @override
  String overviewStockNegative(String available) {
    return 'Bestand $available: bitte Buchungen prüfen';
  }

  @override
  String overviewStockShort(String available, String needed) {
    return 'Bestand $available, für offene Aufgaben nötig $needed';
  }

  @override
  String overviewMaintenanceDue(int count) {
    return 'Wartung fällig: $count';
  }

  @override
  String overviewMaintenanceSoon(int count) {
    return 'Wartung bald fällig: $count';
  }

  @override
  String overviewOpenDefects(int count) {
    return 'Offene Mängel: $count';
  }

  @override
  String overviewSeasonSoFar(int season) {
    return 'Saison $season bis heute';
  }

  @override
  String get overviewIncomplete => 'Kosten unvollständig: Stundensätze oder Preise fehlen';

  @override
  String get overviewOnlineOnly => 'Die Zahlen der Saison gibt es nur mit Verbindung zum Server.';

  @override
  String get overviewToReports => 'Zu den Auswertungen';

  @override
  String get overviewAttention => 'Das steht an';

  @override
  String get overviewNothingDue => 'Gerade ist nichts fällig';

  @override
  String overviewChecked(String areas) {
    return 'Geprüft: $areas';
  }

  @override
  String overviewNotLoaded(String areas) {
    return 'Nicht geladen: $areas';
  }

  @override
  String get overviewNotLoadedHint => 'Hier kann deshalb etwas fehlen.';

  @override
  String get overviewRetry => 'Erneut versuchen';

  @override
  String get overviewNeverSynced => 'Noch keine Daten vom Server';

  @override
  String get overviewNeverSyncedHint => 'Sie kommen, sobald dieses Gerät einmal Internet hat.';

  @override
  String overviewOverdueSince(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Seit $days Tagen überfällig',
      one: 'Seit gestern überfällig',
    );
    return '$_temp0';
  }

  @override
  String get overviewDueNow => 'Heute fällig';

  @override
  String overviewDueIn(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'In $days Tagen fällig',
      one: 'Morgen fällig',
    );
    return '$_temp0';
  }

  @override
  String get overviewKindOverdue => 'Überfällig';

  @override
  String get overviewKindDueSoon => 'In den nächsten Tagen fällig';

  @override
  String get overviewAlertOpen => 'Offener Hinweis';

  @override
  String get overviewAlertNew => 'Neuer Hinweis';

  @override
  String get overviewStockTooLow => 'Bestand reicht nicht';

  @override
  String get overviewStockBelowZero => 'Bestand unter null';

  @override
  String overviewMore(int count) {
    return 'Noch $count weitere';
  }

  @override
  String overviewShowAll(int count) {
    return 'Alle anzeigen ($count)';
  }

  @override
  String get overviewShowLess => 'Weniger anzeigen';

  @override
  String get overviewOtherTasks => 'Weitere Aufgaben';

  @override
  String get overviewRecords => 'Aufzeichnungen';

  @override
  String get overviewSetupAll => 'Alle Schritte anzeigen';

  @override
  String get mapDownloadTitle => 'Karten offline speichern';

  @override
  String get mapDownloadIntro =>
      'Lädt Luftbild und Karte rund um alle Schläge in allen Zoomstufen auf dieses Gerät. Danach erscheint die Karte dort sofort, auch ohne Netz. Am besten im WLAN.';

  @override
  String get mapDownloadPlots => 'Schläge mit Umriss';

  @override
  String get mapDownloadTiles => 'Kartenkacheln';

  @override
  String get mapDownloadStored => 'Schon gespeichert';

  @override
  String get mapDownloadSize => 'Noch zu laden, etwa';

  @override
  String get mapDownloadCounting => 'Wird berechnet …';

  @override
  String get mapDownloadNoPlots => 'Noch keine Schläge mit Umriss.';

  @override
  String get mapDownloadStart => 'Herunterladen';

  @override
  String get mapDownloadCancel => 'Anhalten';

  @override
  String mapDownloadProgress(int done, int total) {
    return '$done von $total';
  }

  @override
  String get mapDownloadDone => 'Die Karten rund um alle Schläge sind gespeichert.';

  @override
  String mapDownloadFailed(int count) {
    return 'Nicht geladen: $count. Später noch einmal herunterladen, dann werden nur diese geholt.';
  }

  @override
  String mapDownloadNoWifi(String size) {
    return 'Sie sind nicht im WLAN. Trotzdem etwa $size über mobile Daten laden?';
  }

  @override
  String get mapDownloadHint =>
      'Die gespeicherten Karten werden beim Abmelden mit gelöscht. Quellen: LVermGeo RLP (Luftbild), BKG (Karte).';

  @override
  String get fertiliserAreas => 'Rote und gelbe Gebiete (DüV)';

  @override
  String get fertiliserAreasNitrate => 'Nitrat (rot)';

  @override
  String get fertiliserAreasPhosphate => 'Phosphat (gelb)';

  @override
  String get updateAvailable => 'Neue Version verfügbar';

  @override
  String updateAvailableText(String version) {
    return 'Version $version liegt auf der Webseite. Herunterladen und über die alte installieren; Anmeldung und Einträge bleiben erhalten.';
  }

  @override
  String get updateDownload => 'Herunterladen';

  @override
  String get updateLater => 'Später';

  @override
  String get farmManager => 'Betriebsleitung';

  @override
  String get farmManagerHint => 'Steht als Verantwortliche/r bei jeder Pflanzenschutz-Anwendung.';

  @override
  String get applPlantHeight => 'Pflanzenhöhe in cm (optional)';

  @override
  String get applPlantHeightInvalid => 'Bitte eine Höhe zwischen 0 und 1000 cm eingeben.';

  @override
  String get applPlantHeightShort => 'Pflanzenhöhe';

  @override
  String get machineCostsSection => 'Kosten je Stunde';

  @override
  String get machineCostsHint =>
      'Leere Felder rechnet die App mit den Standardwerten (Kosten → Standardwerte).';

  @override
  String get machineResidualValue => 'Restwert am Ende in €';

  @override
  String get machineFuel => 'Dieselverbrauch in l/h';

  @override
  String get machineRepair => 'Reparatur in €/h';

  @override
  String get machineHousing => 'Unterbringung in €/Jahr';

  @override
  String get machineInsurance => 'Versicherung in €/Jahr';

  @override
  String machineDefaultValue(String value) {
    return 'Leer: $value';
  }

  @override
  String get machineRateDepreciation => 'Abschreibung';

  @override
  String get machineRateInterest => 'Zinsansatz';

  @override
  String get machineRateHousing => 'Unterbringung';

  @override
  String get machineRateInsurance => 'Versicherung';

  @override
  String get machineRateFixed => 'Feste Kosten je Jahr';

  @override
  String machineRateFixedPerHour(String hours) {
    return 'Feste Kosten je Stunde (bei $hours h/Jahr)';
  }

  @override
  String get machineRateRepair => 'Reparatur je Stunde';

  @override
  String machineRateFuel(String litres) {
    return 'Diesel und Öl je Stunde ($litres l/h)';
  }

  @override
  String get machineRateTotal => 'Maschinenkosten je Stunde';

  @override
  String machineRateEntered(String rate) {
    return 'Eingetragener Satz $rate geht der Berechnung vor.';
  }

  @override
  String get machineRateMissing =>
      'Für einen Satz fehlen Kaufpreis, Nutzungsdauer oder Stunden pro Jahr.';

  @override
  String get costDefaultsTitle => 'Standardwerte für Maschinen';

  @override
  String get costDefaultsHint =>
      'Gelten für jede Maschine ohne eigene Angabe. Ein neuer Stand gilt für Arbeiten ab seinem Datum.';

  @override
  String get costDefaultsEdit => 'Standardwerte ändern';

  @override
  String costDefaultsFrom(String date) {
    return 'gültig ab $date';
  }

  @override
  String get costDefaultDieselPrice => 'Dieselpreis in €/l';

  @override
  String get costDefaultOilShare => 'Schmieröl in % vom Diesel';

  @override
  String get costDefaultOilPrice => 'Ölpreis in €/l';

  @override
  String get costDefaultInterest => 'Zinssatz in %';

  @override
  String get costDefaultHousing => 'Unterbringung in % vom Neuwert';

  @override
  String get costDefaultInsurance => 'Versicherung in % vom Neuwert';

  @override
  String get costDefaultTractorFuel => 'Schlepper: Dieselverbrauch in l/h';

  @override
  String get costDefaultTractorRepair => 'Schlepper: Reparatur in €/h';

  @override
  String get reportUsageTitle => 'Auslastung der Maschinen';

  @override
  String reportUsageHours(String planned, String recorded, String added) {
    return 'Geplant $planned · erfasst $recorded · nachgetragen $added';
  }

  @override
  String reportUsageMeter(String hours) {
    return 'Betriebsstundenzähler: $hours';
  }

  @override
  String reportUsageRates(String rate, String actual) {
    return 'Je Stunde verrechnet $rate, tatsächlich $actual';
  }

  @override
  String reportUsageUnder(String amount) {
    return 'Unterdeckung $amount: Die Arbeiten tragen weniger, als die Maschine kostet.';
  }

  @override
  String reportUsageOver(String amount) {
    return 'Überdeckung $amount: Die Arbeiten tragen mehr, als die Maschine kostet.';
  }

  @override
  String get reportUsageEntered =>
      'Eingetragener Satz: ohne Aufteilung in feste und variable Kosten.';

  @override
  String get reportUsageHint =>
      'Feste Kosten fallen an, egal wie viel die Maschine läuft. Läuft sie weniger als geplant, kostet jede Stunde mehr.';

  @override
  String get reportAddedHours => 'nachgetragen';

  @override
  String get machineHoursAdd => 'Stunden nachtragen';

  @override
  String machineHoursAddGap(String hours) {
    return '$hours laut Zähler nachtragen';
  }

  @override
  String get machineHoursAddHint =>
      'Z. B. Arbeiten, die nicht erfasst wurden. Die Stunden zählen zu den Maschinenkosten, aber zu keinem Schlag.';

  @override
  String get machineHoursField => 'Stunden';

  @override
  String get machineHoursNote => 'Bemerkung (optional)';

  @override
  String get machineHoursRemove => 'Nachgetragene Stunden entfernen';

  @override
  String machineDefaultPercent(String pct) {
    return '$pct % vom Neuwert';
  }

  @override
  String get exportApplications => 'Anwendungen';

  @override
  String exportAllApplications(int count) {
    return 'Alle im Zeitraum ($count)';
  }

  @override
  String exportApplicationsCount(int count) {
    return '$count ausgewählt';
  }

  @override
  String get exportChooseApplications => 'Anwendungen auswählen';

  @override
  String get exportSelectAll => 'Alle';

  @override
  String get exportSelectNone => 'Keine';

  @override
  String get exportApply => 'Übernehmen';

  @override
  String backupFailingSince(String date) {
    return 'Datensicherung schlägt fehl seit $date';
  }

  @override
  String backupLastSuccess(String date) {
    return 'Letzte erfolgreiche Sicherung: $date';
  }

  @override
  String get backupNeverSucceeded => 'Noch keine erfolgreiche Sicherung';

  @override
  String workPlotsMore(int count) {
    return '+$count weitere';
  }

  @override
  String get reportEstimatedHint =>
      '* Enthält geschätzte Kosten für nur abgehakte Arbeit, nach der erfassten Zeit der Aufgabe.';

  @override
  String get landTitle => 'Pacht';

  @override
  String get landModule => 'Pacht und Pflugtausch';

  @override
  String get landModuleHint =>
      'Karte mit Eigentum, Pacht und Pflugtausch je Flurstück, mit Verträgen und der Pacht zum 11.11. Nur für die Betriebsleitung. Ausschalten blendet nur aus, die Daten bleiben.';

  @override
  String get landRefresh => 'Neu laden';

  @override
  String get landAdd => 'Hinzufügen';

  @override
  String get landAddParcels => 'Flurstücke hinzufügen';

  @override
  String get landAddParcelsHint =>
      'Gemarkung suchen und Flurstücksnummern eingeben, mehrere mit Komma. Fehlende Gemarkungen lädt der Server nach.';

  @override
  String get landAddLessor => 'Verpächter anlegen';

  @override
  String get landEditLessor => 'Verpächter bearbeiten';

  @override
  String get landAddLease => 'Pacht eintragen';

  @override
  String get landEditLease => 'Pacht bearbeiten';

  @override
  String get landAddSwap => 'Pflugtausch eintragen';

  @override
  String get landEditSwap => 'Pflugtausch bearbeiten';

  @override
  String get landAddOral => 'Mündliche Vereinbarung';

  @override
  String get landUploadContract => 'Vertrag hochladen';

  @override
  String get landAgreement => 'Vereinbarung';

  @override
  String get landWritten => 'Schriftlich';

  @override
  String get landOral => 'Mündlich';

  @override
  String get landViewMap => 'Karte';

  @override
  String get landViewList => 'Liste';

  @override
  String get landViewPayday => '11.11.';

  @override
  String get landLegend => 'Legende';

  @override
  String get landEmpty => 'Noch keine Flurstücke. Über + Flurstücke hinzufügen.';

  @override
  String get landTenure => 'Art';

  @override
  String get landEditTenure => 'Art und Notiz ändern';

  @override
  String get landTenureOwned => 'Eigentum';

  @override
  String get landTenureLeased => 'Pacht';

  @override
  String get landTenureSwappedIn => 'Pflugtausch (bewirtschaftet)';

  @override
  String get landTenureOther => 'Sonstiges';

  @override
  String get landStateLeased => 'Pacht mit Vertrag';

  @override
  String get landStateEnding => 'Pacht läuft bald aus';

  @override
  String get landStateNoContract => 'Pacht ohne Vertrag';

  @override
  String get landStateNoLease => 'Pacht fehlt';

  @override
  String get landStateSwappedOut => 'Weggetauscht';

  @override
  String get landLeaseUpcoming => 'beginnt später';

  @override
  String get landLeaseRunning => 'läuft';

  @override
  String get landLeaseEnding => 'läuft bald aus';

  @override
  String get landLeaseRenewed => 'stillschweigend verlängert';

  @override
  String get landLeaseEnded => 'abgelaufen';

  @override
  String get landRentPerYear => 'Pacht im Jahr';

  @override
  String get landRentTitle => 'Pachtpreis';

  @override
  String get landRentPerYearEuro => 'Pacht im Jahr (€)';

  @override
  String get landRentPerA => 'Pacht je Ar (€/a)';

  @override
  String get landRentHint => 'Entweder je Ar oder im Jahr; die Summe rechnet die Schlagkartei.';

  @override
  String get landLeasedArea => 'Gepachtete Teilfläche (m²)';

  @override
  String get landLeasedAreaHint => 'Leer lassen, wenn das ganze Flurstück gepachtet ist.';

  @override
  String get landRenews => 'Verlängert sich um Jahre';

  @override
  String get landRenewsHint => 'Stillschweigende Verlängerung, wenn niemand kündigt; leer = endet.';

  @override
  String get landNoticeMonths => 'Kündigungsfrist (Monate)';

  @override
  String get landStart => 'Beginn';

  @override
  String get landEnd => 'Ende';

  @override
  String get landNote => 'Notiz';

  @override
  String get landFreeTextHint => 'Freitext, z. B. was genau abgesprochen ist';

  @override
  String get landParcel => 'Flurstück';

  @override
  String get landParcelShort => 'Fl.';

  @override
  String get landParcelUnknown => 'Flurstück nicht gefunden';

  @override
  String get landDistrict => 'Gemarkung';

  @override
  String get landFlur => 'Flur';

  @override
  String get landArea => 'Fläche';

  @override
  String get landPlots => 'Schläge';

  @override
  String get landLeases => 'Pacht';

  @override
  String get landTerm => 'Laufzeit';

  @override
  String get landPartContents => 'Teilfläche und Notiz';

  @override
  String get landSwapParcels => 'Flurstücke';

  @override
  String get landSwapWhom => 'Mit wem und seit wann';

  @override
  String get landSwapMore => 'Teilflächen, Ausgleich, Notiz';

  @override
  String get landContact => 'Kontakt';

  @override
  String get landSwaps => 'Pflugtausch';

  @override
  String get landSwapsHint =>
      'Gegeben → bewirtschaftet. Wird ein getauschtes Flurstück weitergetauscht, zeigt die Kette alle Schritte.';

  @override
  String get landSwapFormHint =>
      'Wir geben ein Flurstück ab und bewirtschaften dafür ein anderes. Eins von beiden genügt, wenn das andere nicht in der Schlagkartei steht.';

  @override
  String get landGiven => 'Abgegeben (unser Flurstück)';

  @override
  String get landReceived => 'Bewirtschaftet dafür';

  @override
  String get landGivenArea => 'Abgegeben m²';

  @override
  String get landReceivedArea => 'Bewirtschaftet m²';

  @override
  String get landPartner => 'Mit wem';

  @override
  String get landPartnerHint => 'Name, auch mehrere';

  @override
  String get landCompensation => 'Ausgleich im Jahr (€)';

  @override
  String get landWePay => 'Wir zahlen';

  @override
  String get landPartnerPays => 'Wir bekommen';

  @override
  String get landLessor => 'Verpächter';

  @override
  String get landLessors => 'Verpächter';

  @override
  String get landNoLessor => 'Ohne Verpächter';

  @override
  String get landNone => 'Keins';

  @override
  String get landName => 'Name (Nachname Vorname)';

  @override
  String get landNameRequired => 'Bitte einen Namen eingeben.';

  @override
  String get landAddress => 'Anschrift';

  @override
  String get landPhone => 'Telefon';

  @override
  String get landEmail => 'E-Mail';

  @override
  String get landEdit => 'Bearbeiten';

  @override
  String get landDelete => 'Löschen';

  @override
  String get landDeleteParcel => 'Flurstück entfernen';

  @override
  String get landDeleteLeaseAsk => 'Diese Pacht löschen?';

  @override
  String get landDeleteSwapAsk => 'Diesen Pflugtausch löschen?';

  @override
  String get landTitleField => 'Bezeichnung';

  @override
  String get landTitleRequired => 'Bitte eine Bezeichnung eingeben.';

  @override
  String get landSignedOn => 'Unterschrieben am';

  @override
  String get landAgreedOn => 'Abgesprochen am';

  @override
  String get landWhatAgreed => 'Was abgesprochen ist';

  @override
  String get landSuperseded => 'Abgelöst';

  @override
  String get landSupersededHint => 'Durch eine neuere Vereinbarung ersetzt; bleibt zum Nachlesen.';

  @override
  String get landFilesTitle => 'Dateien';

  @override
  String get landUploadFile => 'Datei hochladen';

  @override
  String get landTakePhoto => 'Foto aufnehmen';

  @override
  String get landUploadHint => 'PDF, JPEG, PNG oder HEIC, bis 40 MB.';

  @override
  String get landUploaded => 'Hochgeladen';

  @override
  String get landPickParcels => 'Bitte erst Flurstücke suchen.';

  @override
  String get landPickParcel => 'Bitte ein Flurstück wählen.';

  @override
  String get landFilterAll => 'Alle';

  @override
  String get landFilterNoContract => 'Ohne Vertrag';

  @override
  String get landFilterSwaps => 'Pflugtausch';

  @override
  String get landOpenEnded => 'unbefristet';

  @override
  String get landEnded => 'beendet';

  @override
  String get landPaydayDay => 'Stichtag';

  @override
  String get landPaydayHint =>
      'Was jeder Verpächter an diesem Tag bekommen würde, aus den laufenden Pachten. Zahlungen werden nicht gebucht.';

  @override
  String get landPaydayWho => 'Wer bekommt wie viel';

  @override
  String get landPaydayTotal => 'Zusammen';

  @override
  String get landErrorParcelInUse => 'An dem Flurstück hängen noch Pacht oder Pflugtausch.';

  @override
  String get landErrorLessorInUse => 'Der Verpächter hat noch Pachten.';

  @override
  String get landErrorParcelExists => 'Das Flurstück ist schon eingetragen.';

  @override
  String get landErrorParcelNotFound => 'Flurstück nicht im Kataster gefunden.';

  @override
  String get landErrorFileType => 'Nur PDF, JPEG, PNG oder HEIC.';

  @override
  String get landErrorFileTooLarge => 'Die Datei ist größer als 40 MB.';

  @override
  String get landErrorModuleOff => 'Pacht ist ausgeschaltet (Einstellungen → Module).';

  @override
  String landDeleteAsk(String name) {
    return '„$name“ löschen?';
  }

  @override
  String landDeleteParcelAsk(String name) {
    return 'Flurstück $name entfernen? Es verschwindet nur aus der Pacht-Übersicht.';
  }

  @override
  String landUntil(String date) {
    return 'bis $date';
  }

  @override
  String landSince(String date) {
    return 'seit $date';
  }

  @override
  String landWith(String name) {
    return 'mit $name';
  }

  @override
  String landNoticeBy(String date) {
    return 'kündigen bis $date';
  }

  @override
  String landPartArea(String area) {
    return 'Teilfläche $area';
  }

  @override
  String landPerYear(String amount) {
    return '$amount/Jahr';
  }

  @override
  String landCompensationOut(String amount) {
    return 'wir zahlen $amount/Jahr';
  }

  @override
  String landCompensationIn(String amount) {
    return 'wir bekommen $amount/Jahr';
  }

  @override
  String landChain(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Kette mit $count Schritten',
      one: '1 Schritt',
    );
    return '$_temp0';
  }

  @override
  String landFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Dateien',
      one: '1 Datei',
      zero: 'keine Datei',
    );
    return '$_temp0';
  }

  @override
  String landLessorLeases(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Pachten',
      one: '1 Pacht',
      zero: 'keine Pacht',
    );
    return '$_temp0';
  }

  @override
  String landParcelsAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Flurstücke hinzugefügt',
      one: '1 Flurstück hinzugefügt',
    );
    return '$_temp0';
  }

  @override
  String landWithoutRent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ohne Pachtzins',
      one: '1 ohne Pachtzins',
    );
    return '$_temp0';
  }

  @override
  String landRenewsYears(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'verlängert sich um $count Jahre',
      one: 'verlängert sich um 1 Jahr',
    );
    return '$_temp0';
  }

  @override
  String get guidanceTitle => 'Fläche für Lenksysteme exportieren';

  @override
  String get guidanceHint => 'Flurstücksgrenzen als Datei für das RTK-Lenksystem auf dem Traktor';

  @override
  String get guidanceFormat => 'Dateiformat';

  @override
  String get guidanceFormatFendt => 'FendtONE – Feld je Schlag (USB-Stick am Terminal)';

  @override
  String get guidanceFormatIsoxml => 'ISO-XML – Claas, Müller, Topcon, andere ISOBUS-Terminals';

  @override
  String get guidanceFormatShapefile => 'Shapefile – John Deere Operations Center, allgemein';

  @override
  String get guidanceFormatTrimble => 'Shapefile für Trimble (Ordner AgGPS)';

  @override
  String get guidanceFormatCnh => 'Shapefile für Case IH / New Holland (Ordner Shapefile)';

  @override
  String get guidanceFormatKml => 'KML – Google Earth, Raven, Apps';

  @override
  String get guidanceTapHint =>
      'Schläge auf der Karte antippen, die exportiert werden sollen. Exportiert werden die amtlichen Flurstücksgrenzen, nicht die gezeichneten Schlaggrenzen.';

  @override
  String get guidanceUsbHint =>
      'Den Inhalt der ZIP-Datei direkt auf einen leeren USB-Stick entpacken. FendtONE: auf dem Stick liegt dann je Schlag eine Datei Field_….zip – diese nicht weiter entpacken, sondern am Terminal als Feld importieren. John Deere: die ZIP im Operations Center unter Grenzen hochladen.';

  @override
  String get guidanceSelectAll => 'Alle auswählen';

  @override
  String get guidanceSelectNone => 'Auswahl aufheben';

  @override
  String get guidanceExport => 'Exportieren';

  @override
  String get guidanceNothingChosen => 'Noch kein Schlag ausgewählt';

  @override
  String guidanceNoParcels(String name) {
    return '$name: Kein Flurstück hinterlegt. Ohne Flurstück kann die Grenze nicht exportiert werden.';
  }

  @override
  String guidanceNotInCadastre(String name) {
    return '$name: Ein Flurstück fehlt im Kataster. Ohne amtliche Grenze kann der Schlag nicht exportiert werden.';
  }

  @override
  String guidancePartial(String name, String parcels) {
    return '$name hat nur einen Teil von Flurstück $parcels. Exportiert wird das ganze Flurstück.';
  }

  @override
  String get guidancePartOnly => 'Nur den Teil des Schlags exportieren';

  @override
  String guidanceBlocked(String names) {
    return 'Ohne Flurstück, nicht exportiert: $names';
  }

  @override
  String get fertTitle => 'Düngung';

  @override
  String get fertModule => 'Düngung';

  @override
  String get fertModuleHint =>
      'Düngebedarf, Aufzeichnung, Auswertung und Export nach DüV, mit roten und gelben Gebieten';

  @override
  String fertSeasonShort(int year) {
    return 'Erntejahr $year';
  }

  @override
  String get fertSeasonLabel => 'Erntejahr';

  @override
  String get fertRecords => 'Aufzeichnung';

  @override
  String get fertNeeds => 'Bedarf';

  @override
  String get fertEvaluation => 'Auswertung';

  @override
  String get fertFertilisers => 'Dünger';

  @override
  String get fertZones => 'Rote und gelbe Gebiete';

  @override
  String get fertRules => 'Regeln und Fristen';

  @override
  String get fertExportPdf => 'Export als PDF';

  @override
  String get fertExportXlsx => 'Export als Excel';

  @override
  String get fertRecordAdd => 'Düngung aufzeichnen';

  @override
  String get fertRecordEdit => 'Aufzeichnung ändern';

  @override
  String get fertRecordEditHint => 'Die alte Aufzeichnung bleibt als Storno erhalten.';

  @override
  String get fertRecordGone => 'Diese Aufzeichnung wurde schon geändert oder gelöscht.';

  @override
  String get fertRecordDelete => 'Aufzeichnung löschen';

  @override
  String get fertRecordDeleteHint => 'Die Aufzeichnung wird storniert und zählt nicht mehr.';

  @override
  String get fertRecordsEmpty => 'Noch keine Düngung in diesem Erntejahr aufgezeichnet.';

  @override
  String fertRecordsHeader(int count, String total) {
    return '$count Aufzeichnungen · $total';
  }

  @override
  String fertRejected(String reason) {
    return 'Vom Server abgelehnt: $reason';
  }

  @override
  String get fertDate => 'Datum';

  @override
  String get fertFertiliser => 'Dünger';

  @override
  String get fertWhat => 'Dünger und Menge';

  @override
  String get fertFertiliserRequired => 'Dünger wählen';

  @override
  String get fertNoFertilisers => 'Die Betriebsleitung legt Dünger unter Düngung → Dünger an.';

  @override
  String get fertAmountPerHa => 'Menge je ha';

  @override
  String get fertAmountRequired => 'Menge in kg/ha eingeben';

  @override
  String get fertAmountTotal => 'Menge gesamt';

  @override
  String get fertAreaHa => 'Fläche';

  @override
  String get fertAreaInvalid =>
      'Fläche größer als 0 eingeben oder leer lassen für den ganzen Schlag';

  @override
  String get fertApplicator => 'Ausgebracht von';

  @override
  String get fertNeedAdd => 'Bedarf ermitteln';

  @override
  String get fertNeedInputs => 'Angaben zur Berechnung';

  @override
  String get fertNeedResult => 'Ergebnis';

  @override
  String get fertNeedDelete => 'Bedarfsermittlung löschen';

  @override
  String fertNeedDeleteHint(String name) {
    return '„$name“ wird gelöscht.';
  }

  @override
  String get fertNeedsEmpty => 'Für dieses Erntejahr ist noch kein Düngebedarf ermittelt.';

  @override
  String fertNeedsCopy(int year) {
    return 'Aus Erntejahr $year übernehmen';
  }

  @override
  String fertSkippedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Einheiten neu eintragen',
      one: '1 Einheit neu eintragen',
    );
    return '$_temp0';
  }

  @override
  String get fertSkippedHint =>
      'Diese Einheiten wurden nicht übernommen, weil die Kulturen für das neue Jahr nicht eindeutig sind:';

  @override
  String fertSkippedMissing(String field) {
    return '$field: nicht bei allen Schlägen eingetragen';
  }

  @override
  String fertSkippedDifferent(String field) {
    return '$field: die Schläge unterscheiden sich';
  }

  @override
  String fertSkippedChoose(String field) {
    return '$field: bitte genauer auswählen';
  }

  @override
  String get fertSkippedKind => 'Die Schläge gehören jetzt in eine andere Ermittlung';

  @override
  String get fertSkippedYearly => 'Zweit- und Zwischenfrüchte werden jedes Jahr neu eingetragen';

  @override
  String fertNeedsHeader(int count, String area) {
    return '$count Einheiten · $area';
  }

  @override
  String get fertNeedsHint =>
      'Mehrere Schläge mit gleicher Kultur und Bewirtschaftung dürfen eine Bewirtschaftungseinheit bilden. Aufgezeichnet wird je Schlag.';

  @override
  String fertDeterminedOn(String date) {
    return 'Ermittelt am $date';
  }

  @override
  String get fertDeterminedLabel => 'Ermittelt am (optional)';

  @override
  String get fertUnitName => 'Bewirtschaftungseinheit / Schlag';

  @override
  String get fertKind => 'Nutzung';

  @override
  String get fertKindVineyard => 'Weinbau';

  @override
  String get fertKindArable => 'Ackerbau';

  @override
  String get fertKindGrassland => 'Grünland';

  @override
  String get fertKindFieldForage => 'Feldfutter';

  @override
  String get fertKindCatchCrop => 'Zweit- und Zwischenfrucht';

  @override
  String get fertFieldYieldClass => 'Traubenertrag';

  @override
  String get fertFieldSoil => 'Bodenart und Humusgehalt';

  @override
  String get fertFieldGrowth => 'Rebenwachstum';

  @override
  String get fertFieldSoilCare => 'Bodenpflege';

  @override
  String get fertFieldAlleys => 'Gassen';

  @override
  String get fertFieldOrganicPrev => 'N aus organischer Düngung des Vorjahres';

  @override
  String get fertFieldP2o5Removal => 'P2O5-Abfuhr';

  @override
  String get fertFieldCrop => 'Kultur';

  @override
  String get fertFieldTargetYield => 'Ertragsziel (leer: Basisertrag)';

  @override
  String get fertFieldPreviousCrop => 'Vorfrucht';

  @override
  String get fertFieldCatchCrop => 'Zwischenfrucht';

  @override
  String get fertFieldNmin => 'Nmin';

  @override
  String get fertFieldHumus => 'Humusgehalt';

  @override
  String get fertFieldPasture24 => 'Anteil 24-Stunden-Weide';

  @override
  String get fertFieldPasture12 => 'Anteil 12-Stunden-Weide';

  @override
  String get fertFieldYieldDm => 'Ertrag (Trockenmasse)';

  @override
  String get fertFieldProtein => 'Rohprotein in der Trockenmasse';

  @override
  String get fertFieldLegumes => 'Leguminosen';

  @override
  String get fertFieldSoilSupply => 'Nachlieferung aus dem Boden';

  @override
  String get fertFieldPureStand => 'Leguminosen-Reinbestand';

  @override
  String get fertStepBase => 'N-Bedarfswert';

  @override
  String get fertStepYield => 'Ertrag';

  @override
  String get fertStepCap => 'Begrenzung';

  @override
  String get fertNLimit => 'N-Obergrenze';

  @override
  String get fertP2o5Removal => 'P2O5-Abfuhr';

  @override
  String fertNminDepth(int depth) {
    return 'Nmin bis $depth cm Tiefe';
  }

  @override
  String fertForArea(String amount) {
    return 'Auf der Fläche höchstens $amount N';
  }

  @override
  String get fertOverrides => 'Von Hand festlegen';

  @override
  String get fertOverridesHint => 'Leer lassen, um den berechneten Wert zu nehmen.';

  @override
  String fertPlotsInOtherUnit(String plots) {
    return 'Schon in einer anderen Einheit: $plots';
  }

  @override
  String get fertRequired => 'Pflichtfeld';

  @override
  String fertSuggestValue(String found) {
    return 'Vom Schlag übernommen: $found';
  }

  @override
  String get fertSuggestKind => 'Nach den gewählten Schlägen vorgeschlagen';

  @override
  String fertSuggestChoose(String found) {
    return 'Am Schlag steht „$found“. Bitte hier genauer auswählen.';
  }

  @override
  String fertSuggestDifferent(String found) {
    return 'Die Schläge unterscheiden sich: $found. Bitte auswählen oder getrennt ermitteln.';
  }

  @override
  String fertSuggestIncomplete(String found) {
    return 'Nicht bei allen Schlägen eingetragen (sonst: $found). Bitte auswählen.';
  }

  @override
  String get fertSuggestMissing => 'Am Schlag nicht eingetragen';

  @override
  String get fertSuggestMixed =>
      'Die gewählten Schläge gehören nicht in dieselbe Ermittlung, deshalb wird nichts vorgeschlagen.';

  @override
  String get fertChooseFirst => 'Zuerst die markierten Angaben auswählen.';

  @override
  String get fertNumber => 'Keine gültige Zahl';

  @override
  String fertNLine(String before, String planned, String limit) {
    return 'N verfügbar: $before + $planned von $limit';
  }

  @override
  String fertRemaining(String amount) {
    return 'Danach noch $amount';
  }

  @override
  String get fertPlotRecorded => 'Schon aufgezeichnet';

  @override
  String get fertNoContent => 'Nährstoffgehalt fehlt – bitte unter Dünger eintragen';

  @override
  String get fertWarnings => 'Hinweise';

  @override
  String get fertFarm => 'Betrieb';

  @override
  String get fertAreaWithNeed => 'Fläche mit Bedarfsermittlung';

  @override
  String get fertOrganicAverage => 'N aus organischen Düngern im Schnitt';

  @override
  String fertAtMost(String value) {
    return 'höchstens $value';
  }

  @override
  String get fertSummaryDeadline => 'Jahressumme aufzeichnen bis';

  @override
  String get fertRedAreas => 'Rote Gebiete (Nitrat)';

  @override
  String get fertArea => 'Fläche';

  @override
  String get fertLimitSum => 'Summe der N-Obergrenzen';

  @override
  String fertAllowed(String pct) {
    return 'Erlaubt (minus $pct %)';
  }

  @override
  String get fertAppliedAvailable => 'Gedüngt (verfügbarer N)';

  @override
  String fertAlternative(String mineral, String total) {
    return 'Oder im Schnitt höchstens $mineral Mineral-N / $total Gesamt-N je ha';
  }

  @override
  String get fertResult => 'Ergebnis';

  @override
  String get fertResultOk => 'eingehalten';

  @override
  String get fertResultExceeded => 'nicht eingehalten';

  @override
  String get fertUnits => 'Bewirtschaftungseinheiten';

  @override
  String get fertNAvailable => 'N verfügbar';

  @override
  String get fertP2o5 => 'P2O5';

  @override
  String get fertK2o => 'K2O';

  @override
  String get fertN => 'N gesamt';

  @override
  String get fertEffect => 'N-Wirksamkeit';

  @override
  String get fertName => 'Name';

  @override
  String get fertContent => 'Gehalte';

  @override
  String get fertFertiliserAdd => 'Eigenen Dünger anlegen';

  @override
  String get fertFertilisersEmpty =>
      'Noch keine Dünger. Eigene anlegen oder aus der RLP-Liste übernehmen.';

  @override
  String get fertFromCatalog => 'Aus RLP-Liste übernehmen';

  @override
  String fertAddCount(int count) {
    return '$count übernehmen';
  }

  @override
  String fertContentLine(String n, String effect, String p, String k) {
    return 'N $n % · Wirkung $effect % · P2O5 $p % · K2O $k %';
  }

  @override
  String get fertContentHint =>
      'Gehalte in kg je dt (= %). Wirksamkeit 100 % = mineralisch, weniger = organisch.';

  @override
  String get fertSolid => 'Festmist oder Kompost';

  @override
  String get fertSolidHint => 'Hat eine eigene, kürzere Sperrfrist.';

  @override
  String get fertActive => 'Aktiv';

  @override
  String fertApplyToSeason(int year) {
    return 'Aufzeichnungen im Erntejahr $year anpassen';
  }

  @override
  String get fertApplyToSeasonHint =>
      'Jede betroffene Aufzeichnung wird storniert und mit dem neuen Gehalt neu angelegt.';

  @override
  String fertCorrected(int count) {
    return '$count Aufzeichnungen angepasst';
  }

  @override
  String get fertRed => 'Rot';

  @override
  String get fertYellow => 'Gelb';

  @override
  String get fertByHand => 'von Hand';

  @override
  String get fertZonesRefresh => 'Mit Landeskarte abgleichen';

  @override
  String get fertZonesNever => 'Noch nicht abgeglichen';

  @override
  String fertZonesChecked(String date) {
    return 'Abgeglichen am $date';
  }

  @override
  String get fertZonesHint =>
      'Ab der Hälfte der Fläche gilt ein Schlag als im Gebiet. Antippen, um es von Hand festzulegen.';

  @override
  String get fertZoneAuto => 'Nach Landeskarte';

  @override
  String get fertZoneInside => 'Im Gebiet';

  @override
  String get fertZoneOutside => 'Nicht im Gebiet';

  @override
  String get fertRulesHint =>
      'Vorgaben nach DüV und Landesdüngeverordnung RLP. Jeder Wert lässt sich je Erntejahr ändern; die Auswertung rechnet immer mit den aktuellen Werten, auch rückwirkend.';

  @override
  String get fertRulesReset => 'Auf Vorgaben zurücksetzen';

  @override
  String fertRuleDefault(String value) {
    return 'Vorgabe: $value';
  }

  @override
  String fertRuleChanged(String value) {
    return 'Geändert, Vorgabe: $value';
  }

  @override
  String get fertRuleVineCap => 'Höchste N-Obergrenze im Weinbau';

  @override
  String get fertRuleRedReduction => 'Rote Gebiete: Abschlag';

  @override
  String get fertRuleRedMineral => 'Rote Gebiete: oder Mineral-N im Schnitt höchstens';

  @override
  String get fertRuleRedTotal => 'Rote Gebiete: und Gesamt-N im Schnitt höchstens';

  @override
  String get fertRuleOrganic => 'N aus organischen Düngern höchstens';

  @override
  String get fertRuleRecordDays => 'Aufzeichnen innerhalb von';

  @override
  String get fertRuleNeedDeadline => 'Rote Gebiete: Bedarf ermittelt bis';

  @override
  String get fertRuleSummary => 'Jahressumme bis (Folgejahr)';

  @override
  String get fertClosedPeriods => 'Sperrfristen für N-Dünger';

  @override
  String get fertLimits => 'Grenzwerte';

  @override
  String get fertDeadlines => 'Fristen';

  @override
  String get fertRuleClosedArable => 'Ackerland';

  @override
  String get fertRuleClosedVineyard => 'Weinberg';

  @override
  String get fertRuleClosedGrassland => 'Grünland und Feldfutter';

  @override
  String get fertRuleClosedGrasslandRed => 'Grünland im roten Gebiet';

  @override
  String get fertRuleClosedSolid => 'Festmist und Kompost';

  @override
  String get fertFrom => 'von';

  @override
  String get fertTo => 'bis';

  @override
  String get fertDays => 'Tagen';

  @override
  String get fertMonthDay => 'Tage als TT.MM. eingeben, z. B. 31.03.';

  @override
  String get fertWarnNoNeed => 'Keine Bedarfsermittlung';

  @override
  String fertWarnNLimit(String applied, String limit) {
    return 'N-Obergrenze überschritten: $applied von $limit kg N/ha';
  }

  @override
  String fertWarnP2o5(String applied, String limit) {
    return 'P2O5-Abfuhr im gelben Gebiet überschritten: $applied von $limit kg/ha';
  }

  @override
  String fertWarnClosed(String start, String end) {
    return 'In der Sperrfrist ($start bis $end)';
  }

  @override
  String get fertWarnInputs => 'Angaben unvollständig';

  @override
  String get fertWarnPartlyRed => 'Nur teilweise im roten Gebiet';

  @override
  String get fertWarnUndated => 'Datum der Bedarfsermittlung fehlt';

  @override
  String fertWarnAfterDeadline(String deadline) {
    return 'Bedarf erst nach dem $deadline ermittelt';
  }

  @override
  String fertWarnAfterFirstDose(String first) {
    return 'Bedarf erst nach der ersten Düngung am $first ermittelt';
  }

  @override
  String fertWarnMissingDeadline(String deadline) {
    return 'Bedarfsermittlung fehlt, Frist war der $deadline';
  }

  @override
  String fertWarnOrganicPlot(String plot, String applied, String limit) {
    return '$plot: $applied kg N/ha aus organischen Düngern, erlaubt $limit';
  }

  @override
  String fertWarnLate(String days) {
    return 'Erst $days Tage nach der Düngung aufgezeichnet';
  }

  @override
  String fertWarnRecordsWithoutNeed(String plots) {
    return 'Gedüngt ohne Bedarfsermittlung: $plots';
  }

  @override
  String fertWarnPlotsWithoutNeed(String plots) {
    return 'Schläge ohne Bedarfsermittlung: $plots';
  }

  @override
  String fertWarnZonesUnchecked(String count) {
    return '$count Schläge nicht mit roten/gelben Gebieten abgeglichen';
  }

  @override
  String fertWarnTwoUnits(String plot, String units) {
    return '$plot steht in zwei Einheiten: $units';
  }

  @override
  String fertWarnRed(String applied, String allowed) {
    return 'Rote Gebiete: $applied kg verfügbarer N gedüngt, erlaubt $allowed kg';
  }

  @override
  String fertWarnOrganicFarm(String applied, String limit) {
    return '$applied kg N/ha aus organischen Düngern im Betrieb, erlaubt $limit';
  }

  @override
  String fertLiveLine(String perHa, String total) {
    return '$perHa · hier $total';
  }

  @override
  String get setupTitle => 'Schlagkartei einrichten';

  @override
  String get setupIntro =>
      'Legen Sie die Betriebsleitung an. Damit melden Sie sich künftig im Browser an und richten alles Weitere ein.';

  @override
  String get setupCode => 'Einrichtungscode';

  @override
  String get setupCodeHint =>
      'Steht im Link, den das Einrichtungsskript angezeigt hat, oder ist der Code aus Ihrer cloud-init-Vorlage.';

  @override
  String get setupRequired => 'Bitte ausfüllen';

  @override
  String get setupDisplayName => 'Vollständiger Name';

  @override
  String get setupUsernameHint => 'Nur Buchstaben, Ziffern, Punkt, Minus und Unterstrich';

  @override
  String setupPasswordShort(int count) {
    return 'Mindestens $count Zeichen';
  }

  @override
  String get setupPasswordRepeat => 'Passwort wiederholen';

  @override
  String get setupPasswordMismatch => 'Die Passwörter stimmen nicht überein';

  @override
  String get setupButton => 'Betriebsleitung anlegen';

  @override
  String get setupCodeInvalid =>
      'Der Einrichtungscode stimmt nicht oder ist abgelaufen. Einen neuen Link zeigt: sudo /opt/schlagkartei/infra/install.sh';

  @override
  String get setupLocked => 'Zu viele falsche Versuche. Bitte in 15 Minuten erneut versuchen.';

  @override
  String get setupClosed => 'Diese Schlagkartei ist schon eingerichtet. Bitte normal anmelden.';

  @override
  String get setupToLogin => 'Zur Anmeldung';

  @override
  String get setupUsernameTaken => 'Dieser Benutzername ist schon vergeben.';

  @override
  String get setupLoginHint =>
      'Neue Schlagkartei: zuerst die Betriebsleitung mit dem Einrichtungscode anlegen';

  @override
  String setupChecklistTitle(int done, int total) {
    return 'Einrichtung: $done von $total erledigt';
  }

  @override
  String get setupChecklistHide => 'Ausblenden';

  @override
  String get setupChecklistShow => 'Einrichtungs-Checkliste anzeigen';

  @override
  String get setupStepFarm => 'Betrieb und Anschrift eintragen';

  @override
  String get setupStepFarmHint => 'Erscheinen auf Exporten und Aufzeichnungen';

  @override
  String get setupStepPlots => 'Schläge aus dem Antrag übernehmen';

  @override
  String get setupStepPlotsHint =>
      'Flächen- und Nutzungsnachweis oder Rebflächenverzeichnis als PDF hochladen';

  @override
  String get setupStepOutlines => 'Umrisse prüfen';

  @override
  String setupStepOutlinesOpen(int count) {
    return 'Umrisse prüfen: noch $count Schläge';
  }

  @override
  String get setupStepOutlinesHint =>
      'Schläge mit nur einem Teil eines Flurstücks auf der Karte nachzeichnen';

  @override
  String get setupStepProducts => 'Mittel anlegen';

  @override
  String get setupStepProductsHint =>
      'Pflanzenschutzmittel aus der BVL-Liste wählen, Dünger und Sonstiges anlegen';

  @override
  String get setupStepMachines => 'Maschinen anlegen';

  @override
  String get setupStepMachinesHint => 'Schlepper, Anbaugeräte und Spritzen';

  @override
  String get setupStepDevices => 'Handys anmelden';

  @override
  String get setupStepDevicesHint =>
      'Personen anlegen, Anmeldecode erzeugen und mit der App scannen';

  @override
  String get setupStepBackup => 'Sicherung einrichten';

  @override
  String get setupStepBackupHint =>
      'Ziel an einem anderen Ort eintragen und eine Probesicherung machen';

  @override
  String get serverTitle => 'Server und Sicherung';

  @override
  String get serverHint =>
      'Sicherungsziel, Probesicherung, automatische Updates, Sicherungspasswort';

  @override
  String get serverHelperMissing => 'Der Server-Helfer fehlt noch. Einmal am Server ausführen:';

  @override
  String get serverRunning => 'Läuft auf dem Server …';

  @override
  String get serverPasswordTitle => 'Sicherungspasswort';

  @override
  String get serverPasswordHint =>
      'Ohne dieses Passwort lässt sich keine Sicherung wiederherstellen. Notfallblatt ausdrucken oder abschreiben und im Büro aufbewahren, nicht auf dem Server.';

  @override
  String get serverEmergencySheet => 'Notfallblatt (PDF)';

  @override
  String get serverPasswordNoted => 'Passwort notiert';

  @override
  String get serverPasswordNotedConfirm =>
      'Danach zeigt die Schlagkartei das Sicherungspasswort nicht mehr an. Es steht dann nur noch in infra/.env auf dem Server.';

  @override
  String get serverBackupTitle => 'Sicherung';

  @override
  String get serverBackupNone => 'Noch keine Sicherung eingerichtet.';

  @override
  String get serverTarget => 'Sicherungsziel';

  @override
  String get serverTargetHint =>
      'An einem anderen Ort als dieser Server, z. B.\nsftp://u12345@u12345.your-storagebox.de:23//schlagkartei (Hetzner Storage Box)\nsftp:benutzer@nas.example.de:/schlagkartei (NAS)\ns3:https://s3.anbieter.de/eimer/schlagkartei · b2:eimer:schlagkartei';

  @override
  String get serverKeyId => 'Zugangsschlüssel (Key ID)';

  @override
  String get serverKeySecret => 'Geheimer Schlüssel';

  @override
  String get serverRegion => 'Region (falls nötig)';

  @override
  String get serverOwnPassword => 'Ihr Passwort';

  @override
  String get serverOwnPasswordHint =>
      'Zur Sicherheit, damit niemand mit einer fremden Sitzung das Ziel umlenkt';

  @override
  String get serverPasswordWrong => 'Das Passwort stimmt nicht.';

  @override
  String get serverTargetSave => 'Ziel speichern';

  @override
  String get serverBackupTest => 'Probesicherung starten';

  @override
  String get serverPublicKey => 'Schlüssel für das Sicherungsziel';

  @override
  String get serverPublicKeyHint =>
      'Beim Ziel hinterlegen (authorized_keys bzw. SSH-Schlüssel der Storage Box), dann die Probesicherung starten.';

  @override
  String get serverCopy => 'Kopieren';

  @override
  String get serverCopied => 'Kopiert';

  @override
  String get serverAutoUpdate => 'Automatische Updates';

  @override
  String get serverAutoUpdateHint =>
      'Neue freigegebene Versionen sonntags um 4 Uhr, mit Sicherung vorher';

  @override
  String get navProductsStock => 'Mittel und Lager';

  @override
  String get modulesTitle => 'Module';

  @override
  String get modulesHint =>
      'Was der Betrieb nutzt. Ausschalten blendet nur aus, die Daten bleiben.';

  @override
  String get farmSetupModules => 'Was möchten Sie nutzen?';

  @override
  String get moduleSpray => 'Pflanzenschutz';

  @override
  String get moduleSprayHint =>
      'Mittel mit BVL-Zulassung, Mittel und Tankfüllungen in der Aufgabe, Anwendungen und Export für die Aufzeichnung';

  @override
  String get moduleStock => 'Lager';

  @override
  String get moduleStockHint =>
      'Bestand der Mittel mit Zugängen und Inventur; ausgeschaltet wird der Verbrauch trotzdem mitgebucht';

  @override
  String get moduleMachines => 'Maschinen und Maschinenpflege';

  @override
  String get moduleMachinesHint =>
      'Maschinen und Anbaugeräte bei der Arbeit, Betriebsstunden, Wartung und Mängel';

  @override
  String get moduleAlerts => 'Hinweise';

  @override
  String get moduleAlertsHint =>
      'Krankheit, Schädling, Schaden oder Anlage mit Foto und Standort melden';

  @override
  String get moduleGps => 'GPS und Fahrlinien';

  @override
  String get moduleGpsHint =>
      'Schläge beim Arbeiten per GPS zuordnen, Fahrlinien und Standort der Kollegen; ausgeschaltet wird per Antippen gebucht';

  @override
  String get moduleCosts => 'Kosten';

  @override
  String get moduleCostsHint =>
      'Kostensätze für Personen und Maschinen, Maschinensatz nach Kurs, Kosten in den Auswertungen';

  @override
  String get moduleResearch => 'Betriebsvergleich';

  @override
  String get moduleResearchHint =>
      'Arbeitszeiten je Hektar ohne Namen mit anderen Betrieben vergleichen; die Daten werden zusätzlich für die Forschung aufbewahrt. Gesendet wird erst nach Zustimmung (nur Weinbau, in der Web-App)';

  @override
  String get moduleWeingut => 'Abgleich mit Weingut.db';

  @override
  String get moduleWeingutHint =>
      'Schläge, Maschinen und Pacht mit der Weingut-Datenbank vom iMac abgleichen';

  @override
  String get researchAlsoTitle => 'Zusätzlich: Forschung';

  @override
  String researchAlso(String researcher) {
    return '$researcher bewahrt die gesendeten Daten außerdem auf, um sie später wissenschaftlich auszuwerten, etwa zum Arbeitszeitbedarf im Weinbau. Auch dafür bleiben sie ohne Namen, veröffentlicht werden nur zusammengefasste Ergebnisse.';
  }

  @override
  String get researchOpenComparison => 'Vergleich ansehen';

  @override
  String get researchOpenComparisonHint =>
      'Ihre Arbeitszeiten je Hektar neben denen anderer Betriebe und den KTBL-Werten';

  @override
  String get moduleAssistant => 'KI-Assistent';

  @override
  String get moduleAssistantHint =>
      'Fragen zu Ihren Daten stellen und Einträge vorschlagen lassen, mit eigenem API-Schlüssel bei Anthropic (Claude) oder OpenAI (ChatGPT). Die Daten verlassen dabei den Server; gesendet wird erst nach Ihrer Bestätigung';

  @override
  String get assistantTitle => 'KI-Assistent';

  @override
  String get assistantSettingsHint => 'Anbieter, API-Schlüssel, wer fragen darf, Monatsgrenze';

  @override
  String get assistantSettingsIntro =>
      'Der KI-Assistent beantwortet Fragen zu Schlägen, Arbeit, Aufgaben, Pflanzenschutz, Lager und Meldungen und schlägt neue Einträge vor. Gespeichert wird nie von selbst: ein Vorschlag öffnet das normale Formular. Dafür brauchen Sie einen eigenen API-Schlüssel; die Kosten rechnet der Anbieter direkt mit Ihnen ab.';

  @override
  String get assistantProvider => 'Anbieter';

  @override
  String get assistantModel => 'Modell';

  @override
  String get assistantModelHint =>
      'Kleinere Modelle sind günstiger und schneller, größere antworten gründlicher.';

  @override
  String get assistantKey => 'API-Schlüssel';

  @override
  String get assistantKeyHint =>
      'Aus der Konsole des Anbieters (console.anthropic.com bzw. platform.openai.com). Er wird verschlüsselt auf dem Server gespeichert und nie wieder angezeigt.';

  @override
  String assistantKeyStored(String hint) {
    return 'Gespeichert ($hint). Leer lassen, um ihn zu behalten.';
  }

  @override
  String get assistantKeyUnreadable =>
      'Der gespeicherte Schlüssel lässt sich nicht mehr lesen (geänderte Server-Einstellung). Bitte neu eingeben.';

  @override
  String get assistantKeyRemove => 'Schlüssel löschen';

  @override
  String get assistantTest => 'Verbindung testen';

  @override
  String get assistantTestOk => 'Verbindung klappt.';

  @override
  String get assistantWho => 'Wer darf fragen?';

  @override
  String get assistantAllowStaff => 'Feste Mitarbeiter';

  @override
  String get assistantAllowSeasonal => 'Saisonkräfte';

  @override
  String get assistantLimit => 'Anfragen je Monat';

  @override
  String get assistantLimitHint =>
      'Für den ganzen Betrieb. Ist die Grenze erreicht, antwortet der Assistent bis zum Monatsende nicht mehr.';

  @override
  String get assistantLimitInvalid => 'Eine Zahl von 1 bis 100000';

  @override
  String assistantUsage(int used, int limit, int input, int output) {
    return 'Diesen Monat: $used von $limit Anfragen ($input Token gesendet, $output Token Antwort).';
  }

  @override
  String get assistantCheckFields => 'Bitte Modell und Monatsgrenze prüfen.';

  @override
  String get assistantNoticeTitle => 'Hinweis zur Datenübertragung';

  @override
  String assistantNoticeTransfer(String provider) {
    return 'Für jede Frage sendet der Server Daten Ihres Betriebs an $provider (USA), damit das Modell antworten kann.';
  }

  @override
  String get assistantNoticeWhat =>
      'Gesendet wird die Frage und, was das Modell dafür nachschlägt: Schläge mit Namen und Flächen, gebuchte Arbeit, Aufgaben, Pflanzenschutz-Anwendungen, Lagerbestand und Meldungen. Kosten, Pacht und Zugangsdaten werden nie gesendet.';

  @override
  String get assistantNoticeNames =>
      'Namen von Personen werden vor dem Senden durch Kürzel wie „Person 3“ ersetzt und erst in der Antwort wieder eingesetzt. Was Sie selbst in Freitexte schreiben, kann trotzdem Namen enthalten.';

  @override
  String assistantNoticeTraining(String provider) {
    return 'Nach den Bedingungen von $provider werden Daten, die über die API kommen, nicht zum Training genutzt. Prüfen Sie die aktuellen Bedingungen in Ihrem Konto.';
  }

  @override
  String assistantNoticeContract(String provider) {
    return 'Werden Daten von Mitarbeitern verarbeitet, braucht Ihr Betrieb in der Regel einen Vertrag zur Auftragsverarbeitung (AVV) mit $provider; die Anbieter stellen ihn im Konto bereit.';
  }

  @override
  String get assistantNoticeSaving =>
      'Der Assistent speichert nichts selbst. Auf Ihrem Server wird je Anfrage nur festgehalten, wer gefragt hat und wie viele Token es waren, nicht der Inhalt.';

  @override
  String get assistantNoticeAccept => 'Verstanden, senden erlauben';

  @override
  String get assistantIntro =>
      'Fragen Sie nach Ihren Daten oder erzählen Sie, was erledigt wurde. Vorschläge öffnen das normale Formular; gespeichert wird erst dort.';

  @override
  String get assistantExample1 => 'Was wurde letzte Woche gemacht?';

  @override
  String get assistantExample2 => 'Welche Aufgaben sind diese Woche fällig?';

  @override
  String get assistantExample3 => 'Ich habe heute 3 Stunden gemulcht';

  @override
  String get assistantInputHint => 'Frage oder was erledigt wurde …';

  @override
  String get assistantSend => 'Senden';

  @override
  String get assistantNewChat => 'Neues Gespräch';

  @override
  String get assistantCloudNote =>
      'Antworten kommen vom Anbieter in der Cloud und können Fehler enthalten.';

  @override
  String assistantRemaining(int count) {
    return 'Noch $count Anfragen diesen Monat.';
  }

  @override
  String get assistantProposalWork => 'Vorschlag: Arbeitseintrag';

  @override
  String get assistantProposalTask => 'Vorschlag: Aufgabe';

  @override
  String get assistantProposalAlert => 'Vorschlag: Meldung';

  @override
  String get assistantProposalHint => 'Noch nicht gespeichert.';

  @override
  String get assistantProposalOpen => 'Im Formular öffnen';

  @override
  String assistantHours(double hours) {
    final intl.NumberFormat hoursNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String hoursString = hoursNumberFormat.format(hours);

    return '$hoursString h';
  }

  @override
  String get assistantLimitReached => 'Die Monatsgrenze für den KI-Assistenten ist erreicht.';

  @override
  String get assistantNotAllowed =>
      'Die Betriebsleitung hat den KI-Assistenten für Ihre Rolle nicht freigegeben.';

  @override
  String get assistantNotConfigured =>
      'Der KI-Assistent ist noch nicht eingerichtet (Einstellungen → KI-Assistent).';

  @override
  String get assistantKeyInvalid =>
      'Der API-Schlüssel wurde abgelehnt. Bitte in den Einstellungen prüfen.';

  @override
  String get assistantNoCredit => 'Beim Anbieter ist kein Guthaben mehr vorhanden.';

  @override
  String get assistantModelUnknown =>
      'Dieses Modell kennt der Anbieter nicht. Bitte ein anderes wählen.';

  @override
  String get assistantProviderBusy =>
      'Der Anbieter ist gerade ausgelastet. Bitte gleich noch einmal versuchen.';

  @override
  String get assistantProviderUnreachable => 'Der Anbieter ist nicht erreichbar.';

  @override
  String get assistantRefused => 'Diese Anfrage hat das Modell abgelehnt.';

  @override
  String get assistantTooManySteps =>
      'Die Frage war zu umfangreich. Bitte enger fassen, etwa mit Zeitraum oder Schlag.';

  @override
  String get assistantProviderError => 'Beim Anbieter ist ein Fehler aufgetreten.';

  @override
  String get workGroupPruning => 'Rebschnitt & Holz';

  @override
  String get workGroupCanopy => 'Laubarbeit';

  @override
  String get workGroupVintage => 'Ertrag & Lese';

  @override
  String get workGroupSoil => 'Bodenbearbeitung';

  @override
  String get workGroupSowing => 'Aussaat & Pflege';

  @override
  String get workGroupProtection => 'Pflanzenschutz';

  @override
  String get workGroupFertilising => 'Düngung';

  @override
  String get workGroupEstablishment => 'Anlage';

  @override
  String get workGroupHarvest => 'Ernte';

  @override
  String get workGroupGeneral => 'Allgemein';

  @override
  String get workGroupOwn => 'Eigene';

  @override
  String get workTypeGroup => 'Gruppe';

  @override
  String get workTypeBranch => 'Sparte';

  @override
  String get connectorTitle => 'KI-Verbindungen';

  @override
  String get connectorIntro =>
      'Mit einem eigenen Abo bei Claude oder ChatGPT können Sie dort Fragen zur Schlagkartei stellen. Die Schlagkartei antwortet mit Ihren Rechten; Personen erscheinen nur als Kürzel, und gespeichert wird nichts.';

  @override
  String get connectorAddress => 'Adresse für den Connector';

  @override
  String get connectorCopy => 'Kopieren';

  @override
  String get connectorCopied => 'Adresse kopiert';

  @override
  String get connectorStepsClaude =>
      'Claude: Einstellungen → Connectors → eigenen Connector hinzufügen, Adresse einfügen, dann „Verbinden“.';

  @override
  String get connectorStepsChatgpt =>
      'ChatGPT: Einstellungen → Apps und Connectors → eigenen Connector anlegen (je nach Abo im Entwicklermodus), Adresse einfügen.';

  @override
  String get connectorEnterCode => 'Code eingeben';

  @override
  String get connectorCodeHint =>
      'Den Code zeigt die Anmeldeseite, die Claude oder ChatGPT beim Verbinden öffnet.';

  @override
  String get connectorCheck => 'Weiter';

  @override
  String connectorConfirmTitle(String name) {
    return '$name verbinden?';
  }

  @override
  String connectorConfirmText(String name, String host) {
    return '$name bekommt mit Ihren Rechten Lesezugriff auf die Schlagkartei. Die Antwort geht an $host. Nur zulassen, wenn Sie die Verbindung gerade selbst gestartet haben.';
  }

  @override
  String get connectorDeny => 'Ablehnen';

  @override
  String get connectorAllow => 'Zulassen';

  @override
  String get connectorAllowed => 'Verbunden. Die Anmeldeseite geht von selbst weiter.';

  @override
  String get connectorDenied => 'Abgelehnt.';

  @override
  String connectorRevokeTitle(String name) {
    return 'Verbindung zu $name trennen?';
  }

  @override
  String get connectorRevokeText =>
      'Danach hat diese Verbindung keinen Zugriff mehr. Zum erneuten Verbinden in Claude oder ChatGPT neu anmelden.';

  @override
  String get connectorRevoke => 'Trennen';

  @override
  String connectorSince(String since, String last) {
    return 'verbunden am $since · zuletzt genutzt $last';
  }

  @override
  String get connectorMine => 'Meine Verbindungen';

  @override
  String get connectorNone => 'Keine Verbindungen.';

  @override
  String get connectorEveryone => 'Alle Verbindungen im Betrieb';

  @override
  String get connectorPeople => 'Personenkürzel';

  @override
  String get connectorPeopleHint =>
      'Claude und ChatGPT sehen keine Namen. So lesen Sie deren Antworten:';

  @override
  String get connectorInactive => 'nicht mehr aktiv';

  @override
  String get connectorCodeUnknown => 'Diesen Code gibt es nicht oder er ist abgelaufen.';

  @override
  String get connectorTooManyAttempts => 'Zu viele Versuche. Bitte eine Minute warten.';

  @override
  String get connectorOff => 'Die KI-Verbindung ist ausgeschaltet.';

  @override
  String get connectorDraftBroken =>
      'Dieser Link ist unvollständig. Bitte in Claude oder ChatGPT einen neuen Vorschlag anfordern.';

  @override
  String get connectorDraftHome => 'Zur Übersicht';

  @override
  String get connectorSettingsTitle => 'Connector für Claude und ChatGPT';

  @override
  String get connectorSettingsIntro =>
      'Damit nutzt jede Person ihr eigenes Abo bei Claude oder ChatGPT, ganz ohne API-Schlüssel. Wer fragen darf, gilt wie oben.';

  @override
  String get connectorNoHttps =>
      'Der Server ist nicht über HTTPS erreichbar; der Connector geht nur mit einer öffentlichen HTTPS-Adresse.';

  @override
  String get connectorSwitch => 'Connector erlauben';

  @override
  String get connectorSwitchHint =>
      'Ausschalten sperrt alle Verbindungen sofort; sie bleiben gelistet.';

  @override
  String get connectorNoticeTitle => 'Hinweis zum Connector';

  @override
  String get connectorNoticeTransfer =>
      'Wer verbindet, nutzt sein eigenes Abo bei Anthropic (Claude) oder OpenAI (ChatGPT). Was die Schlagkartei für eine Frage liefert, geht an diesen Anbieter, meist in die USA.';

  @override
  String get connectorNoticeWhat =>
      'Abgerufen wird nur, was für eine Frage nötig ist: Schläge, Arbeiten, Aufgaben, Lager, Hinweise, mit den Rechten der Person, die verbunden hat. Kosten, Pacht und Zugangsdaten nie.';

  @override
  String get connectorNoticeNames =>
      'Namen gehen nie hinaus: Personen heißen dort „Person 3“. Wer wer ist, steht in der App unter KI-Verbindungen.';

  @override
  String get connectorNoticeTraining =>
      'Achtung: Bei privaten Abos können die Anbieter Gespräche zum Training ihrer Modelle verwenden, wenn man das in deren Einstellungen nicht abschaltet. Beim API-Schlüssel oben ist das nicht so.';

  @override
  String get connectorNoticeContract =>
      'Über ein privates Abo gibt es in der Regel keinen Vertrag zur Auftragsverarbeitung zwischen Betrieb und Anbieter. Erlauben Sie den Connector nur, wenn das für Ihren Betrieb in Ordnung ist.';

  @override
  String get connectorNoticeSaving =>
      'Gespeichert wird nichts: Vorschläge kommen als Link, der das normale Formular öffnet. Jede Verbindung lässt sich in der App jederzeit trennen.';

  @override
  String get moduleDescription => 'Schlagbeschreibung';

  @override
  String get moduleDescriptionHint =>
      'Unterlage, Zeilen und geschätzte Zeilenlängen; je Jahr Erziehung und Bodenpflege, auf Äckern Kultur, Zwischenfrucht und Bodenbearbeitung';

  @override
  String descWineYear(int year) {
    return 'Weinjahr $year';
  }

  @override
  String descCropYear(int year) {
    return 'Erntejahr $year';
  }

  @override
  String get descTraining => 'Erziehung';

  @override
  String get descCanes => 'Ruten';

  @override
  String get descSoil => 'Bodenpflege';

  @override
  String get descTillage => 'Bodenbearbeitung';

  @override
  String get descCatchCrop => 'Zwischenfrucht vor der Kultur';

  @override
  String get descNotEntered => 'Noch nicht eingetragen';

  @override
  String get descEnter => 'Eintragen';

  @override
  String get descChange => 'Ändern';

  @override
  String get descEarlier => 'Frühere Jahre';

  @override
  String get descOwn => 'Eigene Angabe …';

  @override
  String get descOwnLabel => 'Eigene Angabe';

  @override
  String get descNone => 'keine Angabe';

  @override
  String get trainingFlatBow => 'Flachbogen';

  @override
  String get trainingHalfBow => 'Halbbogen';

  @override
  String trainingFlatBowCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Flachbögen',
      one: '1 Flachbogen',
    );
    return '$_temp0';
  }

  @override
  String trainingHalfBowCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Halbbögen',
      one: '1 Halbbogen',
    );
    return '$_temp0';
  }

  @override
  String get trainingCordon => 'Kordon';

  @override
  String get trainingMinimal => 'Minimalschnitt';

  @override
  String get trainingReverse => 'Umkehrerziehung';

  @override
  String get soilAllGreen => 'Alle Gassen begrünt';

  @override
  String get soilAlternateGreen => 'Jede 2. Gasse begrünt';

  @override
  String get soilAllOpen => 'Alle Gassen offen';

  @override
  String get tillagePlough => 'Pflug';

  @override
  String get tillageMulch => 'Mulchsaat';

  @override
  String get tillageDirect => 'Direktsaat';

  @override
  String get shapeTitle => 'Geschätzt aus der Karte';

  @override
  String shapeHint(String metres) {
    return 'Schätzwerte aus Umriss, Zeilenrichtung und Zeilenzahl; je Zeilenende sind $metres m Vorgewende abgezogen.';
  }

  @override
  String get shapeWidth => 'Schlagbreite';

  @override
  String get shapeLength => 'Schlaglänge';

  @override
  String get shapeRowLength => 'Zeilenlänge';

  @override
  String shapeRowRange(String min, String max, String mean) {
    return '$min bis $max m, im Schnitt $mean m';
  }

  @override
  String get shapeRowMetres => 'Zeilenmeter';

  @override
  String get shapeVines => 'Stöcke';

  @override
  String get shapeDirection => 'Zeilenrichtung';

  @override
  String get shapeFromEntered => 'eingetragen';

  @override
  String get shapeFromTracks => 'aus GPS-Fahrten';

  @override
  String get shapeFromOutline => 'aus dem Umriss';

  @override
  String get shapeRowCount => 'Zeilen';

  @override
  String get shapeFromSpacing => 'aus dem Zeilenabstand';

  @override
  String get shapeNoRows => 'Zeilenzahl eintragen, dann schätzt die App Zeilenlängen und Spitze.';

  @override
  String get shapeTaper => 'Läuft spitz zu';

  @override
  String shapeTaperValue(String side, int rows, String metres) {
    return 'nach $side: $rows kürzere Zeilen, die kürzeste $metres m';
  }

  @override
  String get shapeNoTaper => 'nein';

  @override
  String get shapeUnavailable => 'Die Schätzung braucht eine Verbindung zum Server.';

  @override
  String get compassN => 'Norden';

  @override
  String get compassNE => 'Nordosten';

  @override
  String get compassE => 'Osten';

  @override
  String get compassSE => 'Südosten';

  @override
  String get compassS => 'Süden';

  @override
  String get compassSW => 'Südwesten';

  @override
  String get compassW => 'Westen';

  @override
  String get compassNW => 'Nordwesten';

  @override
  String surveyTitle(int year) {
    return 'Schlagbeschreibung $year';
  }

  @override
  String get surveyMenu => 'Jahresabfrage';

  @override
  String surveyIntro(int year) {
    return 'Erziehung und Bodenpflege gelten für das Weinjahr $year. Vorgeschlagen ist jeweils der letzte Eintrag.';
  }

  @override
  String surveyOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Schläge offen',
      one: '1 Schlag offen',
      zero: 'Alle Schläge eingetragen',
    );
    return '$_temp0';
  }

  @override
  String get surveyCopyAll => 'Alle offenen wie im Vorjahr';

  @override
  String surveyCopied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Schläge übernommen',
      one: '1 Schlag übernommen',
      zero: 'Nichts zu übernehmen',
    );
    return '$_temp0';
  }

  @override
  String surveySelected(int count) {
    return '$count ausgewählt';
  }

  @override
  String get surveySetTraining => 'Erziehung setzen';

  @override
  String get surveySetSoil => 'Bodenpflege setzen';

  @override
  String surveyLastYear(int year, String value) {
    return 'zuletzt $year: $value';
  }

  @override
  String get surveyNoPrevious => 'noch nie eingetragen';

  @override
  String get surveyCropMissing => 'Kultur fehlt';

  @override
  String surveyCardTitle(int year) {
    return 'Jahr $year: Schläge beschreiben';
  }

  @override
  String surveyCardBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Erziehung und Bodenpflege für $count Schläge eintragen',
      one: 'Erziehung und Bodenpflege für 1 Schlag eintragen',
    );
    return '$_temp0';
  }

  @override
  String surveyCardBodyArable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Kultur und Zwischenfrucht für $count Schläge eintragen',
      one: 'Kultur und Zwischenfrucht für 1 Schlag eintragen',
    );
    return '$_temp0';
  }

  @override
  String surveyCardBodyBoth(int vineyards, int fields) {
    return 'Offen: Weinbau $vineyards, Ackerbau $fields';
  }

  @override
  String surveyIntroArable(int year) {
    return 'Kultur, Zwischenfrucht und Bodenbearbeitung für die Ernte $year. Gemeint ist die Zwischenfrucht, die vor dieser Kultur stand, also im Winter davor. Fertig ist ein Schlag, sobald Kultur und Zwischenfrucht eingetragen sind; auch „Keine Zwischenfrucht“ ist eine Angabe.';
  }

  @override
  String get surveyCopyTillage => 'Bodenbearbeitung wie im Vorjahr';

  @override
  String get surveySetCrop => 'Kultur setzen';

  @override
  String get surveySetCatchCrop => 'Zwischenfrucht setzen';

  @override
  String get surveySetTillage => 'Bodenbearbeitung setzen';

  @override
  String get surveyCatchCropMissing => 'Zwischenfrucht fehlt';

  @override
  String surveyPreviousCrop(int year, String crop) {
    return 'Vorfrucht $year: $crop';
  }

  @override
  String get surveyAsLastYear => 'Wie im Vorjahr';

  @override
  String get surveyClear => 'Auswahl aufheben';

  @override
  String get surveyShortcutOpen => 'Offene';

  @override
  String surveyShortcut(String name, int chosen, int total) {
    return '$name · $chosen/$total';
  }

  @override
  String surveyShortcutWithOpen(String name, int chosen, int total, int open) {
    return '$name · $chosen/$total · $open offen';
  }

  @override
  String surveyShortcutHint(int chosen, int total, int open) {
    return '$chosen von $total Schlägen gewählt, $open noch offen';
  }

  @override
  String get surveyMarkOpen => 'offen';

  @override
  String get surveyMarkDone => 'eingetragen';

  @override
  String get surveyMarkChosen => 'ausgewählt';

  @override
  String surveyNoOutline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Schläge fehlen auf der Karte. In der Liste zeigen',
      one: '1 Schlag fehlt auf der Karte. In der Liste zeigen',
    );
    return '$_temp0';
  }

  @override
  String get surveyNoOutlineFilter => 'Nur Schläge ohne Umriss';

  @override
  String get surveyOverwriteTitle => 'Schon etwas eingetragen';

  @override
  String surveyOverwriteBody(int count, int total, String value) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Bei $count von $total Schlägen steht schon etwas anderes. „Überschreiben“ ersetzt es durch „$value“.',
      one:
          'Bei 1 von $total Schlägen steht schon etwas anderes. „Überschreiben“ ersetzt es durch „$value“.',
    );
    return '$_temp0';
  }

  @override
  String get surveyOverwrite => 'Überschreiben';

  @override
  String surveyOnlyEmpty(int count) {
    return 'Nur leere füllen ($count)';
  }

  @override
  String get surveyNothingToChange => 'Das steht dort schon überall.';

  @override
  String get surveyCropsNeedUpdate =>
      'Die Kultur lässt sich hier erst nach einem Update des Servers eintragen, bis dahin im Schlag selbst.';

  @override
  String get catchCropNone => 'Keine Zwischenfrucht';

  @override
  String get catchCropFrozen => 'abgefrorene Nichtleguminose';

  @override
  String get catchCropAutumn => 'Herbst-eingearb. Nichtlegumin.';

  @override
  String get catchCropSpring => 'Frühjahr-eingearb. Nichtlegumin.';

  @override
  String get catchCropLegumeFrozen => 'abgefrorene Leguminose';

  @override
  String get catchCropLegumeAutumn => 'Herbst-eingearb. Leguminose';

  @override
  String get catchCropHalfLegumeSpring => 'Frühjahr-eingearb. 50%-Leguminose';

  @override
  String get catchCropLegumeSpring => 'Frühjahr-eingearb. Leguminose';

  @override
  String get catchCropFodder => 'Futter-Nichtleguminose';

  @override
  String get catchCropLegumeFodder => 'Futterleguminose';

  @override
  String get trainingBow => 'Bogen (Flach- und Halbbogen)';

  @override
  String benchmarkOnlyTraining(String training) {
    return 'nur $training';
  }

  @override
  String benchmarkOthersShort(String median, int farms) {
    return 'andere Median $median ($farms Betriebe)';
  }

  @override
  String get benchmarkTrainingHint =>
      'Die Zeilen „nur …“ zählen die Schläge mit dieser Erziehung im Weinjahr (Schlagbeschreibung).';

  @override
  String get cadastreTitle => 'Flurstücke';

  @override
  String get cadastreHint => 'Gemarkungen laden oder nach Teilungen neu laden';

  @override
  String get cadastreIntro =>
      'Flurstücke mit Umriss kommen vom Vermessungsamt Rheinland-Pfalz. Gemarkungen aus dem Agrarantrag lädt die Schlagkartei von selbst. Hier laden Sie weitere oder holen nach Teilungen den neuen Stand.';

  @override
  String get cadastreSearch => 'Gemarkung suchen';

  @override
  String get cadastreSearchHint => 'Namen eintippen und aus der Liste wählen';

  @override
  String get cadastreLoad => 'Laden';

  @override
  String get cadastreReload => 'Neu laden';

  @override
  String get cadastreNone => 'Noch keine Gemarkung geladen.';

  @override
  String cadastreStored(int count, String date) {
    return '$count Flurstücke · Stand $date';
  }

  @override
  String cadastreResult(String name, int parcels, int removed) {
    return '$name: $parcels Flurstücke geladen, $removed weggefallen';
  }

  @override
  String get cadastreNotFound => 'Diese Gemarkung kennt das Vermessungsamt nicht.';

  @override
  String get cadastreUnreachable =>
      'Das Vermessungsamt ist gerade nicht erreichbar. Bitte später noch einmal versuchen.';

  @override
  String get serverStorageBox => 'Hetzner Storage Box';

  @override
  String get serverOtherTarget => 'Anderes Ziel';

  @override
  String get serverBoxUser => 'Benutzerkennung der Storage Box';

  @override
  String get serverBoxUserHint => 'z. B. u12345, steht im Hetzner-Kundenkonto bei der Storage Box';

  @override
  String get serverBoxPassword => 'Passwort der Storage Box';

  @override
  String get serverBoxHint =>
      'Vorher im Hetzner-Kundenkonto bei der Storage Box „SSH-Unterstützung“ und „Externe Erreichbarkeit“ einschalten. Das Passwort der Box braucht der Server nur einmal, um seinen Schlüssel dort zu hinterlegen. Gespeichert wird es nicht.';

  @override
  String get serverBoxConnect => 'Verbinden und Probesicherung';

  @override
  String get serverBoxMissing => 'Tragen Sie Benutzerkennung und Passwort der Storage Box ein.';

  @override
  String get serverUnavailable => 'Geht erst, wenn der Helfer auf dem Server läuft (siehe oben).';

  @override
  String get serverRefresh => 'Neu laden';

  @override
  String get farmSwitchTitle => 'Betrieb';

  @override
  String get farmAdd => 'Weiteren Betrieb hinzufügen';

  @override
  String get farmAddHint =>
      'Scannen Sie den Anmeldecode des anderen Betriebs. Der bisherige Betrieb bleibt auf diesem Gerät angemeldet.';

  @override
  String farmPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Einträge nicht gesendet',
      one: '1 Eintrag nicht gesendet',
    );
    return '$_temp0';
  }

  @override
  String get farmSwitching => 'Betrieb wird gewechselt …';

  @override
  String get farmSwitchBlocked =>
      'Bitte zuerst die laufende Arbeit beenden, dann den Betrieb wechseln.';

  @override
  String farmAlreadyAdded(String farm) {
    return '$farm ist auf diesem Gerät schon angemeldet. Wechseln Sie unter Mehr → Betrieb.';
  }

  @override
  String farmRemovedRevoked(String farm) {
    return '$farm hat dieses Gerät abgemeldet. Die Daten dieses Betriebs wurden vom Gerät gelöscht.';
  }

  @override
  String farmRemovedLoggedOut(String farm) {
    return 'Von $farm abgemeldet.';
  }

  @override
  String logoutFarmBody(String farm) {
    return 'Die Daten von $farm auf diesem Gerät werden gelöscht. Die anderen Betriebe bleiben angemeldet.';
  }

  @override
  String get entryNotFound =>
      'Nicht gefunden. Vielleicht wurde der Eintrag gelöscht oder der Link ist veraltet.';

  @override
  String get entryNotFoundBack => 'Zurück';

  @override
  String get errorInvalidInput =>
      'Der Server hat die Eingabe nicht angenommen. Bitte prüfen, ob ein Feld zu lang ist oder eine Zahl nicht passt.';

  @override
  String get errorModuleOff => 'Dieser Bereich ist ausgeschaltet (Einstellungen → Module).';

  @override
  String get errorDemoLocked => 'In der öffentlichen Demo ist das gesperrt.';

  @override
  String get errorDemoFull => 'Die Demo nimmt heute nichts mehr an. Morgen geht es weiter.';

  @override
  String get demoNotice =>
      'Öffentliche Demo: Bitte keine echten Daten eintragen. Alle Besucher sehen sie, nachts wird alles zurückgesetzt.';

  @override
  String get discardTitle => 'Eingaben verwerfen?';

  @override
  String get discardBody => 'Was Sie eingegeben haben, ist noch nicht gespeichert.';

  @override
  String get discardKeep => 'Weiter bearbeiten';

  @override
  String get discardConfirm => 'Verwerfen';

  @override
  String get plotYearInvalid => 'Bitte ein Jahr zwischen 1900 und 2100 eingeben.';

  @override
  String get plotRowCountInvalid => 'Bitte eine ganze Zahl ab 1 eingeben.';

  @override
  String get plotSpacingInvalid => 'Bitte eine Zahl in Metern eingeben, z. B. 2,0.';

  @override
  String get plotAzimuthInvalid => 'Bitte eine Gradzahl von 0 bis unter 360 eingeben.';

  @override
  String get plotParcelsMissing => 'Bitte mindestens ein Flurstück wählen.';

  @override
  String get sprayValueTooLarge => 'Der Wert ist sehr groß. Bitte prüfen.';

  @override
  String get liveNoTaskHint =>
      'Ohne Aufgabe. Die Betriebsleitung kann die Aufgabe später dazu anlegen.';

  @override
  String get liveWhichTask => 'Woran arbeiten Sie?';

  @override
  String get workWithoutTask => 'Ohne Aufgabe';

  @override
  String get liveNeedsRecordHint =>
      'Zu dieser Arbeit gehört eine Aufzeichnung. Wählen Sie eine Aufgabe oder legen Sie nach der Arbeit eine dazu an.';

  @override
  String get workAddTask => 'Aufgabe dazu anlegen';

  @override
  String get workBookedToTask => 'Aufgabe angelegt und die Arbeit ihr zugeordnet.';

  @override
  String get productAddNew => 'Neu hinzufügen';

  @override
  String get productAddOffline =>
      'Neue Mittel lassen sich nur mit Verbindung zum Server anlegen. Ihre Eingaben bleiben erhalten.';

  @override
  String get productDensity => 'Dichte (kg je Liter)';

  @override
  String get productDensityHint =>
      'Steht auf dem Datenblatt, z. B. 1,28 für AHL. Damit wird die Menge in kg in Liter umgerechnet.';

  @override
  String get productDensityMissing =>
      'Dichte fehlt: kg lassen sich nicht in Liter umrechnen, der Verbrauch geht nicht vom Lager ab.';

  @override
  String get productDensityEnter => 'Dichte eintragen';

  @override
  String get productDensityShort => 'Dichte fehlt';

  @override
  String get productPiecesNoStock =>
      'In Stück geführt: kg lassen sich nicht umrechnen, der Verbrauch geht nicht vom Lager ab.';

  @override
  String get needTitle => 'Materialbedarf';

  @override
  String get needOpenPlots => 'Für alle Schläge, die noch keine Aufzeichnung haben.';

  @override
  String get needNeeded => 'Gebraucht';

  @override
  String get needStock => 'Im Lager';

  @override
  String get needOthers => 'Für andere offene Aufgaben';

  @override
  String get needToBuy => 'Noch zu kaufen';

  @override
  String get needEnough => 'Nichts, Bestand reicht';

  @override
  String get needOthersIncomplete =>
      'Der Bedarf anderer Düngungen fehlt hier, weil die Dichte fehlt.';

  @override
  String get fertStockUnit => 'Einheit im Lager';

  @override
  String get stockFromFertRecord => 'aus Düngeaufzeichnung';

  @override
  String get priceTitle => 'Feste Preise';

  @override
  String get priceHint =>
      'Gilt, solange für das Mittel noch kein Einkauf mit Preis gebucht ist. Ein Einkaufspreis geht immer vor.';

  @override
  String get priceNone => 'Kein fester Preis hinterlegt';

  @override
  String get priceMissing => 'Preis fehlt';

  @override
  String get priceMissingHint =>
      'Ohne Preis fehlt dieses Mittel in den Kosten. Tragen Sie einen festen Preis ein oder buchen Sie den Einkauf mit Preis.';

  @override
  String get priceAdd => 'Preis hinzufügen';

  @override
  String get priceEdit => 'Preis ändern';

  @override
  String get priceExists => 'Für diesen Tag gibt es schon einen Preis.';

  @override
  String needPackages(String quantity, int count, String size) {
    return '$quantity ($count × $size)';
  }

  @override
  String priceLabel(String unit) {
    return 'Preis (€ je $unit)';
  }

  @override
  String reportProductsWithoutDensity(int count) {
    return '$count Dünger ohne Dichte: Menge und Kosten fehlen – Kosten unvollständig';
  }

  @override
  String get treatBranch => 'Wofür?';

  @override
  String treatHarvest(int year) {
    return 'Ernte $year';
  }

  @override
  String get treatMoreCrops => 'Weitere Kultur …';

  @override
  String treatNoneGrown(int year) {
    return 'Für die Ernte $year ist auf keinem Acker eine Kultur eingetragen.';
  }

  @override
  String treatNoCrop(int year, String plots) {
    return 'Ohne Kultur für die Ernte $year und deshalb nicht in der Auswahl: $plots';
  }

  @override
  String get treatEnterCrops => 'Kulturen eintragen';

  @override
  String treatPlotMismatch(String plots) {
    return 'Passt nicht zur Auswahl oben: $plots';
  }

  @override
  String treatProductMismatch(String products) {
    return 'Für die gewählte Kultur nicht zugelassen: $products';
  }

  @override
  String get treatRemove => 'Entfernen';

  @override
  String treatCropChanged(String plot, String planned, String crop) {
    return '$plot: Geplant war $planned, jetzt gilt $crop. Bitte prüfen.';
  }

  @override
  String pickFitting(String crops) {
    return 'Nur zugelassen für $crops';
  }

  @override
  String get pickSome => 'nicht für jede gewählte Kultur zugelassen';

  @override
  String get pickNone => 'für die gewählte Kultur nicht zugelassen';

  @override
  String get pickUnknown => 'Zulassung für die Kultur nicht geprüft';

  @override
  String get bbchPlanned => 'BBCH erwartet (optional)';

  @override
  String get bbchPick => 'BBCH-Stadium wählen';

  @override
  String get bbchScaleVine => 'Weinrebe';

  @override
  String get bbchScaleBeet => 'Rübe';

  @override
  String get bbchScaleRape => 'Raps';

  @override
  String get bbchScalePotato => 'Kartoffel';

  @override
  String get bbchScaleGeneral => 'Allgemeine Skala';

  @override
  String bbchScaleLabel(String scale) {
    return 'Skala: $scale';
  }

  @override
  String bbchNotListed(String code, String scale) {
    return '$code ist in der Skala „$scale“ nicht beschrieben.';
  }

  @override
  String bbchSeveral(String crop) {
    return 'Skala nach der größten Fläche ($crop). Das Stadium gilt für alle Schläge; bei verschiedenen Stadien bitte getrennt erfassen.';
  }

  @override
  String get bbchSource => 'Nach der BBCH-Monografie (JKI 2018), gekürzt';

  @override
  String rulesCrop(String crop) {
    return 'Zulassung für $crop';
  }

  @override
  String get rulesPick => 'Anwendung gegen';

  @override
  String get rulesPickNone => 'nicht gewählt';

  @override
  String get rulesDiffer => 'Je nach Schaderreger verschieden, bitte wählen:';

  @override
  String rulesMoreUses(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'und $count weitere Anwendungen',
      one: 'und 1 weitere Anwendung',
    );
    return '$_temp0';
  }

  @override
  String get rulesConditions => 'Anwendungsbestimmungen';

  @override
  String get rulesConditionsMore => 'Je nach Anwendung kommen weitere hinzu.';

  @override
  String rulesOther(int count) {
    return 'Weitere Auflagen ($count)';
  }

  @override
  String get rulesDetails => 'Alle Angaben';

  @override
  String rulesNoUse(String crop) {
    return 'Für $crop ist keine Anwendung zugelassen.';
  }

  @override
  String rulesUnchecked(String what) {
    return 'Nicht geprüft: $what';
  }

  @override
  String get rulesFooter =>
      'Maßgeblich ist die Gebrauchsanleitung. Nie geprüft werden Abstände, Vorgaben zu Fruchtfolge und Wirkstoffen, sonstige Auflagen und Anwendungen, die nicht in der Schlagkartei stehen.';

  @override
  String get uncheckedUses => 'Zulassung (keine BVL-Angaben zu den Anwendungen)';

  @override
  String get uncheckedCrop => 'Schläge ohne Kultur';

  @override
  String get uncheckedDose => 'Aufwand (keine vergleichbare Angabe)';

  @override
  String get uncheckedStage => 'BBCH-Stadium (nicht eingetragen)';

  @override
  String get uncheckedCount => 'Zahl der Anwendungen (keine Höchstzahl in den Daten)';

  @override
  String get uncheckedHistory =>
      'Zahl und Abstand der Anwendungen (Aufzeichnungen hier nicht verfügbar)';

  @override
  String get uncheckedInterval => 'Abstand der Anwendungen';

  @override
  String get uncheckedPerInfestation => 'Höchstzahl je Befall';

  @override
  String get uncheckedPerYear => 'Höchstmenge je Kultur oder Jahr';

  @override
  String get uncheckedDate => 'Auflage mit Datum';

  @override
  String get aspectDose => 'Aufwand';

  @override
  String get aspectStage => 'BBCH';

  @override
  String get aspectCount => 'Zahl der Anwendungen';

  @override
  String get aspectInterval => 'Abstand';

  @override
  String get aspectCalendar => 'Zeitraum';

  @override
  String warnCount(String product, int count, int max, String plots) {
    return '$product: Mit dieser sind es $count Anwendungen, zugelassen sind höchstens $max ($plots). Gezählt ist nur, was in der Schlagkartei steht.';
  }

  @override
  String warnInterval(String product, String interval, String plots) {
    return '$product: Der Mindestabstand von $interval zu einer anderen erfassten Anwendung ist nicht eingehalten ($plots).';
  }

  @override
  String warnClosed(String product, String code, String text) {
    return '$product: Der Tag liegt in der Sperrzeit. $code: $text';
  }

  @override
  String warnConditional(String product, String code, String text) {
    return '$product: Bitte prüfen, ob das auf die Fläche zutrifft. $code: $text';
  }

  @override
  String warnDepends(String product, String aspects) {
    return '$product: Nicht für jeden Schaderreger so zugelassen ($aspects). Bitte am Mittel die Anwendung wählen.';
  }

  @override
  String useCount(int count) {
    return 'max. $count je Kultur oder Jahr';
  }

  @override
  String usePerInfestation(int count) {
    return 'max. $count je Befall';
  }

  @override
  String useMaxAmount(String amount) {
    return 'max. $amount je Kultur oder Jahr';
  }

  @override
  String get useAnyStage => 'BBCH ohne Angabe';

  @override
  String get sourceBbch => 'BBCH-Stadien';

  @override
  String get fertSkippedAsk =>
      'Hier passen mehrere Einträge. Bitte auswählen und die Einheit anlegen:';

  @override
  String get fertSkippedCreate => 'Anlegen';

  @override
  String get fertSkippedCreated => 'Angelegt';

  @override
  String fertNeedsMissing(int count, int year) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Einheiten aus Erntejahr $year fehlen noch',
      one: '1 Einheit aus Erntejahr $year fehlt noch',
    );
    return '$_temp0';
  }

  @override
  String get fertNeedsMissingConfirm =>
      'Diese Einheiten übernehmen? Vorhandene bleiben unverändert.';

  @override
  String get purposeTitle => 'Verwendungszweck';

  @override
  String get purposeNone => 'Nicht angegeben';

  @override
  String get purposeMissing => 'Verwendungszweck nicht angegeben';

  @override
  String get purposeHint =>
      'Manche Mittel sind nur für einen Zweck zugelassen. Ohne Angabe kann die App das nicht prüfen.';

  @override
  String get purposeGrain => 'Körnernutzung';

  @override
  String get purposeMaizeGrain => 'Körnermais';

  @override
  String get purposeMaizeSilage => 'Silomais';

  @override
  String get purposeMaizeFeed => 'Futtermais';

  @override
  String get purposeSilage => 'Silage';

  @override
  String get purposeCcm => 'Corn-Cob-Mix (CCM)';

  @override
  String get purposeForage => 'Futter';

  @override
  String get purposeBiofuel => 'Biokraftstoff';

  @override
  String get purposeSeed => 'Saatguterzeugung';

  @override
  String get purposeSeedPotato => 'Pflanzkartoffel';

  @override
  String get purposeWare => 'Speisekartoffel';

  @override
  String get purposeProcessing => 'Wirtschafts-/Industriekartoffel';

  @override
  String get purposeStarch => 'Stärkekartoffel';

  @override
  String get purposeQualityAb => 'A-/B-Weizen';

  @override
  String get purposeQualityC => 'C-Weizen';

  @override
  String get purposeQualityE => 'E-Weizen';

  @override
  String get purposeBrewing => 'Brauzwecke';

  @override
  String get purposeWholecrop => 'Ganzpflanzensilage (GPS)';

  @override
  String get purposeOil => 'Samen-/Ölnutzung';

  @override
  String get purposeFibre => 'Fasernutzung';

  @override
  String get purposeWine => 'Keltertraube';

  @override
  String usePurpose(String purposes) {
    return 'Zweck: $purposes';
  }

  @override
  String get uncheckedPurpose => 'Verwendungszweck (an der Kultur des Schlags nicht angegeben)';

  @override
  String get uncheckedPurposeUnclear =>
      'Verwendungszweck (die BVL-Angabe lässt offen, ob er passt)';

  @override
  String get uncheckedPurposeData => 'Verwendungszweck (in den Mitteldaten noch nicht enthalten)';

  @override
  String warnPurpose(String product, String plots, String limits) {
    return '$product: für den Verwendungszweck auf $plots nicht zugelassen. In den Daten steht: $limits.';
  }

  @override
  String get settingsTitle => 'Einstellungen';

  @override
  String get settingsSectionAccount => 'Mein Konto';

  @override
  String get settingsSectionWork => 'Arbeit und Auswahllisten';

  @override
  String get settingsSectionConnections => 'Verbindungen und Server';

  @override
  String get settingsFarm => 'Betriebsdaten';

  @override
  String get settingsFarmHint => 'Name, Anschrift, Weinbau oder Ackerbau';

  @override
  String get settingsModulesHint => 'Bereiche ein- oder ausblenden, die der Betrieb nutzt';

  @override
  String get settingsUsersHint => 'Mitarbeiter anlegen, Handys an- und abmelden';

  @override
  String get settingsWorkTypesHint => 'Welche Arbeiten zur Auswahl stehen';

  @override
  String get settingsAlertSubtypesHint => 'Was beim Eintragen eines Hinweises zur Auswahl steht';

  @override
  String get settingsCostRatesHint => 'Kosten je Stunde für Personen und Maschinen';

  @override
  String get settingsResearchHint => 'Mitmachen, ansehen oder beenden';

  @override
  String get settingsGuidance => 'Lenksystem';

  @override
  String get settingsMapsHint => 'Für Schläge ohne Netz';

  @override
  String get settingsConnectorHint => 'Claude oder ChatGPT mit eigenem Abo';

  @override
  String get settingsSourcesHint => 'Woher Karten und amtliche Daten kommen';

  @override
  String get settingsChecklistHint => 'Die ersten Schritte wieder auf der Übersicht';

  @override
  String get settingsAdvanced => 'Erweitert';

  @override
  String get settingsAdvancedHint => 'Technische Werte, die kaum jemand braucht';

  @override
  String get settingsAdvancedNote =>
      'Nur ändern, wenn Sie wissen, was Sie tun. Die Vorgaben passen für die meisten Betriebe.';

  @override
  String get settingsGpsHint => 'Ab wann ein Schlag erkannt wird, Studienaufzeichnung';

  @override
  String get gpsMaxAccuracyHint =>
      'Ungenauere Punkte zählen nicht. Größer: mehr Punkte, aber gröber.';

  @override
  String get gpsBufferHint =>
      'So weit über den Rand hinaus zählt es noch zum Schlag, z. B. beim Wenden.';

  @override
  String get gpsEnterPointsHint => 'So viele Punkte hintereinander im Schlag, bis er erkannt ist.';

  @override
  String get gpsEnterDwellHint =>
      'So lange im Schlag, bis er erkannt ist. Verhindert, dass Vorbeifahren zählt.';

  @override
  String get gpsExitAfterHint => 'So lange außerhalb, bis der Schlag als verlassen gilt.';

  @override
  String get gpsIntervalHint => 'Kürzer: genauere Fahrlinie, aber mehr Akku.';

  @override
  String get gpsDistanceHint =>
      'Spätestens nach diesem Weg kommt ein neuer Punkt. 0 schaltet das ab.';

  @override
  String gpsDefaultValue(String value) {
    return 'Vorgabe: $value';
  }

  @override
  String get gpsDefaults => 'Vorgaben eintragen';

  @override
  String get gpsDefaultsEntered => 'Vorgaben eingetragen. Zum Übernehmen noch speichern.';

  @override
  String get listNoMatch => 'Kein Eintrag passt zu dieser Auswahl.';

  @override
  String get plotsIntro => 'Hier stehen Ihre Weinberge und Äcker mit Karte.';

  @override
  String get plotsIntroOthers => 'Hier stehen die Schläge, sobald die Betriebsleitung sie anlegt.';

  @override
  String get tasksIntro => 'Hier planen Sie Arbeiten: was, auf welchem Schlag, bis wann und wer.';

  @override
  String get tasksIntroOthers =>
      'Hier stehen Ihre Aufgaben, sobald die Betriebsleitung welche anlegt.';

  @override
  String get workIntro => 'Hier steht, was gemacht wurde: wer, wann und auf welchem Schlag.';

  @override
  String get applIntro => 'Hier steht jede ausgebrachte Spritzung mit Mitteln, Menge und Schlägen.';

  @override
  String get productsIntro => 'Hier stehen die Mittel und Dünger, die der Betrieb nutzt.';

  @override
  String get machinesIntro => 'Hier stehen Schlepper und Geräte mit Stunden, Mängeln und Wartung.';

  @override
  String get exportShort => 'Exportieren';

  @override
  String get selectSearch => 'Suchen';

  @override
  String selectNoMatch(String query) {
    return 'Nichts gefunden für „$query“.';
  }

  @override
  String get selectMissing => 'Nicht mehr in der Auswahl';

  @override
  String get materialsTitle => 'Mittel und Menge';

  @override
  String get materialsHint =>
      'Kann leer bleiben. Was hier steht, sehen alle in der Aufgabe, und in der Aufzeichnung ist es schon eingetragen.';

  @override
  String get materialsAddFertiliser => 'Dünger hinzufügen';

  @override
  String materialsLikeLast(String date) {
    return 'Wie letztes Mal ($date)';
  }

  @override
  String materialsSkipped(String products) {
    return 'Nicht übernommen, weil nicht mehr aktiv: $products';
  }

  @override
  String get materialsInactive => 'Dieses Mittel ist nicht mehr aktiv.';

  @override
  String materialsNoCrop(String plots) {
    return 'Keine Kultur eingetragen, deshalb nicht geprüft: $plots';
  }

  @override
  String get materialsDropTitle => 'Mittel entfernen?';

  @override
  String materialsDropBody(String products) {
    return 'Zur neuen Arbeitsart passen die eingetragenen Mittel und Mengen nicht: $products';
  }

  @override
  String get materialsDrop => 'Entfernen und ändern';

  @override
  String get materialsErrorProduct =>
      'Ein Mittel gibt es nicht mehr oder es ist nicht mehr aktiv. Bitte ein anderes wählen.';

  @override
  String get materialsErrorFertiliser =>
      'Zu einer Düngung gehören nur Dünger. Bitte das andere Mittel entfernen.';

  @override
  String get materialsErrorWorkType =>
      'Zu dieser Arbeitsart gehören keine Mittel. Bitte die Arbeitsart prüfen.';

  @override
  String get taskVersionConflict => 'Jemand hat die Aufgabe inzwischen geändert. Bitte neu laden.';

  @override
  String get taskDraft => 'Entwurf';

  @override
  String get taskDraftHint =>
      'Nur die Betriebsleitung sieht einen Entwurf. Erst nach dem Freigeben sehen ihn die anderen.';

  @override
  String get taskDrafts => 'Entwürfe';

  @override
  String taskDraftsAll(int count) {
    return 'Alle $count Entwürfe';
  }

  @override
  String get taskReleased => 'Aufgabe freigegeben';

  @override
  String get taskMoreShareStage => 'behandelter Anteil, BBCH';

  @override
  String get taskMoreShare => 'behandelter Anteil';

  @override
  String bbchExpected(String stage) {
    return 'Erwartet war BBCH $stage.';
  }

  @override
  String get reportSeasonLabel => 'Saison';

  @override
  String get taskFinish => 'Erledigt';

  @override
  String get finishPlotsPick => 'Fertige Schläge wählen';

  @override
  String finishPlotsNone(int count) {
    return 'Welche der $count offenen Schläge sind fertig?';
  }

  @override
  String finishPlotsAll(int count) {
    return 'Alle $count offenen Schläge';
  }

  @override
  String workTaskPlotsPick(int count) {
    return 'Aus $count offenen Schlägen der Aufgabe wählen';
  }

  @override
  String get finishTimesPerPlot => 'Zeiten je Schlag eintragen';

  @override
  String get finishWithoutRecord => 'Ohne Aufzeichnung speichern';

  @override
  String get finishNextSpray =>
      'Als Nächstes folgt die Aufzeichnung: BBCH, Beginn und was sonst noch fehlt.';

  @override
  String get finishNextFertiliser => 'Als Nächstes folgt die Aufzeichnung: Dünger und Menge.';

  @override
  String get workTabOpen => 'Offen';

  @override
  String get workTabDone => 'Erledigt';

  @override
  String workTaskOf(String title) {
    return 'Aufgabe: $title';
  }

  @override
  String get harvestTitle => 'Ernte';

  @override
  String get harvestModuleHint =>
      'Fuhren mit Gewicht erfassen und sehen, was jeder Schlag gebracht hat';

  @override
  String get harvestAdd => 'Fuhre eintragen';

  @override
  String get harvestEdit => 'Fuhre ändern';

  @override
  String get harvestEditHint => 'Die alte Fuhre bleibt als Storno erhalten.';

  @override
  String get harvestGone => 'Diese Fuhre wurde schon geändert oder gelöscht.';

  @override
  String get harvestDelete => 'Fuhre löschen';

  @override
  String get harvestDeleteHint => 'Die Fuhre wird storniert und zählt nicht mehr mit.';

  @override
  String get harvestLoads => 'Fuhren';

  @override
  String harvestLoadsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Fuhren',
      one: '1 Fuhre',
    );
    return '$_temp0';
  }

  @override
  String harvestLoadNumber(int number) {
    return 'Fuhre $number';
  }

  @override
  String get harvestEmpty => 'Für dieses Erntejahr ist noch keine Fuhre eingetragen.';

  @override
  String get harvestFrom => 'Von welchen Schlägen';

  @override
  String harvestSameAsLast(String plots) {
    return 'Wie bei der letzten Fuhre: $plots';
  }

  @override
  String get harvestWhole => 'Ganz';

  @override
  String get harvestPercent => 'Prozent';

  @override
  String get harvestRows => 'Zeilen';

  @override
  String get harvestPercentOfPlot => 'Anteil vom Schlag';

  @override
  String get harvestRowsCount => 'Zeilen geerntet';

  @override
  String get harvestRowsTotal => 'Zeilen insgesamt';

  @override
  String get harvestPercentInvalid => 'Mehr als 0 bis 100';

  @override
  String get harvestRowsInvalid => 'Mehr als 0, höchstens alle Zeilen';

  @override
  String get harvestRowsTotalInvalid => 'Ganze Zahl eintragen';

  @override
  String harvestPartArea(String area) {
    return 'Geerntet: $area';
  }

  @override
  String get harvestFinished => 'Fertig abgeerntet';

  @override
  String get harvestFinishedHint => 'Erst dann zählt der Ertrag je Hektar für den ganzen Schlag.';

  @override
  String get harvestWeight => 'Gewicht';

  @override
  String get harvestNetOnly => 'Nur netto';

  @override
  String get harvestFullEmpty => 'Voll und leer';

  @override
  String get harvestNet => 'Gewicht netto';

  @override
  String get harvestGross => 'Voll gewogen';

  @override
  String get harvestTare => 'Leer gewogen';

  @override
  String harvestNetIs(String weight) {
    return 'Netto: $weight';
  }

  @override
  String get harvestWeightInvalid => 'Gewicht in kg eintragen';

  @override
  String get harvestTareInvalid => 'Muss kleiner sein als voll gewogen';

  @override
  String get harvestMoreLoads => 'Weitere Fuhre von denselben Schlägen';

  @override
  String get harvestMoreLoadsHint =>
      'Alle Fuhren hier kommen zusammen von den Schlägen und Teilen oben.';

  @override
  String harvestLoadRemove(int number) {
    return 'Fuhre $number entfernen';
  }

  @override
  String harvestTotal(String weight) {
    return 'Zusammen: $weight';
  }

  @override
  String get harvestOechsle => 'Oechsle';

  @override
  String get harvestMoisture => 'Feuchte';

  @override
  String get harvestProtein => 'Eiweiß';

  @override
  String get harvestSugar => 'Zuckergehalt';

  @override
  String get harvestValueInvalid => 'Zahl prüfen';

  @override
  String get harvestSplit => 'Aufteilung auf die Schläge';

  @override
  String get harvestSplitArea => 'Nach Fläche';

  @override
  String get harvestSplitManual => 'Selbst eintragen';

  @override
  String get harvestSplitAreaHint =>
      'Geschätzt nach der geernteten Fläche. Der wirkliche Ertrag je Schlag kann abweichen.';

  @override
  String harvestSplitLeft(String weight) {
    return 'Noch zu verteilen: $weight';
  }

  @override
  String harvestSplitOver(String weight) {
    return 'Zu viel verteilt: $weight';
  }

  @override
  String get harvestDay => 'Tag der Ernte';

  @override
  String get harvestWhen => 'Wann';

  @override
  String get harvestBuyer => 'Abnehmer';

  @override
  String get harvestTicket => 'Lieferschein-Nr.';

  @override
  String get harvestMoreContents => 'Abnehmer, Notiz';

  @override
  String get harvestSaveNext => 'Speichern und nächste Fuhre';

  @override
  String harvestSavedNext(String weight) {
    return 'Gespeichert: $weight. Nächste Fuhre eintragen.';
  }

  @override
  String get harvestYield => 'Ertrag';

  @override
  String get harvestAmount => 'Menge';

  @override
  String get harvestArea => 'Geerntete Fläche';

  @override
  String get harvestProvisional => 'vorläufig';

  @override
  String get harvestEstimated => 'geschätzt';

  @override
  String get harvestLegend =>
      'Vorläufig: Der Schlag ist noch nicht als abgeerntet vermerkt. Geschätzt: Eine Fuhre kam von mehreren Schlägen und wurde nach Fläche aufgeteilt.';

  @override
  String get harvestVineyards => 'Weinberge';

  @override
  String get harvestFields => 'Ackerbau';

  @override
  String get harvestNoVariety => 'Ohne Rebsorte';

  @override
  String get harvestNoCrop => 'Ohne Kultur';

  @override
  String get harvestAllYears => 'Alle Jahre';

  @override
  String harvestSeasonHeader(String year) {
    return 'Ernte $year';
  }

  @override
  String get harvestOpen => 'Alles zur Ernte';
}
