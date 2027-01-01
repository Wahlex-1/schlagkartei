// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Polish (`pl`).
class AppLocalizationsPl extends AppLocalizations {
  AppLocalizationsPl([String locale = 'pl']) : super(locale);

  @override
  String get appTitle => 'Open-Schlagkartei';

  @override
  String get loading => 'Ładowanie …';

  @override
  String get save => 'Zapisz';

  @override
  String get formMore => 'Więcej danych';

  @override
  String get fertFertiliserMoreContents => 'Aktywny, notatka';

  @override
  String get fertNeedMoreContents => 'Data ustalenia, własne wartości, notatka';

  @override
  String get applMoreContents => 'Agrofag, wysokość roślin, notatka';

  @override
  String formCheck(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sprawdź jeszcze $count pola, są zaznaczone na czerwono.',
      many: 'Sprawdź jeszcze $count pól, są zaznaczone na czerwono.',
      few: 'Sprawdź jeszcze $count pola, są zaznaczone na czerwono.',
      one: 'Sprawdź jeszcze jedno pole, jest zaznaczone na czerwono.',
    );
    return '$_temp0';
  }

  @override
  String get formWhenWho => 'Kiedy i kto';

  @override
  String get formWhen => 'Kiedy';

  @override
  String get dayToday => 'Dzisiaj';

  @override
  String get dayYesterday => 'Wczoraj';

  @override
  String get dayTomorrow => 'Jutro';

  @override
  String get cancel => 'Anuluj';

  @override
  String get close => 'Zamknij';

  @override
  String get errorNetwork => 'Brak połączenia z serwerem.';

  @override
  String errorGeneric(String message) {
    return 'Coś poszło nie tak: $message';
  }

  @override
  String get enrollTitle => 'Zarejestruj urządzenie';

  @override
  String get enrollHint => 'Zeskanuj kod rejestracyjny, który pokaże Ci kierownictwo gospodarstwa.';

  @override
  String get enrollPasteLink => 'Wklej link';

  @override
  String get enrollLinkLabel => 'Link rejestracyjny';

  @override
  String get enrollInvalidCode => 'To nie jest prawidłowy kod rejestracyjny.';

  @override
  String get enrollFailed => 'Kod rejestracyjny wygasł lub został już użyty. Poproś o nowy.';

  @override
  String get enrollInProgress => 'Rejestrowanie urządzenia …';

  @override
  String get enrollCameraUnavailable =>
      'Brak dostępu do aparatu. Możesz też wkleić link rejestracyjny.';

  @override
  String get loginTitle => 'Logowanie';

  @override
  String get loginUsername => 'Nazwa użytkownika';

  @override
  String get loginPassword => 'Hasło';

  @override
  String get loginUsernameMissing => 'Podaj nazwę użytkownika.';

  @override
  String get loginPasswordMissing => 'Podaj hasło.';

  @override
  String get passwordShow => 'Pokaż hasło';

  @override
  String get passwordHide => 'Ukryj hasło';

  @override
  String get loginButton => 'Zaloguj';

  @override
  String get loginFailed => 'Nieprawidłowa nazwa użytkownika lub hasło.';

  @override
  String get deviceRevoked =>
      'To urządzenie zostało zablokowane. Wszystkie dane lokalne zostały usunięte.';

  @override
  String get loggedOut => 'Wylogowano.';

  @override
  String get homeTitle => 'Wpisy testowe';

  @override
  String get homeEmpty => 'Brak wpisów.';

  @override
  String get probeAdd => 'Dodaj wpis testowy';

  @override
  String get probeNoteLabel => 'Notatka';

  @override
  String get probeStatusPending => 'Jeszcze nie wysłano';

  @override
  String get probeStatusSynced => 'Zsynchronizowano';

  @override
  String probeStatusRejected(String reason) {
    return 'Odrzucone przez serwer: $reason';
  }

  @override
  String probeCreatedBy(String time, String name) {
    return '$time · $name';
  }

  @override
  String get syncNow => 'Synchronizuj teraz';

  @override
  String syncPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count wpisu nie zostało wysłane',
      many: '$count wpisów nie zostało wysłanych',
      few: '$count wpisy nie zostały wysłane',
      one: '1 wpis nie został wysłany',
    );
    return '$_temp0';
  }

  @override
  String get syncAllDone => 'Wszystko zsynchronizowane';

  @override
  String get syncOffline => 'Offline – zostanie wysłane później';

  @override
  String get syncFailed => 'Synchronizacja nie powiodła się';

  @override
  String syncLastRun(String time) {
    return 'Ostatnia synchronizacja: $time';
  }

  @override
  String get menuLogout => 'Wyloguj';

  @override
  String get logoutConfirmTitle => 'Wylogować?';

  @override
  String get logoutConfirmBody => 'Wszystkie dane na tym urządzeniu zostaną usunięte.';

  @override
  String logoutPendingBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count wpisu nie zostało jeszcze wysłane i przepadnie.',
      many: '$count wpisów nie zostało jeszcze wysłanych i przepadnie.',
      few: '$count wpisy nie zostały jeszcze wysłane i przepadną.',
      one: '1 wpis nie został jeszcze wysłany i przepadnie.',
    );
    return '$_temp0 Mimo to wylogować?';
  }

  @override
  String get adminUsersTitle => 'Osoby i urządzenia';

  @override
  String get adminAddUser => 'Dodaj osobę';

  @override
  String get adminDisplayName => 'Imię i nazwisko';

  @override
  String get adminNameRequired => 'Podaj imię i nazwisko';

  @override
  String get adminRole => 'Rola';

  @override
  String get adminLanguage => 'Język';

  @override
  String get roleAdmin => 'Kierownictwo gospodarstwa';

  @override
  String get roleStaff => 'Pracownik stały';

  @override
  String get roleSeasonal => 'Pracownik sezonowy';

  @override
  String get adminInactive => 'nieaktywny';

  @override
  String get adminCreateCode => 'Utwórz kod rejestracyjny';

  @override
  String get adminCodeHint => 'Zeskanuj aplikacją Schlagkartei na urządzeniu tej osoby.';

  @override
  String adminCodeValidUntil(String time) {
    return 'Ważny do $time, tylko jednorazowo';
  }

  @override
  String get adminCodeExpired => 'Kod wygasł';

  @override
  String adminDeviceTokenReused(String time) {
    return '$time użyto starego logowania tego urządzenia. Jeśli urządzenie mogło zostać zgubione lub skopiowane: zablokuj je i zaloguj ponownie.';
  }

  @override
  String get adminDevices => 'Urządzenia';

  @override
  String get adminNoDevices => 'Brak zarejestrowanych urządzeń.';

  @override
  String get adminRevoke => 'Zablokuj';

  @override
  String adminRevokeConfirm(String name) {
    return 'Zablokować urządzenie „$name”? Dane na urządzeniu zostaną usunięte przy następnym połączeniu.';
  }

  @override
  String adminRevokedAt(String time) {
    return 'Zablokowano $time';
  }

  @override
  String adminLastSeen(String time) {
    return 'Ostatnio aktywne: $time';
  }

  @override
  String get adminNeverSeen => 'Jeszcze nieaktywne';

  @override
  String get mapStyleMap => 'Mapa';

  @override
  String get mapStyleAerial => 'Zdjęcie lotnicze';

  @override
  String get menuProbes => 'Wpisy testowe';

  @override
  String get plotsTitle => 'Działki';

  @override
  String get plotsEmpty => 'Brak działek.';

  @override
  String plotsSummary(int count, String area) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count działki',
      many: '$count działek',
      few: '$count działki',
      one: '1 działka',
    );
    return '$_temp0 · $area';
  }

  @override
  String get plotsFilterAll => 'Wszystkie';

  @override
  String get plotsFilter => 'Filtr';

  @override
  String get plotsFilterShow => 'Pokaż';

  @override
  String get plotKindVineyard => 'Winnica';

  @override
  String get plotKindArable => 'Pole uprawne';

  @override
  String get plotsViewMap => 'Mapa';

  @override
  String get plotsViewList => 'Lista';

  @override
  String get plotsShowParcels => 'Pokaż działki ewidencyjne';

  @override
  String get plotsSearch => 'Szukaj działki';

  @override
  String get plotAdd => 'Dodaj działkę';

  @override
  String get plotNeedsReview => 'Sprawdź obrys';

  @override
  String get plotNeedsReviewHint =>
      'Tylko część działki ewidencyjnej należy do tej działki. Obrysuj ją na mapie.';

  @override
  String get plotStatusCleared => 'ugór (wykarczowana)';

  @override
  String get plotFallow => 'Ugór';

  @override
  String get plotFallowHint =>
      'Wykarczowana, ale jeszcze nie obsadzona. Działkę nadal można wybrać, ale nie należy do grup odmian ani nasadzeń.';

  @override
  String get plotName => 'Nazwa';

  @override
  String get plotFieldName => 'Gewann (nazwa pola)';

  @override
  String get plotFieldNameOptional => 'Nazwa łanu (opcjonalnie)';

  @override
  String get plotUnitName => 'Nazwa jednostki';

  @override
  String get plotKind => 'Użytkowanie';

  @override
  String get plotVariety => 'Odmiana';

  @override
  String get plotVarietyNone => 'brak';

  @override
  String get plotVarietySearch => 'Szukaj odmiany';

  @override
  String get plotVarietyOwn => 'W gospodarstwie';

  @override
  String get plotVarietyMore => 'Inne odmiany';

  @override
  String plotVarietyNewWhite(String name) {
    return 'Dodaj „$name” jako odmianę białą';
  }

  @override
  String plotVarietyNewRed(String name) {
    return 'Dodaj „$name” jako odmianę czerwoną';
  }

  @override
  String get plotRootstock => 'Podkładka';

  @override
  String get plotPlantingYear => 'Rok nasadzenia';

  @override
  String get plotRowCount => 'Rzędy';

  @override
  String get plotRowSpacing => 'Rozstaw rzędów (m)';

  @override
  String get plotVineSpacing => 'Rozstaw krzewów (m)';

  @override
  String get plotRowAzimuth => 'Kierunek rzędów (°)';

  @override
  String plotCropIn(int season) {
    return 'Uprawa $season';
  }

  @override
  String get plotCropNone => 'nie wpisano';

  @override
  String get plotNotes => 'Notatki';

  @override
  String get plotMoreContents => 'Podkładka, rzędy i rozstawy';

  @override
  String get plotStatus => 'Status';

  @override
  String get plotAreaCalc => 'Powierzchnia (zmierzona)';

  @override
  String get plotAreaOfficial => 'Powierzchnia (kataster)';

  @override
  String get plotValidFrom => 'Ważne od';

  @override
  String get plotParcels => 'Działki ewidencyjne';

  @override
  String get plotNoParcels => 'Brak przypisanych działek ewidencyjnych.';

  @override
  String get plotCrops => 'Uprawy w poszczególnych latach';

  @override
  String get plotAddCrop => 'Wpisz uprawę';

  @override
  String get plotCropSeason => 'Rok zbioru';

  @override
  String get plotCropName => 'Uprawa';

  @override
  String get cropSearch => 'Szukaj uprawy lub kodu EPPO';

  @override
  String get cropSearchBvl => 'Inne uprawy (BVL)';

  @override
  String get cropSearchBvlFailed => 'Nie można teraz wyszukać innych upraw.';

  @override
  String get cropSearchNone => 'Nie znaleziono uprawy';

  @override
  String get cropGroupCereals => 'Zboża';

  @override
  String get cropGroupMaize => 'Kukurydza';

  @override
  String get cropGroupRootCrops => 'Okopowe';

  @override
  String get cropGroupOilseeds => 'Rośliny oleiste';

  @override
  String get cropGroupLegumes => 'Rośliny strączkowe';

  @override
  String get cropGroupForage => 'Rośliny pastewne i użytki zielone';

  @override
  String get cropGroupOther => 'Inne uprawy';

  @override
  String get plotEdit => 'Edytuj dane';

  @override
  String get plotEditParcels => 'Edytuj działki ewidencyjne';

  @override
  String get plotEditOutline => 'Edytuj obrys';

  @override
  String get plotNewPeriod => 'Nowy okres';

  @override
  String get plotNewPeriodHint =>
      'Przy karczowaniu, nowym nasadzeniu lub zmianie powierzchni. Dotychczasowy stan zostaje zachowany dla starych wpisów.';

  @override
  String get plotNewPeriodFrom => 'Nowy okres od';

  @override
  String get parcelDistrict => 'Obręb';

  @override
  String get parcelDistrictSearch => 'Szukaj obrębu';

  @override
  String get parcelNumber => 'Działka ewidencyjna';

  @override
  String get parcelNumbers => 'Numery działek';

  @override
  String get parcelNumbersHint => 'np. 447, 448, 1230/2';

  @override
  String get parcelLookup => 'Szukaj działek';

  @override
  String get parcelDistrictMissing => 'Wybierz obręb z listy.';

  @override
  String get parcelNumbersMissing => 'Podaj numery działek ewidencyjnych.';

  @override
  String get parcelShareInvalid => 'Podaj liczbę większą od 0.';

  @override
  String parcelShareOf(String share, String total) {
    return '$share z $total';
  }

  @override
  String parcelNotFound(String numbers) {
    return 'Nie znaleziono w katastrze: $numbers';
  }

  @override
  String get parcelShare => 'Udział (m²)';

  @override
  String get parcelArea => 'Działka (m²)';

  @override
  String get parcelSite => 'Położenie';

  @override
  String get parcelOwned => 'Własność';

  @override
  String get parcelLeased => 'Dzierżawa';

  @override
  String get parcelCooperative => 'ZGM';

  @override
  String get parcelPartial => 'Część działki';

  @override
  String get parcelRemove => 'Usuń';

  @override
  String get outlineTitle => 'Edytuj obrys';

  @override
  String get outlineHelpEdit =>
      'Przesuwaj punkty. Dotknięcie punktu pośredniego dodaje punkt, długie przytrzymanie go usuwa.';

  @override
  String get outlineHelpDraw => 'Dotykaj kolejno na mapie punktów nowego obrysu.';

  @override
  String get outlineDraw => 'Narysuj od nowa';

  @override
  String get outlineUndo => 'Usuń ostatni punkt';

  @override
  String get outlineReset => 'Przywróć według działek ewidencyjnych';

  @override
  String get outlineTooFewPoints => 'Obrys musi mieć co najmniej trzy punkty.';

  @override
  String get saved => 'Zapisano.';

  @override
  String get add => 'Dodaj';

  @override
  String get versionConflict => 'Ktoś w międzyczasie zmienił działkę. Załaduj ponownie.';

  @override
  String get plotGroupVersionConflict => 'Ktoś w międzyczasie zmienił grupę. Załaduj ponownie.';

  @override
  String get yes => 'tak';

  @override
  String get no => 'nie';

  @override
  String get productsTitle => 'Środki';

  @override
  String get productsEmpty => 'Brak środków na liście.';

  @override
  String get productsSearch => 'Szukaj środka';

  @override
  String get productKind => 'Rodzaj';

  @override
  String get productKindPpp => 'Ochrona roślin';

  @override
  String get productKindFertilizer => 'Nawóz';

  @override
  String get productKindOther => 'Inne';

  @override
  String get productUnit => 'Jednostka';

  @override
  String get productUnitL => 'l';

  @override
  String get productUnitKg => 'kg';

  @override
  String get productUnitPcs => 'szt.';

  @override
  String get productName => 'Nazwa';

  @override
  String get productRegistrationNumber => 'Numer zezwolenia';

  @override
  String get productManufacturer => 'Producent';

  @override
  String get productNotes => 'Notatki';

  @override
  String get productActiveSubstances => 'Substancje czynne';

  @override
  String get productAdd => 'Dodaj środek';

  @override
  String get productAddFromBvl => 'Z bazy danych BVL';

  @override
  String get productAddManual => 'Dodaj własny środek';

  @override
  String get productEdit => 'Edytuj';

  @override
  String get productDeactivate => 'Usuń z listy';

  @override
  String productDeactivateConfirm(String name) {
    return 'Usunąć „$name” z listy? Dotychczasowe wpisy zostaną zachowane.';
  }

  @override
  String productAuthorizedUntil(String date) {
    return 'Zezwolenie do $date';
  }

  @override
  String productUseBy(String date) {
    return 'Zezwolenie wygasło, termin zużycia do $date';
  }

  @override
  String get productNotUsable => 'Nie wolno już stosować';

  @override
  String get productUnknown => 'Nie ma już w bazie danych BVL';

  @override
  String get productOwn => 'Własny środek';

  @override
  String get productUses => 'Zastosowania dla upraw gospodarstwa';

  @override
  String get productNoUses => 'Dla upraw gospodarstwa nie ma dozwolonego zastosowania.';

  @override
  String get productRestrictions => 'Warunki stosowania środka';

  @override
  String get productExists => 'Ten środek jest już na liście.';

  @override
  String get productRegistrationRequired =>
      'Dla środków ochrony roślin numer zezwolenia jest obowiązkowy.';

  @override
  String get productNameRequired => 'Wpisz nazwę.';

  @override
  String get productVersionConflict => 'Ktoś w międzyczasie zmienił środek. Załaduj ponownie.';

  @override
  String useStage(String from, String to) {
    return 'BBCH $from do $to';
  }

  @override
  String get useDose => 'Dawka';

  @override
  String useWater(String range) {
    return 'Woda $range';
  }

  @override
  String useApplications(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'najwyżej $count zabiegu na uprawę lub rok',
      many: 'najwyżej $count zabiegów na uprawę lub rok',
      few: 'najwyżej $count zabiegi na uprawę lub rok',
      one: 'najwyżej 1 zabieg na uprawę lub rok',
    );
    return '$_temp0';
  }

  @override
  String useInterval(String range) {
    return 'Odstęp $range';
  }

  @override
  String get useWaitingPeriod => 'Okres karencji';

  @override
  String useWaitingDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days dnia',
      many: '$days dni',
      few: '$days dni',
      one: '1 dzień',
    );
    return '$_temp0';
  }

  @override
  String useExcluded(String name) {
    return 'bez $name';
  }

  @override
  String get usePests => 'Agrofagi';

  @override
  String get useRestrictions => 'Warunki stosowania';

  @override
  String useDistance(String distance) {
    return '$distance m';
  }

  @override
  String get bvlSearchTitle => 'Baza danych BVL';

  @override
  String get bvlSearchHint => 'Nazwa lub numer zezwolenia';

  @override
  String bvlStatus(String date) {
    return 'Stan BVL z $date';
  }

  @override
  String get bvlNotLoaded =>
      'Dane BVL nie zostały jeszcze pobrane. Serwer pobierze je w ciągu kilku minut.';

  @override
  String bvlFarmUses(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count zastosowania dla upraw gospodarstwa',
      many: '$count zastosowań dla upraw gospodarstwa',
      few: '$count zastosowania dla upraw gospodarstwa',
      one: '1 zastosowanie dla upraw gospodarstwa',
      zero: 'brak zastosowań dla upraw gospodarstwa',
    );
    return '$_temp0';
  }

  @override
  String get bvlInList => 'Na liście';

  @override
  String get bvlAdd => 'Dodaj do listy';

  @override
  String get bvlNoResults => 'Nic nie znaleziono.';

  @override
  String get bvlSource =>
      'Dane: Federalny Urząd Ochrony Konsumentów i Bezpieczeństwa Żywności (BVL)';

  @override
  String get navPlots => 'Działki';

  @override
  String get navProducts => 'Środki';

  @override
  String productPackageSize(String unit) {
    return 'Wielkość opakowania ($unit, opcjonalnie)';
  }

  @override
  String get productPackageSizeHint => 'np. 5 dla kanistra 5 l';

  @override
  String get stockTitle => 'Magazyn';

  @override
  String stockInStore(String quantity) {
    return '$quantity w magazynie';
  }

  @override
  String get stockMovements => 'Księgowania';

  @override
  String stockQuantity(String quantity) {
    return 'Stan: $quantity';
  }

  @override
  String get stockNegative => 'Stan jest ujemny – sprawdź przyjęcia i inwentaryzację.';

  @override
  String get stockPurchase => 'Przyjęcie';

  @override
  String get stockConsumption => 'Zużycie';

  @override
  String get stockInventory => 'Inwentaryzacja';

  @override
  String get stockGiveBack => 'Zwrot do sprzedawcy';

  @override
  String get stockDisposal => 'Utylizacja';

  @override
  String get stockEmpty => 'Brak wpisów.';

  @override
  String get stockDate => 'Data';

  @override
  String get stockPackageCount => 'Liczba opakowań';

  @override
  String stockPackageSize(String unit) {
    return 'Wielkość opakowania ($unit)';
  }

  @override
  String stockAmount(String unit) {
    return 'Ilość ($unit)';
  }

  @override
  String stockTotal(String quantity) {
    return 'Ilość: $quantity';
  }

  @override
  String stockUnitPrice(String unit) {
    return 'Cena za $unit w € (opcjonalnie)';
  }

  @override
  String get stockNotes => 'Notatka (opcjonalnie)';

  @override
  String stockCounted(String unit) {
    return 'Policzony stan ($unit)';
  }

  @override
  String stockBooked(String quantity) {
    return 'Według wpisów: $quantity';
  }

  @override
  String stockDifference(String quantity) {
    return 'Korekta: $quantity';
  }

  @override
  String get stockNoDifference => 'Stan się zgadza, nic nie zostanie zapisane.';

  @override
  String get stockInvalidNumber => 'Wpisz liczbę większą od 0.';

  @override
  String get stockInvalidCount => 'Wpisz liczbę całkowitą od 1.';

  @override
  String get stockInvalidPrice => 'Wpisz cenę od 0.';

  @override
  String get stockBook => 'Zapisz';

  @override
  String get stockBookedSnack => 'Zapisano.';

  @override
  String get stockReverse => 'Anuluj wpis';

  @override
  String stockReverseConfirm(String text) {
    return 'Anulować wpis „$text”? Pozostanie widoczny jako przekreślony.';
  }

  @override
  String get stockReversal => 'Storno';

  @override
  String get stockReversed => 'anulowano';

  @override
  String get stockPending => 'Jeszcze nie przesłano';

  @override
  String stockRejected(String reason) {
    return 'Odrzucone przez serwer: $reason';
  }

  @override
  String stockCountedText(String quantity) {
    return 'policzono $quantity';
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
  String get sprayRelease => 'Zatwierdź';

  @override
  String get sprayPlots => 'Działki';

  @override
  String get sprayPlotsChoose => 'Wybierz działki';

  @override
  String sprayProductRemove(String product) {
    return 'Usuń $product';
  }

  @override
  String sprayPlotsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count działki',
      many: '$count działek',
      few: '$count działki',
      one: '1 działka',
    );
    return '$_temp0';
  }

  @override
  String get sprayPlotsRequired => 'Wybierz co najmniej jedną działkę.';

  @override
  String get sprayShare => 'Opryskiwana część (%)';

  @override
  String get sprayShareHint => 'np. 33 dla pasa pod krzewami';

  @override
  String get sprayShareInvalid => 'Wpisz od 1 do 100.';

  @override
  String get sprayWater => 'Woda (l/ha)';

  @override
  String get sprayTank => 'Pojemność zbiornika (l)';

  @override
  String get sprayProducts => 'Środki';

  @override
  String get sprayProductAdd => 'Dodaj środek';

  @override
  String get sprayProductsRequired => 'Dodaj co najmniej jeden środek.';

  @override
  String sprayDose(String unit) {
    return 'Dawka ($unit/ha)';
  }

  @override
  String get sprayAuthorisedDoses => 'Dozwolone:';

  @override
  String get sprayNotes => 'Notatka (opcjonalnie)';

  @override
  String sprayTotalArea(String area) {
    return 'Opryskiwana powierzchnia: $area';
  }

  @override
  String sprayShareText(String pct) {
    return 'Udział $pct %';
  }

  @override
  String sprayWaterTotal(String quantity) {
    return 'Woda łącznie: $quantity';
  }

  @override
  String sprayProductTotal(String dose, String total) {
    return '$dose/ha · łącznie $total';
  }

  @override
  String sprayFills(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count napełnienia',
      many: '$count napełnień',
      few: '$count napełnienia',
      one: '1 napełnienie',
      zero: 'Brak napełnień',
    );
    return '$_temp0';
  }

  @override
  String sprayFill(int n, String water) {
    return 'Napełnienie $n: $water wody';
  }

  @override
  String sprayFillRest(String water) {
    return 'Napełnienie resztkowe: $water wody';
  }

  @override
  String get sprayWarnings => 'Uwagi';

  @override
  String sprayWarnNotUsable(String product) {
    return '$product: brak ważnego zezwolenia.';
  }

  @override
  String sprayWarnDose(String product, String dose, String max) {
    return '$product: dawka $dose przekracza dozwoloną maksymalną ilość $max.';
  }

  @override
  String sprayWarnCrop(String product, String plots) {
    return '$product: brak zezwolenia dla uprawy na $plots.';
  }

  @override
  String sprayWarnStock(String product, String needed, String available) {
    return '$product: potrzeba $needed, w magazynie $available.';
  }

  @override
  String get sprayPickProduct => 'Wybierz środek';

  @override
  String get sprayUnknown => 'Nieznane';

  @override
  String get sprayDone => 'Gotowe';

  @override
  String get sprayPlotsSearch => 'Szukaj działki';

  @override
  String get plotPickMap => 'Mapa';

  @override
  String get plotPickList => 'Lista';

  @override
  String get plotPickTapHint => 'Dotknij działek na mapie';

  @override
  String get plotPickNone => 'Nie wybrano jeszcze działki';

  @override
  String plotPickSummary(int count, String area) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count działki · $area',
      many: '$count działek · $area',
      few: '$count działki · $area',
      one: '1 działka · $area',
    );
    return '$_temp0';
  }

  @override
  String get plotGroups => 'Grupy';

  @override
  String get plotGroupsTitle => 'Grupy działek';

  @override
  String get plotGroupsEmpty => 'Brak grup.';

  @override
  String get plotGroupAdd => 'Utwórz grupę';

  @override
  String get plotGroupEdit => 'Edytuj grupę';

  @override
  String get plotGroupName => 'Nazwa';

  @override
  String get plotGroupNameRequired => 'Wpisz nazwę.';

  @override
  String get plotGroupColor => 'Kolor';

  @override
  String get plotGroupPlots => 'Działki w grupie';

  @override
  String get plotGroupDelete => 'Usuń grupę';

  @override
  String plotGroupDeleteConfirm(String name) {
    return 'Usunąć grupę „$name”? Działki pozostaną.';
  }

  @override
  String get plotGroupExists => 'Grupa o tej nazwie już istnieje.';

  @override
  String get plotGroupFilterAll => 'Wszystkie grupy';

  @override
  String get plotGroupsHint =>
      'Dotknięcie grupy wybiera wszystkie jej działki, ponowne dotknięcie je usuwa.';

  @override
  String plotGroupNewPlanting(String year) {
    return 'Nasadzenie w tym roku ($year)';
  }

  @override
  String plotGroupLastPlanting(String year) {
    return 'Nasadzenie w zeszłym roku ($year)';
  }

  @override
  String get plotGroupsOwn => 'Własne grupy';

  @override
  String get plotGroupsAuto => 'Grupy automatyczne';

  @override
  String get plotGroupsAutoHint =>
      'Wynikają z odmiany i roku nasadzenia winnic i aktualizują się same.';

  @override
  String get navApplications => 'Zabiegi';

  @override
  String get applTitle => 'Zabiegi ochrony roślin';

  @override
  String get applEmpty => 'Brak wpisanych zabiegów.';

  @override
  String get applAdd => 'Wpisz zabieg';

  @override
  String get applStageWeather => 'Faza rozwojowa i pogoda';

  @override
  String applWarningsOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count uwagi znajdują się wyżej przy środkach.',
      many: '$count uwag znajduje się wyżej przy środkach.',
      few: '$count uwagi znajdują się wyżej przy środkach.',
      one: '1 uwaga znajduje się wyżej przy środku.',
    );
    return '$_temp0';
  }

  @override
  String applTitleOne(String date) {
    return 'Zabieg z $date';
  }

  @override
  String get applApplicator => 'Wykonawca';

  @override
  String get applStart => 'Początek';

  @override
  String get applEnd => 'Koniec';

  @override
  String get applEndNone => 'Koniec (opcjonalnie)';

  @override
  String get applEndBeforeStart => 'Koniec jest przed początkiem.';

  @override
  String get applBbch => 'Faza BBCH';

  @override
  String get applBbchHint => 'dwucyfrowa, np. 61';

  @override
  String get applBbchInvalid => 'Wpisz dwucyfrową fazę BBCH.';

  @override
  String get applTarget => 'Agrofag (opcjonalnie)';

  @override
  String get applWeather => 'Pogoda (opcjonalnie)';

  @override
  String get applWater => 'Woda w l/ha (opcjonalnie)';

  @override
  String get applStartHint => 'Dzień i godzina należą do ewidencji.';

  @override
  String get applCrop => 'Uprawa';

  @override
  String get applPlotRecorded => 'już wpisano';

  @override
  String applTotal(String unit) {
    return 'Zużycie łącznie ($unit)';
  }

  @override
  String get applTotalHint => 'obliczone, można zmienić';

  @override
  String get applTotalReset => 'Oblicz ponownie';

  @override
  String get applTotalNoArea => 'Obliczy się po wybraniu działek.';

  @override
  String applNoCrop(String plot) {
    return '$plot: na ten sezon nie wpisano uprawy. Najpierw wpisz uprawę przy działce.';
  }

  @override
  String get applCropChoice => 'Dla której uprawy był zabieg?';

  @override
  String applCropOption(String crop, int season) {
    return '$crop (zbiór $season)';
  }

  @override
  String applCropNext(int year, String crop) {
    return 'Na rok $year nie wpisano uprawy. Zapisana zostanie następna uprawa: $crop.';
  }

  @override
  String applNoRegistration(String product) {
    return '$product: brak numeru zezwolenia. Uzupełnij go przy środku.';
  }

  @override
  String get applSaved => 'Zabieg zapisany';

  @override
  String applRejected(String reason) {
    return 'Odrzucone przez serwer: $reason';
  }

  @override
  String get applReverse => 'Anuluj wpis';

  @override
  String applReverseConfirm(String date) {
    return 'Anulować zabieg z $date? Zużycie zostanie z powrotem doliczone do magazynu.';
  }

  @override
  String get applReversedSnack => 'Zabieg anulowany';

  @override
  String get applReversal => 'Storno';

  @override
  String get applReversed => 'anulowano';

  @override
  String applWarnBbch(String product, String stage, String ranges) {
    return '$product: BBCH $stage jest poza dozwolonym zakresem ($ranges).';
  }

  @override
  String get exportTitle => 'Eksport ochrony roślin';

  @override
  String get exportPeriod => 'Okres';

  @override
  String get exportAllPlots => 'Wszystkie działki';

  @override
  String get exportFormat => 'Format';

  @override
  String get exportPdf => 'PDF do kontroli';

  @override
  String get exportCsv => 'CSV do Excela';

  @override
  String get exportOrder => 'Kolejność w PDF';

  @override
  String get exportByDate => 'według daty';

  @override
  String get exportByPlot => 'według działki';

  @override
  String get exportHint =>
      'Jeden wiersz na zabieg, działkę i środek. Anulowane zabiegi nie są uwzględnione. Eksport wymaga połączenia z internetem.';

  @override
  String get exportStart => 'Eksportuj';

  @override
  String get workTypesTitle => 'Rodzaje prac';

  @override
  String get workTypeAdd => 'Dodaj rodzaj pracy';

  @override
  String get workTypeEdit => 'Edytuj rodzaj pracy';

  @override
  String get workTypeNameDe => 'Nazwa (niemiecki)';

  @override
  String get workTypeCategory => 'Dział';

  @override
  String get workTypeCountsArea => 'Liczy powierzchnię';

  @override
  String get workTypeCountsAreaHint => 'Wyłącz dla prac bez powierzchni działki, np. warsztat';

  @override
  String get workTypeNoArea => 'bez powierzchni';

  @override
  String get workCategoryManual => 'Praca ręczna';

  @override
  String get workCategoryMachine => 'Praca maszynowa';

  @override
  String get workCategorySpray => 'Ochrona roślin';

  @override
  String get workCategoryHarvest => 'Zbiór';

  @override
  String get workCategoryOther => 'Inne';

  @override
  String get workActive => 'Aktywny';

  @override
  String get workInactive => 'wyłączony';

  @override
  String get workNameRequired => 'Wpisz nazwę.';

  @override
  String get machinesTitle => 'Maszyny';

  @override
  String get machineAdd => 'Dodaj maszynę';

  @override
  String get machineEdit => 'Edytuj maszynę';

  @override
  String get machineName => 'Nazwa';

  @override
  String get machineKind => 'Typ';

  @override
  String get machineMoreContents => 'Zakup, użytkowanie i koszty';

  @override
  String get machineOne => 'Maszyna';

  @override
  String get machineKindNone => 'Typ nieustawiony';

  @override
  String get machineKindTractor => 'Ciągnik';

  @override
  String get machineKindImplement => 'Narzędzie doczepiane';

  @override
  String get machineKindSprayer => 'Opryskiwacz';

  @override
  String get machineKindHarvester => 'Kombajn';

  @override
  String get machineKindVehicle => 'Pojazd';

  @override
  String get machineKindOther => 'Inne urządzenie';

  @override
  String get machineHourMeterStart => 'Motogodziny przy przejęciu (opcjonalnie)';

  @override
  String get machinePurchaseDate => 'Data zakupu';

  @override
  String get machinePurchasePrice => 'Cena zakupu w € (opcjonalnie)';

  @override
  String get machineServiceLife => 'Okres użytkowania w latach (opcjonalnie)';

  @override
  String get navWork => 'Praca';

  @override
  String get workTitle => 'Prace';

  @override
  String get workAdd => 'Dopisz pracę';

  @override
  String get workChange => 'Zmień pracę';

  @override
  String get workChangeHint =>
      'Przy zapisie poprzedni wpis zostanie anulowany, a zmieniony zaksięgowany na nowo.';

  @override
  String workCrewCount(int count) {
    return '$count os.';
  }

  @override
  String workRejected(String reason) {
    return 'Odrzucone przez serwer: $reason';
  }

  @override
  String get workType => 'Rodzaj pracy';

  @override
  String get workTypeRequired => 'Wybierz rodzaj pracy.';

  @override
  String get workDay => 'Dzień';

  @override
  String get workCrew => 'Osoby';

  @override
  String get workCrewChoose => 'Wybierz osoby';

  @override
  String get workCrewHint => 'Wszystkie osoby otrzymują te same działki i godziny.';

  @override
  String get workHelpers => 'Pomocnicy bez nazwiska';

  @override
  String get workHelpersHint => 'W rozliczeniu liczeni według stawki „Pomocnik”.';

  @override
  String workHelpersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pomocników',
      many: '$count pomocników',
      few: '$count pomocnicy',
      one: '1 pomocnik',
    );
    return '$_temp0';
  }

  @override
  String get workHelpersLess => 'O jednego mniej';

  @override
  String get workHelpersMore => 'O jednego więcej';

  @override
  String workCrewApply(int count) {
    return 'Przejmij $count';
  }

  @override
  String get workTask => 'Zadanie (opcjonalnie)';

  @override
  String get workTaskPick => 'Wybierz zadanie';

  @override
  String get workTaskHint =>
      'Czy praca należy do zaplanowanego zadania? Wtedy zostanie do niego zaliczona.';

  @override
  String get workBranch => 'Praca w';

  @override
  String workTaskPlots(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Dodaj otwarte działki zadania ($count)',
      one: 'Dodaj otwartą działkę zadania',
    );
    return '$_temp0';
  }

  @override
  String get workMachine => 'Maszyna (opcjonalnie)';

  @override
  String get workImplement => 'Narzędzie doczepiane (opcjonalnie)';

  @override
  String get workMachineNone => 'brak';

  @override
  String get workSegments => 'Działki i godziny';

  @override
  String get workAddTimeSpan => 'Przedział czasu';

  @override
  String get workSegmentsRequired => 'Dodaj co najmniej jedną działkę z godziną od–do.';

  @override
  String get workNoPlot => 'bez działki';

  @override
  String get workAreaFull => 'cała';

  @override
  String get workAreaRows => 'Rzędy';

  @override
  String get workAreaShare => 'Procent';

  @override
  String workRowsOf(int total) {
    return 'Rzędy (z $total)';
  }

  @override
  String get workSharePct => 'Udział w %';

  @override
  String workRowsInvalid(int total) {
    return 'Wpisz liczbę rzędów od 1 do $total.';
  }

  @override
  String workRowsCount(int count) {
    return 'Rzędów: $count';
  }

  @override
  String get workEndNotAfterStart => 'Koniec musi być po początku.';

  @override
  String get workOverlap => 'Czas nakłada się z inną działką.';

  @override
  String get workPlotMissing => 'Dla tego rodzaju pracy wybierz działkę.';

  @override
  String workFieldTime(String time) {
    return 'Na osobę $time';
  }

  @override
  String workCrewTime(String time) {
    return 'razem $time';
  }

  @override
  String get workSaved => 'Praca zapisana';

  @override
  String get workTimes => 'Godzina';

  @override
  String get workFieldTimeLabel => 'Czas na osobę';

  @override
  String get workCrewTimeLabel => 'Roboczogodziny łącznie';

  @override
  String get workArea => 'Obrobiona powierzchnia';

  @override
  String get workRecordedBy => 'Wpisał(a)';

  @override
  String workReverseConfirm(String date) {
    return 'Anulować pracę z $date? Będzie wtedy uznana za niewpisaną dla wszystkich osób.';
  }

  @override
  String get workReversedSnack => 'Praca anulowana – można przywrócić w ⋮ › Usunięte prace';

  @override
  String get workDeleted => 'Usunięte prace';

  @override
  String get workDeletedEmpty => 'Brak usuniętych prac.';

  @override
  String get workDeletedHint => 'Usunięta – nigdzie się nie liczy. W razie potrzeby przywróć.';

  @override
  String get workRestore => 'Przywróć';

  @override
  String get workRestoredSnack => 'Praca przywrócona';

  @override
  String get workChangedHint => 'Zmieniona – zobacz wcześniejszą wersję';

  @override
  String get workRestoredHint => 'Przywrócona – zobacz usuniętą wersję';

  @override
  String get workReplacedHint => 'Wcześniejsza wersja, zastąpiona – zobacz aktualną';

  @override
  String get adminCanLeadCrew => 'Może prowadzić brygadę';

  @override
  String get adminCanLeadCrewHint => 'Może wpisywać pracę także za inne osoby.';

  @override
  String get tasksTitle => 'Zadania';

  @override
  String get tasksEmpty => 'Brak zadań.';

  @override
  String get tasksAllDone => 'Wszystkie zadania wykonane.';

  @override
  String get taskAdd => 'Utwórz zadanie';

  @override
  String get taskEdit => 'Edytuj zadanie';

  @override
  String get taskSaved => 'Zadanie zapisane';

  @override
  String get taskTitleLabel => 'Tytuł (opcjonalnie)';

  @override
  String get taskTitleHint => 'Puste: nazwa rodzaju pracy';

  @override
  String get taskFromPlanHint =>
      'Rodzaj pracy, działki i data pochodzą z planu na serwerze. Można je zmienić dopiero po aktualizacji serwera.';

  @override
  String taskDue(String date) {
    return 'termin $date';
  }

  @override
  String get taskDueLabel => 'Termin';

  @override
  String get taskDoneSwitch => 'Już wykonane';

  @override
  String get taskPlanned => 'Do zrobienia';

  @override
  String get taskMoreContents => 'Tytuł, priorytet, notatka';

  @override
  String get taskMoreContentsDone => 'Tytuł, notatka';

  @override
  String get taskDueDay => 'Termin (opcjonalnie)';

  @override
  String taskDueOn(String date) {
    return 'Termin: $date';
  }

  @override
  String taskDoneOnDay(String date) {
    return 'Wykonane: $date';
  }

  @override
  String taskStateOpen(String area) {
    return 'Nierozpoczęte · $area';
  }

  @override
  String taskStateStarted(String done) {
    return 'Rozpoczęte · gotowe $done';
  }

  @override
  String get taskStateCancelled => 'Anulowane';

  @override
  String get taskStateUrgent => 'Pilne';

  @override
  String get tasksSoon => 'Dzisiaj i w najbliższych dniach';

  @override
  String get tasksLater => 'Później';

  @override
  String get tasksNoDate => 'Bez terminu';

  @override
  String get taskDescription => 'O zadaniu';

  @override
  String get taskAddDone => 'Zapisz wykonane zadanie';

  @override
  String taskDoneOn(String date) {
    return 'wykonano $date';
  }

  @override
  String get taskDoneOnLabel => 'Wykonano';

  @override
  String get taskDoneTime => 'Czas pracy';

  @override
  String get taskDoneTimeOptional =>
      'Może pozostać puste. Zadanie jest wtedy wykonane, a godziny nieznane.';

  @override
  String get taskDoneTimeOptionalRecord =>
      'Może pozostać puste. Bez czasu osoby i maszyna nie są zapisane jako praca, dokumentacja pozostaje kompletna.';

  @override
  String get taskDoneTimeSpan => 'Od – do';

  @override
  String get taskDoneTimeHours => 'Liczba godzin';

  @override
  String get taskDoneTimeSplit => 'podzielone równo na działki';

  @override
  String get taskDoneSpanIncomplete => 'Podaj początek i koniec albo wyczyść oba.';

  @override
  String get taskDoneFuture => 'To jest w przyszłości.';

  @override
  String get doneHoursPerPerson => 'Godziny na osobę';

  @override
  String get doneHoursInvalid => 'Więcej niż 0 i najwyżej 24 godziny, np. 1,5';

  @override
  String get workHoursOnly => 'tylko liczba godzin, bez godzin zegarowych';

  @override
  String get taskDoneNext => 'Dalej';

  @override
  String get taskDoneNextSpray =>
      'Dalej następuje zapis: BBCH, początek i to, czego jeszcze brakuje. Dopiero wtedy zadanie zostanie zapisane.';

  @override
  String get taskDoneNextFertiliser =>
      'Dalej następuje zapis. To, co wpiszesz tutaj, jest tam już wpisane. Dopiero wtedy zadanie zostanie zapisane.';

  @override
  String get taskDoneSaved => 'Zadanie zapisane jako wykonane';

  @override
  String get taskDoneOffline =>
      'Brak połączenia z serwerem. Dane pozostają tutaj; zapisz ponownie później, nic nie zapisze się podwójnie.';

  @override
  String get taskDoneConflict =>
      'To zadanie jest już zapisane z innymi danymi. Sprawdź listę zadań.';

  @override
  String get taskDoneRecordRequired =>
      'Ta praca wymaga dokumentacji. Otwórz formularz ponownie i wypełnij dokumentację.';

  @override
  String get taskPlotDoneByRecord => 'gotowe (dokumentacja zapisana)';

  @override
  String get taskNeedsRecordHint =>
      'Tu liczy się tylko dokumentacja: działka jest gotowa, gdy ją ma. Po anulowaniu działka jest znów otwarta.';

  @override
  String get applStartRequired => 'Początek zabiegu należy do dokumentacji. Podaj godzinę.';

  @override
  String get applOpenTask => 'Do zadania';

  @override
  String get fertMore => 'Kolejny nawóz';

  @override
  String fertPlotRemove(String plot) {
    return 'Usuń $plot';
  }

  @override
  String get fertMoreRemove => 'Usuń nawóz';

  @override
  String get fertTwice => 'Ten nawóz jest już na liście.';

  @override
  String get recordDueTitle => 'Do tego należy dokumentacja';

  @override
  String get recordDueSpray =>
      'Znane dane są już wpisane. Fazę BBCH oraz brakujący początek podajesz samodzielnie.';

  @override
  String get recordDueFert => 'Znane dane są już wpisane. Podajesz nawóz i ilość.';

  @override
  String recordForPlots(String plots) {
    return 'Wpisz dokumentację: $plots';
  }

  @override
  String get recordWithoutHint =>
      'Na przykład gdy jest prowadzona gdzie indziej. Przy zadaniu pojawi się „Brak dokumentacji”.';

  @override
  String get recordLater => 'Wpisz później';

  @override
  String get recordWithoutTask => 'Zapis bez zadania';

  @override
  String get recordTaskHint =>
      'Coś jest do zrobienia? Utwórz zadanie ze środkiem, ilością i działkami. Po jego wykonaniu powstaje z niego zapis.';

  @override
  String get recordMissing => 'Brak dokumentacji';

  @override
  String recordMissingFor(String plots) {
    return 'Jeszcze bez dokumentacji: $plots';
  }

  @override
  String get recordAddMissing => 'Uzupełnij dokumentację';

  @override
  String recordMaybeThere(String day, String plots) {
    return 'W dniu $day istnieje już dokumentacja bez zadania dla: $plots. Nie wpisuj jej podwójnie.';
  }

  @override
  String get recordTickHint => 'Odhaczenie prowadzi od razu do dokumentacji.';

  @override
  String get recordMoreDetails => 'Więcej danych';

  @override
  String get formTranslations => 'Tłumaczenia';

  @override
  String get formTranslationsHint => 'Puste: nazwa niemiecka';

  @override
  String formClear(String field) {
    return '$field: wyczyść';
  }

  @override
  String get formWhatWhere => 'Co i gdzie';

  @override
  String get formWhat => 'Co';

  @override
  String get formWhereWhen => 'Gdzie i kiedy';

  @override
  String get formWhere => 'Gdzie';

  @override
  String get formWho => 'Kto';

  @override
  String get formWithWhat => 'Czym';

  @override
  String get formHow => 'Jak';

  @override
  String get workPlotsNone => 'Nie wybrano jeszcze działki';

  @override
  String get workPlotsPick => 'Wybierz działki';

  @override
  String workRemovePlot(String name) {
    return 'Usuń $name';
  }

  @override
  String get timeFrom => 'Od';

  @override
  String get timeTo => 'Do';

  @override
  String get noteLabel => 'Notatka';

  @override
  String get taskPriority => 'Priorytet';

  @override
  String get taskPriorityLow => 'niski';

  @override
  String get taskPriorityNormal => 'normalny';

  @override
  String get taskPriorityHigh => 'pilne';

  @override
  String get taskStatusOpen => 'otwarte';

  @override
  String get taskStatusInProgress => 'w toku';

  @override
  String get taskStatusDone => 'wykonane';

  @override
  String get taskStatusCancelled => 'przerwane';

  @override
  String get taskAssigned => 'Przydzielone';

  @override
  String get taskAssignedNobody => 'nikt konkretny';

  @override
  String get taskAssignedHint =>
      'Pracownicy sezonowi widzą tylko zadania, do których są przydzieleni. Kierownictwo i pracownicy stali widzą wszystkie.';

  @override
  String taskAreaDone(String done, String total) {
    return '$done z $total ha';
  }

  @override
  String get taskTickHint =>
      'Działka jest gotowa, gdy wpisano całą powierzchnię. Możesz ją też odhaczyć ręcznie.';

  @override
  String get taskPlotOpen => 'otwarta';

  @override
  String get taskPlotStarted => 'rozpoczęta (część powierzchni)';

  @override
  String get taskPlotDoneByWork => 'gotowa (praca wpisana)';

  @override
  String get taskPlotDoneByApplication => 'gotowa (zabieg wpisany)';

  @override
  String taskPlotDoneByHand(String name) {
    return 'odhaczone ręcznie: $name';
  }

  @override
  String get taskComment => 'Komentarz';

  @override
  String get taskCommentLabel => 'Tekst';

  @override
  String get taskComments => 'Komentarze';

  @override
  String get taskMarkDone => 'Oznacz jako wykonane';

  @override
  String get taskCancel => 'Przerwij (zadanie)';

  @override
  String get taskReopen => 'Otwórz ponownie';

  @override
  String get taskDelete => 'Usuń zadanie';

  @override
  String get taskDeleteConfirm => 'Usunąć zadanie? Wpisana już praca zostanie zachowana.';

  @override
  String get taskProvisional => 'Warunkowo';

  @override
  String taskProvisionalHint(String name, String until) {
    return 'Utworzone przez: $name. Kierownik gospodarstwa może całkowicie usunąć zadanie do $until, potem pozostaje na stałe.';
  }

  @override
  String taskProvisionalUntil(String until) {
    return 'można usunąć do $until';
  }

  @override
  String get taskProvisionalFormHint =>
      'Zadanie jest warunkowe przez 7 dni. W tym czasie kierownik gospodarstwa może je całkowicie usunąć, potem pozostaje na stałe.';

  @override
  String get taskProvisionalBlockHint =>
      'Utworzone przez pracowników. Po 7 dniach pozostają na stałe i nie można ich usunąć.';

  @override
  String taskEraseConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: ' ($count wpisów)',
      few: ' ($count wpisy)',
      one: ' (1 wpis)',
      zero: '',
    );
    return 'Usunąć zadanie całkowicie? Zniknie też wszystko, co do niego należy: czas pracy$_temp0, dokumentacja i ruchy magazynowe. Tego nie można cofnąć.';
  }

  @override
  String get taskFixed =>
      'Minęło 7 dni: zadanie pozostaje na stałe. Można je tylko przerwać, nie usunąć.';

  @override
  String get workNeedsRecordHint =>
      'Do tej pracy należy dokumentacja. Jako wykonane zadanie zapiszesz razem czas pracy i dokumentację.';

  @override
  String workForTask(String task) {
    return 'Do zadania: $task';
  }

  @override
  String get liveTitle => 'Praca w toku';

  @override
  String get liveStart => 'Rozpocznij pracę';

  @override
  String get liveStartButton => 'Start';

  @override
  String get liveHint =>
      'Po starcie zobaczysz mapę. Dotknij działki, na której pracujesz, a przy zmianie – następnej; godziny ustawią się same. Czas pomiędzy liczy się jako czas dojazdu.';

  @override
  String get liveAlreadyRunning => 'Na tym urządzeniu trwa już praca.';

  @override
  String get liveOpen => 'Otwórz trwającą pracę';

  @override
  String get liveNone => 'Brak trwającej pracy.';

  @override
  String get livePickPlot => 'Wybierz działkę';

  @override
  String get liveOtherPlot => 'Inna działka …';

  @override
  String get livePaused => 'Przerwa';

  @override
  String get livePause => 'Przerwa';

  @override
  String get liveResume => 'Dalej';

  @override
  String get liveFinish => 'Zakończ';

  @override
  String get liveCheck => 'Sprawdź i zapisz';

  @override
  String get liveTooShort =>
      'Na żadnej działce nie zarejestrowano co najmniej jednej minuty, więc nie ma czego zapisać. Możesz kontynuować lub odrzucić pracę.';

  @override
  String get liveContinue => 'Pracuj dalej';

  @override
  String get liveDiscard => 'Odrzuć';

  @override
  String get liveBlockedLegend =>
      'Czerwona przerywana: obszar zablokowany, nie należy do tego zadania';

  @override
  String get taskBranch => 'Zadanie dla';

  @override
  String get liveCrewChange => 'Zmień osoby';

  @override
  String get liveShowTracks => 'Pokaż ślady przejazdu';

  @override
  String get taskTracks => 'Ślady przejazdu';

  @override
  String get taskTracksNone =>
      'Brak śladów przejazdu. Powstają, gdy ktoś pracuje przy tym zadaniu z GPS.';

  @override
  String taskTracksCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count śladu przejazdu',
      many: '$count śladów przejazdu',
      few: '$count ślady przejazdu',
      one: '1 ślad przejazdu',
    );
    return '$_temp0';
  }

  @override
  String taskTracksNow(String names) {
    return 'Teraz w pracy: $names';
  }

  @override
  String get liveCrewChangeHint =>
      'Nowe osoby liczą się od teraz, usunięte do teraz. Przy zapisie praca zostanie w tym celu podzielona na kilka wpisów.';

  @override
  String get liveDiscardConfirm => 'Odrzucić trwającą pracę? Godziny przepadną.';

  @override
  String get machineAnnualHours => 'Godziny w roku (opcjonalnie)';

  @override
  String get machineAnnualHoursHint =>
      'Szacowane godziny pracy w roku. Z ceną zakupu i okresem użytkowania daje to stawkę maszyny, jeśli żadna nie jest wpisana.';

  @override
  String get costRatesTitle => 'Stawki godzinowe';

  @override
  String get costRatesRoles => 'Role';

  @override
  String get costRatesRolesHint => 'Dotyczy wszystkich osób w roli bez własnej stawki.';

  @override
  String get costRatesPeople => 'Osoby';

  @override
  String get costRatesPeopleHint => 'Własna stawka ma pierwszeństwo przed stawką roli.';

  @override
  String get costRatesMachines => 'Maszyny';

  @override
  String get costRatesMachinesHint =>
      'Bez stawki liczy się: cena zakupu ÷ okres użytkowania ÷ godziny w roku.';

  @override
  String get costRatesNone => 'Brak stawki';

  @override
  String costRateFrom(String rate, String date) {
    return '$rate €/h od $date';
  }

  @override
  String get costRateAdd => 'Dodaj stawkę';

  @override
  String get costRateEdit => 'Edytuj stawkę';

  @override
  String get costRateDelete => 'Usuń';

  @override
  String get costSubjectRole => 'Rola';

  @override
  String get costSubjectPerson => 'Osoba';

  @override
  String get costSubjectMachine => 'Maszyna';

  @override
  String get costSubjectHelper => 'Pomocnik';

  @override
  String get costRatesHelpers => 'Pomocnicy bez nazwiska';

  @override
  String get costRatesHelpersHint =>
      'Dotyczy wszystkich pomocników, których przy rejestracji tylko się liczy.';

  @override
  String get costRateSubject => 'Dla';

  @override
  String get costRateSubjectRequired => 'Wybierz';

  @override
  String get costRatePerHour => 'Euro za godzinę';

  @override
  String costRateValidFrom(String date) {
    return 'Ważne od $date';
  }

  @override
  String get costRateValidFromLabel => 'Ważne od';

  @override
  String get costRateExists => 'Na ten dzień jest już stawka.';

  @override
  String get reportsTitle => 'Raporty';

  @override
  String reportSeason(int season) {
    return 'Sezon $season';
  }

  @override
  String reportSeasonHint(String from, String to) {
    return '$from do $to';
  }

  @override
  String get reportPeriod => 'Wybierz okres';

  @override
  String get reportIncludeTransit => 'Czas dojazdu w kosztach';

  @override
  String get reportExportCsv => 'Zapisz jako CSV';

  @override
  String get reportEmpty => 'Brak wpisów w tym okresie.';

  @override
  String get reportTableMore => 'Więcej kolumn: przesuń w prawo';

  @override
  String get reportEnterRates => 'Wpisz stawki godzinowe';

  @override
  String get reportViewPlots => 'Działki';

  @override
  String get reportViewVarieties => 'Odmiany';

  @override
  String get reportViewWorkTypes => 'Rodzaje prac';

  @override
  String get reportViewMachines => 'Maszyny';

  @override
  String get reportViewMaterial => 'Środki';

  @override
  String get reportNoVariety => 'bez odmiany';

  @override
  String get reportAreaHa => 'Powierzchnia';

  @override
  String get reportHours => 'Roboczogodziny';

  @override
  String get reportTransitHours => 'Czas dojazdu';

  @override
  String get reportTransitShare => 'Udział czasu dojazdu';

  @override
  String get reportWorkedAreaHa => 'Obrobiono';

  @override
  String get reportAkhPerHa => 'rbh/ha';

  @override
  String get reportMachineHours => 'Godziny maszyn';

  @override
  String get reportQuantity => 'Ilość';

  @override
  String get reportUnit => 'Jednostka';

  @override
  String get reportLabourCost => 'Koszty pracy';

  @override
  String get reportMachineCost => 'Koszty maszyn';

  @override
  String get reportMaterialCost => 'Koszty środków';

  @override
  String get reportTotalCost => 'Koszty łącznie';

  @override
  String get reportCostPerHa => 'Koszty/ha';

  @override
  String reportHoursWithoutRate(String hours) {
    return '$hours roboczogodzin bez stawki – koszty niepełne';
  }

  @override
  String reportMachineHoursWithoutRate(String hours) {
    return '$hours godzin maszyn bez stawki – koszty niepełne';
  }

  @override
  String reportProductsWithoutPrice(int count) {
    return 'Środki bez ceny: $count – koszty niepełne';
  }

  @override
  String reportChartTop(int shown, int total) {
    return '$shown największych z $total';
  }

  @override
  String get reportPerPlotHint =>
      'rbh/ha i koszty/ha na hektar powierzchni działki w okresie. Prace bez działki (np. warsztat) liczą się tylko przy rodzajach prac i maszynach.';

  @override
  String get reportPerPassHint => 'rbh/ha na obrobiony hektar, czyli na przejazd.';

  @override
  String get gpsNotificationTitle => 'Schlagkartei: praca w toku';

  @override
  String get gpsNotificationText => 'Lokalizacja jest rejestrowana dla tej pracy.';

  @override
  String get gpsServiceOff => 'Lokalizacja na urządzeniu jest wyłączona. Włącz ją.';

  @override
  String get gpsDenied =>
      'Bez zgody na lokalizację można pracować tylko bez GPS. Udziel zgody w ustawieniach urządzenia lub wyłącz GPS.';

  @override
  String get gpsUse => 'Rejestruj z GPS';

  @override
  String get gpsUseHint => 'Aplikacja sama rozpozna działki.';

  @override
  String get gpsLiveHint =>
      'Lokalizacja jest rejestrowana tylko w trakcie tej pracy, nie w przerwach i nie po jej zakończeniu. Działka liczy się po krótkim czasie na niej; czas na kilku działkach jednocześnie jest dzielony.';

  @override
  String get gpsNoPlots =>
      'GPS nie wykrył Cię na żadnej działce, więc nie ma czego zapisać. Możesz kontynuować lub odrzucić pracę.';

  @override
  String gpsVisitTimes(String field, String transit) {
    return 'Czas w polu $field, dojazd $transit';
  }

  @override
  String get gpsNoPlotNow => 'Brak działki';

  @override
  String get gpsWaiting => 'Czekam na GPS …';

  @override
  String gpsStatus(int count, int accuracy, String time) {
    return '$count pkt · ± $accuracy m · $time';
  }

  @override
  String get gpsSettingsTitle => 'Ustawienia GPS';

  @override
  String get gpsSettingsHint =>
      'Obowiązują na wszystkich urządzeniach po następnej synchronizacji. Dostosuj, aby skalibrować według pomiarów stoperem.';

  @override
  String get gpsMaxAccuracy => 'Odrzucaj punkty od niedokładności (m)';

  @override
  String get gpsBuffer => 'Bufor wokół działki (m)';

  @override
  String get gpsEnterPoints => 'Wejście: punkty pod rząd';

  @override
  String get gpsEnterDwell => 'Wejście: co najmniej sekund';

  @override
  String get gpsExitAfter => 'Wyjście: sekundy bez punktu';

  @override
  String get gpsInterval => 'Zapis: co ile sekund';

  @override
  String get gpsDistance => 'Zapis: co ile metrów';

  @override
  String get gpsStudy => 'Nagrywanie do badania';

  @override
  String get gpsStudyHint =>
      'Punkt co sekundę oraz prędkość obrotu i wibracje z czujników telefonu. Te punkty nie są usuwane po 90 dniach, lecz przechowywane do analizy, dopóki ich nie zwolnisz. Najpierw poinformuj pracowników. Zużywa więcej baterii.';

  @override
  String get gpsStudyRunning => 'Nagrywanie do badania';

  @override
  String gpsStudyKept(int sessions, int points) {
    return 'Przechowywane: $sessions prac, $points punktów';
  }

  @override
  String get gpsStudyExport => 'Eksportuj jako CSV';

  @override
  String get gpsStudyRelease => 'Nie przechowuj dłużej';

  @override
  String get gpsStudyReleaseConfirm =>
      'Punkty badania znów podlegają zwykłemu terminowi usuwania: punkty starsze niż 90 dni zostaną usunięte następnej nocy. Najpierw wyeksportować?';

  @override
  String gpsRange(String min, String max) {
    return 'Od $min do $max';
  }

  @override
  String liveNowOn(String plot) {
    return 'Teraz: $plot';
  }

  @override
  String get liveTapPlot => 'Dotknij działki, na której pracujesz';

  @override
  String get liveCenterMe => 'Do mojej lokalizacji';

  @override
  String get liveList => 'Lista';

  @override
  String get liveOnTheWay => 'W drodze';

  @override
  String get workTrack => 'Ślad GPS';

  @override
  String get workTrackGone =>
      'Ślad GPS nie jest już zapisany (termin usunięcia) lub nigdy nie został przesłany.';

  @override
  String workTrackPoints(int count, int meters) {
    return '$count pkt, średnia dokładność $meters m';
  }

  @override
  String get workAlreadyBookedTitle => 'Już wpisane?';

  @override
  String workAlreadyBooked(String names) {
    return 'Dla $names w tym czasie wpisano już inną pracę. Możliwe, że ta sama praca została wpisana dwa razy. Mimo to zapisać?';
  }

  @override
  String get workSaveAnyway => 'Mimo to zapisz';

  @override
  String get enrollOtherServer =>
      'Ten kod należy do innego serwera. Zeskanuj kod ze swojej Schlagkartei.';

  @override
  String get enrollConfirmTitle => 'Połączyć z tym serwerem?';

  @override
  String enrollConfirmBody(String server) {
    return 'Ten kod zarejestruje urządzenie na serwerze:\n$server\n\nPołącz się tylko wtedy, gdy jest to serwer Twojego gospodarstwa.';
  }

  @override
  String get enrollConfirmAction => 'Połącz';

  @override
  String get navAlerts => 'Zgłoszenia';

  @override
  String get alertsTitle => 'Zgłoszenia';

  @override
  String get alertsEmpty =>
      'Brak otwartych zgłoszeń. Jeśli coś zauważysz w terenie, możesz to tu wpisać.';

  @override
  String get alertsAsList => 'Jako lista';

  @override
  String get alertsOnMap => 'Na mapie';

  @override
  String get alertsShowResolved => 'Pokaż załatwione';

  @override
  String get alertNew => 'Nowe zgłoszenie';

  @override
  String get alertDetailsPhotos => 'Opis i zdjęcia';

  @override
  String get liveAlert => 'Zgłoszenie';

  @override
  String get alertCategoryDisease => 'Choroba';

  @override
  String get alertCategoryPest => 'Szkodnik';

  @override
  String get alertCategoryDamage => 'Szkoda';

  @override
  String get alertCategoryInfrastructure => 'Konstrukcja';

  @override
  String get alertCategoryOther => 'Inne';

  @override
  String get alertStatusOpen => 'Otwarte';

  @override
  String get alertStatusSeen => 'Widziane';

  @override
  String get alertStatusResolved => 'Załatwione';

  @override
  String alertRejected(String reason) {
    return 'Odrzucone przez serwer: $reason';
  }

  @override
  String get alertPhotoNotJpeg => 'Zdjęcie nie jest w formacie JPEG.';

  @override
  String alertSeverityShort(int severity) {
    return 'Stopień $severity';
  }

  @override
  String get alertTapMap =>
      'Dotknij mapy w miejscu, gdzie coś zauważyłeś(-aś). Bez punktu liczy się cała działka.';

  @override
  String get alertPlot => 'Działka';

  @override
  String get alertPlaceMissing => 'Wybierz punkt na mapie lub działkę.';

  @override
  String get alertNoPlot => 'Bez działki';

  @override
  String get alertCategory => 'Rodzaj';

  @override
  String get alertCategoryMissing => 'Wybierz rodzaj.';

  @override
  String get alertSubtype => 'Co dokładnie?';

  @override
  String get alertSubtypeNone => 'Nie podano';

  @override
  String get alertSubtypeOther => 'Inne (wpisz samodzielnie)';

  @override
  String get alertSubtypeText => 'Co to jest?';

  @override
  String get alertSubtypeTextMissing => 'Wpisz krótko, co to jest.';

  @override
  String get alertSeverity => 'Nasilenie (opcjonalnie)';

  @override
  String get alertSeverityHint => '0 = brak, 5 = bardzo silne';

  @override
  String get alertIncidence => 'Porażenie (opcjonalnie)';

  @override
  String get alertIncidenceHint => 'Udział porażonych krzewów lub gron';

  @override
  String get alertIncidenceInvalid => 'Wpisz liczbę od 0 do 100.';

  @override
  String get alertDescription => 'Opis (opcjonalnie)';

  @override
  String get alertPhotos => 'Zdjęcia';

  @override
  String get alertPhotoRemove => 'Usuń zdjęcie';

  @override
  String get alertPhotoCamera => 'Zrób zdjęcie';

  @override
  String get alertPhotoGallery => 'Z galerii';

  @override
  String get alertPhotosOnMobileData => 'Przesyłaj zdjęcia także przez dane komórkowe';

  @override
  String get alertSaved => 'Zgłoszenie zapisane.';

  @override
  String get alertComment => 'Komentarz';

  @override
  String get alertCommentLabel => 'Twój komentarz';

  @override
  String get alertReverseConfirm => 'Anulować to zgłoszenie? Pozostanie w historii.';

  @override
  String get alertReversed => 'Zgłoszenie anulowane.';

  @override
  String get alertWhen => 'Kiedy';

  @override
  String get alertMarkSeen => 'Widziane';

  @override
  String get alertMarkResolved => 'Załatwione';

  @override
  String alertUndoStatus(String status) {
    return 'Cofnij „$status”';
  }

  @override
  String get alertHistory => 'Historia';

  @override
  String get alertSubtypesTitle => 'Wybór zgłoszeń';

  @override
  String get alertSubtypesHint =>
      'Ten wybór widzą wszyscy przy wpisywaniu zgłoszenia. Wyłączone pozycje pozostają widoczne przy starych zgłoszeniach.';

  @override
  String get alertSubtypeAdd => 'Dodaj pozycję';

  @override
  String get alertSubtypeEdit => 'Edytuj pozycję';

  @override
  String get alertPhotoPending => 'Zdjęcie jest jeszcze przesyłane';

  @override
  String get machinesMasterData => 'Edytuj dane podstawowe';

  @override
  String get machineReading => 'Stan licznika';

  @override
  String get machineReadingAdd => 'Wpisz stan licznika';

  @override
  String get machineMaintenanceDone => 'Przegląd wykonany';

  @override
  String get machineDefect => 'Usterka';

  @override
  String get machineDefectResolved => 'Usterka usunięta';

  @override
  String get machineDefectReport => 'Zgłoś usterkę';

  @override
  String get machineDefectResolve => 'Usunięta';

  @override
  String get machineDefectSaved => 'Usterka zgłoszona.';

  @override
  String get machineDefectText => 'Co jest zepsute?';

  @override
  String get machineDefectTextHint => 'np. hydraulika cieknie';

  @override
  String get machineDefectTextMissing => 'Opisz krótko, co jest zepsute.';

  @override
  String machineDefectWarning(String machine, String text) {
    return '$machine ma otwartą usterkę: $text';
  }

  @override
  String get machineEventReverseConfirm => 'Anulować ten wpis? Pozostanie w historii.';

  @override
  String get machineHourMeter => 'Stan licznika';

  @override
  String get machineHourMeterOptional => 'Stan licznika (opcjonalnie)';

  @override
  String get machineHoursEstimateHint => 'Proponowany jest stan według wpisów prac.';

  @override
  String get machineHoursInvalid => 'Wpisz liczbę większą od 0.';

  @override
  String machineHoursNow(String hours) {
    return 'Motogodziny ok. $hours';
  }

  @override
  String machineLastReading(String hours, String date) {
    return 'Ostatni odczyt: $hours dnia $date';
  }

  @override
  String get machineNoReading =>
      'Nie wpisano jeszcze stanu licznika; oszacowano ze stanu początkowego i wpisów prac.';

  @override
  String get machineNote => 'Uwaga (opcjonalnie)';

  @override
  String get machineOpenDefects => 'Otwarte usterki';

  @override
  String machineDefectsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count otwartej usterki',
      many: '$count otwartych usterek',
      few: '$count otwarte usterki',
      one: '1 otwarta usterka',
    );
    return '$_temp0';
  }

  @override
  String machineMaintenanceDueCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count zaległego przeglądu',
      many: '$count zaległych przeglądów',
      few: '$count zaległe przeglądy',
      one: '1 zaległy przegląd',
    );
    return '$_temp0';
  }

  @override
  String machineMaintenanceSoonCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count przeglądu wkrótce',
      many: '$count przeglądów wkrótce',
      few: '$count przeglądy wkrótce',
      one: '1 przegląd wkrótce',
    );
    return '$_temp0';
  }

  @override
  String get machineNoDefects => 'Brak otwartych usterek.';

  @override
  String get machineNoEvents => 'Brak wpisów.';

  @override
  String get maintenanceTitle => 'Przeglądy';

  @override
  String get maintenanceEmpty => 'Brak punktów przeglądu.';

  @override
  String get maintenanceAdd => 'Dodaj punkt przeglądu';

  @override
  String get maintenanceEdit => 'Edytuj punkt przeglądu';

  @override
  String get maintenanceItemTitle => 'Nazwa';

  @override
  String get maintenanceItemTitleHint => 'np. wymiana oleju';

  @override
  String get maintenanceIntervalHours => 'Co … godzin';

  @override
  String get maintenanceIntervalDays => 'Co … dni';

  @override
  String get maintenanceIntervalHint =>
      'Godziny, dni lub oba; termin wypada, gdy pierwsze zostanie osiągnięte.';

  @override
  String get maintenanceIntervalMissing => 'Podaj godziny lub dni.';

  @override
  String maintenanceEvery(String interval) {
    return 'co $interval';
  }

  @override
  String maintenanceDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dnia',
      many: '$count dni',
      few: '$count dni',
      one: '1 dzień',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceDue => 'do wykonania';

  @override
  String get maintenanceSoon => 'wkrótce';

  @override
  String get maintenanceOk => 'w porządku';

  @override
  String get maintenanceNotRecorded => 'jeszcze nigdy nie wpisano';

  @override
  String maintenanceHoursLeft(String hours) {
    return 'jeszcze $hours h';
  }

  @override
  String maintenanceHoursOver(String hours) {
    return '$hours h po terminie';
  }

  @override
  String maintenanceDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'jeszcze $count dnia',
      many: 'jeszcze $count dni',
      few: 'jeszcze $count dni',
      one: 'jeszcze 1 dzień',
    );
    return '$_temp0';
  }

  @override
  String maintenanceDaysOver(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dnia po terminie',
      many: '$count dni po terminie',
      few: '$count dni po terminie',
      one: '1 dzień po terminie',
    );
    return '$_temp0';
  }

  @override
  String maintenanceLast(String date) {
    return 'ostatnio $date';
  }

  @override
  String get menuLanguage => 'Język';

  @override
  String get languageNeedsNetwork => 'Język można zmienić tylko przy połączeniu z siecią.';

  @override
  String get menuPlotNaming => 'Nazwy działek według Gewann';

  @override
  String get menuPlotNamingHint => 'Zamiast nazwy jednostki, np. „Bierkeller Riesling”';

  @override
  String get plotNamingNeedsNetwork =>
      'Nazwy działek można przełączyć tylko przy połączeniu z siecią.';

  @override
  String nameInLanguage(String language) {
    return 'Nazwa ($language, opcjonalnie)';
  }

  @override
  String get farmTitle => 'Gospodarstwo';

  @override
  String get farmHint => 'Pojawia się w eksporcie ochrony roślin.';

  @override
  String get farmName => 'Nazwa gospodarstwa';

  @override
  String get farmAddress => 'Adres';

  @override
  String get navSpray => 'Opryski';

  @override
  String get sprayAreaTitle => 'Ochrona roślin';

  @override
  String get navMore => 'Więcej';

  @override
  String get sourcesTitle => 'Źródła danych';

  @override
  String get sourcesIntro =>
      'Aplikacja korzysta z otwartych danych urzędów. Ich licencje wymagają tych informacji o źródle.';

  @override
  String get sourceLvermgeo =>
      'Zdjęcia lotnicze (DOP20), działki ewidencyjne i nazwy Gewann (ALKIS) – urząd geodezyjny Nadrenii-Palatynatu';

  @override
  String get sourceBasemap => 'Mapa bazowa basemap.de – Federalny Urząd Kartografii i Geodezji';

  @override
  String get sourceGn250 => 'Nazwy miejscowości GN250 – Federalny Urząd Kartografii i Geodezji';

  @override
  String get sourceFertiliser =>
      'Obszary zagrożone (rozporządzenie o nawożeniu) – urząd środowiska Nadrenii-Palatynatu';

  @override
  String get sourceBvl =>
      'Dopuszczone środki ochrony roślin – Federalny Urząd Ochrony Konsumentów i Bezpieczeństwa Żywności';

  @override
  String get sourcesSoftware => 'Licencje oprogramowania';

  @override
  String get done => 'Gotowe';

  @override
  String get adminActive => 'Aktywny';

  @override
  String get adminActiveHint => 'Tylko aktywne osoby mogą się zalogować.';

  @override
  String adminDeactivateConfirm(String name) {
    return 'Dezaktywować $name? Wszystkie urządzenia tej osoby zostaną wylogowane.';
  }

  @override
  String get adminDeactivate => 'Dezaktywuj';

  @override
  String get adminDelete => 'Usuń osobę';

  @override
  String adminDeleteConfirm(String name) {
    return 'Usunąć $name? Osoba nie będzie mogła się zalogować i zniknie z listy. Dotychczasowe wpisy zachowają jej nazwisko.';
  }

  @override
  String get adminDeleteButton => 'Usuń';

  @override
  String get adminDeleted => 'Osoba usunięta';

  @override
  String get plotsWhereAmI => 'Gdzie jestem?';

  @override
  String get plotsHideMe => 'Ukryj moją lokalizację';

  @override
  String get liveCannotSave => 'Nie można jeszcze zapisać – sprawdź dane zaznaczone na czerwono.';

  @override
  String liveProgress(String done, String total) {
    return '$done z $total';
  }

  @override
  String get checkMode => 'Tylko odhaczyć';

  @override
  String get checkModeHint =>
      'Bez czasów: dotknij wykonanych działek. Liczy się w zadaniach, ale nie w raportach.';

  @override
  String get checkTapPlot => 'Dotknij wykonanych działek';

  @override
  String checkCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count działki odhaczone',
      many: '$count działek odhaczonych',
      few: '$count działki odhaczone',
      one: '1 działka odhaczona',
    );
    return '$_temp0';
  }

  @override
  String checkOn(String name) {
    return '$name odhaczona';
  }

  @override
  String checkOff(String name) {
    return '$name już nie odhaczona';
  }

  @override
  String get checkFinish => 'Gotowe';

  @override
  String get checkNone => 'Żadna działka nie jest jeszcze odhaczona.';

  @override
  String checkTickedAt(String time) {
    return 'odhaczono $time';
  }

  @override
  String get checkTicked => 'Odhaczone – bez czasów';

  @override
  String get checkNotInReports => 'Tylko odhaczone: bez czasów, nie w raportach.';

  @override
  String get workCheckOnly => 'Bez czasów – tylko odhaczyć';

  @override
  String get workCheckOnlyHint => 'Liczy się w zadaniach, ale nie w raportach.';

  @override
  String get plotImportAction => 'Przejmij działki z wniosku';

  @override
  String get plotFillFieldNames => 'Uzupełnij nazwy Gewann';

  @override
  String get plotFillFieldNamesRunning => 'Pobieranie nazw Gewann z katastru …';

  @override
  String plotFillFieldNamesDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count działek',
      one: '1 działki',
    );
    return 'Uzupełniono Gewann dla $_temp0';
  }

  @override
  String get plotFillFieldNamesNone =>
      'Nic do uzupełnienia: wszystkie działki mają Gewann albo ich parcele nie są w katastrze Nadrenii-Palatynatu.';

  @override
  String get plotFillFieldNamesFailed =>
      'Usługa katastru jest teraz niedostępna. Spróbuj ponownie później.';

  @override
  String get plotImportTitle => 'Przejmij z wniosku';

  @override
  String get plotImportHint =>
      'Prześlij jako PDF wykaz powierzchni i użytkowania (FNN) z wniosku rolnego oraz wykaz winnic z rejestru Weinbaukartei. Aplikacja zaproponuje z nich działki; działki ewidencyjne, które już należą do działki, zostaną pominięte.';

  @override
  String get plotImportFnn => 'Wykaz powierzchni i użytkowania (FNN)';

  @override
  String get plotImportWip => 'Weinbaukartei: wykaz winnic';

  @override
  String get plotImportChoose => 'Wybierz PDF';

  @override
  String get plotImportPrivacy =>
      'Pliki PDF są tylko odczytywane, nie zapisywane. Działa to z formularzami z Nadrenii-Palatynatu.';

  @override
  String get plotImportRead => 'Odczytaj';

  @override
  String get plotImportReading => 'Odczytywanie plików PDF …';

  @override
  String get plotImportVineyards => 'Winnice';

  @override
  String get plotImportArable => 'Grunty orne';

  @override
  String plotImportExisting(int count) {
    return 'Już istnieją: $count';
  }

  @override
  String get plotImportNothing => 'Nie znaleziono nowych działek.';

  @override
  String plotImportSkipped(String uses) {
    return 'Nie przejęto: $uses';
  }

  @override
  String plotImportDistrictsLoaded(String names) {
    return 'Działki pobrane z urzędu geodezyjnego: $names';
  }

  @override
  String plotImportDistrictsFailed(String numbers) {
    return 'Nie pobrano działek dla obrębu $numbers. Spróbuj odczytać ponownie później.';
  }

  @override
  String plotImportSelected(int count, String area) {
    return 'Wybrano: $count działek, $area';
  }

  @override
  String plotImportCreate(int count) {
    return 'Utwórz działki: $count';
  }

  @override
  String plotImportCreated(int count) {
    return 'Utworzone działki: $count';
  }

  @override
  String plotImportParcels(String parcels) {
    return 'Działki ewid. $parcels';
  }

  @override
  String get plotImportNewVariety => 'nowa odmiana';

  @override
  String get plotImportWarnParcelNotInCadastre => 'Działki nie ma w katastrze';

  @override
  String get plotImportWarnPartialParcel => 'tylko część działki, sprawdź obrys';

  @override
  String get plotImportWarnParcelTaken => 'Działka już należy do działki';

  @override
  String get plotImportWarnVarietyColourUnknown => 'Kolor odmiany nieznany, utworzono jako białą';

  @override
  String get plotImportWarnVarietyMissing => 'bez odmiany, uzupełnij';

  @override
  String get plotImportWarnCropUnknown => 'Uprawa nieznana, uzupełnij';

  @override
  String get plotImportWarnNoGeometry => 'brak obrysu w katastrze, nie zostanie utworzona';

  @override
  String get plotImportWarnVineCleared => 'według Weinbaukartei wykarczowana';

  @override
  String get plotImportPdfUnreadable => 'Nie można odczytać pliku jako PDF.';

  @override
  String get plotImportPdfTooLarge => 'Plik jest za duży (maks. 30 MB).';

  @override
  String get plotImportNotFnn => 'To nie jest wykaz powierzchni i użytkowania (FNN).';

  @override
  String get plotImportNotWip => 'To nie jest wykaz winnic z Weinbaukartei.';

  @override
  String get plotImportParcelTaken =>
      'Działka została w międzyczasie przypisana. Odczytaj pliki ponownie.';

  @override
  String get researchTitle => 'Porównanie gospodarstw';

  @override
  String get researchPromptTitle => 'Dołączyć do porównania gospodarstw?';

  @override
  String researchPromptIntro(String researcher) {
    return 'Porównanie gospodarstw pokazuje, jak Państwa czas pracy na hektar wypada na tle innych winnic. W tym celu Państwa serwer wysyła dane z Schlagkartei bez nazw do serwisu porównawczego $researcher. Inne gospodarstwa nigdy nie widzą Państwa danych, tylko wartości zbiorcze. Bez Państwa zgody nic nie jest wysyłane.';
  }

  @override
  String get researchWhatTitle => 'Co jest wysyłane';

  @override
  String get researchWhat =>
      '• Czas pracy: rodzaj pracy, data, czas w polu i dojazdu, powierzchnia, rodzaj maszyny i rola osoby (kierownictwo, stały, sezonowy)\n• Działki: zaokrąglona powierzchnia, odmiana, podkładka, rok sadzenia, rozstawa, uprawa; dla każdego rocznika system prowadzenia, pielęgnacja gleby lub uprawa roli i międzyplon\n• Gospodarstwo: powiat i klasa wielkości';

  @override
  String get researchNotTitle => 'Czego nigdy się nie wysyła';

  @override
  String get researchNot =>
      'Nazwiska osób, nazwa gospodarstwa i działek, adres, działki ewidencyjne, mapy i ślady GPS, notatki oraz ochrona roślin.';

  @override
  String get researchSecurityTitle => 'Jak chronione są Twoje dane';

  @override
  String researchSecurity(String researcher) {
    return '• Bez nazw (pseudonimizacja): gospodarstwo, działki i wpisy występują tylko pod losowymi identyfikatorami. Klucz zostaje na Państwa serwerze; w serwisie porównawczym nikt nie może przypisać danych do Państwa gospodarstwa.\n• Przesyłane w sposób szyfrowany (HTTPS) i tylko do serwisu porównawczego $researcher.\n• Używane tylko do porównania gospodarstw i badań, nie sprzedawane i nie przekazywane osobom trzecim.\n• W każdej chwili można zrezygnować w zakładce Porównanie gospodarstw. Wszystko już wysłane zostanie wtedy usunięte w serwisie porównawczym.';
  }

  @override
  String get researchWhenTitle => 'Kiedy dane są wysyłane';

  @override
  String get researchWhen =>
      'Automatycznie raz na kwartał, w nocy w stałym dniu Twojego gospodarstwa. Za pierwszym razem także dotychczas zapisany czas pracy.';

  @override
  String researchPurpose(String purpose) {
    return 'Cel: $purpose';
  }

  @override
  String researchContact(String contact) {
    return 'Kontakt: $contact';
  }

  @override
  String get researchJoin => 'Tak, biorę udział';

  @override
  String get researchDecline => 'Nie, dziękuję';

  @override
  String get researchStatusJoined => 'Państwa gospodarstwo uczestniczy w porównaniu.';

  @override
  String get researchStatusDeclined => 'Państwa gospodarstwo nie uczestniczy.';

  @override
  String get researchStatusWithdrawn => 'Twoje gospodarstwo zakończyło udział.';

  @override
  String get researchStatusUndecided => 'Jeszcze nie zdecydowano.';

  @override
  String researchDecided(String date, String name) {
    return 'Zdecydowano $date, osoba: $name';
  }

  @override
  String researchNextSend(String date) {
    return 'Następna wysyłka: $date';
  }

  @override
  String researchLastError(String date, String error) {
    return 'Ostatnia próba $date nie powiodła się, zostanie powtórzona: $error';
  }

  @override
  String get researchDeletePending =>
      'Usunięcie w serwisie porównawczym jeszcze trwa i zostanie powtórzone.';

  @override
  String researchParticipant(String id) {
    return 'Identyfikator gospodarstwa: $id';
  }

  @override
  String get researchParticipantHint =>
      'Pod tym identyfikatorem Państwa dane leżą w serwisie porównawczym. Dzięki niemu można je na życzenie usunąć ręcznie.';

  @override
  String get researchWithdraw => 'Zakończ udział';

  @override
  String get researchWithdrawBody =>
      'Nic więcej nie będzie wysyłane, a wszystko już wysłane zostanie usunięte w serwisie porównawczym. Porównania z innymi gospodarstwami nie będzie już widać.';

  @override
  String get researchSent => 'Wysłano';

  @override
  String researchSentRow(int count) {
    return 'Wpisy pracy: $count';
  }

  @override
  String get researchDeleted => 'Usunięto w serwisie porównawczym';

  @override
  String get researchNothingSent => 'Jeszcze nic nie wysłano.';

  @override
  String get researchPreview => 'Podgląd zbioru danych';

  @override
  String researchPreviewTitle(String quarter) {
    return 'Zbiór danych $quarter';
  }

  @override
  String researchPreviewRows(int count) {
    return 'Wiersze: $count';
  }

  @override
  String get researchPreviewHint =>
      'Tak wygląda zbiór danych z ostatniego kwartału, pierwsze wiersze każdego pliku.';

  @override
  String get researchUnavailable =>
      'Na tym serwerze porównanie gospodarstw nie jest skonfigurowane.';

  @override
  String get researchUnreachable =>
      'Serwis porównawczy jest teraz niedostępny. Proszę spróbować później.';

  @override
  String get researchConsentOutdated => 'Tekst zgody został zmieniony. Załaduj stronę ponownie.';

  @override
  String get researchDeleteStillPending =>
      'Usuwanie wcześniejszych danych jeszcze trwa. Dołącz ponownie później.';

  @override
  String get benchmarkTitle => 'Porównanie gospodarstw';

  @override
  String get benchmarkHint =>
      'Roboczogodziny na hektar i przejazd (AKh/ha), tylko czas w polu bez dojazdu. Wartości KTBL dotyczą warunków standardowych: długość rzędu 100 m, działka 0,2 ha, rozstawa 1 m, 1 km do gospodarstwa.';

  @override
  String get benchmarkOwn => 'Twoje gospodarstwo';

  @override
  String get benchmarkOwnNone => 'brak wpisów';

  @override
  String benchmarkOwnDetail(String hours, String area) {
    return '$hours h na $area ha';
  }

  @override
  String get benchmarkOthers => 'Inne gospodarstwa';

  @override
  String benchmarkOthersValue(String median, String p25, String p75, int farms) {
    return 'Mediana $median, środkowa połowa $p25–$p75 · gospodarstwa: $farms';
  }

  @override
  String get benchmarkOthersTooFew => 'jeszcze za mało gospodarstw';

  @override
  String get benchmarkThesis => 'Praca magisterska (2 gospodarstwa, Południowy Palatynat)';

  @override
  String get benchmarkKtbl => 'KTBL';

  @override
  String get benchmarkBelow => 'poniżej KTBL';

  @override
  String get benchmarkWithin => 'w zakresie KTBL';

  @override
  String get benchmarkAbove => 'powyżej KTBL';

  @override
  String get benchmarkJoinHint =>
      'Porównanie z innymi gospodarstwami widzą tylko gospodarstwa, które same uczestniczą (w wersji webowej w Ustawienia → Porównanie gospodarstw).';

  @override
  String get benchmarkUnreachable => 'Wartości innych gospodarstw są teraz niedostępne.';

  @override
  String benchmarkPrivacy(int count) {
    return 'Inne gospodarstwa są pokazywane tylko jako mediana i środkowa połowa, od $count gospodarstw, aby nie dało się rozpoznać pojedynczego.';
  }

  @override
  String get researchBenefit =>
      'W Raporty → Porównanie gospodarstw Państwa wartości stoją obok mediany i środkowej połowy innych gospodarstw oraz wartości KTBL. Inne gospodarstwa pojawiają się tylko jako wartości zbiorcze od pięciu gospodarstw, więc żadnego nie da się rozpoznać.';

  @override
  String get loginLocked =>
      'Zbyt wiele nieudanych prób. Logowanie dla tej nazwy jest zablokowane na 15 minut.';

  @override
  String get benchmarkAwaitingApproval =>
      'Państwa gospodarstwo uczestniczy. Wartości innych gospodarstw zobaczą Państwo po zatwierdzeniu gospodarstwa do porównania.';

  @override
  String get farmSetupTitle => 'Do czego używasz Schlagkartei?';

  @override
  String get farmSetupHint =>
      'Schlagkartei pokaże wtedy tylko to, czego potrzebujesz. Możesz to później zmienić w Ustawienia → Moduły.';

  @override
  String get farmTypeVineyard => 'Uprawa winorośli';

  @override
  String get farmTypeArable => 'Uprawa polowa';

  @override
  String get farmTypeBoth => 'Oba';

  @override
  String get farmTypeVineyardHint => 'Winnice z odmianą, podkładką i rokiem nasadzenia';

  @override
  String get farmTypeArableHint => 'Pola z uprawą w danym roku';

  @override
  String get farmTypeBothHint => 'Winnice i pola';

  @override
  String get farmSetupDetails => 'Twoje gospodarstwo';

  @override
  String get farmSetupStart => 'Zaczynamy';

  @override
  String get farmSetupTypeMissing => 'Wybierz winorośl, uprawę polową lub oba.';

  @override
  String get farmTypeLabel => 'Gospodarstwo używa Schlagkartei do';

  @override
  String get farmTypeChangeHint =>
      'Istniejące działki i wpisy pozostają; są tylko pokazywane lub ukrywane.';

  @override
  String get navOverview => 'Przegląd';

  @override
  String overviewSeenAlerts(int count) {
    return 'Widziane, nie załatwione: $count';
  }

  @override
  String get overviewReportAlert => 'Zgłoś problem';

  @override
  String overviewAllTasks(int count) {
    return 'Wszystkie otwarte zadania ($count)';
  }

  @override
  String overviewStockNegative(String available) {
    return 'Stan $available: sprawdź księgowania';
  }

  @override
  String overviewStockShort(String available, String needed) {
    return 'Stan $available, otwarte zadania wymagają $needed';
  }

  @override
  String overviewMaintenanceDue(int count) {
    return 'Przegląd wymagany: $count';
  }

  @override
  String overviewMaintenanceSoon(int count) {
    return 'Przegląd wkrótce: $count';
  }

  @override
  String overviewOpenDefects(int count) {
    return 'Otwarte usterki: $count';
  }

  @override
  String overviewSeasonSoFar(int season) {
    return 'Sezon $season do dziś';
  }

  @override
  String get overviewIncomplete => 'Koszty niepełne: brak stawek lub cen';

  @override
  String get overviewOnlineOnly => 'Dane sezonu wymagają połączenia z serwerem.';

  @override
  String get overviewToReports => 'Przejdź do analiz';

  @override
  String get overviewAttention => 'Do zrobienia';

  @override
  String get overviewNothingDue => 'Teraz nic nie jest pilne';

  @override
  String overviewChecked(String areas) {
    return 'Sprawdzono: $areas';
  }

  @override
  String overviewNotLoaded(String areas) {
    return 'Nie wczytano: $areas';
  }

  @override
  String get overviewNotLoadedHint => 'Dlatego może tu czegoś brakować.';

  @override
  String get overviewRetry => 'Spróbuj ponownie';

  @override
  String get overviewNeverSynced => 'Brak jeszcze danych z serwera';

  @override
  String get overviewNeverSyncedHint =>
      'Pojawią się, gdy to urządzenie połączy się raz z internetem.';

  @override
  String overviewOverdueSince(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Zaległe od $days dnia',
      many: 'Zaległe od $days dni',
      few: 'Zaległe od $days dni',
      one: 'Zaległe od wczoraj',
    );
    return '$_temp0';
  }

  @override
  String get overviewDueNow => 'Termin dzisiaj';

  @override
  String overviewDueIn(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Termin za $days dnia',
      many: 'Termin za $days dni',
      few: 'Termin za $days dni',
      one: 'Termin jutro',
    );
    return '$_temp0';
  }

  @override
  String get overviewKindOverdue => 'Zaległe';

  @override
  String get overviewKindDueSoon => 'Termin w najbliższych dniach';

  @override
  String get overviewAlertOpen => 'Otwarte zgłoszenie';

  @override
  String get overviewAlertNew => 'Nowe zgłoszenie';

  @override
  String get overviewStockTooLow => 'Za mało w magazynie';

  @override
  String get overviewStockBelowZero => 'Stan poniżej zera';

  @override
  String overviewMore(int count) {
    return 'Jeszcze $count';
  }

  @override
  String overviewShowAll(int count) {
    return 'Pokaż wszystko ($count)';
  }

  @override
  String get overviewShowLess => 'Pokaż mniej';

  @override
  String get overviewOtherTasks => 'Inne zadania';

  @override
  String get overviewRecords => 'Dokumentacja';

  @override
  String get overviewSetupAll => 'Pokaż wszystkie kroki';

  @override
  String get mapDownloadTitle => 'Zapisz mapy offline';

  @override
  String get mapDownloadIntro =>
      'Pobiera zdjęcie lotnicze i mapę wokół wszystkich działek we wszystkich powiększeniach na to urządzenie. Potem mapa wyświetla się od razu, także bez sieci. Najlepiej przez Wi-Fi.';

  @override
  String get mapDownloadPlots => 'Działki z obrysem';

  @override
  String get mapDownloadTiles => 'Kafelki mapy';

  @override
  String get mapDownloadStored => 'Już zapisane';

  @override
  String get mapDownloadSize => 'Do pobrania, około';

  @override
  String get mapDownloadCounting => 'Obliczanie …';

  @override
  String get mapDownloadNoPlots => 'Brak działek z obrysem.';

  @override
  String get mapDownloadStart => 'Pobierz';

  @override
  String get mapDownloadCancel => 'Zatrzymaj';

  @override
  String mapDownloadProgress(int done, int total) {
    return '$done z $total';
  }

  @override
  String get mapDownloadDone => 'Mapy wokół wszystkich działek są zapisane.';

  @override
  String mapDownloadFailed(int count) {
    return 'Nie pobrano: $count. Pobierz ponownie później, wtedy zostaną pobrane tylko te.';
  }

  @override
  String mapDownloadNoWifi(String size) {
    return 'Nie jesteś w sieci Wi-Fi. Mimo to pobrać około $size przez dane komórkowe?';
  }

  @override
  String get mapDownloadHint =>
      'Zapisane mapy są usuwane przy wylogowaniu. Źródła: LVermGeo RLP (zdjęcie lotnicze), BKG (mapa).';

  @override
  String get fertiliserAreas => 'Obszary czerwone i żółte (rozporządzenie nawozowe)';

  @override
  String get fertiliserAreasNitrate => 'Azotany (czerwone)';

  @override
  String get fertiliserAreasPhosphate => 'Fosforany (żółte)';

  @override
  String get updateAvailable => 'Dostępna nowa wersja';

  @override
  String updateAvailableText(String version) {
    return 'Wersja $version jest na stronie internetowej. Pobierz ją i zainstaluj na starej; logowanie i wpisy zostaną zachowane.';
  }

  @override
  String get updateDownload => 'Pobierz';

  @override
  String get updateLater => 'Później';

  @override
  String get farmManager => 'Kierownik gospodarstwa';

  @override
  String get farmManagerHint =>
      'Podawany jako osoba odpowiedzialna przy każdym zabiegu ochrony roślin.';

  @override
  String get applPlantHeight => 'Wysokość roślin w cm (opcjonalnie)';

  @override
  String get applPlantHeightInvalid => 'Podaj wysokość od 0 do 1000 cm.';

  @override
  String get applPlantHeightShort => 'Wysokość roślin';

  @override
  String get machineCostsSection => 'Koszt na godzinę';

  @override
  String get machineCostsHint =>
      'Puste pola przyjmują wartości domyślne (Koszty → Wartości domyślne).';

  @override
  String get machineResidualValue => 'Wartość końcowa w €';

  @override
  String get machineFuel => 'Zużycie oleju napędowego w l/h';

  @override
  String get machineRepair => 'Naprawy w €/h';

  @override
  String get machineHousing => 'Garażowanie w €/rok';

  @override
  String get machineInsurance => 'Ubezpieczenie w €/rok';

  @override
  String machineDefaultValue(String value) {
    return 'Puste: $value';
  }

  @override
  String get machineRateDepreciation => 'Amortyzacja';

  @override
  String get machineRateInterest => 'Odsetki';

  @override
  String get machineRateHousing => 'Garażowanie';

  @override
  String get machineRateInsurance => 'Ubezpieczenie';

  @override
  String get machineRateFixed => 'Koszty stałe na rok';

  @override
  String machineRateFixedPerHour(String hours) {
    return 'Koszty stałe na godzinę (przy $hours h/rok)';
  }

  @override
  String get machineRateRepair => 'Naprawy na godzinę';

  @override
  String machineRateFuel(String litres) {
    return 'Olej napędowy i smar na godzinę ($litres l/h)';
  }

  @override
  String get machineRateTotal => 'Koszt maszyny na godzinę';

  @override
  String machineRateEntered(String rate) {
    return 'Wpisana stawka $rate ma pierwszeństwo.';
  }

  @override
  String get machineRateMissing =>
      'Do stawki potrzebne są cena zakupu, okres użytkowania i godziny w roku.';

  @override
  String get costDefaultsTitle => 'Wartości domyślne maszyn';

  @override
  String get costDefaultsHint =>
      'Obowiązują dla każdej maszyny bez własnej wartości. Nowy zestaw liczy się dla prac od jego daty.';

  @override
  String get costDefaultsEdit => 'Zmień wartości domyślne';

  @override
  String costDefaultsFrom(String date) {
    return 'ważne od $date';
  }

  @override
  String get costDefaultDieselPrice => 'Cena oleju napędowego w €/l';

  @override
  String get costDefaultOilShare => 'Olej smarowy w % oleju napędowego';

  @override
  String get costDefaultOilPrice => 'Cena oleju smarowego w €/l';

  @override
  String get costDefaultInterest => 'Stopa procentowa w %';

  @override
  String get costDefaultHousing => 'Garażowanie w % ceny zakupu';

  @override
  String get costDefaultInsurance => 'Ubezpieczenie w % ceny zakupu';

  @override
  String get costDefaultTractorFuel => 'Ciągnik: zużycie oleju napędowego w l/h';

  @override
  String get costDefaultTractorRepair => 'Ciągnik: naprawy w €/h';

  @override
  String get reportUsageTitle => 'Wykorzystanie maszyn';

  @override
  String reportUsageHours(String planned, String recorded, String added) {
    return 'Planowane $planned · zarejestrowane $recorded · dopisane $added';
  }

  @override
  String reportUsageMeter(String hours) {
    return 'Licznik motogodzin: $hours';
  }

  @override
  String reportUsageRates(String rate, String actual) {
    return 'Naliczono $rate za godzinę, faktycznie $actual';
  }

  @override
  String reportUsageUnder(String amount) {
    return 'Niedobór $amount: prace pokrywają mniej, niż kosztuje maszyna.';
  }

  @override
  String reportUsageOver(String amount) {
    return 'Nadwyżka $amount: prace pokrywają więcej, niż kosztuje maszyna.';
  }

  @override
  String get reportUsageEntered => 'Wpisana stawka: bez podziału na koszty stałe i zmienne.';

  @override
  String get reportUsageHint =>
      'Koszty stałe powstają niezależnie od pracy maszyny. Jeśli pracuje mniej niż planowano, każda godzina kosztuje więcej.';

  @override
  String get reportAddedHours => 'dopisane';

  @override
  String get machineHoursAdd => 'Dopisz godziny';

  @override
  String machineHoursAddGap(String hours) {
    return 'Dopisz $hours z licznika';
  }

  @override
  String get machineHoursAddHint =>
      'Np. prace, których nie zarejestrowano. Godziny liczą się do kosztów maszyny, ale do żadnej działki.';

  @override
  String get machineHoursField => 'Godziny';

  @override
  String get machineHoursNote => 'Uwaga (opcjonalnie)';

  @override
  String get machineHoursRemove => 'Usuń dopisane godziny';

  @override
  String machineDefaultPercent(String pct) {
    return '$pct % ceny zakupu';
  }

  @override
  String get exportApplications => 'Zabiegi';

  @override
  String exportAllApplications(int count) {
    return 'Wszystkie w okresie ($count)';
  }

  @override
  String exportApplicationsCount(int count) {
    return 'Wybrano: $count';
  }

  @override
  String get exportChooseApplications => 'Wybierz zabiegi';

  @override
  String get exportSelectAll => 'Wszystkie';

  @override
  String get exportSelectNone => 'Żadne';

  @override
  String get exportApply => 'Zastosuj';

  @override
  String backupFailingSince(String date) {
    return 'Kopia zapasowa nie działa od $date';
  }

  @override
  String backupLastSuccess(String date) {
    return 'Ostatnia udana kopia: $date';
  }

  @override
  String get backupNeverSucceeded => 'Brak udanej kopii zapasowej';

  @override
  String workPlotsMore(int count) {
    return '+$count więcej';
  }

  @override
  String get reportEstimatedHint =>
      '* Zawiera szacunkowe koszty prac tylko odhaczonych, według zarejestrowanego czasu zadania.';

  @override
  String get landTitle => 'Dzierżawy';

  @override
  String get landModule => 'Dzierżawy i zamiany pól';

  @override
  String get landModuleHint =>
      'Mapa działek własnych, dzierżawionych i zamienionych z umowami i czynszem na 11 listopada. Tylko dla kierownictwa. Wyłączenie tylko ukrywa, dane pozostają.';

  @override
  String get landRefresh => 'Odśwież';

  @override
  String get landAdd => 'Dodaj';

  @override
  String get landAddParcels => 'Dodaj działki';

  @override
  String get landAddParcelsHint =>
      'Wyszukaj obręb i wpisz numery działek, kilka oddzielonych przecinkiem. Brakujące obręby serwer pobierze sam.';

  @override
  String get landAddLessor => 'Dodaj wydzierżawiającego';

  @override
  String get landEditLessor => 'Edytuj wydzierżawiającego';

  @override
  String get landAddLease => 'Dodaj dzierżawę';

  @override
  String get landEditLease => 'Edytuj dzierżawę';

  @override
  String get landAddSwap => 'Dodaj zamianę pól';

  @override
  String get landEditSwap => 'Edytuj zamianę pól';

  @override
  String get landAddOral => 'Umowa ustna';

  @override
  String get landUploadContract => 'Prześlij umowę';

  @override
  String get landAgreement => 'Umowa';

  @override
  String get landWritten => 'Pisemna';

  @override
  String get landOral => 'Ustna';

  @override
  String get landViewMap => 'Mapa';

  @override
  String get landViewList => 'Lista';

  @override
  String get landViewPayday => '11.11.';

  @override
  String get landLegend => 'Legenda';

  @override
  String get landEmpty => 'Brak działek. Dodaj działki przez +.';

  @override
  String get landTenure => 'Rodzaj';

  @override
  String get landEditTenure => 'Zmień rodzaj i notatkę';

  @override
  String get landTenureOwned => 'Własność';

  @override
  String get landTenureLeased => 'Dzierżawa';

  @override
  String get landTenureSwappedIn => 'Zamiana (uprawiana)';

  @override
  String get landTenureOther => 'Inne';

  @override
  String get landStateLeased => 'Dzierżawa z umową';

  @override
  String get landStateEnding => 'Dzierżawa wkrótce wygasa';

  @override
  String get landStateNoContract => 'Dzierżawa bez umowy';

  @override
  String get landStateNoLease => 'Brak dzierżawy';

  @override
  String get landStateSwappedOut => 'Oddana w zamianie';

  @override
  String get landLeaseUpcoming => 'zaczyna się później';

  @override
  String get landLeaseRunning => 'trwa';

  @override
  String get landLeaseEnding => 'wkrótce wygasa';

  @override
  String get landLeaseRenewed => 'przedłużona milcząco';

  @override
  String get landLeaseEnded => 'wygasła';

  @override
  String get landRentPerYear => 'Czynsz rocznie';

  @override
  String get landRentTitle => 'Czynsz';

  @override
  String get landRentPerYearEuro => 'Czynsz roczny (€)';

  @override
  String get landRentPerA => 'Czynsz za ar (€/a)';

  @override
  String get landRentHint => 'Za ar albo rocznie; sumę oblicza aplikacja.';

  @override
  String get landLeasedArea => 'Dzierżawiona część (m²)';

  @override
  String get landLeasedAreaHint => 'Zostaw puste, jeśli dzierżawiona jest cała działka.';

  @override
  String get landRenews => 'Przedłuża się o lata';

  @override
  String get landRenewsHint => 'Milczące przedłużenie bez wypowiedzenia; puste = wygasa.';

  @override
  String get landNoticeMonths => 'Okres wypowiedzenia (miesiące)';

  @override
  String get landStart => 'Początek';

  @override
  String get landEnd => 'Koniec';

  @override
  String get landNote => 'Notatka';

  @override
  String get landFreeTextHint => 'Dowolny tekst, np. co dokładnie ustalono';

  @override
  String get landParcel => 'Działka';

  @override
  String get landParcelShort => 'Dz.';

  @override
  String get landParcelUnknown => 'Nie znaleziono działki';

  @override
  String get landDistrict => 'Obręb';

  @override
  String get landFlur => 'Arkusz';

  @override
  String get landArea => 'Powierzchnia';

  @override
  String get landPlots => 'Pola';

  @override
  String get landLeases => 'Dzierżawy';

  @override
  String get landTerm => 'Okres';

  @override
  String get landPartContents => 'Część działki i notatka';

  @override
  String get landSwapParcels => 'Działki ewidencyjne';

  @override
  String get landSwapWhom => 'Z kim i od kiedy';

  @override
  String get landSwapMore => 'Części działek, wyrównanie, notatka';

  @override
  String get landContact => 'Kontakt';

  @override
  String get landSwaps => 'Zamiany pól';

  @override
  String get landSwapsHint =>
      'Oddana → uprawiana. Gdy zamieniona działka jest zamieniana dalej, łańcuch pokazuje wszystkie kroki.';

  @override
  String get landSwapFormHint =>
      'Oddajemy jedną działkę i uprawiamy w zamian inną. Wystarczy jedna z nich, jeśli drugiej nie ma w aplikacji.';

  @override
  String get landGiven => 'Oddana (nasza działka)';

  @override
  String get landReceived => 'Uprawiana w zamian';

  @override
  String get landGivenArea => 'Oddane m²';

  @override
  String get landReceivedArea => 'Uprawiane m²';

  @override
  String get landPartner => 'Z kim';

  @override
  String get landPartnerHint => 'Imię i nazwisko, może być kilka';

  @override
  String get landCompensation => 'Wyrównanie rocznie (€)';

  @override
  String get landWePay => 'My płacimy';

  @override
  String get landPartnerPays => 'Otrzymujemy';

  @override
  String get landLessor => 'Wydzierżawiający';

  @override
  String get landLessors => 'Wydzierżawiający';

  @override
  String get landNoLessor => 'Bez wydzierżawiającego';

  @override
  String get landNone => 'Brak';

  @override
  String get landName => 'Nazwisko i imię';

  @override
  String get landNameRequired => 'Proszę podać nazwisko.';

  @override
  String get landAddress => 'Adres';

  @override
  String get landPhone => 'Telefon';

  @override
  String get landEmail => 'E-mail';

  @override
  String get landEdit => 'Edytuj';

  @override
  String get landDelete => 'Usuń';

  @override
  String get landDeleteParcel => 'Usuń działkę';

  @override
  String get landDeleteLeaseAsk => 'Usunąć tę dzierżawę?';

  @override
  String get landDeleteSwapAsk => 'Usunąć tę zamianę?';

  @override
  String get landTitleField => 'Nazwa';

  @override
  String get landTitleRequired => 'Proszę podać nazwę.';

  @override
  String get landSignedOn => 'Podpisano dnia';

  @override
  String get landAgreedOn => 'Ustalono dnia';

  @override
  String get landWhatAgreed => 'Co ustalono';

  @override
  String get landSuperseded => 'Zastąpiona';

  @override
  String get landSupersededHint => 'Zastąpiona nowszą umową; zostaje do wglądu.';

  @override
  String get landFilesTitle => 'Pliki';

  @override
  String get landUploadFile => 'Prześlij plik';

  @override
  String get landTakePhoto => 'Zrób zdjęcie';

  @override
  String get landUploadHint => 'PDF, JPEG, PNG lub HEIC, do 40 MB.';

  @override
  String get landUploaded => 'Przesłano';

  @override
  String get landPickParcels => 'Najpierw wyszukaj działki.';

  @override
  String get landPickParcel => 'Wybierz działkę.';

  @override
  String get landFilterAll => 'Wszystkie';

  @override
  String get landFilterNoContract => 'Bez umowy';

  @override
  String get landFilterSwaps => 'Zamiany';

  @override
  String get landOpenEnded => 'bezterminowo';

  @override
  String get landEnded => 'zakończona';

  @override
  String get landPaydayDay => 'Dzień';

  @override
  String get landPaydayHint =>
      'Ile otrzymałby każdy wydzierżawiający tego dnia, z bieżących dzierżaw. Płatności nie są księgowane.';

  @override
  String get landPaydayWho => 'Kto ile otrzymuje';

  @override
  String get landPaydayTotal => 'Razem';

  @override
  String get landErrorParcelInUse => 'Do działki odnosi się jeszcze dzierżawa lub zamiana.';

  @override
  String get landErrorLessorInUse => 'Wydzierżawiający ma jeszcze dzierżawy.';

  @override
  String get landErrorParcelExists => 'Działka jest już wpisana.';

  @override
  String get landErrorParcelNotFound => 'Nie znaleziono działki w katastrze.';

  @override
  String get landErrorFileType => 'Tylko PDF, JPEG, PNG lub HEIC.';

  @override
  String get landErrorFileTooLarge => 'Plik jest większy niż 40 MB.';

  @override
  String get landErrorModuleOff => 'Dzierżawy są wyłączone (Ustawienia → Moduły).';

  @override
  String landDeleteAsk(String name) {
    return 'Usunąć „$name”?';
  }

  @override
  String landDeleteParcelAsk(String name) {
    return 'Usunąć działkę $name? Zniknie tylko z przeglądu dzierżaw.';
  }

  @override
  String landUntil(String date) {
    return 'do $date';
  }

  @override
  String landSince(String date) {
    return 'od $date';
  }

  @override
  String landWith(String name) {
    return 'z $name';
  }

  @override
  String landNoticeBy(String date) {
    return 'wypowiedzenie do $date';
  }

  @override
  String landPartArea(String area) {
    return 'część $area';
  }

  @override
  String landPerYear(String amount) {
    return '$amount/rok';
  }

  @override
  String landCompensationOut(String amount) {
    return 'płacimy $amount/rok';
  }

  @override
  String landCompensationIn(String amount) {
    return 'otrzymujemy $amount/rok';
  }

  @override
  String landChain(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Łańcuch $count kroku',
      many: 'Łańcuch $count kroków',
      few: 'Łańcuch $count kroków',
      one: '1 krok',
    );
    return '$_temp0';
  }

  @override
  String landFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pliku',
      many: '$count plików',
      few: '$count pliki',
      one: '1 plik',
      zero: 'brak pliku',
    );
    return '$_temp0';
  }

  @override
  String landLessorLeases(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dzierżawy',
      many: '$count dzierżaw',
      few: '$count dzierżawy',
      one: '1 dzierżawa',
      zero: 'brak dzierżawy',
    );
    return '$_temp0';
  }

  @override
  String landParcelsAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Dodano $count działki',
      many: 'Dodano $count działek',
      few: 'Dodano $count działki',
      one: 'Dodano 1 działkę',
    );
    return '$_temp0';
  }

  @override
  String landWithoutRent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bez czynszu',
      many: '$count bez czynszu',
      few: '$count bez czynszu',
      one: '1 bez czynszu',
    );
    return '$_temp0';
  }

  @override
  String landRenewsYears(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'przedłuża się o $count roku',
      many: 'przedłuża się o $count lat',
      few: 'przedłuża się o $count lata',
      one: 'przedłuża się o 1 rok',
    );
    return '$_temp0';
  }

  @override
  String get guidanceTitle => 'Eksport pól do systemów prowadzenia';

  @override
  String get guidanceHint => 'Granice działek jako plik dla systemu RTK w ciągniku';

  @override
  String get guidanceFormat => 'Format pliku';

  @override
  String get guidanceFormatFendt => 'FendtONE – jedno pole na działkę (pendrive przy terminalu)';

  @override
  String get guidanceFormatIsoxml => 'ISO-XML – Claas, Müller, Topcon, inne terminale ISOBUS';

  @override
  String get guidanceFormatShapefile => 'Shapefile – John Deere Operations Center, ogólny';

  @override
  String get guidanceFormatTrimble => 'Shapefile dla Trimble (folder AgGPS)';

  @override
  String get guidanceFormatCnh => 'Shapefile dla Case IH / New Holland (folder Shapefile)';

  @override
  String get guidanceFormatKml => 'KML – Google Earth, Raven, aplikacje';

  @override
  String get guidanceTapHint =>
      'Dotknij na mapie pól do eksportu. Eksportowane są urzędowe granice działek, a nie narysowane obrysy pól.';

  @override
  String get guidanceUsbHint =>
      'Rozpakuj zawartość pliku ZIP bezpośrednio na pusty pendrive. FendtONE: na pendrivie jest wtedy jeden plik Field_….zip na działkę – nie rozpakowuj ich, tylko zaimportuj na terminalu jako pola. John Deere: prześlij ZIP w Operations Center w sekcji Granice.';

  @override
  String get guidanceSelectAll => 'Zaznacz wszystkie';

  @override
  String get guidanceSelectNone => 'Wyczyść wybór';

  @override
  String get guidanceExport => 'Eksportuj';

  @override
  String get guidanceNothingChosen => 'Nie wybrano jeszcze pola';

  @override
  String guidanceNoParcels(String name) {
    return '$name: brak przypisanej działki. Bez niej granicy nie można wyeksportować.';
  }

  @override
  String guidanceNotInCadastre(String name) {
    return '$name: działki brak w katastrze. Bez urzędowej granicy pola nie można wyeksportować.';
  }

  @override
  String guidancePartial(String name, String parcels) {
    return '$name obejmuje tylko część działki $parcels. Eksportowana jest cała działka.';
  }

  @override
  String get guidancePartOnly => 'Eksportuj tylko część pola';

  @override
  String guidanceBlocked(String names) {
    return 'Bez działki, nie wyeksportowano: $names';
  }

  @override
  String get fertTitle => 'Nawożenie';

  @override
  String get fertModule => 'Nawożenie';

  @override
  String get fertModuleHint =>
      'Zapotrzebowanie, ewidencja, ocena i eksport nawożenia wg DüV, z obszarami czerwonymi i żółtymi';

  @override
  String fertSeasonShort(int year) {
    return 'Zbiór $year';
  }

  @override
  String get fertSeasonLabel => 'Rok zbioru';

  @override
  String get fertRecords => 'Ewidencja';

  @override
  String get fertNeeds => 'Zapotrzebowanie';

  @override
  String get fertEvaluation => 'Ocena';

  @override
  String get fertFertilisers => 'Nawozy';

  @override
  String get fertZones => 'Obszary czerwone i żółte';

  @override
  String get fertRules => 'Zasady i terminy';

  @override
  String get fertExportPdf => 'Eksport do PDF';

  @override
  String get fertExportXlsx => 'Eksport do Excela';

  @override
  String get fertRecordAdd => 'Zapisz nawożenie';

  @override
  String get fertRecordEdit => 'Zmień wpis';

  @override
  String get fertRecordEditHint => 'Stary wpis pozostaje jako storno.';

  @override
  String get fertRecordGone => 'Ten wpis został już zmieniony lub usunięty.';

  @override
  String get fertRecordDelete => 'Usuń wpis';

  @override
  String get fertRecordDeleteHint => 'Wpis zostanie stornowany i nie będzie już liczony.';

  @override
  String get fertRecordsEmpty => 'Brak zapisanego nawożenia w tym roku zbiorów.';

  @override
  String fertRecordsHeader(int count, String total) {
    return '$count wpisów · $total';
  }

  @override
  String fertRejected(String reason) {
    return 'Odrzucone przez serwer: $reason';
  }

  @override
  String get fertDate => 'Data';

  @override
  String get fertFertiliser => 'Nawóz';

  @override
  String get fertWhat => 'Nawóz i ilość';

  @override
  String get fertFertiliserRequired => 'Wybierz nawóz';

  @override
  String get fertNoFertilisers => 'Kierownik gospodarstwa dodaje nawozy w Nawożenie → Nawozy.';

  @override
  String get fertAmountPerHa => 'Dawka na ha';

  @override
  String get fertAmountRequired => 'Podaj dawkę w kg/ha';

  @override
  String get fertAmountTotal => 'Ilość łącznie';

  @override
  String get fertAreaHa => 'Powierzchnia';

  @override
  String get fertAreaInvalid =>
      'Podaj powierzchnię większą od 0 albo zostaw puste dla całej działki';

  @override
  String get fertApplicator => 'Wysiał';

  @override
  String get fertNeedAdd => 'Ustal zapotrzebowanie';

  @override
  String get fertNeedInputs => 'Dane do obliczenia';

  @override
  String get fertNeedResult => 'Wynik';

  @override
  String get fertNeedDelete => 'Usuń zapotrzebowanie';

  @override
  String fertNeedDeleteHint(String name) {
    return '„$name” zostanie usunięte.';
  }

  @override
  String get fertNeedsEmpty => 'Nie ustalono jeszcze zapotrzebowania na ten rok zbiorów.';

  @override
  String fertNeedsCopy(int year) {
    return 'Przejmij z roku $year';
  }

  @override
  String fertSkippedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Wpisz na nowo $count jednostek',
      few: 'Wpisz na nowo $count jednostki',
      one: 'Wpisz na nowo 1 jednostkę',
    );
    return '$_temp0';
  }

  @override
  String get fertSkippedHint =>
      'Tych jednostek nie przejęto, ponieważ uprawy na nowy rok nie są jednoznaczne:';

  @override
  String fertSkippedMissing(String field) {
    return '$field: nie wpisano dla wszystkich działek';
  }

  @override
  String fertSkippedDifferent(String field) {
    return '$field: działki się różnią';
  }

  @override
  String fertSkippedChoose(String field) {
    return '$field: wybierz dokładniej';
  }

  @override
  String get fertSkippedKind => 'Działki należą teraz do innego ustalenia';

  @override
  String get fertSkippedYearly => 'Poplony i międzyplony wpisuje się co roku na nowo';

  @override
  String fertNeedsHeader(int count, String area) {
    return '$count jednostek · $area';
  }

  @override
  String get fertNeedsHint =>
      'Działki z tą samą uprawą i gospodarowaniem mogą tworzyć jedną jednostkę. Ewidencja jest prowadzona dla każdej działki.';

  @override
  String fertDeterminedOn(String date) {
    return 'Ustalono $date';
  }

  @override
  String get fertDeterminedLabel => 'Ustalono dnia (opcjonalnie)';

  @override
  String get fertUnitName => 'Jednostka / działka';

  @override
  String get fertKind => 'Użytkowanie';

  @override
  String get fertKindVineyard => 'Winnica';

  @override
  String get fertKindArable => 'Uprawa polowa';

  @override
  String get fertKindGrassland => 'Użytki zielone';

  @override
  String get fertKindFieldForage => 'Rośliny pastewne';

  @override
  String get fertKindCatchCrop => 'Poplon i międzyplon';

  @override
  String get fertFieldYieldClass => 'Plon winogron';

  @override
  String get fertFieldSoil => 'Rodzaj gleby i próchnica';

  @override
  String get fertFieldGrowth => 'Wzrost winorośli';

  @override
  String get fertFieldSoilCare => 'Pielęgnacja gleby';

  @override
  String get fertFieldAlleys => 'Międzyrzędzia';

  @override
  String get fertFieldOrganicPrev => 'N z nawożenia organicznego w roku ubiegłym';

  @override
  String get fertFieldP2o5Removal => 'Wynos P2O5';

  @override
  String get fertFieldCrop => 'Uprawa';

  @override
  String get fertFieldTargetYield => 'Plon docelowy (puste: plon bazowy)';

  @override
  String get fertFieldPreviousCrop => 'Przedplon';

  @override
  String get fertFieldCatchCrop => 'Międzyplon';

  @override
  String get fertFieldNmin => 'Nmin';

  @override
  String get fertFieldHumus => 'Zawartość próchnicy';

  @override
  String get fertFieldPasture24 => 'Udział pastwiska 24 h';

  @override
  String get fertFieldPasture12 => 'Udział pastwiska 12 h';

  @override
  String get fertFieldYieldDm => 'Plon (sucha masa)';

  @override
  String get fertFieldProtein => 'Białko surowe w suchej masie';

  @override
  String get fertFieldLegumes => 'Rośliny bobowate';

  @override
  String get fertFieldSoilSupply => 'Dostawa z gleby';

  @override
  String get fertFieldPureStand => 'Czysty łan bobowatych';

  @override
  String get fertStepBase => 'Wartość zapotrzebowania N';

  @override
  String get fertStepYield => 'Plon';

  @override
  String get fertStepCap => 'Ograniczenie';

  @override
  String get fertNLimit => 'Górna granica N';

  @override
  String get fertP2o5Removal => 'Wynos P2O5';

  @override
  String fertNminDepth(int depth) {
    return 'Nmin do głębokości $depth cm';
  }

  @override
  String fertForArea(String amount) {
    return 'Na powierzchni najwyżej $amount N';
  }

  @override
  String get fertOverrides => 'Ustal ręcznie';

  @override
  String get fertOverridesHint => 'Pozostaw puste, aby użyć wartości obliczonej.';

  @override
  String fertPlotsInOtherUnit(String plots) {
    return 'Już w innej jednostce: $plots';
  }

  @override
  String get fertRequired => 'Pole wymagane';

  @override
  String fertSuggestValue(String found) {
    return 'Przejęto z działki: $found';
  }

  @override
  String get fertSuggestKind => 'Zaproponowano na podstawie wybranych działek';

  @override
  String fertSuggestChoose(String found) {
    return 'Na działce wpisano „$found”. Wybierz tu dokładniej.';
  }

  @override
  String fertSuggestDifferent(String found) {
    return 'Działki się różnią: $found. Wybierz lub ustal potrzeby osobno.';
  }

  @override
  String fertSuggestIncomplete(String found) {
    return 'Nie wpisano dla wszystkich działek (poza tym: $found). Wybierz.';
  }

  @override
  String get fertSuggestMissing => 'Nie wpisano na działce';

  @override
  String get fertSuggestMixed =>
      'Wybrane działki nie należą do jednego ustalenia, dlatego niczego nie zaproponowano.';

  @override
  String get fertChooseFirst => 'Najpierw wybierz zaznaczone dane.';

  @override
  String get fertNumber => 'Nieprawidłowa liczba';

  @override
  String fertNLine(String before, String planned, String limit) {
    return 'N dostępny: $before + $planned z $limit';
  }

  @override
  String fertRemaining(String amount) {
    return 'Potem zostaje $amount';
  }

  @override
  String get fertPlotRecorded => 'Już zapisane';

  @override
  String get fertNoContent => 'Brak zawartości składników – wpisz w Nawozy';

  @override
  String get fertWarnings => 'Uwagi';

  @override
  String get fertFarm => 'Gospodarstwo';

  @override
  String get fertAreaWithNeed => 'Powierzchnia z ustalonym zapotrzebowaniem';

  @override
  String get fertOrganicAverage => 'N z nawozów organicznych średnio';

  @override
  String fertAtMost(String value) {
    return 'najwyżej $value';
  }

  @override
  String get fertSummaryDeadline => 'Zapisz sumę roczną do';

  @override
  String get fertRedAreas => 'Obszary czerwone (azotany)';

  @override
  String get fertArea => 'Powierzchnia';

  @override
  String get fertLimitSum => 'Suma górnych granic N';

  @override
  String fertAllowed(String pct) {
    return 'Dozwolone (minus $pct %)';
  }

  @override
  String get fertAppliedAvailable => 'Zastosowano (N dostępny)';

  @override
  String fertAlternative(String mineral, String total) {
    return 'Lub średnio najwyżej $mineral N mineralnego / $total N całkowitego na ha';
  }

  @override
  String get fertResult => 'Wynik';

  @override
  String get fertResultOk => 'dotrzymano';

  @override
  String get fertResultExceeded => 'przekroczono';

  @override
  String get fertUnits => 'Jednostki';

  @override
  String get fertNAvailable => 'N dostępny';

  @override
  String get fertP2o5 => 'P2O5';

  @override
  String get fertK2o => 'K2O';

  @override
  String get fertN => 'N całkowity';

  @override
  String get fertEffect => 'Działanie N';

  @override
  String get fertName => 'Nazwa';

  @override
  String get fertContent => 'Zawartość składników';

  @override
  String get fertFertiliserAdd => 'Dodaj własny nawóz';

  @override
  String get fertFertilisersEmpty => 'Brak nawozów. Dodaj własne lub przejmij z listy RLP.';

  @override
  String get fertFromCatalog => 'Przejmij z listy RLP';

  @override
  String fertAddCount(int count) {
    return 'Dodaj $count';
  }

  @override
  String fertContentLine(String n, String effect, String p, String k) {
    return 'N $n % · działanie $effect % · P2O5 $p % · K2O $k %';
  }

  @override
  String get fertContentHint =>
      'Zawartość w kg na dt (= %). Działanie 100 % = mineralny, mniej = organiczny.';

  @override
  String get fertSolid => 'Obornik stały lub kompost';

  @override
  String get fertSolidHint => 'Ma własny, krótszy okres zakazu.';

  @override
  String get fertActive => 'Aktywny';

  @override
  String fertApplyToSeason(int year) {
    return 'Dostosuj wpisy roku $year';
  }

  @override
  String get fertApplyToSeasonHint =>
      'Każdy wpis zostanie stornowany i zapisany ponownie z nową zawartością.';

  @override
  String fertCorrected(int count) {
    return 'Zaktualizowano $count wpisów';
  }

  @override
  String get fertRed => 'Czerwony';

  @override
  String get fertYellow => 'Żółty';

  @override
  String get fertByHand => 'ręcznie';

  @override
  String get fertZonesRefresh => 'Porównaj z mapą krajową';

  @override
  String get fertZonesNever => 'Jeszcze nie porównano';

  @override
  String fertZonesChecked(String date) {
    return 'Porównano $date';
  }

  @override
  String get fertZonesHint =>
      'Od połowy powierzchni działka liczy się jako w obszarze. Dotknij, aby ustawić ręcznie.';

  @override
  String get fertZoneAuto => 'Wg mapy krajowej';

  @override
  String get fertZoneInside => 'W obszarze';

  @override
  String get fertZoneOutside => 'Poza obszarem';

  @override
  String get fertRulesHint =>
      'Domyślne wg DüV i rozporządzenia RLP. Każdą wartość można zmienić na rok zbiorów; ocena zawsze liczy z aktualnymi wartościami, także wstecz.';

  @override
  String get fertRulesReset => 'Przywróć domyślne';

  @override
  String fertRuleDefault(String value) {
    return 'Domyślnie: $value';
  }

  @override
  String fertRuleChanged(String value) {
    return 'Zmieniono, domyślnie: $value';
  }

  @override
  String get fertRuleVineCap => 'Najwyższa granica N w winnicy';

  @override
  String get fertRuleRedReduction => 'Obszary czerwone: obniżka';

  @override
  String get fertRuleRedMineral => 'Obszary czerwone: lub N mineralny średnio najwyżej';

  @override
  String get fertRuleRedTotal => 'Obszary czerwone: i N całkowity średnio najwyżej';

  @override
  String get fertRuleOrganic => 'N z nawozów organicznych najwyżej';

  @override
  String get fertRuleRecordDays => 'Zapisz w ciągu';

  @override
  String get fertRuleNeedDeadline => 'Obszary czerwone: zapotrzebowanie ustalone do';

  @override
  String get fertRuleSummary => 'Suma roczna do (rok następny)';

  @override
  String get fertClosedPeriods => 'Okresy zakazu dla nawozów N';

  @override
  String get fertLimits => 'Wartości graniczne';

  @override
  String get fertDeadlines => 'Terminy';

  @override
  String get fertRuleClosedArable => 'Grunty orne';

  @override
  String get fertRuleClosedVineyard => 'Winnica';

  @override
  String get fertRuleClosedGrassland => 'Użytki zielone i pastewne';

  @override
  String get fertRuleClosedGrasslandRed => 'Użytki zielone w obszarze czerwonym';

  @override
  String get fertRuleClosedSolid => 'Obornik stały i kompost';

  @override
  String get fertFrom => 'od';

  @override
  String get fertTo => 'do';

  @override
  String get fertDays => 'dni';

  @override
  String get fertMonthDay => 'Podaj dni jako DD.MM., np. 31.03.';

  @override
  String get fertWarnNoNeed => 'Brak ustalonego zapotrzebowania';

  @override
  String fertWarnNLimit(String applied, String limit) {
    return 'Przekroczono granicę N: $applied z $limit kg N/ha';
  }

  @override
  String fertWarnP2o5(String applied, String limit) {
    return 'Przekroczono wynos P2O5 w obszarze żółtym: $applied z $limit kg/ha';
  }

  @override
  String fertWarnClosed(String start, String end) {
    return 'W okresie zakazu ($start do $end)';
  }

  @override
  String get fertWarnInputs => 'Dane niekompletne';

  @override
  String get fertWarnPartlyRed => 'Tylko częściowo w obszarze czerwonym';

  @override
  String get fertWarnUndated => 'Brak daty ustalenia zapotrzebowania';

  @override
  String fertWarnAfterDeadline(String deadline) {
    return 'Zapotrzebowanie ustalone po $deadline';
  }

  @override
  String fertWarnAfterFirstDose(String first) {
    return 'Zapotrzebowanie ustalone po pierwszym nawożeniu $first';
  }

  @override
  String fertWarnMissingDeadline(String deadline) {
    return 'Brak zapotrzebowania, termin minął $deadline';
  }

  @override
  String fertWarnOrganicPlot(String plot, String applied, String limit) {
    return '$plot: $applied kg N/ha z nawozów organicznych, dozwolone $limit';
  }

  @override
  String fertWarnLate(String days) {
    return 'Zapisano $days dni po nawożeniu';
  }

  @override
  String fertWarnRecordsWithoutNeed(String plots) {
    return 'Nawożono bez zapotrzebowania: $plots';
  }

  @override
  String fertWarnPlotsWithoutNeed(String plots) {
    return 'Działki bez zapotrzebowania: $plots';
  }

  @override
  String fertWarnZonesUnchecked(String count) {
    return '$count działek nie porównano z obszarami czerwonymi/żółtymi';
  }

  @override
  String fertWarnTwoUnits(String plot, String units) {
    return '$plot jest w dwóch jednostkach: $units';
  }

  @override
  String fertWarnRed(String applied, String allowed) {
    return 'Obszary czerwone: zastosowano $applied kg N dostępnego, dozwolone $allowed kg';
  }

  @override
  String fertWarnOrganicFarm(String applied, String limit) {
    return '$applied kg N/ha z nawozów organicznych w gospodarstwie, dozwolone $limit';
  }

  @override
  String fertLiveLine(String perHa, String total) {
    return '$perHa · tutaj $total';
  }

  @override
  String get setupTitle => 'Konfiguracja Schlagkartei';

  @override
  String get setupIntro =>
      'Utwórz konto kierownika gospodarstwa. Za jego pomocą logujesz się w przeglądarce i konfigurujesz resztę.';

  @override
  String get setupCode => 'Kod konfiguracji';

  @override
  String get setupCodeHint =>
      'Jest częścią linku pokazanego przez skrypt instalacyjny lub to kod z szablonu cloud-init.';

  @override
  String get setupRequired => 'Proszę wypełnić';

  @override
  String get setupDisplayName => 'Imię i nazwisko';

  @override
  String get setupUsernameHint => 'Tylko litery, cyfry, kropka, minus i podkreślenie';

  @override
  String setupPasswordShort(int count) {
    return 'Co najmniej $count znaków';
  }

  @override
  String get setupPasswordRepeat => 'Powtórz hasło';

  @override
  String get setupPasswordMismatch => 'Hasła nie są zgodne';

  @override
  String get setupButton => 'Utwórz kierownika';

  @override
  String get setupCodeInvalid =>
      'Kod konfiguracji jest błędny lub wygasł. Nowy link: sudo /opt/schlagkartei/infra/install.sh';

  @override
  String get setupLocked => 'Zbyt wiele błędnych prób. Spróbuj ponownie za 15 minut.';

  @override
  String get setupClosed => 'Ta Schlagkartei jest już skonfigurowana. Zaloguj się normalnie.';

  @override
  String get setupToLogin => 'Do logowania';

  @override
  String get setupUsernameTaken => 'Ta nazwa użytkownika jest już zajęta.';

  @override
  String get setupLoginHint => 'Nowa Schlagkartei: najpierw utwórz kierownika kodem konfiguracji';

  @override
  String setupChecklistTitle(int done, int total) {
    return 'Konfiguracja: $done z $total gotowe';
  }

  @override
  String get setupChecklistHide => 'Ukryj';

  @override
  String get setupChecklistShow => 'Pokaż listę konfiguracji';

  @override
  String get setupStepFarm => 'Wpisz gospodarstwo i adres';

  @override
  String get setupStepFarmHint => 'Pojawiają się na eksportach i ewidencjach';

  @override
  String get setupStepPlots => 'Przejmij działki z wniosku';

  @override
  String get setupStepPlotsHint => 'Prześlij wykaz powierzchni lub rejestr winnic jako PDF';

  @override
  String get setupStepOutlines => 'Sprawdź obrysy';

  @override
  String setupStepOutlinesOpen(int count) {
    return 'Sprawdź obrysy: zostało $count działek';
  }

  @override
  String get setupStepOutlinesHint =>
      'Obrysuj na mapie działki obejmujące tylko część działki ewidencyjnej';

  @override
  String get setupStepProducts => 'Dodaj środki';

  @override
  String get setupStepProductsHint =>
      'Wybierz środki ochrony roślin z listy BVL, dodaj nawozy i inne';

  @override
  String get setupStepMachines => 'Dodaj maszyny';

  @override
  String get setupStepMachinesHint => 'Ciągniki, maszyny doczepiane i opryskiwacze';

  @override
  String get setupStepDevices => 'Zaloguj telefony';

  @override
  String get setupStepDevicesHint => 'Dodaj osoby, utwórz kod logowania i zeskanuj go aplikacją';

  @override
  String get setupStepBackup => 'Skonfiguruj kopię zapasową';

  @override
  String get setupStepBackupHint =>
      'Wpisz miejsce docelowe w innej lokalizacji i wykonaj kopię próbną';

  @override
  String get serverTitle => 'Serwer i kopia zapasowa';

  @override
  String get serverHint => 'Miejsce kopii, kopia próbna, automatyczne aktualizacje, hasło kopii';

  @override
  String get serverHelperMissing => 'Brakuje pomocnika serwera. Uruchom raz na serwerze:';

  @override
  String get serverRunning => 'Trwa na serwerze …';

  @override
  String get serverPasswordTitle => 'Hasło kopii zapasowej';

  @override
  String get serverPasswordHint =>
      'Bez tego hasła nie da się odtworzyć żadnej kopii. Wydrukuj kartę awaryjną lub zapisz hasło i przechowuj w biurze, nie na serwerze.';

  @override
  String get serverEmergencySheet => 'Karta awaryjna (PDF)';

  @override
  String get serverPasswordNoted => 'Hasło zapisane';

  @override
  String get serverPasswordNotedConfirm =>
      'Potem Schlagkartei nie pokaże już hasła. Pozostanie tylko w infra/.env na serwerze.';

  @override
  String get serverBackupTitle => 'Kopia zapasowa';

  @override
  String get serverBackupNone => 'Kopia zapasowa nie jest jeszcze skonfigurowana.';

  @override
  String get serverTarget => 'Miejsce kopii';

  @override
  String get serverTargetHint =>
      'W innym miejscu niż ten serwer, np.\nsftp://u12345@u12345.your-storagebox.de:23//schlagkartei (Hetzner Storage Box)\nsftp:uzytkownik@nas.example.pl:/schlagkartei (NAS)\ns3:https://s3.dostawca.pl/kubel/schlagkartei · b2:kubel:schlagkartei';

  @override
  String get serverKeyId => 'Klucz dostępu (key ID)';

  @override
  String get serverKeySecret => 'Klucz tajny';

  @override
  String get serverRegion => 'Region (jeśli potrzebny)';

  @override
  String get serverOwnPassword => 'Twoje hasło';

  @override
  String get serverOwnPasswordHint =>
      'Dla bezpieczeństwa, by nikt nie zmienił miejsca z przejętej sesji';

  @override
  String get serverPasswordWrong => 'Hasło jest błędne.';

  @override
  String get serverTargetSave => 'Zapisz miejsce';

  @override
  String get serverBackupTest => 'Uruchom kopię próbną';

  @override
  String get serverPublicKey => 'Klucz dla miejsca kopii';

  @override
  String get serverPublicKeyHint =>
      'Dodaj go w miejscu docelowym (authorized_keys lub klucze SSH Storage Box), potem uruchom kopię próbną.';

  @override
  String get serverCopy => 'Kopiuj';

  @override
  String get serverCopied => 'Skopiowano';

  @override
  String get serverAutoUpdate => 'Automatyczne aktualizacje';

  @override
  String get serverAutoUpdateHint => 'Nowe wydane wersje w niedziele o 4:00, z kopią przed';

  @override
  String get navProductsStock => 'Środki i magazyn';

  @override
  String get modulesTitle => 'Moduły';

  @override
  String get modulesHint => 'Z czego korzysta gospodarstwo. Wyłączenie tylko ukrywa, dane zostają.';

  @override
  String get farmSetupModules => 'Z czego chcecie korzystać?';

  @override
  String get moduleSpray => 'Ochrona roślin';

  @override
  String get moduleSprayHint =>
      'Środki z zezwoleniem BVL, środki i napełnienia zbiornika w zadaniu, zabiegi i eksport do ewidencji';

  @override
  String get moduleStock => 'Magazyn';

  @override
  String get moduleStockHint =>
      'Stan środków z dostawami i inwentaryzacją; po wyłączeniu zużycie jest nadal księgowane';

  @override
  String get moduleMachines => 'Maszyny i konserwacja';

  @override
  String get moduleMachinesHint =>
      'Maszyny i narzędzia przy pracy, motogodziny, konserwacja i usterki';

  @override
  String get moduleAlerts => 'Zgłoszenia';

  @override
  String get moduleAlertsHint =>
      'Zgłaszanie chorób, szkodników, szkód lub usterek konstrukcji ze zdjęciem i lokalizacją';

  @override
  String get moduleGps => 'GPS i ślady przejazdu';

  @override
  String get moduleGpsHint =>
      'Przypisywanie działek przez GPS w trakcie pracy, ślady przejazdu i pozycja współpracowników; po wyłączeniu księgowanie przez dotknięcie';

  @override
  String get moduleCosts => 'Koszty';

  @override
  String get moduleCostsHint =>
      'Stawki kosztów dla osób i maszyn, stawka maszynowa, koszty w raportach';

  @override
  String get moduleResearch => 'Porównanie gospodarstw';

  @override
  String get moduleResearchHint =>
      'Porównanie czasu pracy na hektar z innymi gospodarstwami bez nazw; dane są też przechowywane do badań. Wysyłka dopiero po zgodzie (tylko winnice, w aplikacji webowej)';

  @override
  String get moduleWeingut => 'Uzgadnianie z Weingut.db';

  @override
  String get moduleWeingutHint => 'Uzgadnianie działek, maszyn i dzierżaw z bazą Weingut z iMaca';

  @override
  String get researchAlsoTitle => 'Dodatkowo: badania';

  @override
  String researchAlso(String researcher) {
    return '$researcher przechowuje też wysłane dane, aby później opracować je naukowo, np. w zakresie nakładu pracy w winiarstwie. Również wtedy pozostają bez nazw, publikowane są tylko wyniki zbiorcze.';
  }

  @override
  String get researchOpenComparison => 'Zobacz porównanie';

  @override
  String get researchOpenComparisonHint =>
      'Państwa czas pracy na hektar obok innych gospodarstw i wartości KTBL';

  @override
  String get moduleAssistant => 'Asystent AI';

  @override
  String get moduleAssistantHint =>
      'Zadawaj pytania o swoje dane i otrzymuj propozycje wpisów, z własnym kluczem API od Anthropic (Claude) lub OpenAI (ChatGPT). Dane opuszczają przy tym serwer; nic nie jest wysyłane przed Twoim potwierdzeniem';

  @override
  String get assistantTitle => 'Asystent AI';

  @override
  String get assistantSettingsHint => 'Dostawca, klucz API, kto może pytać, limit miesięczny';

  @override
  String get assistantSettingsIntro =>
      'Asystent AI odpowiada na pytania o działki, pracę, zadania, ochronę roślin, magazyn i zgłoszenia oraz proponuje nowe wpisy. Nigdy nie zapisuje niczego sam: propozycja otwiera zwykły formularz. Potrzebny jest własny klucz API; koszty rozlicza dostawca bezpośrednio z Tobą.';

  @override
  String get assistantProvider => 'Dostawca';

  @override
  String get assistantModel => 'Model';

  @override
  String get assistantModelHint =>
      'Mniejsze modele są tańsze i szybsze, większe odpowiadają dokładniej.';

  @override
  String get assistantKey => 'Klucz API';

  @override
  String get assistantKeyHint =>
      'Z konsoli dostawcy (console.anthropic.com lub platform.openai.com). Jest przechowywany na serwerze w postaci zaszyfrowanej i nigdy więcej nie jest wyświetlany.';

  @override
  String assistantKeyStored(String hint) {
    return 'Zapisany ($hint). Zostaw puste, aby go zachować.';
  }

  @override
  String get assistantKeyUnreadable =>
      'Zapisanego klucza nie da się już odczytać (zmieniono ustawienia serwera). Wprowadź go ponownie.';

  @override
  String get assistantKeyRemove => 'Usuń klucz';

  @override
  String get assistantTest => 'Sprawdź połączenie';

  @override
  String get assistantTestOk => 'Połączenie działa.';

  @override
  String get assistantWho => 'Kto może pytać?';

  @override
  String get assistantAllowStaff => 'Stali pracownicy';

  @override
  String get assistantAllowSeasonal => 'Pracownicy sezonowi';

  @override
  String get assistantLimit => 'Zapytania na miesiąc';

  @override
  String get assistantLimitHint =>
      'Dla całego gospodarstwa. Po osiągnięciu limitu asystent nie odpowiada do końca miesiąca.';

  @override
  String get assistantLimitInvalid => 'Liczba od 1 do 100000';

  @override
  String assistantUsage(int used, int limit, int input, int output) {
    return 'W tym miesiącu: $used z $limit zapytań ($input tokenów wysłanych, $output tokenów odpowiedzi).';
  }

  @override
  String get assistantCheckFields => 'Sprawdź model i limit miesięczny.';

  @override
  String get assistantNoticeTitle => 'Informacja o przekazywaniu danych';

  @override
  String assistantNoticeTransfer(String provider) {
    return 'Przy każdym pytaniu serwer wysyła dane Twojego gospodarstwa do $provider (USA), aby model mógł odpowiedzieć.';
  }

  @override
  String get assistantNoticeWhat =>
      'Wysyłane jest pytanie oraz to, co model w tym celu sprawdza: działki z nazwami i powierzchniami, zapisana praca, zadania, zabiegi ochrony roślin, stan magazynu i zgłoszenia. Koszty, dzierżawy i dane dostępowe nigdy nie są wysyłane.';

  @override
  String get assistantNoticeNames =>
      'Imiona i nazwiska osób są przed wysłaniem zastępowane skrótami jak „Person 3” i wstawiane z powrotem dopiero w odpowiedzi. To, co sam wpiszesz w polach tekstowych, może jednak zawierać nazwiska.';

  @override
  String assistantNoticeTraining(String provider) {
    return 'Według warunków $provider dane przesyłane przez API nie są używane do trenowania. Sprawdź aktualne warunki na swoim koncie.';
  }

  @override
  String assistantNoticeContract(String provider) {
    return 'Jeśli przetwarzane są dane pracowników, gospodarstwo zwykle potrzebuje umowy powierzenia przetwarzania danych (DPA) z $provider; dostawcy udostępniają ją na koncie.';
  }

  @override
  String get assistantNoticeSaving =>
      'Asystent sam niczego nie zapisuje. Twój serwer zapisuje przy każdym zapytaniu tylko, kto pytał i ile było tokenów, nie treść.';

  @override
  String get assistantNoticeAccept => 'Rozumiem, zezwól na wysyłanie';

  @override
  String get assistantIntro =>
      'Zapytaj o swoje dane lub opowiedz, co zostało zrobione. Propozycje otwierają zwykły formularz; zapis następuje dopiero tam.';

  @override
  String get assistantExample1 => 'Co zostało zrobione w zeszłym tygodniu?';

  @override
  String get assistantExample2 => 'Które zadania są w tym tygodniu do zrobienia?';

  @override
  String get assistantExample3 => 'Dzisiaj przez 3 godziny mulczowałem';

  @override
  String get assistantInputHint => 'Pytanie lub co zostało zrobione …';

  @override
  String get assistantSend => 'Wyślij';

  @override
  String get assistantNewChat => 'Nowa rozmowa';

  @override
  String get assistantCloudNote =>
      'Odpowiedzi pochodzą od dostawcy w chmurze i mogą zawierać błędy.';

  @override
  String assistantRemaining(int count) {
    return 'W tym miesiącu pozostało zapytań: $count.';
  }

  @override
  String get assistantProposalWork => 'Propozycja: wpis pracy';

  @override
  String get assistantProposalTask => 'Propozycja: zadanie';

  @override
  String get assistantProposalAlert => 'Propozycja: zgłoszenie';

  @override
  String get assistantProposalHint => 'Jeszcze nie zapisano.';

  @override
  String get assistantProposalOpen => 'Otwórz w formularzu';

  @override
  String assistantHours(double hours) {
    final intl.NumberFormat hoursNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String hoursString = hoursNumberFormat.format(hours);

    return '$hoursString h';
  }

  @override
  String get assistantLimitReached => 'Osiągnięto miesięczny limit asystenta AI.';

  @override
  String get assistantNotAllowed =>
      'Kierownictwo gospodarstwa nie udostępniło asystenta AI dla Twojej roli.';

  @override
  String get assistantNotConfigured =>
      'Asystent AI nie jest jeszcze skonfigurowany (Ustawienia → Asystent AI).';

  @override
  String get assistantKeyInvalid => 'Klucz API został odrzucony. Sprawdź ustawienia.';

  @override
  String get assistantNoCredit => 'U dostawcy nie ma już środków.';

  @override
  String get assistantModelUnknown => 'Dostawca nie zna tego modelu. Wybierz inny.';

  @override
  String get assistantProviderBusy =>
      'Dostawca jest teraz przeciążony. Spróbuj ponownie za chwilę.';

  @override
  String get assistantProviderUnreachable => 'Dostawca jest nieosiągalny.';

  @override
  String get assistantRefused => 'Model odrzucił to zapytanie.';

  @override
  String get assistantTooManySteps =>
      'Pytanie było zbyt obszerne. Zawęź je, np. do okresu lub działki.';

  @override
  String get assistantProviderError => 'U dostawcy wystąpił błąd.';

  @override
  String get workGroupPruning => 'Cięcie i drewno';

  @override
  String get workGroupCanopy => 'Prace na zielono';

  @override
  String get workGroupVintage => 'Plon i zbiór';

  @override
  String get workGroupSoil => 'Uprawa gleby';

  @override
  String get workGroupSowing => 'Siew i pielęgnacja';

  @override
  String get workGroupProtection => 'Ochrona roślin';

  @override
  String get workGroupFertilising => 'Nawożenie';

  @override
  String get workGroupEstablishment => 'Zakładanie';

  @override
  String get workGroupHarvest => 'Zbiór';

  @override
  String get workGroupGeneral => 'Ogólne';

  @override
  String get workGroupOwn => 'Własne';

  @override
  String get workTypeGroup => 'Grupa';

  @override
  String get workTypeBranch => 'Dział';

  @override
  String get connectorTitle => 'Połączenia AI';

  @override
  String get connectorIntro =>
      'Mając własną subskrypcję Claude lub ChatGPT, możesz tam zadawać pytania o kartotekę. Aplikacja odpowiada z Twoimi uprawnieniami; osoby pojawiają się tylko jako skróty i nic nie jest zapisywane.';

  @override
  String get connectorAddress => 'Adres konektora';

  @override
  String get connectorCopy => 'Kopiuj';

  @override
  String get connectorCopied => 'Adres skopiowany';

  @override
  String get connectorStepsClaude =>
      'Claude: Ustawienia → Connectors → dodaj własny konektor, wklej adres, potem „Połącz”.';

  @override
  String get connectorStepsChatgpt =>
      'ChatGPT: Ustawienia → Aplikacje i konektory → utwórz własny konektor (zależnie od planu w trybie dewelopera), wklej adres.';

  @override
  String get connectorEnterCode => 'Wpisz kod';

  @override
  String get connectorCodeHint =>
      'Kod jest widoczny na stronie logowania, którą Claude lub ChatGPT otwiera podczas łączenia.';

  @override
  String get connectorCheck => 'Dalej';

  @override
  String connectorConfirmTitle(String name) {
    return 'Połączyć $name?';
  }

  @override
  String connectorConfirmText(String name, String host) {
    return '$name otrzyma dostęp do odczytu kartoteki z Twoimi uprawnieniami. Odpowiedź trafi do $host. Zezwól tylko, jeśli właśnie sam(a) rozpocząłeś(-ęłaś) to połączenie.';
  }

  @override
  String get connectorDeny => 'Odrzuć';

  @override
  String get connectorAllow => 'Zezwól';

  @override
  String get connectorAllowed => 'Połączono. Strona logowania przejdzie dalej sama.';

  @override
  String get connectorDenied => 'Odrzucono.';

  @override
  String connectorRevokeTitle(String name) {
    return 'Rozłączyć $name?';
  }

  @override
  String get connectorRevokeText =>
      'To połączenie straci dostęp. Aby połączyć ponownie, zaloguj się jeszcze raz w Claude lub ChatGPT.';

  @override
  String get connectorRevoke => 'Rozłącz';

  @override
  String connectorSince(String since, String last) {
    return 'połączono $since · ostatnio użyto $last';
  }

  @override
  String get connectorMine => 'Moje połączenia';

  @override
  String get connectorNone => 'Brak połączeń.';

  @override
  String get connectorEveryone => 'Wszystkie połączenia w gospodarstwie';

  @override
  String get connectorPeople => 'Skróty osób';

  @override
  String get connectorPeopleHint =>
      'Claude i ChatGPT nie widzą nazwisk. Tak odczytasz ich odpowiedzi:';

  @override
  String get connectorInactive => 'już nieaktywny';

  @override
  String get connectorCodeUnknown => 'Ten kod nie istnieje lub wygasł.';

  @override
  String get connectorTooManyAttempts => 'Zbyt wiele prób. Poczekaj minutę.';

  @override
  String get connectorOff => 'Połączenie AI jest wyłączone.';

  @override
  String get connectorDraftBroken =>
      'Ten link jest niekompletny. Poproś Claude lub ChatGPT o nową propozycję.';

  @override
  String get connectorDraftHome => 'Do przeglądu';

  @override
  String get connectorSettingsTitle => 'Konektor dla Claude i ChatGPT';

  @override
  String get connectorSettingsIntro =>
      'Każdy korzysta z własnej subskrypcji Claude lub ChatGPT, bez klucza API. Kto może pytać, ustawiasz powyżej.';

  @override
  String get connectorNoHttps =>
      'Serwer nie jest dostępny przez HTTPS; konektor wymaga publicznego adresu HTTPS.';

  @override
  String get connectorSwitch => 'Zezwól na konektor';

  @override
  String get connectorSwitchHint =>
      'Wyłączenie natychmiast blokuje wszystkie połączenia; pozostają na liście.';

  @override
  String get connectorNoticeTitle => 'Informacja o konektorze';

  @override
  String get connectorNoticeTransfer =>
      'Kto się łączy, korzysta z własnej subskrypcji Anthropic (Claude) lub OpenAI (ChatGPT). To, co aplikacja zwraca na pytanie, trafia do tego dostawcy, zwykle w USA.';

  @override
  String get connectorNoticeWhat =>
      'Pobierane jest tylko to, czego wymaga pytanie: działki, prace, zadania, magazyn, zgłoszenia, z uprawnieniami osoby, która się połączyła. Nigdy koszty, dzierżawy ani dane logowania.';

  @override
  String get connectorNoticeNames =>
      'Nazwiska nigdy nie wychodzą: osoby nazywają się tam „Person 3”. Kto jest kim, widać w aplikacji w Połączeniach AI.';

  @override
  String get connectorNoticeTraining =>
      'Uwaga: przy prywatnych planach dostawcy mogą używać rozmów do trenowania modeli, jeśli nie wyłączysz tego w ich ustawieniach. Przy kluczu API powyżej tak nie jest.';

  @override
  String get connectorNoticeContract =>
      'Prywatny plan zwykle nie obejmuje umowy powierzenia przetwarzania danych między gospodarstwem a dostawcą. Zezwól na konektor tylko, jeśli jest to dla gospodarstwa w porządku.';

  @override
  String get connectorNoticeSaving =>
      'Nic nie jest zapisywane: propozycje przychodzą jako link otwierający zwykły formularz. Każde połączenie można w aplikacji w każdej chwili zakończyć.';

  @override
  String get moduleDescription => 'Opis działki';

  @override
  String get moduleDescriptionHint =>
      'Podkładka, rzędy i szacowane długości rzędów; co rok system prowadzenia i pielęgnacja gleby, na polach uprawa, międzyplon i uprawa gleby';

  @override
  String descWineYear(int year) {
    return 'Rok winiarski $year';
  }

  @override
  String descCropYear(int year) {
    return 'Rok zbiorów $year';
  }

  @override
  String get descTraining => 'System prowadzenia';

  @override
  String get descCanes => 'Łozy';

  @override
  String get descSoil => 'Pielęgnacja gleby';

  @override
  String get descTillage => 'Uprawa gleby';

  @override
  String get descCatchCrop => 'Międzyplon przed uprawą';

  @override
  String get descNotEntered => 'Jeszcze nie wpisano';

  @override
  String get descEnter => 'Wpisz';

  @override
  String get descChange => 'Zmień';

  @override
  String get descEarlier => 'Wcześniejsze lata';

  @override
  String get descOwn => 'Własny wpis …';

  @override
  String get descOwnLabel => 'Własny wpis';

  @override
  String get descNone => 'brak danych';

  @override
  String get trainingFlatBow => 'Łuk płaski';

  @override
  String get trainingHalfBow => 'Półłuk';

  @override
  String trainingFlatBowCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count łuków płaskich',
      few: '$count łuki płaskie',
      one: '1 łuk płaski',
    );
    return '$_temp0';
  }

  @override
  String trainingHalfBowCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count półłuków',
      few: '$count półłuki',
      one: '1 półłuk',
    );
    return '$_temp0';
  }

  @override
  String get trainingCordon => 'Kordon';

  @override
  String get trainingMinimal => 'Cięcie minimalne';

  @override
  String get trainingReverse => 'Prowadzenie odwrócone';

  @override
  String get soilAllGreen => 'Wszystkie międzyrzędzia zadarnione';

  @override
  String get soilAlternateGreen => 'Co drugie międzyrzędzie zadarnione';

  @override
  String get soilAllOpen => 'Wszystkie międzyrzędzia otwarte';

  @override
  String get tillagePlough => 'Pług';

  @override
  String get tillageMulch => 'Siew w mulcz';

  @override
  String get tillageDirect => 'Siew bezpośredni';

  @override
  String get shapeTitle => 'Szacunek z mapy';

  @override
  String shapeHint(String metres) {
    return 'Wartości szacunkowe z obrysu, kierunku i liczby rzędów; na każdym końcu rzędu odjęto $metres m uwrocia.';
  }

  @override
  String get shapeWidth => 'Szerokość działki';

  @override
  String get shapeLength => 'Długość działki';

  @override
  String get shapeRowLength => 'Długość rzędu';

  @override
  String shapeRowRange(String min, String max, String mean) {
    return 'od $min do $max m, średnio $mean m';
  }

  @override
  String get shapeRowMetres => 'Metry rzędów';

  @override
  String get shapeVines => 'Krzewy';

  @override
  String get shapeDirection => 'Kierunek rzędów';

  @override
  String get shapeFromEntered => 'wpisany';

  @override
  String get shapeFromTracks => 'z przejazdów GPS';

  @override
  String get shapeFromOutline => 'z obrysu';

  @override
  String get shapeRowCount => 'Rzędy';

  @override
  String get shapeFromSpacing => 'z rozstawy rzędów';

  @override
  String get shapeNoRows => 'Wpisz liczbę rzędów, a aplikacja oszacuje długości rzędów i zwężenie.';

  @override
  String get shapeTaper => 'Zwęża się';

  @override
  String shapeTaperValue(String side, int rows, String metres) {
    return 'w kierunku $side: $rows krótszych rzędów, najkrótszy $metres m';
  }

  @override
  String get shapeNoTaper => 'nie';

  @override
  String get shapeUnavailable => 'Szacunek wymaga połączenia z serwerem.';

  @override
  String get compassN => 'północ';

  @override
  String get compassNE => 'północny wschód';

  @override
  String get compassE => 'wschód';

  @override
  String get compassSE => 'południowy wschód';

  @override
  String get compassS => 'południe';

  @override
  String get compassSW => 'południowy zachód';

  @override
  String get compassW => 'zachód';

  @override
  String get compassNW => 'północny zachód';

  @override
  String surveyTitle(int year) {
    return 'Opis działek $year';
  }

  @override
  String get surveyMenu => 'Przegląd roczny';

  @override
  String surveyIntro(int year) {
    return 'System prowadzenia i pielęgnacja gleby dotyczą roku winiarskiego $year. Proponowany jest ostatni wpis.';
  }

  @override
  String surveyOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count działek otwartych',
      few: '$count działki otwarte',
      one: '1 działka otwarta',
      zero: 'Wszystkie działki wpisane',
    );
    return '$_temp0';
  }

  @override
  String get surveyCopyAll => 'Wszystkie otwarte jak w zeszłym roku';

  @override
  String surveyCopied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Przejęto $count działek',
      few: 'Przejęto $count działki',
      one: 'Przejęto 1 działkę',
      zero: 'Nic do przejęcia',
    );
    return '$_temp0';
  }

  @override
  String surveySelected(int count) {
    return 'Wybrano: $count';
  }

  @override
  String get surveySetTraining => 'Ustaw system prowadzenia';

  @override
  String get surveySetSoil => 'Ustaw pielęgnację gleby';

  @override
  String surveyLastYear(int year, String value) {
    return 'ostatnio $year: $value';
  }

  @override
  String get surveyNoPrevious => 'nigdy nie wpisano';

  @override
  String get surveyCropMissing => 'Brak uprawy';

  @override
  String surveyCardTitle(int year) {
    return 'Rok $year: opisz działki';
  }

  @override
  String surveyCardBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Wpisz system prowadzenia i pielęgnację gleby dla $count działek',
      one: 'Wpisz system prowadzenia i pielęgnację gleby dla 1 działki',
    );
    return '$_temp0';
  }

  @override
  String surveyCardBodyArable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Wpisz uprawę i międzyplon dla $count działek',
      one: 'Wpisz uprawę i międzyplon dla 1 działki',
    );
    return '$_temp0';
  }

  @override
  String surveyCardBodyBoth(int vineyards, int fields) {
    return 'Otwarte: winnice $vineyards, pola $fields';
  }

  @override
  String surveyIntroArable(int year) {
    return 'Uprawa, międzyplon i uprawa gleby dla zbioru $year. Chodzi o międzyplon przed tą uprawą, czyli poprzedniej zimy. Działka jest gotowa, gdy wpisano uprawę i międzyplon; „Bez międzyplonu” też jest odpowiedzią.';
  }

  @override
  String get surveyCopyTillage => 'Uprawa gleby jak w zeszłym roku';

  @override
  String get surveySetCrop => 'Ustaw uprawę';

  @override
  String get surveySetCatchCrop => 'Ustaw międzyplon';

  @override
  String get surveySetTillage => 'Ustaw uprawę gleby';

  @override
  String get surveyCatchCropMissing => 'Brak informacji o międzyplonie';

  @override
  String surveyPreviousCrop(int year, String crop) {
    return 'Przedplon $year: $crop';
  }

  @override
  String get surveyAsLastYear => 'Jak w zeszłym roku';

  @override
  String get surveyClear => 'Wyczyść wybór';

  @override
  String get surveyShortcutOpen => 'Otwarte';

  @override
  String surveyShortcut(String name, int chosen, int total) {
    return '$name · $chosen/$total';
  }

  @override
  String surveyShortcutWithOpen(String name, int chosen, int total, int open) {
    return '$name · $chosen/$total · otwarte: $open';
  }

  @override
  String surveyShortcutHint(int chosen, int total, int open) {
    return 'Wybrano $chosen z $total działek, jeszcze otwarte: $open';
  }

  @override
  String get surveyMarkOpen => 'otwarte';

  @override
  String get surveyMarkDone => 'wpisane';

  @override
  String get surveyMarkChosen => 'wybrane';

  @override
  String surveyNoOutline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Na mapie brakuje $count działek. Pokaż na liście',
      few: 'Na mapie brakuje $count działek. Pokaż na liście',
      one: 'Na mapie brakuje 1 działki. Pokaż na liście',
    );
    return '$_temp0';
  }

  @override
  String get surveyNoOutlineFilter => 'Tylko działki bez obrysu';

  @override
  String get surveyOverwriteTitle => 'Coś jest już wpisane';

  @override
  String surveyOverwriteBody(int count, int total, String value) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Na $count z $total działek wpisano już coś innego. „Nadpisz” zastąpi to przez „$value”.',
      one: 'Na 1 z $total działek wpisano już coś innego. „Nadpisz” zastąpi to przez „$value”.',
    );
    return '$_temp0';
  }

  @override
  String get surveyOverwrite => 'Nadpisz';

  @override
  String surveyOnlyEmpty(int count) {
    return 'Wypełnij tylko puste ($count)';
  }

  @override
  String get surveyNothingToChange => 'To jest już wszędzie wpisane.';

  @override
  String get surveyCropsNeedUpdate =>
      'Uprawę można tu wpisać dopiero po aktualizacji serwera; do tego czasu w samej działce.';

  @override
  String get catchCropNone => 'Bez międzyplonu';

  @override
  String get catchCropFrozen => 'wymarznięty niebobowaty';

  @override
  String get catchCropAutumn => 'niebobowaty przyorany jesienią';

  @override
  String get catchCropSpring => 'niebobowaty przyorany wiosną';

  @override
  String get catchCropLegumeFrozen => 'wymarznięty bobowaty';

  @override
  String get catchCropLegumeAutumn => 'bobowaty przyorany jesienią';

  @override
  String get catchCropHalfLegumeSpring => '50% bobowatych przyorany wiosną';

  @override
  String get catchCropLegumeSpring => 'bobowaty przyorany wiosną';

  @override
  String get catchCropFodder => 'niebobowaty na paszę';

  @override
  String get catchCropLegumeFodder => 'bobowaty na paszę';

  @override
  String get trainingBow => 'Łuk (płaski i półłuk)';

  @override
  String benchmarkOnlyTraining(String training) {
    return 'tylko $training';
  }

  @override
  String benchmarkOthersShort(String median, int farms) {
    return 'inni mediana $median ($farms gosp.)';
  }

  @override
  String get benchmarkTrainingHint =>
      'Wiersze „tylko …” liczą działki z tym systemem prowadzenia w danym roczniku (opis działki).';

  @override
  String get cadastreTitle => 'Działki ewidencyjne';

  @override
  String get cadastreHint => 'Wczytaj obręby lub wczytaj je ponownie po podziale działek';

  @override
  String get cadastreIntro =>
      'Działki z granicami pochodzą z urzędu geodezyjnego Nadrenii-Palatynatu. Obręby z wniosku o dopłaty są wczytywane automatycznie. Tutaj wczytasz kolejne lub pobierzesz aktualny stan po podziale działek.';

  @override
  String get cadastreSearch => 'Szukaj obrębu';

  @override
  String get cadastreSearchHint => 'Wpisz nazwę i wybierz ją z listy';

  @override
  String get cadastreLoad => 'Wczytaj';

  @override
  String get cadastreReload => 'Wczytaj ponownie';

  @override
  String get cadastreNone => 'Nie wczytano jeszcze żadnego obrębu.';

  @override
  String cadastreStored(int count, String date) {
    return '$count działek · stan na $date';
  }

  @override
  String cadastreResult(String name, int parcels, int removed) {
    return '$name: wczytano $parcels działek, $removed już nie istnieje';
  }

  @override
  String get cadastreNotFound => 'Urząd geodezyjny nie zna tego obrębu.';

  @override
  String get cadastreUnreachable =>
      'Urząd geodezyjny jest teraz niedostępny. Spróbuj ponownie później.';

  @override
  String get serverStorageBox => 'Hetzner Storage Box';

  @override
  String get serverOtherTarget => 'Inny cel';

  @override
  String get serverBoxUser => 'Nazwa użytkownika Storage Box';

  @override
  String get serverBoxUserHint => 'np. u12345, widoczna przy Storage Box w koncie Hetzner';

  @override
  String get serverBoxPassword => 'Hasło Storage Box';

  @override
  String get serverBoxHint =>
      'Najpierw włącz w koncie Hetzner przy Storage Box „SSH support” i „External reachability”. Serwer potrzebuje hasła tylko raz, aby zapisać tam swój klucz. Hasło nie jest przechowywane.';

  @override
  String get serverBoxConnect => 'Połącz i wykonaj kopię próbną';

  @override
  String get serverBoxMissing => 'Wpisz użytkownika i hasło Storage Box.';

  @override
  String get serverUnavailable =>
      'Działa dopiero, gdy na serwerze uruchomiony jest pomocnik (patrz wyżej).';

  @override
  String get serverRefresh => 'Odśwież';

  @override
  String get farmSwitchTitle => 'Gospodarstwo';

  @override
  String get farmAdd => 'Dodaj kolejne gospodarstwo';

  @override
  String get farmAddHint =>
      'Zeskanuj kod logowania drugiego gospodarstwa. Dotychczasowe gospodarstwo pozostanie zalogowane na tym urządzeniu.';

  @override
  String farmPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count wpisów niewysłanych',
      few: '$count wpisy niewysłane',
      one: '1 wpis niewysłany',
    );
    return '$_temp0';
  }

  @override
  String get farmSwitching => 'Zmiana gospodarstwa …';

  @override
  String get farmSwitchBlocked => 'Najpierw zakończ trwającą pracę, potem zmień gospodarstwo.';

  @override
  String farmAlreadyAdded(String farm) {
    return '$farm jest już zalogowane na tym urządzeniu. Zmień w Więcej → Gospodarstwo.';
  }

  @override
  String farmRemovedRevoked(String farm) {
    return '$farm wylogowało to urządzenie. Dane tego gospodarstwa zostały usunięte z urządzenia.';
  }

  @override
  String farmRemovedLoggedOut(String farm) {
    return 'Wylogowano z $farm.';
  }

  @override
  String logoutFarmBody(String farm) {
    return 'Dane $farm na tym urządzeniu zostaną usunięte. Pozostałe gospodarstwa pozostaną zalogowane.';
  }

  @override
  String get entryNotFound =>
      'Nie znaleziono. Wpis mógł zostać usunięty lub link jest nieaktualny.';

  @override
  String get entryNotFoundBack => 'Wróć';

  @override
  String get errorInvalidInput =>
      'Serwer nie przyjął danych. Sprawdź, czy któreś pole nie jest za długie lub czy liczba jest poprawna.';

  @override
  String get errorModuleOff => 'Ta funkcja jest wyłączona (Ustawienia → Moduły).';

  @override
  String get errorDemoLocked => 'W publicznej wersji demo ta funkcja jest zablokowana.';

  @override
  String get errorDemoFull => 'Demo nie przyjmuje dziś więcej wpisów. Spróbuj ponownie jutro.';

  @override
  String get demoNotice =>
      'Publiczne demo: nie wpisuj prawdziwych danych. Widzą je wszyscy odwiedzający, a w nocy wszystko jest resetowane.';

  @override
  String get discardTitle => 'Odrzucić wprowadzone dane?';

  @override
  String get discardBody => 'Wprowadzone dane nie zostały jeszcze zapisane.';

  @override
  String get discardKeep => 'Edytuj dalej';

  @override
  String get discardConfirm => 'Odrzuć';

  @override
  String get plotYearInvalid => 'Podaj rok od 1900 do 2100.';

  @override
  String get plotRowCountInvalid => 'Podaj liczbę całkowitą od 1.';

  @override
  String get plotSpacingInvalid => 'Podaj liczbę w metrach, np. 2,0.';

  @override
  String get plotAzimuthInvalid => 'Podaj stopnie od 0 do poniżej 360.';

  @override
  String get plotParcelsMissing => 'Wybierz co najmniej jedną działkę.';

  @override
  String get sprayValueTooLarge => 'Ta wartość jest bardzo duża. Sprawdź ją.';

  @override
  String get liveNoTaskHint => 'Bez zadania. Kierownictwo może później dodać do niej zadanie.';

  @override
  String get liveWhichTask => 'Nad czym pracujesz?';

  @override
  String get workWithoutTask => 'Bez zadania';

  @override
  String get liveNeedsRecordHint =>
      'Do tej pracy należy dokumentacja. Wybierz zadanie lub utwórz je po zakończeniu pracy.';

  @override
  String get workAddTask => 'Utwórz do tego zadanie';

  @override
  String get workBookedToTask => 'Zadanie utworzone, praca do niego przypisana.';

  @override
  String get productAddNew => 'Dodaj nowy';

  @override
  String get productAddOffline =>
      'Nowe środki można dodać tylko przy połączeniu z serwerem. Wpisane dane zostają zachowane.';

  @override
  String get productDensity => 'Gęstość (kg na litr)';

  @override
  String get productDensityHint =>
      'Podana w karcie produktu, np. 1,28 dla RSM. Służy do przeliczania kg na litry.';

  @override
  String get productDensityMissing =>
      'Brak gęstości: nie można przeliczyć kg na litry, zużycie nie jest odejmowane z magazynu.';

  @override
  String get productDensityEnter => 'Podaj gęstość';

  @override
  String get productDensityShort => 'Brak gęstości';

  @override
  String get productPiecesNoStock =>
      'Prowadzony w sztukach: nie można przeliczyć kg, zużycie nie jest odejmowane z magazynu.';

  @override
  String get needTitle => 'Zapotrzebowanie na materiał';

  @override
  String get needOpenPlots => 'Dla wszystkich działek, które nie mają jeszcze zapisu.';

  @override
  String get needNeeded => 'Potrzeba';

  @override
  String get needStock => 'W magazynie';

  @override
  String get needOthers => 'Dla innych otwartych zadań';

  @override
  String get needToBuy => 'Do dokupienia';

  @override
  String get needEnough => 'Nic, zapas wystarczy';

  @override
  String get needOthersIncomplete =>
      'Brakuje tu zapotrzebowania innych nawożeń, bo brakuje gęstości.';

  @override
  String get fertStockUnit => 'Jednostka w magazynie';

  @override
  String get stockFromFertRecord => 'z zapisu nawożenia';

  @override
  String get priceTitle => 'Stałe ceny';

  @override
  String get priceHint =>
      'Obowiązuje, dopóki nie zaksięgowano zakupu z ceną. Cena zakupu ma zawsze pierwszeństwo.';

  @override
  String get priceNone => 'Brak stałej ceny';

  @override
  String get priceMissing => 'Brak ceny';

  @override
  String get priceMissingHint =>
      'Bez ceny ten środek nie jest ujęty w kosztach. Wpisz stałą cenę albo zaksięguj zakup z ceną.';

  @override
  String get priceAdd => 'Dodaj cenę';

  @override
  String get priceEdit => 'Zmień cenę';

  @override
  String get priceExists => 'Na ten dzień jest już cena.';

  @override
  String needPackages(String quantity, int count, String size) {
    return '$quantity ($count × $size)';
  }

  @override
  String priceLabel(String unit) {
    return 'Cena (€ za $unit)';
  }

  @override
  String reportProductsWithoutDensity(int count) {
    return 'Nawozy bez gęstości: $count, brak ilości i kosztów – koszty niepełne';
  }

  @override
  String get treatBranch => 'Do czego?';

  @override
  String treatHarvest(int year) {
    return 'Zbiór $year';
  }

  @override
  String get treatMoreCrops => 'Inna uprawa …';

  @override
  String treatNoneGrown(int year) {
    return 'Dla zbioru $year na żadnym polu nie wpisano uprawy.';
  }

  @override
  String treatNoCrop(int year, String plots) {
    return 'Bez uprawy dla zbioru $year, dlatego niedostępne do wyboru: $plots';
  }

  @override
  String get treatEnterCrops => 'Wpisz uprawy';

  @override
  String treatPlotMismatch(String plots) {
    return 'Nie pasuje do wyboru powyżej: $plots';
  }

  @override
  String treatProductMismatch(String products) {
    return 'Bez dopuszczenia dla wybranej uprawy: $products';
  }

  @override
  String get treatRemove => 'Usuń';

  @override
  String treatCropChanged(String plot, String planned, String crop) {
    return '$plot: Planowano: $planned, teraz obowiązuje $crop. Proszę sprawdzić.';
  }

  @override
  String pickFitting(String crops) {
    return 'Tylko dopuszczone dla: $crops';
  }

  @override
  String get pickSome => 'nie dla każdej wybranej uprawy';

  @override
  String get pickNone => 'bez dopuszczenia dla wybranej uprawy';

  @override
  String get pickUnknown => 'dopuszczenie dla uprawy niesprawdzone';

  @override
  String get bbchPlanned => 'Oczekiwane BBCH (opcjonalnie)';

  @override
  String get bbchPick => 'Wybierz fazę BBCH';

  @override
  String get bbchScaleVine => 'Winorośl';

  @override
  String get bbchScaleBeet => 'Burak';

  @override
  String get bbchScaleRape => 'Rzepak';

  @override
  String get bbchScalePotato => 'Ziemniak';

  @override
  String get bbchScaleGeneral => 'Skala ogólna';

  @override
  String bbchScaleLabel(String scale) {
    return 'Skala: $scale';
  }

  @override
  String bbchNotListed(String code, String scale) {
    return '$code nie jest opisane w skali „$scale”.';
  }

  @override
  String bbchSeveral(String crop) {
    return 'Skala według uprawy o największej powierzchni ($crop). Faza dotyczy wszystkich działek; różne fazy proszę zapisać osobno.';
  }

  @override
  String get bbchSource => 'Według monografii BBCH (JKI 2018), w skrócie; opisy po niemiecku';

  @override
  String rulesCrop(String crop) {
    return 'Dopuszczenie dla: $crop';
  }

  @override
  String get rulesPick => 'Zastosowanie przeciw';

  @override
  String get rulesPickNone => 'nie wybrano';

  @override
  String get rulesDiffer => 'Zależy od agrofaga, proszę wybrać:';

  @override
  String rulesMoreUses(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'i jeszcze $count zastosowań',
      few: 'i jeszcze $count zastosowania',
      one: 'i jeszcze 1 zastosowanie',
    );
    return '$_temp0';
  }

  @override
  String get rulesConditions => 'Warunki stosowania';

  @override
  String get rulesConditionsMore => 'W zależności od zastosowania dochodzą kolejne.';

  @override
  String rulesOther(int count) {
    return 'Inne wymagania ($count)';
  }

  @override
  String get rulesDetails => 'Wszystkie dane';

  @override
  String rulesNoUse(String crop) {
    return 'Brak dopuszczonego zastosowania dla: $crop.';
  }

  @override
  String rulesUnchecked(String what) {
    return 'Niesprawdzone: $what';
  }

  @override
  String get rulesFooter =>
      'Decyduje etykieta środka. Nigdy nie są sprawdzane: odległości, zasady dotyczące płodozmianu i substancji czynnych, inne wymagania oraz zabiegi niezapisane w tej aplikacji.';

  @override
  String get uncheckedUses => 'dopuszczenie (brak danych BVL o zastosowaniach)';

  @override
  String get uncheckedCrop => 'działki bez uprawy';

  @override
  String get uncheckedDose => 'dawka (brak porównywalnych danych)';

  @override
  String get uncheckedStage => 'faza BBCH (nie wpisano)';

  @override
  String get uncheckedCount => 'liczba zabiegów (brak maksimum w danych)';

  @override
  String get uncheckedHistory => 'liczba i odstęp zabiegów (zapisy tu niedostępne)';

  @override
  String get uncheckedInterval => 'odstęp między zabiegami';

  @override
  String get uncheckedPerInfestation => 'maksimum na jedno porażenie';

  @override
  String get uncheckedPerYear => 'maksymalna ilość na uprawę lub rok';

  @override
  String get uncheckedDate => 'wymaganie z datą';

  @override
  String get aspectDose => 'dawka';

  @override
  String get aspectStage => 'BBCH';

  @override
  String get aspectCount => 'liczba zabiegów';

  @override
  String get aspectInterval => 'odstęp';

  @override
  String get aspectCalendar => 'okres';

  @override
  String warnCount(String product, int count, int max, String plots) {
    return '$product: Z tym zabiegiem łącznie $count, dopuszczone najwyżej $max ($plots). Liczone są tylko zapisy w tej aplikacji.';
  }

  @override
  String warnInterval(String product, String interval, String plots) {
    return '$product: Nie zachowano minimalnego odstępu $interval od innego zapisanego zabiegu ($plots).';
  }

  @override
  String warnClosed(String product, String code, String text) {
    return '$product: Ten dzień przypada w okresie zakazu. $code: $text';
  }

  @override
  String warnConditional(String product, String code, String text) {
    return '$product: Proszę sprawdzić, czy to dotyczy tej powierzchni. $code: $text';
  }

  @override
  String warnDepends(String product, String aspects) {
    return '$product: Nie dla każdego agrofaga tak dopuszczone ($aspects). Proszę wybrać zastosowanie przy środku.';
  }

  @override
  String useCount(int count) {
    return 'maks. $count na uprawę lub rok';
  }

  @override
  String usePerInfestation(int count) {
    return 'maks. $count na porażenie';
  }

  @override
  String useMaxAmount(String amount) {
    return 'maks. $amount na uprawę lub rok';
  }

  @override
  String get useAnyStage => 'BBCH bez danych';

  @override
  String get sourceBbch => 'Fazy BBCH';

  @override
  String get fertSkippedAsk => 'Pasuje kilka wpisów. Proszę wybrać i utworzyć jednostkę:';

  @override
  String get fertSkippedCreate => 'Utwórz';

  @override
  String get fertSkippedCreated => 'Utworzono';

  @override
  String fertNeedsMissing(int count, int year) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Brakuje jeszcze $count jednostek z roku zbioru $year',
      few: 'Brakuje jeszcze $count jednostek z roku zbioru $year',
      one: 'Brakuje jeszcze 1 jednostki z roku zbioru $year',
    );
    return '$_temp0';
  }

  @override
  String get fertNeedsMissingConfirm => 'Przejąć te jednostki? Istniejące pozostaną bez zmian.';

  @override
  String get purposeTitle => 'Przeznaczenie';

  @override
  String get purposeNone => 'Nie podano';

  @override
  String get purposeMissing => 'Nie podano przeznaczenia';

  @override
  String get purposeHint =>
      'Niektóre środki są dopuszczone tylko do jednego przeznaczenia. Bez tej informacji aplikacja nie może tego sprawdzić.';

  @override
  String get purposeGrain => 'Na ziarno';

  @override
  String get purposeMaizeGrain => 'Kukurydza na ziarno';

  @override
  String get purposeMaizeSilage => 'Kukurydza na kiszonkę';

  @override
  String get purposeMaizeFeed => 'Kukurydza pastewna';

  @override
  String get purposeSilage => 'Na kiszonkę';

  @override
  String get purposeCcm => 'Corn-Cob-Mix (CCM)';

  @override
  String get purposeForage => 'Na paszę';

  @override
  String get purposeBiofuel => 'Biopaliwo';

  @override
  String get purposeSeed => 'Produkcja nasion';

  @override
  String get purposeSeedPotato => 'Sadzeniaki';

  @override
  String get purposeWare => 'Ziemniak jadalny';

  @override
  String get purposeProcessing => 'Ziemniak przemysłowy';

  @override
  String get purposeStarch => 'Ziemniak skrobiowy';

  @override
  String get purposeQualityAb => 'Pszenica klasy A/B';

  @override
  String get purposeQualityC => 'Pszenica klasy C';

  @override
  String get purposeQualityE => 'Pszenica klasy E';

  @override
  String get purposeBrewing => 'Na cele browarne';

  @override
  String get purposeWholecrop => 'Kiszonka z całych roślin';

  @override
  String get purposeOil => 'Na nasiona/olej';

  @override
  String get purposeFibre => 'Na włókno';

  @override
  String get purposeWine => 'Winogrona na wino';

  @override
  String usePurpose(String purposes) {
    return 'Przeznaczenie: $purposes';
  }

  @override
  String get uncheckedPurpose => 'przeznaczenie (nie podano przy uprawie działki)';

  @override
  String get uncheckedPurposeUnclear => 'przeznaczenie (dane BVL nie rozstrzygają, czy pasuje)';

  @override
  String get uncheckedPurposeData => 'przeznaczenie (jeszcze nie ma w danych środków)';

  @override
  String warnPurpose(String product, String plots, String limits) {
    return '$product: brak zezwolenia dla przeznaczenia uprawy na $plots. W danych: $limits.';
  }

  @override
  String get settingsTitle => 'Ustawienia';

  @override
  String get settingsSectionAccount => 'Moje konto';

  @override
  String get settingsSectionWork => 'Praca i listy wyboru';

  @override
  String get settingsSectionConnections => 'Połączenia i serwer';

  @override
  String get settingsFarm => 'Dane gospodarstwa';

  @override
  String get settingsFarmHint => 'Nazwa, adres, winnica lub uprawa rolna';

  @override
  String get settingsModulesHint => 'Pokaż lub ukryj obszary używane w gospodarstwie';

  @override
  String get settingsUsersHint => 'Dodawanie pracowników, logowanie i wylogowanie telefonów';

  @override
  String get settingsWorkTypesHint => 'Jakie prace są do wyboru';

  @override
  String get settingsAlertSubtypesHint => 'Co można wybrać przy wpisywaniu zgłoszenia';

  @override
  String get settingsCostRatesHint => 'Koszt godziny pracy osób i maszyn';

  @override
  String get settingsResearchHint => 'Dołącz, zobacz lub zakończ udział';

  @override
  String get settingsGuidance => 'System prowadzenia';

  @override
  String get settingsMapsHint => 'Dla działek bez zasięgu';

  @override
  String get settingsConnectorHint => 'Claude lub ChatGPT z własnym abonamentem';

  @override
  String get settingsSourcesHint => 'Skąd pochodzą mapy i dane urzędowe';

  @override
  String get settingsChecklistHint => 'Pierwsze kroki ponownie w przeglądzie';

  @override
  String get settingsAdvanced => 'Zaawansowane';

  @override
  String get settingsAdvancedHint => 'Wartości techniczne, rzadko potrzebne';

  @override
  String get settingsAdvancedNote =>
      'Zmieniaj tylko, jeśli wiesz, co robisz. Wartości domyślne pasują do większości gospodarstw.';

  @override
  String get settingsGpsHint => 'Kiedy działka jest rozpoznawana, zapis do badań';

  @override
  String get gpsMaxAccuracyHint =>
      'Mniej dokładne punkty się nie liczą. Więcej: więcej punktów, ale mniej dokładnie.';

  @override
  String get gpsBufferHint =>
      'Tak daleko za granicą nadal liczy się do działki, np. przy zawracaniu.';

  @override
  String get gpsEnterPointsHint => 'Tyle punktów z rzędu na działce, aż zostanie rozpoznana.';

  @override
  String get gpsEnterDwellHint =>
      'Tyle czasu na działce, aż zostanie rozpoznana. Przejazd obok się nie liczy.';

  @override
  String get gpsExitAfterHint => 'Tyle czasu poza działką, aż uzna się ją za opuszczoną.';

  @override
  String get gpsIntervalHint => 'Krócej: dokładniejszy ślad, ale większe zużycie baterii.';

  @override
  String get gpsDistanceHint => 'Najpóźniej po tej drodze powstaje nowy punkt. 0 wyłącza.';

  @override
  String gpsDefaultValue(String value) {
    return 'Domyślnie: $value';
  }

  @override
  String get gpsDefaults => 'Wpisz wartości domyślne';

  @override
  String get gpsDefaultsEntered => 'Wpisano wartości domyślne. Zapisz, aby je zastosować.';

  @override
  String get listNoMatch => 'Żaden wpis nie pasuje do tego wyboru.';

  @override
  String get plotsIntro => 'Tutaj znajdą się winnice i pola z mapą.';

  @override
  String get plotsIntroOthers => 'Działki pojawią się tutaj, gdy doda je kierownik gospodarstwa.';

  @override
  String get tasksIntro => 'Tutaj zaplanujesz prace: co, na której działce, do kiedy i kto.';

  @override
  String get tasksIntroOthers => 'Zadania pojawią się tutaj, gdy doda je kierownik gospodarstwa.';

  @override
  String get workIntro => 'Tutaj widać, co zostało zrobione: kto, kiedy i na której działce.';

  @override
  String get applIntro => 'Tutaj znajduje się każdy wykonany oprysk: środki, ilość i działki.';

  @override
  String get productsIntro => 'Tutaj są środki i nawozy używane w gospodarstwie.';

  @override
  String get machinesIntro => 'Tutaj są ciągniki i maszyny z godzinami, usterkami i przeglądami.';

  @override
  String get exportShort => 'Eksportuj';

  @override
  String get selectSearch => 'Szukaj';

  @override
  String selectNoMatch(String query) {
    return 'Nic nie znaleziono dla „$query”.';
  }

  @override
  String get selectMissing => 'Nie ma już na liście';

  @override
  String get materialsTitle => 'Środki i ilości';

  @override
  String get materialsHint =>
      'Może pozostać puste. To, co tu wpiszesz, wszyscy widzą w zadaniu, a w zapisie jest już wpisane.';

  @override
  String get materialsAddFertiliser => 'Dodaj nawóz';

  @override
  String materialsLikeLast(String date) {
    return 'Jak ostatnio ($date)';
  }

  @override
  String materialsSkipped(String products) {
    return 'Nie przejęto, bo już nieaktywne: $products';
  }

  @override
  String get materialsInactive => 'Ten środek nie jest już aktywny.';

  @override
  String materialsNoCrop(String plots) {
    return 'Nie wpisano uprawy, dlatego nie sprawdzono: $plots';
  }

  @override
  String get materialsDropTitle => 'Usunąć środki?';

  @override
  String materialsDropBody(String products) {
    return 'Wpisane środki i ilości nie pasują do nowego rodzaju pracy: $products';
  }

  @override
  String get materialsDrop => 'Usuń i zmień';

  @override
  String get materialsErrorProduct =>
      'Jeden ze środków już nie istnieje lub nie jest aktywny. Wybierz inny.';

  @override
  String get materialsErrorFertiliser => 'Do nawożenia należą tylko nawozy. Usuń inny środek.';

  @override
  String get materialsErrorWorkType =>
      'Do tego rodzaju pracy nie należą środki. Sprawdź rodzaj pracy.';

  @override
  String get taskVersionConflict => 'Ktoś w międzyczasie zmienił zadanie. Załaduj ponownie.';

  @override
  String get taskDraft => 'Szkic';

  @override
  String get taskDraftHint =>
      'Szkic widzi tylko kierownictwo gospodarstwa. Inni zobaczą go dopiero po zatwierdzeniu.';

  @override
  String get taskDrafts => 'Szkice';

  @override
  String taskDraftsAll(int count) {
    return 'Wszystkie szkice ($count)';
  }

  @override
  String get taskReleased => 'Zadanie zatwierdzone';

  @override
  String get taskMoreShareStage => 'traktowana część, BBCH';

  @override
  String get taskMoreShare => 'traktowana część';

  @override
  String bbchExpected(String stage) {
    return 'Oczekiwano BBCH $stage.';
  }

  @override
  String get reportSeasonLabel => 'Sezon';

  @override
  String get taskFinish => 'Wykonane';

  @override
  String get finishPlotsPick => 'Wybierz gotowe działki';

  @override
  String finishPlotsNone(int count) {
    return 'Które z otwartych działek ($count) są gotowe?';
  }

  @override
  String finishPlotsAll(int count) {
    return 'Wszystkie otwarte działki ($count)';
  }

  @override
  String workTaskPlotsPick(int count) {
    return 'Wybierz z otwartych działek zadania ($count)';
  }

  @override
  String get finishTimesPerPlot => 'Wpisz czas dla każdej działki';

  @override
  String get finishWithoutRecord => 'Zapisz bez dokumentacji';

  @override
  String get finishNextSpray =>
      'Następnie dokumentacja: BBCH, początek i to, czego jeszcze brakuje.';

  @override
  String get finishNextFertiliser => 'Następnie dokumentacja: nawóz i ilość.';

  @override
  String get workTabOpen => 'Otwarte';

  @override
  String get workTabDone => 'Wykonane';

  @override
  String workTaskOf(String title) {
    return 'Zadanie: $title';
  }

  @override
  String get harvestTitle => 'Zbiory';

  @override
  String get harvestModuleHint => 'Zapisywanie ładunków z wagą i plon każdego pola';

  @override
  String get harvestAdd => 'Zapisz ładunek';

  @override
  String get harvestEdit => 'Zmień ładunek';

  @override
  String get harvestEditHint => 'Stary ładunek pozostaje jako storno.';

  @override
  String get harvestGone => 'Ten ładunek został już zmieniony lub usunięty.';

  @override
  String get harvestDelete => 'Usuń ładunek';

  @override
  String get harvestDeleteHint => 'Ładunek zostanie stornowany i nie będzie już liczony.';

  @override
  String get harvestLoads => 'Ładunki';

  @override
  String harvestLoadsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ładunku',
      many: '$count ładunków',
      few: '$count ładunki',
      one: '1 ładunek',
    );
    return '$_temp0';
  }

  @override
  String harvestLoadNumber(int number) {
    return 'Ładunek $number';
  }

  @override
  String get harvestEmpty => 'Brak zapisanych ładunków w tym roku zbiorów.';

  @override
  String get harvestFrom => 'Z których pól';

  @override
  String harvestSameAsLast(String plots) {
    return 'Jak przy ostatnim ładunku: $plots';
  }

  @override
  String get harvestWhole => 'Całe';

  @override
  String get harvestPercent => 'Procent';

  @override
  String get harvestRows => 'Rzędy';

  @override
  String get harvestPercentOfPlot => 'Część pola';

  @override
  String get harvestRowsCount => 'Zebrane rzędy';

  @override
  String get harvestRowsTotal => 'Rzędy łącznie';

  @override
  String get harvestPercentInvalid => 'Więcej niż 0, do 100';

  @override
  String get harvestRowsInvalid => 'Więcej niż 0, najwyżej wszystkie rzędy';

  @override
  String get harvestRowsTotalInvalid => 'Wpisz liczbę całkowitą';

  @override
  String harvestPartArea(String area) {
    return 'Zebrano: $area';
  }

  @override
  String get harvestFinished => 'Zbiór zakończony';

  @override
  String get harvestFinishedHint => 'Dopiero wtedy plon z hektara liczy się dla całego pola.';

  @override
  String get harvestWeight => 'Waga';

  @override
  String get harvestNetOnly => 'Tylko netto';

  @override
  String get harvestFullEmpty => 'Pełny i pusty';

  @override
  String get harvestNet => 'Waga netto';

  @override
  String get harvestGross => 'Waga pełna';

  @override
  String get harvestTare => 'Waga pusta';

  @override
  String harvestNetIs(String weight) {
    return 'Netto: $weight';
  }

  @override
  String get harvestWeightInvalid => 'Wpisz wagę w kg';

  @override
  String get harvestTareInvalid => 'Musi być mniejsza niż waga pełna';

  @override
  String get harvestMoreLoads => 'Kolejny ładunek z tych samych pól';

  @override
  String get harvestMoreLoadsHint =>
      'Wszystkie ładunki tutaj pochodzą razem z pól i części podanych wyżej.';

  @override
  String harvestLoadRemove(int number) {
    return 'Usuń ładunek $number';
  }

  @override
  String harvestTotal(String weight) {
    return 'Razem: $weight';
  }

  @override
  String get harvestOechsle => 'Oechsle';

  @override
  String get harvestMoisture => 'Wilgotność';

  @override
  String get harvestProtein => 'Białko';

  @override
  String get harvestSugar => 'Zawartość cukru';

  @override
  String get harvestValueInvalid => 'Sprawdź liczbę';

  @override
  String get harvestSplit => 'Podział na pola';

  @override
  String get harvestSplitArea => 'Według powierzchni';

  @override
  String get harvestSplitManual => 'Wpisz samodzielnie';

  @override
  String get harvestSplitAreaHint =>
      'Szacunek według zebranej powierzchni. Rzeczywisty plon pola może się różnić.';

  @override
  String harvestSplitLeft(String weight) {
    return 'Pozostało do podziału: $weight';
  }

  @override
  String harvestSplitOver(String weight) {
    return 'Rozdzielono za dużo: $weight';
  }

  @override
  String get harvestDay => 'Dzień zbioru';

  @override
  String get harvestWhen => 'Kiedy';

  @override
  String get harvestBuyer => 'Odbiorca';

  @override
  String get harvestTicket => 'Nr dokumentu dostawy';

  @override
  String get harvestMoreContents => 'Odbiorca, notatka';

  @override
  String get harvestSaveNext => 'Zapisz i następny ładunek';

  @override
  String harvestSavedNext(String weight) {
    return 'Zapisano: $weight. Wpisz następny ładunek.';
  }

  @override
  String get harvestYield => 'Plon';

  @override
  String get harvestAmount => 'Ilość';

  @override
  String get harvestArea => 'Zebrana powierzchnia';

  @override
  String get harvestProvisional => 'tymczasowo';

  @override
  String get harvestEstimated => 'szacunek';

  @override
  String get harvestLegend =>
      'Tymczasowo: pole nie jest jeszcze oznaczone jako zebrane. Szacunek: ładunek pochodził z kilku pól i podzielono go według powierzchni.';

  @override
  String get harvestVineyards => 'Winnice';

  @override
  String get harvestFields => 'Pola uprawne';

  @override
  String get harvestNoVariety => 'Bez odmiany';

  @override
  String get harvestNoCrop => 'Bez uprawy';

  @override
  String get harvestAllYears => 'Wszystkie lata';

  @override
  String harvestSeasonHeader(String year) {
    return 'Zbiory $year';
  }

  @override
  String get harvestOpen => 'Wszystko o zbiorach';
}
