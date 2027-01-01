// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Romanian Moldavian Moldovan (`ro`).
class AppLocalizationsRo extends AppLocalizations {
  AppLocalizationsRo([String locale = 'ro']) : super(locale);

  @override
  String get appTitle => 'Open-Schlagkartei';

  @override
  String get loading => 'Se încarcă …';

  @override
  String get save => 'Salvați';

  @override
  String get formMore => 'Mai multe detalii';

  @override
  String get fertFertiliserMoreContents => 'Activ, notă';

  @override
  String get fertNeedMoreContents => 'Data stabilirii, valori proprii, notă';

  @override
  String get applMoreContents => 'Organism dăunător, înălțimea plantelor, notă';

  @override
  String formCheck(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Verificați încă $count de câmpuri, sunt marcate cu roșu.',
      few: 'Verificați încă $count câmpuri, sunt marcate cu roșu.',
      one: 'Verificați încă un câmp, este marcat cu roșu.',
    );
    return '$_temp0';
  }

  @override
  String get formWhenWho => 'Când și cine';

  @override
  String get formWhen => 'Când';

  @override
  String get dayToday => 'Astăzi';

  @override
  String get dayYesterday => 'Ieri';

  @override
  String get dayTomorrow => 'Mâine';

  @override
  String get cancel => 'Anulați';

  @override
  String get close => 'Închideți';

  @override
  String get errorNetwork => 'Nu există conexiune cu serverul.';

  @override
  String errorGeneric(String message) {
    return 'Ceva nu a mers: $message';
  }

  @override
  String get enrollTitle => 'Înregistrați dispozitivul';

  @override
  String get enrollHint => 'Scanați codul de înregistrare pe care vi-l arată conducerea fermei.';

  @override
  String get enrollPasteLink => 'Lipiți linkul';

  @override
  String get enrollLinkLabel => 'Link de înregistrare';

  @override
  String get enrollInvalidCode => 'Acesta nu este un cod de înregistrare valid.';

  @override
  String get enrollFailed =>
      'Codul de înregistrare a expirat sau a fost deja folosit. Cereți unul nou.';

  @override
  String get enrollInProgress => 'Dispozitivul se înregistrează …';

  @override
  String get enrollCameraUnavailable =>
      'Nu există acces la cameră. Puteți și să lipiți linkul de înregistrare.';

  @override
  String get loginTitle => 'Autentificare';

  @override
  String get loginUsername => 'Nume de utilizator';

  @override
  String get loginPassword => 'Parolă';

  @override
  String get loginUsernameMissing => 'Vă rugăm introduceți numele de utilizator.';

  @override
  String get loginPasswordMissing => 'Vă rugăm introduceți parola.';

  @override
  String get passwordShow => 'Afișează parola';

  @override
  String get passwordHide => 'Ascunde parola';

  @override
  String get loginButton => 'Autentificare';

  @override
  String get loginFailed => 'Nume de utilizator sau parolă greșită.';

  @override
  String get deviceRevoked => 'Acest dispozitiv a fost blocat. Toate datele locale au fost șterse.';

  @override
  String get loggedOut => 'Ați fost deconectat.';

  @override
  String get homeTitle => 'Înregistrări de test';

  @override
  String get homeEmpty => 'Încă nu există înregistrări.';

  @override
  String get probeAdd => 'Adăugați o înregistrare de test';

  @override
  String get probeNoteLabel => 'Notă';

  @override
  String get probeStatusPending => 'Încă netrimis';

  @override
  String get probeStatusSynced => 'Sincronizat';

  @override
  String probeStatusRejected(String reason) {
    return 'Respins de server: $reason';
  }

  @override
  String probeCreatedBy(String time, String name) {
    return '$time · $name';
  }

  @override
  String get syncNow => 'Sincronizați acum';

  @override
  String syncPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de înregistrări netrimise',
      few: '$count înregistrări netrimise',
      one: '1 înregistrare netrimisă',
    );
    return '$_temp0';
  }

  @override
  String get syncAllDone => 'Totul este sincronizat';

  @override
  String get syncOffline => 'Offline – se trimite mai târziu';

  @override
  String get syncFailed => 'Sincronizarea a eșuat';

  @override
  String syncLastRun(String time) {
    return 'Ultima sincronizare: $time';
  }

  @override
  String get menuLogout => 'Deconectare';

  @override
  String get logoutConfirmTitle => 'Vă deconectați?';

  @override
  String get logoutConfirmBody => 'Toate datele de pe acest dispozitiv vor fi șterse.';

  @override
  String logoutPendingBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de înregistrări nu au fost încă trimise și se vor pierde.',
      few: '$count înregistrări nu au fost încă trimise și se vor pierde.',
      one: '1 înregistrare nu a fost încă trimisă și se va pierde.',
    );
    return '$_temp0 Vă deconectați totuși?';
  }

  @override
  String get adminUsersTitle => 'Persoane și dispozitive';

  @override
  String get adminAddUser => 'Adăugați o persoană';

  @override
  String get adminDisplayName => 'Nume';

  @override
  String get adminNameRequired => 'Introduceți un nume';

  @override
  String get adminRole => 'Rol';

  @override
  String get adminLanguage => 'Limbă';

  @override
  String get roleAdmin => 'Conducerea fermei';

  @override
  String get roleStaff => 'Angajat permanent';

  @override
  String get roleSeasonal => 'Lucrător sezonier';

  @override
  String get adminInactive => 'inactiv';

  @override
  String get adminCreateCode => 'Generați cod de înregistrare';

  @override
  String get adminCodeHint => 'Scanați cu aplicația Schlagkartei pe dispozitivul persoanei.';

  @override
  String adminCodeValidUntil(String time) {
    return 'Valabil până la ora $time, o singură utilizare';
  }

  @override
  String get adminCodeExpired => 'Cod expirat';

  @override
  String adminDeviceTokenReused(String time) {
    return 'La $time a fost folosită o autentificare veche a acestui dispozitiv. Dacă dispozitivul ar putea fi pierdut sau copiat: blocați-l și autentificați-l din nou.';
  }

  @override
  String get adminDevices => 'Dispozitive';

  @override
  String get adminNoDevices => 'Niciun dispozitiv înregistrat.';

  @override
  String get adminRevoke => 'Blocați';

  @override
  String adminRevokeConfirm(String name) {
    return 'Blocați dispozitivul „$name”? Datele de pe dispozitiv vor fi șterse la următoarea conectare.';
  }

  @override
  String adminRevokedAt(String time) {
    return 'Blocat la $time';
  }

  @override
  String adminLastSeen(String time) {
    return 'Ultima activitate: $time';
  }

  @override
  String get adminNeverSeen => 'Încă inactiv';

  @override
  String get mapStyleMap => 'Hartă';

  @override
  String get mapStyleAerial => 'Imagine aeriană';

  @override
  String get menuProbes => 'Înregistrări de test';

  @override
  String get plotsTitle => 'Parcele';

  @override
  String get plotsEmpty => 'Încă nu există parcele.';

  @override
  String plotsSummary(int count, String area) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de parcele',
      few: '$count parcele',
      one: '1 parcelă',
    );
    return '$_temp0 · $area';
  }

  @override
  String get plotsFilterAll => 'Toate';

  @override
  String get plotsFilter => 'Filtru';

  @override
  String get plotsFilterShow => 'Afișează';

  @override
  String get plotKindVineyard => 'Viticultură';

  @override
  String get plotKindArable => 'Culturi de câmp';

  @override
  String get plotsViewMap => 'Hartă';

  @override
  String get plotsViewList => 'Listă';

  @override
  String get plotsShowParcels => 'Afișați parcelele cadastrale';

  @override
  String get plotsSearch => 'Căutați parcela';

  @override
  String get plotAdd => 'Adăugați parcelă';

  @override
  String get plotNeedsReview => 'Verificați conturul';

  @override
  String get plotNeedsReviewHint =>
      'Doar o parte a parcelei cadastrale aparține acestei parcele. Vă rugăm să trasați conturul pe hartă.';

  @override
  String get plotStatusCleared => 'pârloagă (defrișată)';

  @override
  String get plotFallow => 'Pârloagă';

  @override
  String get plotFallowHint =>
      'Defrișată, dar încă neplantată. Parcela poate fi aleasă în continuare, dar iese din grupurile de soiuri și plantări.';

  @override
  String get plotName => 'Nume';

  @override
  String get plotFieldName => 'Gewann (denumirea câmpului)';

  @override
  String get plotFieldNameOptional => 'Denumirea locului (opțional)';

  @override
  String get plotUnitName => 'Numele unității';

  @override
  String get plotKind => 'Utilizare';

  @override
  String get plotVariety => 'Soi';

  @override
  String get plotVarietyNone => 'niciunul';

  @override
  String get plotVarietySearch => 'Caută soiul';

  @override
  String get plotVarietyOwn => 'În exploatație';

  @override
  String get plotVarietyMore => 'Alte soiuri';

  @override
  String plotVarietyNewWhite(String name) {
    return 'Adaugă „$name” ca soi alb';
  }

  @override
  String plotVarietyNewRed(String name) {
    return 'Adaugă „$name” ca soi roșu';
  }

  @override
  String get plotRootstock => 'Portaltoi';

  @override
  String get plotPlantingYear => 'Anul plantării';

  @override
  String get plotRowCount => 'Rânduri';

  @override
  String get plotRowSpacing => 'Distanța între rânduri (m)';

  @override
  String get plotVineSpacing => 'Distanța între butuci (m)';

  @override
  String get plotRowAzimuth => 'Direcția rândurilor (°)';

  @override
  String plotCropIn(int season) {
    return 'Cultura $season';
  }

  @override
  String get plotCropNone => 'neintrodusă';

  @override
  String get plotNotes => 'Note';

  @override
  String get plotMoreContents => 'Portaltoi, rânduri și distanțe';

  @override
  String get plotStatus => 'Stare';

  @override
  String get plotAreaCalc => 'Suprafață (măsurată)';

  @override
  String get plotAreaOfficial => 'Suprafață (cadastru)';

  @override
  String get plotValidFrom => 'Valabil din';

  @override
  String get plotParcels => 'Parcele cadastrale';

  @override
  String get plotNoParcels => 'Nicio parcelă cadastrală atribuită.';

  @override
  String get plotCrops => 'Culturi pe ani';

  @override
  String get plotAddCrop => 'Introduceți cultura';

  @override
  String get plotCropSeason => 'Anul recoltei';

  @override
  String get plotCropName => 'Cultură';

  @override
  String get cropSearch => 'Căutați cultura sau codul EPPO';

  @override
  String get cropSearchBvl => 'Alte culturi (BVL)';

  @override
  String get cropSearchBvlFailed => 'Momentan nu se pot căuta alte culturi.';

  @override
  String get cropSearchNone => 'Nicio cultură găsită';

  @override
  String get cropGroupCereals => 'Cereale';

  @override
  String get cropGroupMaize => 'Porumb';

  @override
  String get cropGroupRootCrops => 'Culturi prășitoare';

  @override
  String get cropGroupOilseeds => 'Oleaginoase';

  @override
  String get cropGroupLegumes => 'Leguminoase';

  @override
  String get cropGroupForage => 'Furaje și pajiști';

  @override
  String get cropGroupOther => 'Alte culturi';

  @override
  String get plotEdit => 'Editați datele';

  @override
  String get plotEditParcels => 'Editați parcelele cadastrale';

  @override
  String get plotEditOutline => 'Editați conturul';

  @override
  String get plotNewPeriod => 'Perioadă nouă';

  @override
  String get plotNewPeriodHint =>
      'Pentru defrișare, replantare sau o suprafață modificată. Starea anterioară rămâne pentru înregistrările vechi.';

  @override
  String get plotNewPeriodFrom => 'Perioadă nouă de la';

  @override
  String get parcelDistrict => 'Teritoriu cadastral';

  @override
  String get parcelDistrictSearch => 'Căutați teritoriul cadastral';

  @override
  String get parcelNumber => 'Parcelă cadastrală';

  @override
  String get parcelNumbers => 'Numere de parcelă';

  @override
  String get parcelNumbersHint => 'de ex. 447, 448, 1230/2';

  @override
  String get parcelLookup => 'Căutați parcele';

  @override
  String get parcelDistrictMissing => 'Vă rugăm alegeți o localitate din listă.';

  @override
  String get parcelNumbersMissing => 'Vă rugăm introduceți numerele parcelelor cadastrale.';

  @override
  String get parcelShareInvalid => 'Vă rugăm introduceți un număr mai mare decât 0.';

  @override
  String parcelShareOf(String share, String total) {
    return '$share din $total';
  }

  @override
  String parcelNotFound(String numbers) {
    return 'Negăsit în cadastru: $numbers';
  }

  @override
  String get parcelShare => 'Cotă (m²)';

  @override
  String get parcelArea => 'Parcelă (m²)';

  @override
  String get parcelSite => 'Amplasament';

  @override
  String get parcelOwned => 'Proprietate';

  @override
  String get parcelLeased => 'Arendă';

  @override
  String get parcelCooperative => 'ZGM';

  @override
  String get parcelPartial => 'Suprafață parțială';

  @override
  String get parcelRemove => 'Eliminați';

  @override
  String get outlineTitle => 'Editați conturul';

  @override
  String get outlineHelpEdit =>
      'Mutați punctele. Atingerea unui punct intermediar adaugă un punct, apăsarea lungă îl șterge.';

  @override
  String get outlineHelpDraw => 'Atingeți pe rând pe hartă punctele noului contur.';

  @override
  String get outlineDraw => 'Desenați din nou';

  @override
  String get outlineUndo => 'Eliminați ultimul punct';

  @override
  String get outlineReset => 'Resetați la parcelele cadastrale';

  @override
  String get outlineTooFewPoints => 'Un contur are nevoie de cel puțin trei puncte.';

  @override
  String get saved => 'Salvat.';

  @override
  String get add => 'Adăugați';

  @override
  String get versionConflict => 'Cineva a modificat între timp parcela. Vă rugăm reîncărcați.';

  @override
  String get plotGroupVersionConflict => 'Cineva a modificat grupul între timp. Reîncărcați.';

  @override
  String get yes => 'da';

  @override
  String get no => 'nu';

  @override
  String get productsTitle => 'Produse';

  @override
  String get productsEmpty => 'Încă nu există produse în listă.';

  @override
  String get productsSearch => 'Căutați produsul';

  @override
  String get productKind => 'Tip';

  @override
  String get productKindPpp => 'Protecția plantelor';

  @override
  String get productKindFertilizer => 'Îngrășământ';

  @override
  String get productKindOther => 'Altele';

  @override
  String get productUnit => 'Unitate';

  @override
  String get productUnitL => 'l';

  @override
  String get productUnitKg => 'kg';

  @override
  String get productUnitPcs => 'buc.';

  @override
  String get productName => 'Nume';

  @override
  String get productRegistrationNumber => 'Număr de omologare';

  @override
  String get productManufacturer => 'Producător';

  @override
  String get productNotes => 'Note';

  @override
  String get productActiveSubstances => 'Substanțe active';

  @override
  String get productAdd => 'Adăugați produs';

  @override
  String get productAddFromBvl => 'Din baza de date BVL';

  @override
  String get productAddManual => 'Creați produs propriu';

  @override
  String get productEdit => 'Editați';

  @override
  String get productDeactivate => 'Eliminați din listă';

  @override
  String productDeactivateConfirm(String name) {
    return 'Eliminați „$name” din listă? Înregistrările anterioare rămân.';
  }

  @override
  String productAuthorizedUntil(String date) {
    return 'Omologat până la $date';
  }

  @override
  String productUseBy(String date) {
    return 'Omologare încheiată, termen de epuizare a stocurilor până la $date';
  }

  @override
  String get productNotUsable => 'Nu mai poate fi aplicat';

  @override
  String get productUnknown => 'Nu mai este în baza de date BVL';

  @override
  String get productOwn => 'Produs propriu';

  @override
  String get productUses => 'Utilizări pentru culturile fermei';

  @override
  String get productNoUses => 'Pentru culturile fermei nu este omologată nicio utilizare.';

  @override
  String get productRestrictions => 'Restricții pentru produs';

  @override
  String get productExists => 'Produsul este deja în listă.';

  @override
  String get productRegistrationRequired =>
      'Pentru produsele de protecția plantelor numărul de omologare este obligatoriu.';

  @override
  String get productNameRequired => 'Vă rugăm introduceți un nume.';

  @override
  String get productVersionConflict =>
      'Cineva a modificat între timp produsul. Vă rugăm reîncărcați.';

  @override
  String useStage(String from, String to) {
    return 'BBCH $from până la $to';
  }

  @override
  String get useDose => 'Doză';

  @override
  String useWater(String range) {
    return 'Apă $range';
  }

  @override
  String useApplications(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'cel mult $count de tratamente pe cultură sau an',
      few: 'cel mult $count tratamente pe cultură sau an',
      one: 'cel mult 1 tratament pe cultură sau an',
    );
    return '$_temp0';
  }

  @override
  String useInterval(String range) {
    return 'Interval $range';
  }

  @override
  String get useWaitingPeriod => 'Timp de pauză';

  @override
  String useWaitingDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days de zile',
      few: '$days zile',
      one: '1 zi',
    );
    return '$_temp0';
  }

  @override
  String useExcluded(String name) {
    return 'fără $name';
  }

  @override
  String get usePests => 'Organisme dăunătoare';

  @override
  String get useRestrictions => 'Restricții';

  @override
  String useDistance(String distance) {
    return '$distance m';
  }

  @override
  String get bvlSearchTitle => 'Baza de date BVL';

  @override
  String get bvlSearchHint => 'Nume sau număr de omologare';

  @override
  String bvlStatus(String date) {
    return 'Stare BVL din $date';
  }

  @override
  String get bvlNotLoaded =>
      'Datele BVL nu sunt încă încărcate. Serverul le preia în următoarele minute.';

  @override
  String bvlFarmUses(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de utilizări pentru culturile fermei',
      few: '$count utilizări pentru culturile fermei',
      one: '1 utilizare pentru culturile fermei',
      zero: 'nicio utilizare pentru culturile fermei',
    );
    return '$_temp0';
  }

  @override
  String get bvlInList => 'În listă';

  @override
  String get bvlAdd => 'Adăugați în listă';

  @override
  String get bvlNoResults => 'Nu s-a găsit nimic.';

  @override
  String get bvlSource =>
      'Date: Oficiul Federal pentru Protecția Consumatorilor și Siguranța Alimentară (BVL)';

  @override
  String get navPlots => 'Parcele';

  @override
  String get navProducts => 'Produse';

  @override
  String productPackageSize(String unit) {
    return 'Mărimea ambalajului ($unit, opțional)';
  }

  @override
  String get productPackageSizeHint => 'de ex. 5 pentru un canistru de 5 l';

  @override
  String get stockTitle => 'Depozit';

  @override
  String stockInStore(String quantity) {
    return '$quantity în stoc';
  }

  @override
  String get stockMovements => 'Înregistrări';

  @override
  String stockQuantity(String quantity) {
    return 'Stoc: $quantity';
  }

  @override
  String get stockNegative => 'Stocul este negativ – vă rugăm verificați intrările și inventarul.';

  @override
  String get stockPurchase => 'Intrare';

  @override
  String get stockConsumption => 'Consum';

  @override
  String get stockInventory => 'Inventar';

  @override
  String get stockGiveBack => 'Returnare la comerciant';

  @override
  String get stockDisposal => 'Eliminare';

  @override
  String get stockEmpty => 'Încă nu există înregistrări.';

  @override
  String get stockDate => 'Data';

  @override
  String get stockPackageCount => 'Număr de ambalaje';

  @override
  String stockPackageSize(String unit) {
    return 'Mărimea ambalajului ($unit)';
  }

  @override
  String stockAmount(String unit) {
    return 'Cantitate ($unit)';
  }

  @override
  String stockTotal(String quantity) {
    return 'Cantitate: $quantity';
  }

  @override
  String stockUnitPrice(String unit) {
    return 'Preț pe $unit în € (opțional)';
  }

  @override
  String get stockNotes => 'Notă (opțional)';

  @override
  String stockCounted(String unit) {
    return 'Stoc numărat ($unit)';
  }

  @override
  String stockBooked(String quantity) {
    return 'Conform înregistrărilor: $quantity';
  }

  @override
  String stockDifference(String quantity) {
    return 'Corecție: $quantity';
  }

  @override
  String get stockNoDifference => 'Stocul corespunde, nu se înregistrează nimic.';

  @override
  String get stockInvalidNumber => 'Vă rugăm introduceți un număr mai mare decât 0.';

  @override
  String get stockInvalidCount => 'Vă rugăm introduceți un număr întreg de la 1.';

  @override
  String get stockInvalidPrice => 'Vă rugăm introduceți un preț de la 0.';

  @override
  String get stockBook => 'Înregistrați';

  @override
  String get stockBookedSnack => 'Înregistrat.';

  @override
  String get stockReverse => 'Anulați';

  @override
  String stockReverseConfirm(String text) {
    return 'Anulați înregistrarea „$text”? Rămâne vizibilă tăiată.';
  }

  @override
  String get stockReversal => 'Stornare';

  @override
  String get stockReversed => 'anulat';

  @override
  String get stockPending => 'Încă netransmis';

  @override
  String stockRejected(String reason) {
    return 'Respins de server: $reason';
  }

  @override
  String stockCountedText(String quantity) {
    return 'numărat $quantity';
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
  String get sprayRelease => 'Aprobați';

  @override
  String get sprayPlots => 'Parcele';

  @override
  String get sprayPlotsChoose => 'Alegeți parcelele';

  @override
  String sprayProductRemove(String product) {
    return 'Eliminați $product';
  }

  @override
  String sprayPlotsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de parcele',
      few: '$count parcele',
      one: '1 parcelă',
    );
    return '$_temp0';
  }

  @override
  String get sprayPlotsRequired => 'Vă rugăm alegeți cel puțin o parcelă.';

  @override
  String get sprayShare => 'Proporție tratată (%)';

  @override
  String get sprayShareHint => 'de ex. 33 pentru banda de sub butuci';

  @override
  String get sprayShareInvalid => 'Vă rugăm introduceți de la 1 la 100.';

  @override
  String get sprayWater => 'Apă (l/ha)';

  @override
  String get sprayTank => 'Volumul rezervorului (l)';

  @override
  String get sprayProducts => 'Produse';

  @override
  String get sprayProductAdd => 'Adăugați produs';

  @override
  String get sprayProductsRequired => 'Vă rugăm adăugați cel puțin un produs.';

  @override
  String sprayDose(String unit) {
    return 'Doză ($unit/ha)';
  }

  @override
  String get sprayAuthorisedDoses => 'Omologat:';

  @override
  String get sprayNotes => 'Notă (opțional)';

  @override
  String sprayTotalArea(String area) {
    return 'Suprafață tratată: $area';
  }

  @override
  String sprayShareText(String pct) {
    return 'Proporție $pct %';
  }

  @override
  String sprayWaterTotal(String quantity) {
    return 'Apă în total: $quantity';
  }

  @override
  String sprayProductTotal(String dose, String total) {
    return '$dose/ha · total $total';
  }

  @override
  String sprayFills(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de umpleri',
      few: '$count umpleri',
      one: '1 umplere',
      zero: 'Nicio umplere',
    );
    return '$_temp0';
  }

  @override
  String sprayFill(int n, String water) {
    return 'Umplerea $n: $water apă';
  }

  @override
  String sprayFillRest(String water) {
    return 'Umplere rest: $water apă';
  }

  @override
  String get sprayWarnings => 'Observații';

  @override
  String sprayWarnNotUsable(String product) {
    return '$product: fără omologare valabilă.';
  }

  @override
  String sprayWarnDose(String product, String dose, String max) {
    return '$product: doza $dose depășește cantitatea maximă omologată $max.';
  }

  @override
  String sprayWarnCrop(String product, String plots) {
    return '$product: nicio omologare pentru cultura de pe $plots.';
  }

  @override
  String sprayWarnStock(String product, String needed, String available) {
    return '$product: necesar $needed, în depozit $available.';
  }

  @override
  String get sprayPickProduct => 'Alegeți produsul';

  @override
  String get sprayUnknown => 'Necunoscut';

  @override
  String get sprayDone => 'Gata';

  @override
  String get sprayPlotsSearch => 'Căutați parcela';

  @override
  String get plotPickMap => 'Hartă';

  @override
  String get plotPickList => 'Listă';

  @override
  String get plotPickTapHint => 'Atingeți parcelele pe hartă';

  @override
  String get plotPickNone => 'Nicio parcelă aleasă încă';

  @override
  String plotPickSummary(int count, String area) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de parcele · $area',
      few: '$count parcele · $area',
      one: '1 parcelă · $area',
    );
    return '$_temp0';
  }

  @override
  String get plotGroups => 'Grupuri';

  @override
  String get plotGroupsTitle => 'Grupuri de parcele';

  @override
  String get plotGroupsEmpty => 'Încă nu există grupuri.';

  @override
  String get plotGroupAdd => 'Creați grup';

  @override
  String get plotGroupEdit => 'Editați grupul';

  @override
  String get plotGroupName => 'Nume';

  @override
  String get plotGroupNameRequired => 'Vă rugăm introduceți un nume.';

  @override
  String get plotGroupColor => 'Culoare';

  @override
  String get plotGroupPlots => 'Parcelele grupului';

  @override
  String get plotGroupDelete => 'Ștergeți grupul';

  @override
  String plotGroupDeleteConfirm(String name) {
    return 'Ștergeți grupul „$name”? Parcelele rămân.';
  }

  @override
  String get plotGroupExists => 'Există deja un grup cu acest nume.';

  @override
  String get plotGroupFilterAll => 'Toate grupurile';

  @override
  String get plotGroupsHint =>
      'Atingerea unui grup selectează toate parcelele lui, o nouă atingere le scoate.';

  @override
  String plotGroupNewPlanting(String year) {
    return 'Plantare anul acesta ($year)';
  }

  @override
  String plotGroupLastPlanting(String year) {
    return 'Plantare anul trecut ($year)';
  }

  @override
  String get plotGroupsOwn => 'Grupuri proprii';

  @override
  String get plotGroupsAuto => 'Grupuri automate';

  @override
  String get plotGroupsAutoHint =>
      'Rezultă din soiul și anul plantării viilor și se actualizează singure.';

  @override
  String get navApplications => 'Tratamente';

  @override
  String get applTitle => 'Tratamente de protecția plantelor';

  @override
  String get applEmpty => 'Încă nu există tratamente înregistrate.';

  @override
  String get applAdd => 'Înregistrați tratament';

  @override
  String get applStageWeather => 'Stadiu și vreme';

  @override
  String applWarningsOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de observații apar mai sus, la produse.',
      few: '$count observații apar mai sus, la produse.',
      one: '1 observație apare mai sus, la produs.',
    );
    return '$_temp0';
  }

  @override
  String applTitleOne(String date) {
    return 'Tratament din $date';
  }

  @override
  String get applApplicator => 'Aplicator';

  @override
  String get applStart => 'Început';

  @override
  String get applEnd => 'Sfârșit';

  @override
  String get applEndNone => 'Sfârșit (opțional)';

  @override
  String get applEndBeforeStart => 'Sfârșitul este înainte de început.';

  @override
  String get applBbch => 'Stadiu BBCH';

  @override
  String get applBbchHint => 'două cifre, de ex. 61';

  @override
  String get applBbchInvalid => 'Vă rugăm introduceți un stadiu BBCH din două cifre.';

  @override
  String get applTarget => 'Organism dăunător (opțional)';

  @override
  String get applWeather => 'Vremea (opțional)';

  @override
  String get applWater => 'Apă în l/ha (opțional)';

  @override
  String get applStartHint => 'Ziua și ora fac parte din evidență.';

  @override
  String get applCrop => 'Cultură';

  @override
  String get applPlotRecorded => 'deja înregistrat';

  @override
  String applTotal(String unit) {
    return 'Consum total ($unit)';
  }

  @override
  String get applTotalHint => 'calculat, modificabil';

  @override
  String get applTotalReset => 'Recalculați';

  @override
  String get applTotalNoArea => 'Se calculează după alegerea parcelelor.';

  @override
  String applNoCrop(String plot) {
    return '$plot: pentru acest sezon nu este introdusă nicio cultură. Introduceți mai întâi cultura la parcelă.';
  }

  @override
  String get applCropChoice => 'Pentru ce cultură a fost tratamentul?';

  @override
  String applCropOption(String crop, int season) {
    return '$crop (recolta $season)';
  }

  @override
  String applCropNext(int year, String crop) {
    return 'Pentru $year nu este introdusă nicio cultură. Se înregistrează cultura următoare: $crop.';
  }

  @override
  String applNoRegistration(String product) {
    return '$product: lipsește numărul de omologare. Completați-l la produs.';
  }

  @override
  String get applSaved => 'Tratament salvat';

  @override
  String applRejected(String reason) {
    return 'Respins de server: $reason';
  }

  @override
  String get applReverse => 'Anulați';

  @override
  String applReverseConfirm(String date) {
    return 'Anulați tratamentul din $date? Consumul se creditează înapoi în depozit.';
  }

  @override
  String get applReversedSnack => 'Tratament anulat';

  @override
  String get applReversal => 'Stornare';

  @override
  String get applReversed => 'anulat';

  @override
  String applWarnBbch(String product, String stage, String ranges) {
    return '$product: BBCH $stage este în afara intervalului omologat ($ranges).';
  }

  @override
  String get exportTitle => 'Export protecția plantelor';

  @override
  String get exportPeriod => 'Perioadă';

  @override
  String get exportAllPlots => 'Toate parcelele';

  @override
  String get exportFormat => 'Format';

  @override
  String get exportPdf => 'PDF pentru controale';

  @override
  String get exportCsv => 'CSV pentru Excel';

  @override
  String get exportOrder => 'Ordonare PDF';

  @override
  String get exportByDate => 'după dată';

  @override
  String get exportByPlot => 'după parcelă';

  @override
  String get exportHint =>
      'Un rând pe tratament, parcelă și produs. Tratamentele anulate nu sunt incluse. Exportul necesită conexiune la internet.';

  @override
  String get exportStart => 'Exportați';

  @override
  String get workTypesTitle => 'Tipuri de lucrări';

  @override
  String get workTypeAdd => 'Adăugați tip de lucrare';

  @override
  String get workTypeEdit => 'Editați tipul de lucrare';

  @override
  String get workTypeNameDe => 'Nume (germană)';

  @override
  String get workTypeCategory => 'Domeniu';

  @override
  String get workTypeCountsArea => 'Contează suprafața';

  @override
  String get workTypeCountsAreaHint =>
      'Dezactivat pentru lucrări fără suprafață de parcelă, de ex. atelier';

  @override
  String get workTypeNoArea => 'fără suprafață';

  @override
  String get workCategoryManual => 'Lucru manual';

  @override
  String get workCategoryMachine => 'Lucru mecanizat';

  @override
  String get workCategorySpray => 'Protecția plantelor';

  @override
  String get workCategoryHarvest => 'Recoltare';

  @override
  String get workCategoryOther => 'Altele';

  @override
  String get workActive => 'Activ';

  @override
  String get workInactive => 'dezactivat';

  @override
  String get workNameRequired => 'Vă rugăm introduceți un nume.';

  @override
  String get machinesTitle => 'Utilaje';

  @override
  String get machineAdd => 'Adăugați utilaj';

  @override
  String get machineEdit => 'Editați utilajul';

  @override
  String get machineName => 'Nume';

  @override
  String get machineKind => 'Tip';

  @override
  String get machineMoreContents => 'Achiziție, utilizare și costuri';

  @override
  String get machineOne => 'Mașină';

  @override
  String get machineKindNone => 'Tip nesetat';

  @override
  String get machineKindTractor => 'Tractor';

  @override
  String get machineKindImplement => 'Utilaj atașat';

  @override
  String get machineKindSprayer => 'Mașină de stropit';

  @override
  String get machineKindHarvester => 'Combină de recoltat';

  @override
  String get machineKindVehicle => 'Vehicul';

  @override
  String get machineKindOther => 'Alt utilaj';

  @override
  String get machineHourMeterStart => 'Ore de funcționare la preluare (opțional)';

  @override
  String get machinePurchaseDate => 'Data achiziției';

  @override
  String get machinePurchasePrice => 'Preț de achiziție în € (opțional)';

  @override
  String get machineServiceLife => 'Durata de utilizare în ani (opțional)';

  @override
  String get navWork => 'Lucru';

  @override
  String get workTitle => 'Lucrări';

  @override
  String get workAdd => 'Înregistrați lucrare ulterior';

  @override
  String get workChange => 'Modificați lucrarea';

  @override
  String get workChangeHint =>
      'La salvare, înregistrarea anterioară este stornată, iar cea modificată este înregistrată din nou.';

  @override
  String workCrewCount(int count) {
    return '$count persoane';
  }

  @override
  String workRejected(String reason) {
    return 'Respins de server: $reason';
  }

  @override
  String get workType => 'Tip de lucrare';

  @override
  String get workTypeRequired => 'Vă rugăm alegeți un tip de lucrare.';

  @override
  String get workDay => 'Ziua';

  @override
  String get workCrew => 'Persoane';

  @override
  String get workCrewChoose => 'Alegeți persoanele';

  @override
  String get workCrewHint => 'Toate persoanele primesc aceleași parcele și ore.';

  @override
  String get workHelpers => 'Ajutori fără nume';

  @override
  String get workHelpersHint => 'În evaluare se socotesc cu tariful „Ajutor”.';

  @override
  String workHelpersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ajutori',
      one: '1 ajutor',
    );
    return '$_temp0';
  }

  @override
  String get workHelpersLess => 'Unul mai puțin';

  @override
  String get workHelpersMore => 'Unul în plus';

  @override
  String workCrewApply(int count) {
    return 'Preluați $count';
  }

  @override
  String get workTask => 'Sarcină (opțional)';

  @override
  String get workTaskPick => 'Alegeți sarcina';

  @override
  String get workTaskHint =>
      'Lucrarea face parte dintr-o sarcină planificată? Atunci se adaugă la ea.';

  @override
  String get workBranch => 'Lucru în';

  @override
  String workTaskPlots(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Adăugați parcelele deschise ale sarcinii ($count)',
      one: 'Adăugați parcela deschisă a sarcinii',
    );
    return '$_temp0';
  }

  @override
  String get workMachine => 'Utilaj (opțional)';

  @override
  String get workImplement => 'Utilaj atașat (opțional)';

  @override
  String get workMachineNone => 'niciunul';

  @override
  String get workSegments => 'Parcele și ore';

  @override
  String get workAddTimeSpan => 'Interval de timp';

  @override
  String get workSegmentsRequired => 'Vă rugăm adăugați cel puțin o parcelă cu ora de la–până la.';

  @override
  String get workNoPlot => 'fără parcelă';

  @override
  String get workAreaFull => 'întreagă';

  @override
  String get workAreaRows => 'Rânduri';

  @override
  String get workAreaShare => 'Procent';

  @override
  String workRowsOf(int total) {
    return 'Rânduri (din $total)';
  }

  @override
  String get workSharePct => 'Proporție în %';

  @override
  String workRowsInvalid(int total) {
    return 'Vă rugăm introduceți un număr de rânduri între 1 și $total.';
  }

  @override
  String workRowsCount(int count) {
    return '$count rânduri';
  }

  @override
  String get workEndNotAfterStart => 'Sfârșitul trebuie să fie după început.';

  @override
  String get workOverlap => 'Timpul se suprapune cu o altă parcelă.';

  @override
  String get workPlotMissing => 'Pentru acest tip de lucrare vă rugăm alegeți o parcelă.';

  @override
  String workFieldTime(String time) {
    return 'Pe persoană $time';
  }

  @override
  String workCrewTime(String time) {
    return 'împreună $time';
  }

  @override
  String get workSaved => 'Lucrare salvată';

  @override
  String get workTimes => 'Ora';

  @override
  String get workFieldTimeLabel => 'Timp pe persoană';

  @override
  String get workCrewTimeLabel => 'Ore de muncă în total';

  @override
  String get workArea => 'Suprafață lucrată';

  @override
  String get workRecordedBy => 'Înregistrat de';

  @override
  String workReverseConfirm(String date) {
    return 'Anulați lucrarea din $date? Va fi considerată neînregistrată pentru toate persoanele.';
  }

  @override
  String get workReversedSnack => 'Lucrare anulată – se poate restaura din ⋮ › Lucrări șterse';

  @override
  String get workDeleted => 'Lucrări șterse';

  @override
  String get workDeletedEmpty => 'Nicio lucrare ștearsă.';

  @override
  String get workDeletedHint => 'Ștearsă – nu se mai socotește nicăieri. Restaurați dacă e nevoie.';

  @override
  String get workRestore => 'Restaurare';

  @override
  String get workRestoredSnack => 'Lucrare restaurată';

  @override
  String get workChangedHint => 'Modificată – vedeți versiunea anterioară';

  @override
  String get workRestoredHint => 'Restaurată – vedeți versiunea ștearsă';

  @override
  String get workReplacedHint => 'Versiune anterioară, înlocuită – vedeți versiunea actuală';

  @override
  String get adminCanLeadCrew => 'Poate conduce echipa';

  @override
  String get adminCanLeadCrewHint => 'Poate înregistra lucru și pentru alte persoane.';

  @override
  String get tasksTitle => 'Sarcini';

  @override
  String get tasksEmpty => 'Nicio sarcină.';

  @override
  String get tasksAllDone => 'Toate sarcinile sunt efectuate.';

  @override
  String get taskAdd => 'Creați sarcină';

  @override
  String get taskEdit => 'Editați sarcina';

  @override
  String get taskSaved => 'Sarcină salvată';

  @override
  String get taskTitleLabel => 'Titlu (opțional)';

  @override
  String get taskTitleHint => 'Gol: numele tipului de lucrare';

  @override
  String get taskFromPlanHint =>
      'Tipul de lucrare, parcelele și data provin dintr-un plan de pe server. Se pot modifica abia după actualizarea serverului.';

  @override
  String taskDue(String date) {
    return 'scadent $date';
  }

  @override
  String get taskDueLabel => 'Scadent';

  @override
  String get taskDoneSwitch => 'Deja făcut';

  @override
  String get taskPlanned => 'De făcut';

  @override
  String get taskMoreContents => 'Titlu, prioritate, notiță';

  @override
  String get taskMoreContentsDone => 'Titlu, notiță';

  @override
  String get taskDueDay => 'Scadent la (opțional)';

  @override
  String taskDueOn(String date) {
    return 'Scadent la $date';
  }

  @override
  String taskDoneOnDay(String date) {
    return 'Finalizat: $date';
  }

  @override
  String taskStateOpen(String area) {
    return 'Neînceput · $area';
  }

  @override
  String taskStateStarted(String done) {
    return 'Început · $done gata';
  }

  @override
  String get taskStateCancelled => 'Anulat';

  @override
  String get taskStateUrgent => 'Urgent';

  @override
  String get tasksSoon => 'Azi și în zilele următoare';

  @override
  String get tasksLater => 'Mai târziu';

  @override
  String get tasksNoDate => 'Fără termen';

  @override
  String get taskDescription => 'Despre sarcină';

  @override
  String get taskAddDone => 'Înregistrează o sarcină făcută';

  @override
  String taskDoneOn(String date) {
    return 'făcut pe $date';
  }

  @override
  String get taskDoneOnLabel => 'Făcut pe';

  @override
  String get taskDoneTime => 'Timp de lucru';

  @override
  String get taskDoneTimeOptional =>
      'Poate rămâne gol. Sarcina este atunci făcută, iar orele rămân necunoscute.';

  @override
  String get taskDoneTimeOptionalRecord =>
      'Poate rămâne gol. Fără timp, persoanele și utilajul nu sunt înregistrate ca lucru; evidența rămâne completă.';

  @override
  String get taskDoneTimeSpan => 'De la – până la';

  @override
  String get taskDoneTimeHours => 'Număr de ore';

  @override
  String get taskDoneTimeSplit => 'împărțit egal pe parcele';

  @override
  String get taskDoneSpanIncomplete => 'Introduceți începutul și sfârșitul sau ștergeți ambele.';

  @override
  String get taskDoneFuture => 'Aceasta este în viitor.';

  @override
  String get doneHoursPerPerson => 'Ore de persoană';

  @override
  String get doneHoursInvalid => 'Mai mult de 0 și cel mult 24 de ore, de ex. 1,5';

  @override
  String get workHoursOnly => 'doar numărul de ore, fără oră exactă';

  @override
  String get taskDoneNext => 'Continuă';

  @override
  String get taskDoneNextSpray =>
      'Urmează înregistrarea: BBCH, începutul și ce mai lipsește. Abia atunci se salvează sarcina.';

  @override
  String get taskDoneNextFertiliser =>
      'Urmează înregistrarea. Ce scrieți aici este deja completat acolo. Abia atunci se salvează sarcina.';

  @override
  String get taskDoneSaved => 'Sarcina a fost salvată ca făcută';

  @override
  String get taskDoneOffline =>
      'Fără conexiune la server. Datele rămân aici; salvați din nou mai târziu, nimic nu se salvează de două ori.';

  @override
  String get taskDoneConflict =>
      'Această sarcină este deja salvată cu alte date. Verificați lista de sarcini.';

  @override
  String get taskDoneRecordRequired =>
      'Această lucrare necesită o evidență. Deschideți din nou formularul și completați evidența.';

  @override
  String get taskPlotDoneByRecord => 'gata (evidență înregistrată)';

  @override
  String get taskNeedsRecordHint =>
      'Aici contează doar evidența: o parcelă este gata când are una. Dacă este anulată, parcela este din nou deschisă.';

  @override
  String get applStartRequired =>
      'Începutul tratamentului face parte din evidență. Introduceți ora.';

  @override
  String get applOpenTask => 'La sarcină';

  @override
  String get fertMore => 'Alt îngrășământ';

  @override
  String fertPlotRemove(String plot) {
    return 'Eliminați $plot';
  }

  @override
  String get fertMoreRemove => 'Elimină îngrășământul';

  @override
  String get fertTwice => 'Acest îngrășământ este deja în listă.';

  @override
  String get recordDueTitle => 'Este necesară o evidență';

  @override
  String get recordDueSpray =>
      'Datele cunoscute sunt completate. Stadiul BBCH și începutul, dacă lipsește, le introduceți dvs.';

  @override
  String get recordDueFert =>
      'Datele cunoscute sunt completate. Introduceți îngrășământul și cantitatea.';

  @override
  String recordForPlots(String plots) {
    return 'Introduceți evidența: $plots';
  }

  @override
  String get recordWithoutHint =>
      'De exemplu, dacă există deja în altă parte. La sarcină va apărea „Evidența lipsește”.';

  @override
  String get recordLater => 'Introduceți mai târziu';

  @override
  String get recordWithoutTask => 'Înregistrare fără sarcină';

  @override
  String get recordTaskHint =>
      'Urmează ceva de făcut? Creați o sarcină cu produs, cantitate și parcele. La finalizare rezultă înregistrarea.';

  @override
  String get recordMissing => 'Evidența lipsește';

  @override
  String recordMissingFor(String plots) {
    return 'Încă fără evidență: $plots';
  }

  @override
  String get recordAddMissing => 'Adăugați evidența';

  @override
  String recordMaybeThere(String day, String plots) {
    return 'Pe $day există deja o evidență fără sarcină pentru: $plots. Nu o introduceți de două ori.';
  }

  @override
  String get recordTickHint => 'La bifare se deschide direct evidența.';

  @override
  String get recordMoreDetails => 'Mai multe date';

  @override
  String get formTranslations => 'Traduceri';

  @override
  String get formTranslationsHint => 'Gol: numele german';

  @override
  String formClear(String field) {
    return '$field: golește';
  }

  @override
  String get formWhatWhere => 'Ce și unde';

  @override
  String get formWhat => 'Ce';

  @override
  String get formWhereWhen => 'Unde și când';

  @override
  String get formWhere => 'Unde';

  @override
  String get formWho => 'Cine';

  @override
  String get formWithWhat => 'Cu ce';

  @override
  String get formHow => 'Cum';

  @override
  String get workPlotsNone => 'Nicio parcelă aleasă încă';

  @override
  String get workPlotsPick => 'Alegeți parcelele';

  @override
  String workRemovePlot(String name) {
    return 'Eliminați $name';
  }

  @override
  String get timeFrom => 'De la';

  @override
  String get timeTo => 'Până la';

  @override
  String get noteLabel => 'Notă';

  @override
  String get taskPriority => 'Prioritate';

  @override
  String get taskPriorityLow => 'scăzută';

  @override
  String get taskPriorityNormal => 'normală';

  @override
  String get taskPriorityHigh => 'urgentă';

  @override
  String get taskStatusOpen => 'deschisă';

  @override
  String get taskStatusInProgress => 'în lucru';

  @override
  String get taskStatusDone => 'efectuată';

  @override
  String get taskStatusCancelled => 'anulată';

  @override
  String get taskAssigned => 'Atribuită';

  @override
  String get taskAssignedNobody => 'nimeni anume';

  @override
  String get taskAssignedHint =>
      'Lucrătorii sezonieri văd doar sarcinile la care sunt atribuiți. Conducerea și angajații permanenți le văd pe toate.';

  @override
  String taskAreaDone(String done, String total) {
    return '$done din $total ha';
  }

  @override
  String get taskTickHint =>
      'O parcelă este gata când întreaga suprafață este înregistrată. O puteți bifa și manual.';

  @override
  String get taskPlotOpen => 'deschisă';

  @override
  String get taskPlotStarted => 'începută (suprafață parțială)';

  @override
  String get taskPlotDoneByWork => 'gata (lucrare înregistrată)';

  @override
  String get taskPlotDoneByApplication => 'gata (tratament înregistrat)';

  @override
  String taskPlotDoneByHand(String name) {
    return 'bifat manual: $name';
  }

  @override
  String get taskComment => 'Comentariu';

  @override
  String get taskCommentLabel => 'Text';

  @override
  String get taskComments => 'Comentarii';

  @override
  String get taskMarkDone => 'Marcați ca efectuată';

  @override
  String get taskCancel => 'Anulați (sarcina)';

  @override
  String get taskReopen => 'Redeschideți';

  @override
  String get taskDelete => 'Ștergeți sarcina';

  @override
  String get taskDeleteConfirm => 'Ștergeți sarcina? Lucrul deja înregistrat rămâne.';

  @override
  String get taskProvisional => 'Provizorie';

  @override
  String taskProvisionalHint(String name, String until) {
    return 'Creată de $name. Conducerea fermei poate șterge complet sarcina până la $until, apoi rămâne definitivă.';
  }

  @override
  String taskProvisionalUntil(String until) {
    return 'se poate șterge până la $until';
  }

  @override
  String get taskProvisionalFormHint =>
      'Sarcina dvs. este provizorie timp de 7 zile. Până atunci conducerea fermei o poate șterge complet, apoi rămâne definitivă.';

  @override
  String get taskProvisionalBlockHint =>
      'Create de angajați. După 7 zile rămân definitive și nu mai pot fi șterse.';

  @override
  String taskEraseConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: ' ($count de înregistrări)',
      few: ' ($count înregistrări)',
      one: ' (1 înregistrare)',
      zero: '',
    );
    return 'Ștergeți complet sarcina? Se șterge și tot ce ține de ea: orele de lucru$_temp0, evidențele și mișcările de stoc. Nu se poate anula.';
  }

  @override
  String get taskFixed =>
      'Cele 7 zile au trecut: sarcina este definitivă. Mai poate fi doar anulată, nu ștearsă.';

  @override
  String get workNeedsRecordHint =>
      'Pentru această lucrare trebuie o evidență. Ca sarcină făcută, introduceți orele și evidența împreună.';

  @override
  String workForTask(String task) {
    return 'Pentru sarcina: $task';
  }

  @override
  String get liveTitle => 'Lucru în desfășurare';

  @override
  String get liveStart => 'Începeți lucrul';

  @override
  String get liveStartButton => 'Start';

  @override
  String get liveHint =>
      'După start vedeți harta. Atingeți parcela pe care lucrați și, la schimbare, pe următoarea; orele se setează automat. Timpul dintre ele contează ca timp de deplasare.';

  @override
  String get liveAlreadyRunning => 'Pe acest dispozitiv rulează deja un lucru.';

  @override
  String get liveOpen => 'Deschideți lucrul în desfășurare';

  @override
  String get liveNone => 'Niciun lucru în desfășurare.';

  @override
  String get livePickPlot => 'Alegeți parcela';

  @override
  String get liveOtherPlot => 'Altă parcelă …';

  @override
  String get livePaused => 'Pauză';

  @override
  String get livePause => 'Pauză';

  @override
  String get liveResume => 'Continuați';

  @override
  String get liveFinish => 'Terminați';

  @override
  String get liveCheck => 'Vă rugăm verificați și salvați';

  @override
  String get liveTooShort =>
      'Pe nicio parcelă nu s-a înregistrat cel puțin un minut, deci nu este nimic de salvat. Puteți continua sau renunța la lucrare.';

  @override
  String get liveContinue => 'Continuați lucrul';

  @override
  String get liveDiscard => 'Renunțați';

  @override
  String get liveBlockedLegend => 'Roșu punctat: zonă blocată, nu face parte din această sarcină';

  @override
  String get taskBranch => 'Sarcină pentru';

  @override
  String get liveCrewChange => 'Modificare persoane';

  @override
  String get liveShowTracks => 'Afișare trasee parcurse';

  @override
  String get taskTracks => 'Trasee parcurse';

  @override
  String get taskTracksNone =>
      'Încă nu există trasee. Apar când cineva lucrează la această sarcină cu GPS.';

  @override
  String taskTracksCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de trasee',
      few: '$count trasee',
      one: '1 traseu',
    );
    return '$_temp0';
  }

  @override
  String taskTracksNow(String names) {
    return 'Lucrează acum: $names';
  }

  @override
  String get liveCrewChangeHint =>
      'Persoanele noi se socotesc de acum, cele scoase până acum. La salvare, lucrarea se împarte pentru asta în mai multe înregistrări.';

  @override
  String get liveDiscardConfirm => 'Renunțați la lucrul în desfășurare? Orele se pierd.';

  @override
  String get machineAnnualHours => 'Ore pe an (opțional)';

  @override
  String get machineAnnualHoursHint =>
      'Ore de utilizare estimate pe an. Împreună cu prețul de achiziție și durata de utilizare rezultă un tarif al utilajului, dacă nu este introdus niciunul.';

  @override
  String get costRatesTitle => 'Tarife orare';

  @override
  String get costRatesRoles => 'Roluri';

  @override
  String get costRatesRolesHint => 'Se aplică tuturor persoanelor din rol fără tarif propriu.';

  @override
  String get costRatesPeople => 'Persoane';

  @override
  String get costRatesPeopleHint => 'Un tarif propriu are prioritate față de tariful rolului.';

  @override
  String get costRatesMachines => 'Utilaje';

  @override
  String get costRatesMachinesHint =>
      'Fără tarif se calculează: preț de achiziție ÷ durata de utilizare ÷ ore pe an.';

  @override
  String get costRatesNone => 'Încă niciun tarif';

  @override
  String costRateFrom(String rate, String date) {
    return '$rate €/h de la $date';
  }

  @override
  String get costRateAdd => 'Adăugați tarif';

  @override
  String get costRateEdit => 'Editați tariful';

  @override
  String get costRateDelete => 'Ștergeți';

  @override
  String get costSubjectRole => 'Rol';

  @override
  String get costSubjectPerson => 'Persoană';

  @override
  String get costSubjectMachine => 'Utilaj';

  @override
  String get costSubjectHelper => 'Ajutor';

  @override
  String get costRatesHelpers => 'Ajutori fără nume';

  @override
  String get costRatesHelpersHint =>
      'Pentru toți ajutorii care sunt doar numărați la înregistrare.';

  @override
  String get costRateSubject => 'Pentru';

  @override
  String get costRateSubjectRequired => 'Vă rugăm selectați';

  @override
  String get costRatePerHour => 'Euro pe oră';

  @override
  String costRateValidFrom(String date) {
    return 'Valabil de la $date';
  }

  @override
  String get costRateValidFromLabel => 'Valabil de la';

  @override
  String get costRateExists => 'Pentru această zi există deja un tarif.';

  @override
  String get reportsTitle => 'Rapoarte';

  @override
  String reportSeason(int season) {
    return 'Sezonul $season';
  }

  @override
  String reportSeasonHint(String from, String to) {
    return '$from până la $to';
  }

  @override
  String get reportPeriod => 'Alegeți perioada';

  @override
  String get reportIncludeTransit => 'Timp de deplasare în costuri';

  @override
  String get reportExportCsv => 'Salvați ca CSV';

  @override
  String get reportEmpty => 'Nicio înregistrare în această perioadă.';

  @override
  String get reportTableMore => 'Mai multe coloane: glisați spre dreapta';

  @override
  String get reportEnterRates => 'Introduceți tarifele orare';

  @override
  String get reportViewPlots => 'Parcele';

  @override
  String get reportViewVarieties => 'Soiuri';

  @override
  String get reportViewWorkTypes => 'Tipuri de lucrări';

  @override
  String get reportViewMachines => 'Utilaje';

  @override
  String get reportViewMaterial => 'Produse';

  @override
  String get reportNoVariety => 'fără soi';

  @override
  String get reportAreaHa => 'Suprafață';

  @override
  String get reportHours => 'Ore de muncă';

  @override
  String get reportTransitHours => 'Timp de deplasare';

  @override
  String get reportTransitShare => 'Proporția timpului de deplasare';

  @override
  String get reportWorkedAreaHa => 'Lucrat';

  @override
  String get reportAkhPerHa => 'ore-om/ha';

  @override
  String get reportMachineHours => 'Ore utilaj';

  @override
  String get reportQuantity => 'Cantitate';

  @override
  String get reportUnit => 'Unitate';

  @override
  String get reportLabourCost => 'Costuri cu munca';

  @override
  String get reportMachineCost => 'Costuri cu utilajele';

  @override
  String get reportMaterialCost => 'Costuri cu produsele';

  @override
  String get reportTotalCost => 'Costuri totale';

  @override
  String get reportCostPerHa => 'Costuri/ha';

  @override
  String reportHoursWithoutRate(String hours) {
    return '$hours ore de muncă fără tarif orar – costuri incomplete';
  }

  @override
  String reportMachineHoursWithoutRate(String hours) {
    return '$hours ore utilaj fără tarif – costuri incomplete';
  }

  @override
  String reportProductsWithoutPrice(int count) {
    return 'Produse fără preț: $count – costuri incomplete';
  }

  @override
  String reportChartTop(int shown, int total) {
    return 'Cele mai mari $shown din $total';
  }

  @override
  String get reportPerPlotHint =>
      'Ore-om/ha și costuri/ha pe hectar de suprafață a parcelei în perioada aleasă. Lucrările fără parcelă (de ex. atelier) contează doar la tipuri de lucrări și utilaje.';

  @override
  String get reportPerPassHint => 'Ore-om/ha pe hectar lucrat, adică pe trecere.';

  @override
  String get gpsNotificationTitle => 'Schlagkartei: lucru în desfășurare';

  @override
  String get gpsNotificationText => 'Locația este înregistrată pentru acest lucru.';

  @override
  String get gpsServiceOff => 'Locația este oprită pe dispozitiv. Vă rugăm porniți-o.';

  @override
  String get gpsDenied =>
      'Fără permisiunea pentru locație se poate lucra doar fără GPS. Acordați permisiunea în setările dispozitivului sau opriți GPS.';

  @override
  String get gpsUse => 'Înregistrați cu GPS';

  @override
  String get gpsUseHint => 'Aplicația recunoaște singură parcelele.';

  @override
  String get gpsLiveHint =>
      'Locația este înregistrată doar cât timp rulează acest lucru, nu în pauze și nu după aceea. O parcelă contează după un timp scurt în ea; timpul petrecut simultan pe mai multe parcele se împarte.';

  @override
  String get gpsNoPlots =>
      'GPS nu v-a detectat în nicio parcelă, deci nu este nimic de salvat. Puteți continua sau renunța la lucrare.';

  @override
  String gpsVisitTimes(String field, String transit) {
    return 'Timp în câmp $field, deplasare $transit';
  }

  @override
  String get gpsNoPlotNow => 'Nicio parcelă';

  @override
  String get gpsWaiting => 'Se așteaptă GPS …';

  @override
  String gpsStatus(int count, int accuracy, String time) {
    return '$count puncte · ± $accuracy m · $time';
  }

  @override
  String get gpsSettingsTitle => 'Setări GPS';

  @override
  String get gpsSettingsHint =>
      'Se aplică pe toate dispozitivele după următoarea sincronizare. Ajustați pentru calibrare față de măsurători cu cronometrul.';

  @override
  String get gpsMaxAccuracy => 'Eliminați punctele peste imprecizia (m)';

  @override
  String get gpsBuffer => 'Zonă tampon în jurul parcelei (m)';

  @override
  String get gpsEnterPoints => 'Intrare: puncte consecutive';

  @override
  String get gpsEnterDwell => 'Intrare: cel puțin secunde';

  @override
  String get gpsExitAfter => 'Ieșire: secunde fără punct';

  @override
  String get gpsInterval => 'Înregistrare: la fiecare secunde';

  @override
  String get gpsDistance => 'Înregistrare: la fiecare metri';

  @override
  String get gpsStudy => 'Înregistrare pentru studiu';

  @override
  String get gpsStudyHint =>
      'Un punct pe secundă, plus viteza de rotație și vibrațiile de la senzorii telefonului. Aceste puncte nu se șterg după 90 de zile, ci se păstrează pentru analiză până le eliberați. Informați mai întâi angajații. Consumă mai multă baterie.';

  @override
  String get gpsStudyRunning => 'Înregistrare pentru studiu';

  @override
  String gpsStudyKept(int sessions, int points) {
    return 'Păstrate: $sessions lucrări, $points puncte';
  }

  @override
  String get gpsStudyExport => 'Exportă ca CSV';

  @override
  String get gpsStudyRelease => 'Nu mai păstra';

  @override
  String get gpsStudyReleaseConfirm =>
      'Punctele studiului intră din nou sub termenul normal de ștergere: punctele mai vechi de 90 de zile se șterg în noaptea următoare. Exportați mai întâi?';

  @override
  String gpsRange(String min, String max) {
    return 'Între $min și $max';
  }

  @override
  String liveNowOn(String plot) {
    return 'Acum: $plot';
  }

  @override
  String get liveTapPlot => 'Atingeți parcela pe care lucrați';

  @override
  String get liveCenterMe => 'La locația mea';

  @override
  String get liveList => 'Listă';

  @override
  String get liveOnTheWay => 'Pe drum';

  @override
  String get workTrack => 'Traseu GPS';

  @override
  String get workTrackGone =>
      'Traseul GPS nu mai este salvat (termen de ștergere) sau nu a fost niciodată încărcat.';

  @override
  String workTrackPoints(int count, int meters) {
    return '$count puncte, precizie medie $meters m';
  }

  @override
  String get workAlreadyBookedTitle => 'Deja înregistrat?';

  @override
  String workAlreadyBooked(String names) {
    return 'Pentru $names este deja înregistrată altă lucrare în acest timp. Poate aceeași lucrare a fost introdusă de două ori. Salvați totuși?';
  }

  @override
  String get workSaveAnyway => 'Salvați totuși';

  @override
  String get enrollOtherServer =>
      'Acest cod aparține altui server. Vă rugăm scanați un cod din Schlagkartei dumneavoastră.';

  @override
  String get enrollConfirmTitle => 'Vă conectați la acest server?';

  @override
  String enrollConfirmBody(String server) {
    return 'Acest cod înregistrează dispozitivul la:\n$server\n\nConectați-vă doar dacă acesta este serverul fermei dumneavoastră.';
  }

  @override
  String get enrollConfirmAction => 'Conectare';

  @override
  String get navAlerts => 'Semnalări';

  @override
  String get alertsTitle => 'Semnalări';

  @override
  String get alertsEmpty =>
      'Nicio semnalare deschisă. Dacă observați ceva afară, o puteți introduce aici.';

  @override
  String get alertsAsList => 'Ca listă';

  @override
  String get alertsOnMap => 'Pe hartă';

  @override
  String get alertsShowResolved => 'Afișați rezolvate';

  @override
  String get alertNew => 'Semnalare nouă';

  @override
  String get alertDetailsPhotos => 'Descriere și poze';

  @override
  String get liveAlert => 'Semnalare';

  @override
  String get alertCategoryDisease => 'Boală';

  @override
  String get alertCategoryPest => 'Dăunător';

  @override
  String get alertCategoryDamage => 'Pagubă';

  @override
  String get alertCategoryInfrastructure => 'Instalație';

  @override
  String get alertCategoryOther => 'Altele';

  @override
  String get alertStatusOpen => 'Deschisă';

  @override
  String get alertStatusSeen => 'Văzută';

  @override
  String get alertStatusResolved => 'Rezolvată';

  @override
  String alertRejected(String reason) {
    return 'Respins de server: $reason';
  }

  @override
  String get alertPhotoNotJpeg => 'Fotografia nu este o imagine JPEG.';

  @override
  String alertSeverityShort(int severity) {
    return 'Nivel $severity';
  }

  @override
  String get alertTapMap =>
      'Atingeți harta unde ați observat ceva. Fără punct contează toată parcela.';

  @override
  String get alertPlot => 'Parcelă';

  @override
  String get alertPlaceMissing => 'Vă rugăm alegeți un punct pe hartă sau o parcelă.';

  @override
  String get alertNoPlot => 'Nicio parcelă';

  @override
  String get alertCategory => 'Tip';

  @override
  String get alertCategoryMissing => 'Vă rugăm alegeți tipul.';

  @override
  String get alertSubtype => 'Ce anume?';

  @override
  String get alertSubtypeNone => 'Nespecificat';

  @override
  String get alertSubtypeOther => 'Altceva (introduceți singur)';

  @override
  String get alertSubtypeText => 'Ce este?';

  @override
  String get alertSubtypeTextMissing => 'Vă rugăm introduceți pe scurt ce este.';

  @override
  String get alertSeverity => 'Intensitate (opțional)';

  @override
  String get alertSeverityHint => '0 = deloc, 5 = foarte puternic';

  @override
  String get alertIncidence => 'Atac (opțional)';

  @override
  String get alertIncidenceHint => 'Proporția butucilor sau strugurilor atacați';

  @override
  String get alertIncidenceInvalid => 'Vă rugăm introduceți un număr de la 0 la 100.';

  @override
  String get alertDescription => 'Descriere (opțional)';

  @override
  String get alertPhotos => 'Fotografii';

  @override
  String get alertPhotoRemove => 'Eliminați fotografia';

  @override
  String get alertPhotoCamera => 'Faceți o fotografie';

  @override
  String get alertPhotoGallery => 'Din galerie';

  @override
  String get alertPhotosOnMobileData => 'Încărcați fotografiile și prin date mobile';

  @override
  String get alertSaved => 'Semnalare salvată.';

  @override
  String get alertComment => 'Comentariu';

  @override
  String get alertCommentLabel => 'Comentariul dumneavoastră';

  @override
  String get alertReverseConfirm => 'Anulați această semnalare? Rămâne în istoric.';

  @override
  String get alertReversed => 'Semnalare anulată.';

  @override
  String get alertWhen => 'Când';

  @override
  String get alertMarkSeen => 'Văzută';

  @override
  String get alertMarkResolved => 'Rezolvată';

  @override
  String alertUndoStatus(String status) {
    return 'Anulați „$status”';
  }

  @override
  String get alertHistory => 'Istoric';

  @override
  String get alertSubtypesTitle => 'Selecție semnalări';

  @override
  String get alertSubtypesHint =>
      'Această selecție o văd toți la introducerea unei semnalări. Intrările dezactivate rămân vizibile la semnalările vechi.';

  @override
  String get alertSubtypeAdd => 'Adăugați intrare';

  @override
  String get alertSubtypeEdit => 'Editați intrarea';

  @override
  String get alertPhotoPending => 'Fotografia se transmite încă';

  @override
  String get machinesMasterData => 'Editați datele de bază';

  @override
  String get machineReading => 'Citire contor';

  @override
  String get machineReadingAdd => 'Introduceți citirea contorului';

  @override
  String get machineMaintenanceDone => 'Întreținere efectuată';

  @override
  String get machineDefect => 'Defect';

  @override
  String get machineDefectResolved => 'Defect remediat';

  @override
  String get machineDefectReport => 'Raportați defect';

  @override
  String get machineDefectResolve => 'Remediat';

  @override
  String get machineDefectSaved => 'Defect raportat.';

  @override
  String get machineDefectText => 'Ce este stricat?';

  @override
  String get machineDefectTextHint => 'de ex. hidraulica pierde ulei';

  @override
  String get machineDefectTextMissing => 'Vă rugăm descrieți pe scurt ce este stricat.';

  @override
  String machineDefectWarning(String machine, String text) {
    return '$machine are un defect deschis: $text';
  }

  @override
  String get machineEventReverseConfirm => 'Anulați această înregistrare? Rămâne în istoric.';

  @override
  String get machineHourMeter => 'Citire contor';

  @override
  String get machineHourMeterOptional => 'Citire contor (opțional)';

  @override
  String get machineHoursEstimateHint => 'Este propusă valoarea conform înregistrărilor de lucru.';

  @override
  String get machineHoursInvalid => 'Vă rugăm introduceți un număr mai mare decât 0.';

  @override
  String machineHoursNow(String hours) {
    return 'Ore de funcționare aprox. $hours';
  }

  @override
  String machineLastReading(String hours, String date) {
    return 'Ultima citire: $hours la $date';
  }

  @override
  String get machineNoReading =>
      'Încă nicio citire a contorului; estimat din valoarea inițială și înregistrările de lucru.';

  @override
  String get machineNote => 'Observație (opțional)';

  @override
  String get machineOpenDefects => 'Defecte deschise';

  @override
  String machineDefectsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de defecte deschise',
      few: '$count defecte deschise',
      one: '1 defect deschis',
    );
    return '$_temp0';
  }

  @override
  String machineMaintenanceDueCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de întrețineri scadente',
      few: '$count întrețineri scadente',
      one: '1 întreținere scadentă',
    );
    return '$_temp0';
  }

  @override
  String machineMaintenanceSoonCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de întrețineri în curând',
      few: '$count întrețineri în curând',
      one: '1 întreținere în curând',
    );
    return '$_temp0';
  }

  @override
  String get machineNoDefects => 'Niciun defect deschis.';

  @override
  String get machineNoEvents => 'Încă nu există înregistrări.';

  @override
  String get maintenanceTitle => 'Întreținere';

  @override
  String get maintenanceEmpty => 'Niciun punct de întreținere.';

  @override
  String get maintenanceAdd => 'Adăugați punct de întreținere';

  @override
  String get maintenanceEdit => 'Editați punctul de întreținere';

  @override
  String get maintenanceItemTitle => 'Denumire';

  @override
  String get maintenanceItemTitleHint => 'de ex. schimb de ulei';

  @override
  String get maintenanceIntervalHours => 'La fiecare … ore';

  @override
  String get maintenanceIntervalDays => 'La fiecare … zile';

  @override
  String get maintenanceIntervalHint => 'Ore, zile sau ambele; scadent este ce se atinge primul.';

  @override
  String get maintenanceIntervalMissing => 'Vă rugăm indicați ore sau zile.';

  @override
  String maintenanceEvery(String interval) {
    return 'la fiecare $interval';
  }

  @override
  String maintenanceDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de zile',
      few: '$count zile',
      one: '1 zi',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceDue => 'scadent';

  @override
  String get maintenanceSoon => 'în curând scadent';

  @override
  String get maintenanceOk => 'în regulă';

  @override
  String get maintenanceNotRecorded => 'niciodată înregistrat';

  @override
  String maintenanceHoursLeft(String hours) {
    return 'încă $hours h';
  }

  @override
  String maintenanceHoursOver(String hours) {
    return 'depășit cu $hours h';
  }

  @override
  String maintenanceDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'încă $count de zile',
      few: 'încă $count zile',
      one: 'încă 1 zi',
    );
    return '$_temp0';
  }

  @override
  String maintenanceDaysOver(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'depășit cu $count de zile',
      few: 'depășit cu $count zile',
      one: 'depășit cu 1 zi',
    );
    return '$_temp0';
  }

  @override
  String maintenanceLast(String date) {
    return 'ultima dată $date';
  }

  @override
  String get menuLanguage => 'Limbă';

  @override
  String get languageNeedsNetwork => 'Limba se poate schimba doar cu conexiune la rețea.';

  @override
  String get menuPlotNaming => 'Denumește parcelele după Gewann';

  @override
  String get menuPlotNamingHint => 'În loc de numele unității, de ex. „Bierkeller Riesling”';

  @override
  String get plotNamingNeedsNetwork =>
      'Denumirile parcelelor se pot schimba doar cu conexiune la rețea.';

  @override
  String nameInLanguage(String language) {
    return 'Nume ($language, opțional)';
  }

  @override
  String get farmTitle => 'Fermă';

  @override
  String get farmHint => 'Apare în exportul de protecția plantelor.';

  @override
  String get farmName => 'Numele fermei';

  @override
  String get farmAddress => 'Adresă';

  @override
  String get navSpray => 'Stropiri';

  @override
  String get sprayAreaTitle => 'Protecția plantelor';

  @override
  String get navMore => 'Mai mult';

  @override
  String get sourcesTitle => 'Surse de date';

  @override
  String get sourcesIntro =>
      'Aplicația folosește date deschise ale autorităților. Licențele lor cer aceste mențiuni ale sursei.';

  @override
  String get sourceLvermgeo =>
      'Imagini aeriene (DOP20), parcele cadastrale și denumiri Gewann (ALKIS) – oficiul de cadastru Renania-Palatinat';

  @override
  String get sourceBasemap =>
      'Hartă de bază basemap.de – Agenția Federală de Cartografie și Geodezie';

  @override
  String get sourceGn250 =>
      'Denumiri de localități GN250 – Agenția Federală de Cartografie și Geodezie';

  @override
  String get sourceFertiliser =>
      'Zone poluate (ordonanța privind îngrășămintele) – oficiul de mediu Renania-Palatinat';

  @override
  String get sourceBvl =>
      'Produse de protecția plantelor autorizate – Oficiul Federal pentru Protecția Consumatorilor și Siguranța Alimentară';

  @override
  String get sourcesSoftware => 'Licențe software';

  @override
  String get done => 'Gata';

  @override
  String get adminActive => 'Activ';

  @override
  String get adminActiveHint => 'Doar persoanele active se pot autentifica.';

  @override
  String adminDeactivateConfirm(String name) {
    return 'Dezactivați $name? Toate dispozitivele persoanei vor fi deconectate.';
  }

  @override
  String get adminDeactivate => 'Dezactivați';

  @override
  String get adminDelete => 'Ștergeți persoana';

  @override
  String adminDeleteConfirm(String name) {
    return 'Ștergeți $name? Persoana nu se mai poate autentifica și dispare din listă. Înregistrările anterioare își păstrează numele.';
  }

  @override
  String get adminDeleteButton => 'Ștergeți';

  @override
  String get adminDeleted => 'Persoană ștearsă';

  @override
  String get plotsWhereAmI => 'Unde sunt?';

  @override
  String get plotsHideMe => 'Ascundeți locația';

  @override
  String get liveCannotSave => 'Nu se poate salva încă – verificați datele marcate cu roșu.';

  @override
  String liveProgress(String done, String total) {
    return '$done din $total';
  }

  @override
  String get checkMode => 'Doar bifare';

  @override
  String get checkModeHint =>
      'Fără ore: atingeți parcelele terminate. Contează la sarcini, dar nu în rapoarte.';

  @override
  String get checkTapPlot => 'Atingeți parcelele terminate';

  @override
  String checkCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de parcele bifate',
      few: '$count parcele bifate',
      one: '1 parcelă bifată',
    );
    return '$_temp0';
  }

  @override
  String checkOn(String name) {
    return '$name bifată';
  }

  @override
  String checkOff(String name) {
    return '$name nu mai este bifată';
  }

  @override
  String get checkFinish => 'Gata';

  @override
  String get checkNone => 'Nicio parcelă bifată încă.';

  @override
  String checkTickedAt(String time) {
    return 'bifat la $time';
  }

  @override
  String get checkTicked => 'Bifat – fără ore';

  @override
  String get checkNotInReports => 'Doar bifat: fără ore, nu în rapoarte.';

  @override
  String get workCheckOnly => 'Fără ore – doar bifare';

  @override
  String get workCheckOnlyHint => 'Contează la sarcini, dar nu în rapoarte.';

  @override
  String get plotImportAction => 'Preluați parcele din cerere';

  @override
  String get plotFillFieldNames => 'Completare denumiri Gewann';

  @override
  String get plotFillFieldNamesRunning => 'Se cer denumirile Gewann de la cadastru …';

  @override
  String plotFillFieldNamesDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parcele',
      one: '1 parcelă',
    );
    return 'Gewann completat pentru $_temp0';
  }

  @override
  String get plotFillFieldNamesNone =>
      'Nimic de completat: toate parcelele au Gewann sau terenurile lor nu sunt în cadastrul din Renania-Palatinat.';

  @override
  String get plotFillFieldNamesFailed =>
      'Serviciul de cadastru nu poate fi accesat acum. Încercați din nou mai târziu.';

  @override
  String get plotImportTitle => 'Preluare din cerere';

  @override
  String get plotImportHint =>
      'Încărcați ca PDF declarația de suprafețe și utilizare (FNN) din cererea agricolă și registrul viilor din Weinbaukartei. Aplicația propune parcele din acestea; parcelele cadastrale care aparțin deja unei parcele sunt omise.';

  @override
  String get plotImportFnn => 'Declarație de suprafețe și utilizare (FNN)';

  @override
  String get plotImportWip => 'Weinbaukartei: registrul viilor';

  @override
  String get plotImportChoose => 'Alegeți PDF';

  @override
  String get plotImportPrivacy =>
      'PDF-urile sunt doar citite, nu salvate. Funcționează cu formularele din Renania-Palatinat.';

  @override
  String get plotImportRead => 'Citire';

  @override
  String get plotImportReading => 'Se citesc PDF-urile …';

  @override
  String get plotImportVineyards => 'Vii';

  @override
  String get plotImportArable => 'Teren arabil';

  @override
  String plotImportExisting(int count) {
    return 'Există deja: $count';
  }

  @override
  String get plotImportNothing => 'Nu s-au găsit parcele noi.';

  @override
  String plotImportSkipped(String uses) {
    return 'Nepreluate: $uses';
  }

  @override
  String plotImportDistrictsLoaded(String names) {
    return 'Parcele încărcate de la oficiul de cadastru: $names';
  }

  @override
  String plotImportDistrictsFailed(String numbers) {
    return 'Parcelele nu au fost încărcate pentru teritoriul $numbers. Citiți din nou mai târziu.';
  }

  @override
  String plotImportSelected(int count, String area) {
    return 'Selectate: $count parcele, $area';
  }

  @override
  String plotImportCreate(int count) {
    return 'Creați parcele: $count';
  }

  @override
  String plotImportCreated(int count) {
    return 'Parcele create: $count';
  }

  @override
  String plotImportParcels(String parcels) {
    return 'Parcele cadastrale $parcels';
  }

  @override
  String get plotImportNewVariety => 'soi nou';

  @override
  String get plotImportWarnParcelNotInCadastre => 'Parcela nu este în cadastru';

  @override
  String get plotImportWarnPartialParcel => 'doar o parte a parcelei, verificați conturul';

  @override
  String get plotImportWarnParcelTaken => 'Parcela aparține deja unei parcele';

  @override
  String get plotImportWarnVarietyColourUnknown => 'Culoarea soiului necunoscută, creat ca alb';

  @override
  String get plotImportWarnVarietyMissing => 'fără soi, completați';

  @override
  String get plotImportWarnCropUnknown => 'Cultură necunoscută, completați';

  @override
  String get plotImportWarnNoGeometry => 'fără contur în cadastru, nu se creează';

  @override
  String get plotImportWarnVineCleared => 'defrișată conform Weinbaukartei';

  @override
  String get plotImportPdfUnreadable => 'Fișierul nu poate fi citit ca PDF.';

  @override
  String get plotImportPdfTooLarge => 'Fișierul este prea mare (maximum 30 MB).';

  @override
  String get plotImportNotFnn => 'Aceasta nu este o declarație de suprafețe (FNN).';

  @override
  String get plotImportNotWip => 'Acesta nu este un registru al viilor din Weinbaukartei.';

  @override
  String get plotImportParcelTaken =>
      'O parcelă a fost între timp atribuită. Citiți din nou PDF-urile.';

  @override
  String get researchTitle => 'Comparație între ferme';

  @override
  String get researchPromptTitle => 'Participați la comparația între ferme?';

  @override
  String researchPromptIntro(String researcher) {
    return 'Comparația între ferme arată cum se situează orele dvs. de lucru pe hectar față de alte podgorii. Pentru aceasta serverul dvs. trimite date din Schlagkartei fără nume către serviciul de comparație al $researcher. Alte ferme nu văd niciodată datele dvs., doar valori agregate. Fără acordul dvs. nu se trimite nimic.';
  }

  @override
  String get researchWhatTitle => 'Ce se trimite';

  @override
  String get researchWhat =>
      '• Timp de lucru: tipul lucrării, data, timpul pe câmp și pe drum, suprafața, tipul mașinii și rolul persoanei (conducere, permanent, sezonier)\n• Parcele: suprafață rotunjită, soi, portaltoi, anul plantării, distanțe, cultură; pentru fiecare an viticol sistem de conducere, întreținerea solului sau lucrarea solului și cultură intermediară\n• Ferma: districtul și clasa de mărime';

  @override
  String get researchNotTitle => 'Ce nu se trimite niciodată';

  @override
  String get researchNot =>
      'Numele persoanelor, ale fermei și parcelelor, adresa, parcelele cadastrale, hărțile și traseele GPS, notițele și protecția plantelor.';

  @override
  String get researchSecurityTitle => 'Cum sunt protejate datele dumneavoastră';

  @override
  String researchSecurity(String researcher) {
    return '• Fără nume (pseudonimizat): ferma, parcelele și înregistrările apar doar sub identificatori aleatori. Cheia rămâne pe serverul dvs.; la serviciul de comparație nimeni nu poate atribui datele fermei dvs.\n• Transmise criptat (HTTPS) și doar către serviciul de comparație al $researcher.\n• Folosite doar pentru comparația între ferme și cercetare, nu sunt vândute și nu sunt transmise terților.\n• Puteți renunța oricând la Comparație între ferme. Tot ce a fost trimis se șterge atunci la serviciul de comparație.';
  }

  @override
  String get researchWhenTitle => 'Când se trimit datele';

  @override
  String get researchWhen =>
      'Automat o dată pe trimestru, noaptea, într-o zi fixă a fermei dumneavoastră. Prima dată și timpul de lucru înregistrat până atunci.';

  @override
  String researchPurpose(String purpose) {
    return 'Scop: $purpose';
  }

  @override
  String researchContact(String contact) {
    return 'Contact: $contact';
  }

  @override
  String get researchJoin => 'Da, particip';

  @override
  String get researchDecline => 'Nu, mulțumesc';

  @override
  String get researchStatusJoined => 'Ferma dvs. participă la comparație.';

  @override
  String get researchStatusDeclined => 'Ferma dvs. nu participă.';

  @override
  String get researchStatusWithdrawn => 'Ferma dumneavoastră a încetat participarea.';

  @override
  String get researchStatusUndecided => 'Încă nedecis.';

  @override
  String researchDecided(String date, String name) {
    return 'Decis la $date de $name';
  }

  @override
  String researchNextSend(String date) {
    return 'Următoarea trimitere: $date';
  }

  @override
  String researchLastError(String date, String error) {
    return 'Ultima încercare din $date a eșuat, se va repeta: $error';
  }

  @override
  String get researchDeletePending =>
      'Ștergerea la serviciul de comparație este încă în așteptare și va fi reîncercată.';

  @override
  String researchParticipant(String id) {
    return 'Identificatorul fermei: $id';
  }

  @override
  String get researchParticipantHint =>
      'Sub acest identificator se află datele dvs. la serviciul de comparație. Cu el pot fi șterse și manual, la cerere.';

  @override
  String get researchWithdraw => 'Încetați participarea';

  @override
  String get researchWithdrawBody =>
      'Nu se mai trimite nimic, iar tot ce a fost trimis se șterge la serviciul de comparație. Comparația cu alte ferme nu va mai fi vizibilă.';

  @override
  String get researchSent => 'Trimis';

  @override
  String researchSentRow(int count) {
    return 'Înregistrări de lucru: $count';
  }

  @override
  String get researchDeleted => 'Șters la serviciul de comparație';

  @override
  String get researchNothingSent => 'Încă nu s-a trimis nimic.';

  @override
  String get researchPreview => 'Previzualizarea setului de date';

  @override
  String researchPreviewTitle(String quarter) {
    return 'Set de date $quarter';
  }

  @override
  String researchPreviewRows(int count) {
    return 'Rânduri: $count';
  }

  @override
  String get researchPreviewHint =>
      'Așa arată setul de date al ultimului trimestru, primele rânduri din fiecare fișier.';

  @override
  String get researchUnavailable => 'Pe acest server comparația între ferme nu este configurată.';

  @override
  String get researchUnreachable =>
      'Serviciul de comparație nu este accesibil acum. Încercați din nou mai târziu.';

  @override
  String get researchConsentOutdated => 'Textul acordului s-a schimbat. Reîncărcați pagina.';

  @override
  String get researchDeleteStillPending =>
      'Ștergerea datelor anterioare este încă în curs. Reveniți mai târziu.';

  @override
  String get benchmarkTitle => 'Comparație între ferme';

  @override
  String get benchmarkHint =>
      'Ore de muncă pe hectar și trecere (AKh/ha), doar timpul pe câmp, fără drum. Valorile KTBL presupun condiții standard: lungimea rândului 100 m, parcela 0,2 ha, distanța între butuci 1 m, 1 km până la fermă.';

  @override
  String get benchmarkOwn => 'Ferma dumneavoastră';

  @override
  String get benchmarkOwnNone => 'fără înregistrări';

  @override
  String benchmarkOwnDetail(String hours, String area) {
    return '$hours h pe $area ha';
  }

  @override
  String get benchmarkOthers => 'Alte ferme';

  @override
  String benchmarkOthersValue(String median, String p25, String p75, int farms) {
    return 'Mediana $median, jumătatea de mijloc $p25–$p75 · ferme: $farms';
  }

  @override
  String get benchmarkOthersTooFew => 'încă prea puține ferme';

  @override
  String get benchmarkThesis => 'Teză de master (2 ferme, Palatinatul de Sud)';

  @override
  String get benchmarkKtbl => 'KTBL';

  @override
  String get benchmarkBelow => 'sub KTBL';

  @override
  String get benchmarkWithin => 'în intervalul KTBL';

  @override
  String get benchmarkAbove => 'peste KTBL';

  @override
  String get benchmarkJoinHint =>
      'Comparația cu alte ferme o văd doar fermele care participă (în versiunea web la Setări → Comparație între ferme).';

  @override
  String get benchmarkUnreachable => 'Valorile altor ferme nu sunt accesibile acum.';

  @override
  String benchmarkPrivacy(int count) {
    return 'Celelalte ferme apar doar ca mediană și jumătate de mijloc, de la $count ferme în sus, astfel încât nicio fermă nu poate fi recunoscută.';
  }

  @override
  String get researchBenefit =>
      'La Rapoarte → Comparație între ferme valorile dvs. apar lângă mediana și jumătatea de mijloc a celorlalte ferme și valorile KTBL. Celelalte ferme apar doar ca valori agregate de la cinci ferme, astfel încât nicio fermă nu poate fi recunoscută.';

  @override
  String get loginLocked =>
      'Prea multe încercări eșuate. Autentificarea pentru acest nume este blocată 15 minute.';

  @override
  String get benchmarkAwaitingApproval =>
      'Ferma dvs. participă. Veți vedea valorile altor ferme după ce ferma dvs. va fi aprobată pentru comparație.';

  @override
  String get farmSetupTitle => 'Pentru ce folosiți Schlagkartei?';

  @override
  String get farmSetupHint =>
      'Schlagkartei va afișa apoi doar ce aveți nevoie. Puteți modifica ulterior la Setări → Module.';

  @override
  String get farmTypeVineyard => 'Viticultură';

  @override
  String get farmTypeArable => 'Agricultură de câmp';

  @override
  String get farmTypeBoth => 'Ambele';

  @override
  String get farmTypeVineyardHint => 'Vii cu soi, portaltoi și an de plantare';

  @override
  String get farmTypeArableHint => 'Câmpuri cu cultura fiecărui an';

  @override
  String get farmTypeBothHint => 'Vii și câmpuri';

  @override
  String get farmSetupDetails => 'Ferma dumneavoastră';

  @override
  String get farmSetupStart => 'Să începem';

  @override
  String get farmSetupTypeMissing => 'Vă rugăm alegeți viticultură, culturi de câmp sau ambele.';

  @override
  String get farmTypeLabel => 'Ferma folosește Schlagkartei pentru';

  @override
  String get farmTypeChangeHint =>
      'Parcelele și înregistrările existente rămân; doar sunt afișate sau ascunse.';

  @override
  String get navOverview => 'Prezentare';

  @override
  String overviewSeenAlerts(int count) {
    return 'Văzute, nerezolvate: $count';
  }

  @override
  String get overviewReportAlert => 'Semnalează o problemă';

  @override
  String overviewAllTasks(int count) {
    return 'Toate sarcinile deschise ($count)';
  }

  @override
  String overviewStockNegative(String available) {
    return 'Stoc $available: verificați înregistrările';
  }

  @override
  String overviewStockShort(String available, String needed) {
    return 'Stoc $available, sarcinile deschise necesită $needed';
  }

  @override
  String overviewMaintenanceDue(int count) {
    return 'Întreținere scadentă: $count';
  }

  @override
  String overviewMaintenanceSoon(int count) {
    return 'Întreținere în curând: $count';
  }

  @override
  String overviewOpenDefects(int count) {
    return 'Defecte deschise: $count';
  }

  @override
  String overviewSeasonSoFar(int season) {
    return 'Sezonul $season până azi';
  }

  @override
  String get overviewIncomplete => 'Costuri incomplete: lipsesc tarife sau prețuri';

  @override
  String get overviewOnlineOnly => 'Cifrele sezonului necesită conexiune la server.';

  @override
  String get overviewToReports => 'Mergi la rapoarte';

  @override
  String get overviewAttention => 'De făcut';

  @override
  String get overviewNothingDue => 'Acum nu este nimic scadent';

  @override
  String overviewChecked(String areas) {
    return 'Verificat: $areas';
  }

  @override
  String overviewNotLoaded(String areas) {
    return 'Nu s-au încărcat: $areas';
  }

  @override
  String get overviewNotLoadedHint => 'De aceea aici poate lipsi ceva.';

  @override
  String get overviewRetry => 'Încercați din nou';

  @override
  String get overviewNeverSynced => 'Încă nu există date de la server';

  @override
  String get overviewNeverSyncedHint =>
      'Apar după ce acest dispozitiv se conectează o dată la internet.';

  @override
  String overviewOverdueSince(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Restantă de $days de zile',
      few: 'Restantă de $days zile',
      one: 'Restantă de ieri',
    );
    return '$_temp0';
  }

  @override
  String get overviewDueNow => 'Scadentă azi';

  @override
  String overviewDueIn(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Scadentă în $days de zile',
      few: 'Scadentă în $days zile',
      one: 'Scadentă mâine',
    );
    return '$_temp0';
  }

  @override
  String get overviewKindOverdue => 'Restante';

  @override
  String get overviewKindDueSoon => 'Scadente în zilele următoare';

  @override
  String get overviewAlertOpen => 'Semnalare deschisă';

  @override
  String get overviewAlertNew => 'Semnalare nouă';

  @override
  String get overviewStockTooLow => 'Stoc insuficient';

  @override
  String get overviewStockBelowZero => 'Stoc sub zero';

  @override
  String overviewMore(int count) {
    return 'Încă $count';
  }

  @override
  String overviewShowAll(int count) {
    return 'Afișați tot ($count)';
  }

  @override
  String get overviewShowLess => 'Afișați mai puțin';

  @override
  String get overviewOtherTasks => 'Alte sarcini';

  @override
  String get overviewRecords => 'Evidențe';

  @override
  String get overviewSetupAll => 'Afișați toți pașii';

  @override
  String get mapDownloadTitle => 'Salvează hărțile offline';

  @override
  String get mapDownloadIntro =>
      'Descarcă imaginea aeriană și harta din jurul tuturor parcelelor, la toate nivelurile de zoom, pe acest dispozitiv. Apoi harta apare imediat, și fără rețea. Cel mai bine prin Wi-Fi.';

  @override
  String get mapDownloadPlots => 'Parcele cu contur';

  @override
  String get mapDownloadTiles => 'Plăci de hartă';

  @override
  String get mapDownloadStored => 'Deja salvate';

  @override
  String get mapDownloadSize => 'De descărcat, aproximativ';

  @override
  String get mapDownloadCounting => 'Se calculează …';

  @override
  String get mapDownloadNoPlots => 'Încă nu există parcele cu contur.';

  @override
  String get mapDownloadStart => 'Descarcă';

  @override
  String get mapDownloadCancel => 'Oprește';

  @override
  String mapDownloadProgress(int done, int total) {
    return '$done din $total';
  }

  @override
  String get mapDownloadDone => 'Hărțile din jurul tuturor parcelelor sunt salvate.';

  @override
  String mapDownloadFailed(int count) {
    return 'Nedescărcate: $count. Descărcați din nou mai târziu; atunci se iau doar acestea.';
  }

  @override
  String mapDownloadNoWifi(String size) {
    return 'Nu sunteți pe Wi-Fi. Descărcați totuși aproximativ $size prin date mobile?';
  }

  @override
  String get mapDownloadHint =>
      'Hărțile salvate se șterg la deconectare. Surse: LVermGeo RLP (imagine aeriană), BKG (hartă).';

  @override
  String get fertiliserAreas => 'Zone roșii și galbene (ordonanța privind fertilizarea)';

  @override
  String get fertiliserAreasNitrate => 'Nitrați (roșu)';

  @override
  String get fertiliserAreasPhosphate => 'Fosfați (galben)';

  @override
  String get updateAvailable => 'Versiune nouă disponibilă';

  @override
  String updateAvailableText(String version) {
    return 'Versiunea $version este pe site. Descărcați-o și instalați-o peste cea veche; autentificarea și înregistrările rămân.';
  }

  @override
  String get updateDownload => 'Descărcare';

  @override
  String get updateLater => 'Mai târziu';

  @override
  String get farmManager => 'Conducerea fermei';

  @override
  String get farmManagerHint => 'Apare ca persoană responsabilă la fiecare tratament fitosanitar.';

  @override
  String get applPlantHeight => 'Înălțimea plantelor în cm (opțional)';

  @override
  String get applPlantHeightInvalid => 'Introduceți o înălțime între 0 și 1000 cm.';

  @override
  String get applPlantHeightShort => 'Înălțimea plantelor';

  @override
  String get machineCostsSection => 'Cost pe oră';

  @override
  String get machineCostsHint =>
      'Câmpurile goale folosesc valorile implicite (Costuri → Valori implicite).';

  @override
  String get machineResidualValue => 'Valoare reziduală la final în €';

  @override
  String get machineFuel => 'Consum de motorină în l/h';

  @override
  String get machineRepair => 'Reparații în €/h';

  @override
  String get machineHousing => 'Adăpostire în €/an';

  @override
  String get machineInsurance => 'Asigurare în €/an';

  @override
  String machineDefaultValue(String value) {
    return 'Gol: $value';
  }

  @override
  String get machineRateDepreciation => 'Amortizare';

  @override
  String get machineRateInterest => 'Dobândă';

  @override
  String get machineRateHousing => 'Adăpostire';

  @override
  String get machineRateInsurance => 'Asigurare';

  @override
  String get machineRateFixed => 'Costuri fixe pe an';

  @override
  String machineRateFixedPerHour(String hours) {
    return 'Costuri fixe pe oră (la $hours h/an)';
  }

  @override
  String get machineRateRepair => 'Reparații pe oră';

  @override
  String machineRateFuel(String litres) {
    return 'Motorină și ulei pe oră ($litres l/h)';
  }

  @override
  String get machineRateTotal => 'Cost utilaj pe oră';

  @override
  String machineRateEntered(String rate) {
    return 'Tariful introdus de $rate are prioritate.';
  }

  @override
  String get machineRateMissing =>
      'Pentru un tarif lipsesc prețul de achiziție, durata de utilizare sau orele pe an.';

  @override
  String get costDefaultsTitle => 'Valori implicite pentru utilaje';

  @override
  String get costDefaultsHint =>
      'Se aplică fiecărui utilaj fără valoare proprie. Un set nou contează pentru lucrările de la data sa.';

  @override
  String get costDefaultsEdit => 'Modifică valorile implicite';

  @override
  String costDefaultsFrom(String date) {
    return 'valabil de la $date';
  }

  @override
  String get costDefaultDieselPrice => 'Preț motorină în €/l';

  @override
  String get costDefaultOilShare => 'Ulei de ungere în % din motorină';

  @override
  String get costDefaultOilPrice => 'Preț ulei în €/l';

  @override
  String get costDefaultInterest => 'Rata dobânzii în %';

  @override
  String get costDefaultHousing => 'Adăpostire în % din prețul de achiziție';

  @override
  String get costDefaultInsurance => 'Asigurare în % din prețul de achiziție';

  @override
  String get costDefaultTractorFuel => 'Tractor: consum de motorină în l/h';

  @override
  String get costDefaultTractorRepair => 'Tractor: reparații în €/h';

  @override
  String get reportUsageTitle => 'Utilizarea utilajelor';

  @override
  String reportUsageHours(String planned, String recorded, String added) {
    return 'Planificat $planned · înregistrat $recorded · adăugat $added';
  }

  @override
  String reportUsageMeter(String hours) {
    return 'Contor de ore: $hours';
  }

  @override
  String reportUsageRates(String rate, String actual) {
    return 'Facturat $rate pe oră, de fapt $actual';
  }

  @override
  String reportUsageUnder(String amount) {
    return 'Subacoperire $amount: lucrările acoperă mai puțin decât costă utilajul.';
  }

  @override
  String reportUsageOver(String amount) {
    return 'Supraacoperire $amount: lucrările acoperă mai mult decât costă utilajul.';
  }

  @override
  String get reportUsageEntered => 'Tarif introdus: fără împărțire în costuri fixe și variabile.';

  @override
  String get reportUsageHint =>
      'Costurile fixe apar oricât ar funcționa utilajul. Dacă funcționează mai puțin decât planificat, fiecare oră costă mai mult.';

  @override
  String get reportAddedHours => 'adăugat';

  @override
  String get machineHoursAdd => 'Adaugă ore';

  @override
  String machineHoursAddGap(String hours) {
    return 'Adaugă $hours după contor';
  }

  @override
  String get machineHoursAddHint =>
      'De ex. lucrări neînregistrate. Orele contează la costurile utilajului, dar la nicio parcelă.';

  @override
  String get machineHoursField => 'Ore';

  @override
  String get machineHoursNote => 'Notă (opțional)';

  @override
  String get machineHoursRemove => 'Elimină orele adăugate';

  @override
  String machineDefaultPercent(String pct) {
    return '$pct % din prețul de achiziție';
  }

  @override
  String get exportApplications => 'Tratamente';

  @override
  String exportAllApplications(int count) {
    return 'Toate din perioadă ($count)';
  }

  @override
  String exportApplicationsCount(int count) {
    return '$count selectate';
  }

  @override
  String get exportChooseApplications => 'Alegeți tratamentele';

  @override
  String get exportSelectAll => 'Toate';

  @override
  String get exportSelectNone => 'Niciunul';

  @override
  String get exportApply => 'Aplică';

  @override
  String backupFailingSince(String date) {
    return 'Copia de siguranță eșuează din $date';
  }

  @override
  String backupLastSuccess(String date) {
    return 'Ultima copie reușită: $date';
  }

  @override
  String get backupNeverSucceeded => 'Nicio copie reușită încă';

  @override
  String workPlotsMore(int count) {
    return '+$count altele';
  }

  @override
  String get reportEstimatedHint =>
      '* Include costuri estimate pentru lucrări doar bifate, după timpul înregistrat al sarcinii.';

  @override
  String get landTitle => 'Arendă';

  @override
  String get landModule => 'Arendă și schimburi de teren';

  @override
  String get landModuleHint =>
      'Hartă cu parcele proprii, arendate și schimbate, cu contracte și arenda la 11 noiembrie. Doar pentru conducere. Dezactivarea doar ascunde, datele rămân.';

  @override
  String get landRefresh => 'Reîncarcă';

  @override
  String get landAdd => 'Adaugă';

  @override
  String get landAddParcels => 'Adaugă parcele';

  @override
  String get landAddParcelsHint =>
      'Căutați zona cadastrală și introduceți numerele parcelelor, mai multe separate prin virgulă. Zonele lipsă sunt descărcate de server.';

  @override
  String get landAddLessor => 'Adaugă arendator';

  @override
  String get landEditLessor => 'Editează arendatorul';

  @override
  String get landAddLease => 'Adaugă arendă';

  @override
  String get landEditLease => 'Editează arenda';

  @override
  String get landAddSwap => 'Adaugă schimb de teren';

  @override
  String get landEditSwap => 'Editează schimbul de teren';

  @override
  String get landAddOral => 'Înțelegere verbală';

  @override
  String get landUploadContract => 'Încarcă contractul';

  @override
  String get landAgreement => 'Înțelegere';

  @override
  String get landWritten => 'Scrisă';

  @override
  String get landOral => 'Verbală';

  @override
  String get landViewMap => 'Hartă';

  @override
  String get landViewList => 'Listă';

  @override
  String get landViewPayday => '11.11.';

  @override
  String get landLegend => 'Legendă';

  @override
  String get landEmpty => 'Încă nu există parcele. Adăugați parcele cu +.';

  @override
  String get landTenure => 'Tip';

  @override
  String get landEditTenure => 'Modifică tipul și nota';

  @override
  String get landTenureOwned => 'Proprietate';

  @override
  String get landTenureLeased => 'Arendat';

  @override
  String get landTenureSwappedIn => 'Schimb (lucrat)';

  @override
  String get landTenureOther => 'Altele';

  @override
  String get landStateLeased => 'Arendat cu contract';

  @override
  String get landStateEnding => 'Arenda expiră curând';

  @override
  String get landStateNoContract => 'Arendă fără contract';

  @override
  String get landStateNoLease => 'Arendă lipsă';

  @override
  String get landStateSwappedOut => 'Dat la schimb';

  @override
  String get landLeaseUpcoming => 'începe mai târziu';

  @override
  String get landLeaseRunning => 'în curs';

  @override
  String get landLeaseEnding => 'expiră curând';

  @override
  String get landLeaseRenewed => 'prelungită tacit';

  @override
  String get landLeaseEnded => 'expirată';

  @override
  String get landRentPerYear => 'Arendă pe an';

  @override
  String get landRentTitle => 'Arenda';

  @override
  String get landRentPerYearEuro => 'Arendă pe an (€)';

  @override
  String get landRentPerA => 'Arendă pe ar (€/a)';

  @override
  String get landRentHint => 'Fie pe ar, fie pe an; totalul se calculează.';

  @override
  String get landLeasedArea => 'Parte arendată (m²)';

  @override
  String get landLeasedAreaHint => 'Lăsați gol dacă se arendează toată parcela.';

  @override
  String get landRenews => 'Se prelungește cu ani';

  @override
  String get landRenewsHint => 'Prelungire tacită fără reziliere; gol = se încheie.';

  @override
  String get landNoticeMonths => 'Termen de reziliere (luni)';

  @override
  String get landStart => 'Început';

  @override
  String get landEnd => 'Sfârșit';

  @override
  String get landNote => 'Notă';

  @override
  String get landFreeTextHint => 'Text liber, de ex. ce s-a stabilit exact';

  @override
  String get landParcel => 'Parcelă';

  @override
  String get landParcelShort => 'Parc.';

  @override
  String get landParcelUnknown => 'Parcela nu a fost găsită';

  @override
  String get landDistrict => 'Zonă cadastrală';

  @override
  String get landFlur => 'Tarla';

  @override
  String get landArea => 'Suprafață';

  @override
  String get landPlots => 'Loturi';

  @override
  String get landLeases => 'Arende';

  @override
  String get landTerm => 'Durată';

  @override
  String get landPartContents => 'Suprafață parțială și notiță';

  @override
  String get landSwapParcels => 'Parcele cadastrale';

  @override
  String get landSwapWhom => 'Cu cine și de când';

  @override
  String get landSwapMore => 'Suprafețe parțiale, compensație, notiță';

  @override
  String get landContact => 'Contact';

  @override
  String get landSwaps => 'Schimburi de teren';

  @override
  String get landSwapsHint =>
      'Dată → lucrată. Când o parcelă schimbată este schimbată mai departe, lanțul arată toți pașii.';

  @override
  String get landSwapFormHint =>
      'Cedăm o parcelă și lucrăm alta în schimb. Una dintre ele ajunge dacă cealaltă nu este în aplicație.';

  @override
  String get landGiven => 'Cedată (parcela noastră)';

  @override
  String get landReceived => 'Lucrată în schimb';

  @override
  String get landGivenArea => 'Cedat m²';

  @override
  String get landReceivedArea => 'Lucrat m²';

  @override
  String get landPartner => 'Cu cine';

  @override
  String get landPartnerHint => 'Nume, pot fi mai multe';

  @override
  String get landCompensation => 'Compensație pe an (€)';

  @override
  String get landWePay => 'Noi plătim';

  @override
  String get landPartnerPays => 'Primim';

  @override
  String get landLessor => 'Arendator';

  @override
  String get landLessors => 'Arendatori';

  @override
  String get landNoLessor => 'Fără arendator';

  @override
  String get landNone => 'Niciunul';

  @override
  String get landName => 'Nume (nume prenume)';

  @override
  String get landNameRequired => 'Introduceți un nume.';

  @override
  String get landAddress => 'Adresă';

  @override
  String get landPhone => 'Telefon';

  @override
  String get landEmail => 'E-mail';

  @override
  String get landEdit => 'Editează';

  @override
  String get landDelete => 'Șterge';

  @override
  String get landDeleteParcel => 'Elimină parcela';

  @override
  String get landDeleteLeaseAsk => 'Ștergeți această arendă?';

  @override
  String get landDeleteSwapAsk => 'Ștergeți acest schimb?';

  @override
  String get landTitleField => 'Denumire';

  @override
  String get landTitleRequired => 'Introduceți o denumire.';

  @override
  String get landSignedOn => 'Semnat la';

  @override
  String get landAgreedOn => 'Stabilit la';

  @override
  String get landWhatAgreed => 'Ce s-a stabilit';

  @override
  String get landSuperseded => 'Înlocuit';

  @override
  String get landSupersededHint => 'Înlocuit de o înțelegere mai nouă; rămâne pentru consultare.';

  @override
  String get landFilesTitle => 'Fișiere';

  @override
  String get landUploadFile => 'Încarcă fișier';

  @override
  String get landTakePhoto => 'Fă o fotografie';

  @override
  String get landUploadHint => 'PDF, JPEG, PNG sau HEIC, până la 40 MB.';

  @override
  String get landUploaded => 'Încărcat';

  @override
  String get landPickParcels => 'Căutați mai întâi parcelele.';

  @override
  String get landPickParcel => 'Alegeți o parcelă.';

  @override
  String get landFilterAll => 'Toate';

  @override
  String get landFilterNoContract => 'Fără contract';

  @override
  String get landFilterSwaps => 'Schimburi';

  @override
  String get landOpenEnded => 'pe termen nelimitat';

  @override
  String get landEnded => 'încheiat';

  @override
  String get landPaydayDay => 'Ziua';

  @override
  String get landPaydayHint =>
      'Cât ar primi fiecare arendator în acea zi, din arendele în curs. Plățile nu sunt înregistrate.';

  @override
  String get landPaydayWho => 'Cine cât primește';

  @override
  String get landPaydayTotal => 'Total';

  @override
  String get landErrorParcelInUse => 'De parcelă depinde încă o arendă sau un schimb.';

  @override
  String get landErrorLessorInUse => 'Arendatorul are încă arende.';

  @override
  String get landErrorParcelExists => 'Parcela este deja înregistrată.';

  @override
  String get landErrorParcelNotFound => 'Parcela nu a fost găsită în cadastru.';

  @override
  String get landErrorFileType => 'Doar PDF, JPEG, PNG sau HEIC.';

  @override
  String get landErrorFileTooLarge => 'Fișierul depășește 40 MB.';

  @override
  String get landErrorModuleOff => 'Arenda este dezactivată (Setări → Module).';

  @override
  String landDeleteAsk(String name) {
    return 'Ștergeți „$name”?';
  }

  @override
  String landDeleteParcelAsk(String name) {
    return 'Eliminați parcela $name? Dispare doar din evidența arendelor.';
  }

  @override
  String landUntil(String date) {
    return 'până la $date';
  }

  @override
  String landSince(String date) {
    return 'din $date';
  }

  @override
  String landWith(String name) {
    return 'cu $name';
  }

  @override
  String landNoticeBy(String date) {
    return 'reziliere până la $date';
  }

  @override
  String landPartArea(String area) {
    return 'parte $area';
  }

  @override
  String landPerYear(String amount) {
    return '$amount/an';
  }

  @override
  String landCompensationOut(String amount) {
    return 'plătim $amount/an';
  }

  @override
  String landCompensationIn(String amount) {
    return 'primim $amount/an';
  }

  @override
  String landChain(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Lanț cu $count de pași',
      few: 'Lanț cu $count pași',
      one: '1 pas',
    );
    return '$_temp0';
  }

  @override
  String landFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de fișiere',
      few: '$count fișiere',
      one: '1 fișier',
      zero: 'niciun fișier',
    );
    return '$_temp0';
  }

  @override
  String landLessorLeases(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de arende',
      few: '$count arende',
      one: '1 arendă',
      zero: 'nicio arendă',
    );
    return '$_temp0';
  }

  @override
  String landParcelsAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de parcele adăugate',
      few: '$count parcele adăugate',
      one: '1 parcelă adăugată',
    );
    return '$_temp0';
  }

  @override
  String landWithoutRent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fără arendă',
      few: '$count fără arendă',
      one: '1 fără arendă',
    );
    return '$_temp0';
  }

  @override
  String landRenewsYears(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'se prelungește cu $count de ani',
      few: 'se prelungește cu $count ani',
      one: 'se prelungește cu 1 an',
    );
    return '$_temp0';
  }

  @override
  String get guidanceTitle => 'Export parcele pentru sisteme de ghidare';

  @override
  String get guidanceHint =>
      'Limitele parcelelor cadastrale ca fișier pentru sistemul RTK al tractorului';

  @override
  String get guidanceFormat => 'Format fișier';

  @override
  String get guidanceFormatFendt => 'FendtONE – un câmp pe parcelă (stick USB la terminal)';

  @override
  String get guidanceFormatIsoxml => 'ISO-XML – Claas, Müller, Topcon, alte terminale ISOBUS';

  @override
  String get guidanceFormatShapefile => 'Shapefile – John Deere Operations Center, general';

  @override
  String get guidanceFormatTrimble => 'Shapefile pentru Trimble (dosarul AgGPS)';

  @override
  String get guidanceFormatCnh => 'Shapefile pentru Case IH / New Holland (dosarul Shapefile)';

  @override
  String get guidanceFormatKml => 'KML – Google Earth, Raven, aplicații';

  @override
  String get guidanceTapHint =>
      'Atingeți pe hartă parcelele de exportat. Se exportă limitele cadastrale oficiale, nu contururile desenate.';

  @override
  String get guidanceUsbHint =>
      'Dezarhivați conținutul fișierului ZIP direct pe un stick USB gol. FendtONE: pe stick se află apoi câte un fișier Field_….zip pe parcelă – nu le dezarhivați, importați-le la terminal ca și câmpuri. John Deere: încărcați ZIP-ul în Operations Center la Limite.';

  @override
  String get guidanceSelectAll => 'Selectează tot';

  @override
  String get guidanceSelectNone => 'Golește selecția';

  @override
  String get guidanceExport => 'Exportă';

  @override
  String get guidanceNothingChosen => 'Nicio parcelă selectată';

  @override
  String guidanceNoParcels(String name) {
    return '$name: nicio parcelă cadastrală înregistrată. Fără ea limita nu poate fi exportată.';
  }

  @override
  String guidanceNotInCadastre(String name) {
    return '$name: o parcelă lipsește din cadastru. Fără limită oficială parcela nu poate fi exportată.';
  }

  @override
  String guidancePartial(String name, String parcels) {
    return '$name cuprinde doar o parte din parcela $parcels. Se exportă parcela întreagă.';
  }

  @override
  String get guidancePartOnly => 'Exportă doar partea parcelei';

  @override
  String guidanceBlocked(String names) {
    return 'Fără parcelă cadastrală, neexportat: $names';
  }

  @override
  String get fertTitle => 'Fertilizare';

  @override
  String get fertModule => 'Fertilizare';

  @override
  String get fertModuleHint =>
      'Necesar, evidență, evaluare și export al fertilizării conform DüV, cu zone roșii și galbene';

  @override
  String fertSeasonShort(int year) {
    return 'Recolta $year';
  }

  @override
  String get fertSeasonLabel => 'Anul recoltei';

  @override
  String get fertRecords => 'Evidență';

  @override
  String get fertNeeds => 'Necesar';

  @override
  String get fertEvaluation => 'Evaluare';

  @override
  String get fertFertilisers => 'Îngrășăminte';

  @override
  String get fertZones => 'Zone roșii și galbene';

  @override
  String get fertRules => 'Reguli și termene';

  @override
  String get fertExportPdf => 'Export PDF';

  @override
  String get fertExportXlsx => 'Export Excel';

  @override
  String get fertRecordAdd => 'Înregistrează fertilizarea';

  @override
  String get fertRecordEdit => 'Modifică înregistrarea';

  @override
  String get fertRecordEditHint => 'Înregistrarea veche rămâne ca stornare.';

  @override
  String get fertRecordGone => 'Această înregistrare a fost deja modificată sau ștearsă.';

  @override
  String get fertRecordDelete => 'Șterge înregistrarea';

  @override
  String get fertRecordDeleteHint => 'Înregistrarea este stornată și nu mai contează.';

  @override
  String get fertRecordsEmpty => 'Nicio fertilizare înregistrată în acest an de recoltă.';

  @override
  String fertRecordsHeader(int count, String total) {
    return '$count înregistrări · $total';
  }

  @override
  String fertRejected(String reason) {
    return 'Respins de server: $reason';
  }

  @override
  String get fertDate => 'Data';

  @override
  String get fertFertiliser => 'Îngrășământ';

  @override
  String get fertWhat => 'Îngrășământ și cantitate';

  @override
  String get fertFertiliserRequired => 'Alege îngrășământul';

  @override
  String get fertNoFertilisers =>
      'Conducerea fermei adaugă îngrășăminte la Fertilizare → Îngrășăminte.';

  @override
  String get fertAmountPerHa => 'Cantitate pe ha';

  @override
  String get fertAmountRequired => 'Introdu cantitatea în kg/ha';

  @override
  String get fertAmountTotal => 'Cantitate totală';

  @override
  String get fertAreaHa => 'Suprafață';

  @override
  String get fertAreaInvalid =>
      'Introduceți o suprafață mai mare de 0 sau lăsați gol pentru toată parcela';

  @override
  String get fertApplicator => 'Aplicat de';

  @override
  String get fertNeedAdd => 'Determină necesarul';

  @override
  String get fertNeedInputs => 'Date pentru calcul';

  @override
  String get fertNeedResult => 'Rezultat';

  @override
  String get fertNeedDelete => 'Șterge necesarul';

  @override
  String fertNeedDeleteHint(String name) {
    return '„$name” va fi șters.';
  }

  @override
  String get fertNeedsEmpty => 'Necesarul pentru acest an de recoltă nu a fost încă determinat.';

  @override
  String fertNeedsCopy(int year) {
    return 'Preia din anul $year';
  }

  @override
  String fertSkippedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Introduceți din nou $count de unități',
      few: 'Introduceți din nou $count unități',
      one: 'Introduceți din nou 1 unitate',
    );
    return '$_temp0';
  }

  @override
  String get fertSkippedHint =>
      'Aceste unități nu au fost preluate, deoarece culturile pentru noul an nu sunt clare:';

  @override
  String fertSkippedMissing(String field) {
    return '$field: nu este introdus la toate parcelele';
  }

  @override
  String fertSkippedDifferent(String field) {
    return '$field: parcelele diferă';
  }

  @override
  String fertSkippedChoose(String field) {
    return '$field: alegeți mai precis';
  }

  @override
  String get fertSkippedKind => 'Parcelele aparțin acum altei determinări';

  @override
  String get fertSkippedYearly =>
      'Culturile succesive și intermediare se introduc din nou în fiecare an';

  @override
  String fertNeedsHeader(int count, String area) {
    return '$count unități · $area';
  }

  @override
  String get fertNeedsHint =>
      'Parcelele cu aceeași cultură și administrare pot forma o unitate. Evidența se ține pe parcelă.';

  @override
  String fertDeterminedOn(String date) {
    return 'Determinat la $date';
  }

  @override
  String get fertDeterminedLabel => 'Stabilit la (opțional)';

  @override
  String get fertUnitName => 'Unitate / parcelă';

  @override
  String get fertKind => 'Utilizare';

  @override
  String get fertKindVineyard => 'Viticultură';

  @override
  String get fertKindArable => 'Culturi de câmp';

  @override
  String get fertKindGrassland => 'Pajiști';

  @override
  String get fertKindFieldForage => 'Furaje de câmp';

  @override
  String get fertKindCatchCrop => 'Cultură secundară și intermediară';

  @override
  String get fertFieldYieldClass => 'Producția de struguri';

  @override
  String get fertFieldSoil => 'Tip de sol și humus';

  @override
  String get fertFieldGrowth => 'Creșterea viței';

  @override
  String get fertFieldSoilCare => 'Întreținerea solului';

  @override
  String get fertFieldAlleys => 'Intervale';

  @override
  String get fertFieldOrganicPrev => 'N din fertilizarea organică a anului trecut';

  @override
  String get fertFieldP2o5Removal => 'Export de P2O5';

  @override
  String get fertFieldCrop => 'Cultură';

  @override
  String get fertFieldTargetYield => 'Producție țintă (gol: producția de bază)';

  @override
  String get fertFieldPreviousCrop => 'Premergătoare';

  @override
  String get fertFieldCatchCrop => 'Cultură intermediară';

  @override
  String get fertFieldNmin => 'Nmin';

  @override
  String get fertFieldHumus => 'Conținut de humus';

  @override
  String get fertFieldPasture24 => 'Pondere pășunat 24 ore';

  @override
  String get fertFieldPasture12 => 'Pondere pășunat 12 ore';

  @override
  String get fertFieldYieldDm => 'Producție (substanță uscată)';

  @override
  String get fertFieldProtein => 'Proteină brută în substanța uscată';

  @override
  String get fertFieldLegumes => 'Leguminoase';

  @override
  String get fertFieldSoilSupply => 'Aport din sol';

  @override
  String get fertFieldPureStand => 'Cultură pură de leguminoase';

  @override
  String get fertStepBase => 'Valoarea necesarului de N';

  @override
  String get fertStepYield => 'Producție';

  @override
  String get fertStepCap => 'Limitare';

  @override
  String get fertNLimit => 'Limita de N';

  @override
  String get fertP2o5Removal => 'Export de P2O5';

  @override
  String fertNminDepth(int depth) {
    return 'Nmin până la $depth cm adâncime';
  }

  @override
  String fertForArea(String amount) {
    return 'Pe suprafață cel mult $amount N';
  }

  @override
  String get fertOverrides => 'Stabilește manual';

  @override
  String get fertOverridesHint => 'Lasă gol pentru a folosi valoarea calculată.';

  @override
  String fertPlotsInOtherUnit(String plots) {
    return 'Deja în altă unitate: $plots';
  }

  @override
  String get fertRequired => 'Câmp obligatoriu';

  @override
  String fertSuggestValue(String found) {
    return 'Preluat din parcelă: $found';
  }

  @override
  String get fertSuggestKind => 'Propus după parcelele alese';

  @override
  String fertSuggestChoose(String found) {
    return 'La parcelă este „$found”. Alegeți aici mai precis.';
  }

  @override
  String fertSuggestDifferent(String found) {
    return 'Parcelele diferă: $found. Alegeți sau determinați separat.';
  }

  @override
  String fertSuggestIncomplete(String found) {
    return 'Nu este introdus la toate parcelele (altfel: $found). Alegeți.';
  }

  @override
  String get fertSuggestMissing => 'Neintrodus la parcelă';

  @override
  String get fertSuggestMixed =>
      'Parcelele alese nu aparțin aceleiași determinări, de aceea nu se propune nimic.';

  @override
  String get fertChooseFirst => 'Alegeți mai întâi datele marcate.';

  @override
  String get fertNumber => 'Număr nevalid';

  @override
  String fertNLine(String before, String planned, String limit) {
    return 'N disponibil: $before + $planned din $limit';
  }

  @override
  String fertRemaining(String amount) {
    return 'Apoi rămân $amount';
  }

  @override
  String get fertPlotRecorded => 'Deja înregistrat';

  @override
  String get fertNoContent => 'Lipsește conținutul de nutrienți – introdu-l la Îngrășăminte';

  @override
  String get fertWarnings => 'Observații';

  @override
  String get fertFarm => 'Fermă';

  @override
  String get fertAreaWithNeed => 'Suprafață cu necesar determinat';

  @override
  String get fertOrganicAverage => 'N din îngrășăminte organice în medie';

  @override
  String fertAtMost(String value) {
    return 'cel mult $value';
  }

  @override
  String get fertSummaryDeadline => 'Înregistrează totalul anual până la';

  @override
  String get fertRedAreas => 'Zone roșii (nitrați)';

  @override
  String get fertArea => 'Suprafață';

  @override
  String get fertLimitSum => 'Suma limitelor de N';

  @override
  String fertAllowed(String pct) {
    return 'Permis (minus $pct %)';
  }

  @override
  String get fertAppliedAvailable => 'Aplicat (N disponibil)';

  @override
  String fertAlternative(String mineral, String total) {
    return 'Sau în medie cel mult $mineral N mineral / $total N total pe ha';
  }

  @override
  String get fertResult => 'Rezultat';

  @override
  String get fertResultOk => 'respectat';

  @override
  String get fertResultExceeded => 'depășit';

  @override
  String get fertUnits => 'Unități';

  @override
  String get fertNAvailable => 'N disponibil';

  @override
  String get fertP2o5 => 'P2O5';

  @override
  String get fertK2o => 'K2O';

  @override
  String get fertN => 'N total';

  @override
  String get fertEffect => 'Eficiența N';

  @override
  String get fertName => 'Denumire';

  @override
  String get fertContent => 'Conținut de nutrienți';

  @override
  String get fertFertiliserAdd => 'Adaugă îngrășământ propriu';

  @override
  String get fertFertilisersEmpty =>
      'Niciun îngrășământ. Adaugă propriile sau preia din lista RLP.';

  @override
  String get fertFromCatalog => 'Preia din lista RLP';

  @override
  String fertAddCount(int count) {
    return 'Adaugă $count';
  }

  @override
  String fertContentLine(String n, String effect, String p, String k) {
    return 'N $n % · eficiență $effect % · P2O5 $p % · K2O $k %';
  }

  @override
  String get fertContentHint =>
      'Conținut în kg pe dt (= %). Eficiență 100 % = mineral, mai puțin = organic.';

  @override
  String get fertSolid => 'Gunoi de grajd solid sau compost';

  @override
  String get fertSolidHint => 'Are o perioadă de interdicție proprie, mai scurtă.';

  @override
  String get fertActive => 'Activ';

  @override
  String fertApplyToSeason(int year) {
    return 'Actualizează înregistrările din anul $year';
  }

  @override
  String get fertApplyToSeasonHint =>
      'Fiecare înregistrare afectată este stornată și rescrisă cu noul conținut.';

  @override
  String fertCorrected(int count) {
    return '$count înregistrări actualizate';
  }

  @override
  String get fertRed => 'Roșu';

  @override
  String get fertYellow => 'Galben';

  @override
  String get fertByHand => 'manual';

  @override
  String get fertZonesRefresh => 'Verifică cu harta landului';

  @override
  String get fertZonesNever => 'Neverificat încă';

  @override
  String fertZonesChecked(String date) {
    return 'Verificat la $date';
  }

  @override
  String get fertZonesHint =>
      'De la jumătate din suprafață, parcela este considerată în zonă. Atinge pentru a seta manual.';

  @override
  String get fertZoneAuto => 'Conform hărții landului';

  @override
  String get fertZoneInside => 'În zonă';

  @override
  String get fertZoneOutside => 'În afara zonei';

  @override
  String get fertRulesHint =>
      'Valori implicite conform DüV și ordonanței RLP. Fiecare valoare poate fi schimbată pe an de recoltă; evaluarea folosește mereu valorile actuale, și retroactiv.';

  @override
  String get fertRulesReset => 'Resetează la valorile implicite';

  @override
  String fertRuleDefault(String value) {
    return 'Implicit: $value';
  }

  @override
  String fertRuleChanged(String value) {
    return 'Modificat, implicit: $value';
  }

  @override
  String get fertRuleVineCap => 'Limita maximă de N în viticultură';

  @override
  String get fertRuleRedReduction => 'Zone roșii: reducere';

  @override
  String get fertRuleRedMineral => 'Zone roșii: sau N mineral în medie cel mult';

  @override
  String get fertRuleRedTotal => 'Zone roșii: și N total în medie cel mult';

  @override
  String get fertRuleOrganic => 'N din îngrășăminte organice cel mult';

  @override
  String get fertRuleRecordDays => 'Înregistrează în';

  @override
  String get fertRuleNeedDeadline => 'Zone roșii: necesar determinat până la';

  @override
  String get fertRuleSummary => 'Total anual până la (anul următor)';

  @override
  String get fertClosedPeriods => 'Perioade de interdicție pentru îngrășăminte cu N';

  @override
  String get fertLimits => 'Valori limită';

  @override
  String get fertDeadlines => 'Termene';

  @override
  String get fertRuleClosedArable => 'Teren arabil';

  @override
  String get fertRuleClosedVineyard => 'Vie';

  @override
  String get fertRuleClosedGrassland => 'Pajiști și furaje';

  @override
  String get fertRuleClosedGrasslandRed => 'Pajiști în zone roșii';

  @override
  String get fertRuleClosedSolid => 'Gunoi solid și compost';

  @override
  String get fertFrom => 'de la';

  @override
  String get fertTo => 'până la';

  @override
  String get fertDays => 'zile';

  @override
  String get fertMonthDay => 'Introdu zilele ca ZZ.LL., de ex. 31.03.';

  @override
  String get fertWarnNoNeed => 'Necesar nedeterminat';

  @override
  String fertWarnNLimit(String applied, String limit) {
    return 'Limita de N depășită: $applied din $limit kg N/ha';
  }

  @override
  String fertWarnP2o5(String applied, String limit) {
    return 'Exportul de P2O5 depășit în zona galbenă: $applied din $limit kg/ha';
  }

  @override
  String fertWarnClosed(String start, String end) {
    return 'În perioada de interdicție ($start – $end)';
  }

  @override
  String get fertWarnInputs => 'Date incomplete';

  @override
  String get fertWarnPartlyRed => 'Doar parțial în zona roșie';

  @override
  String get fertWarnUndated => 'Lipsește data determinării necesarului';

  @override
  String fertWarnAfterDeadline(String deadline) {
    return 'Necesar determinat după $deadline';
  }

  @override
  String fertWarnAfterFirstDose(String first) {
    return 'Necesar determinat după prima fertilizare din $first';
  }

  @override
  String fertWarnMissingDeadline(String deadline) {
    return 'Lipsește necesarul, termenul a fost $deadline';
  }

  @override
  String fertWarnOrganicPlot(String plot, String applied, String limit) {
    return '$plot: $applied kg N/ha din îngrășăminte organice, permis $limit';
  }

  @override
  String fertWarnLate(String days) {
    return 'Înregistrat la $days zile după fertilizare';
  }

  @override
  String fertWarnRecordsWithoutNeed(String plots) {
    return 'Fertilizat fără necesar: $plots';
  }

  @override
  String fertWarnPlotsWithoutNeed(String plots) {
    return 'Parcele fără necesar: $plots';
  }

  @override
  String fertWarnZonesUnchecked(String count) {
    return '$count parcele neverificate față de zonele roșii/galbene';
  }

  @override
  String fertWarnTwoUnits(String plot, String units) {
    return '$plot este în două unități: $units';
  }

  @override
  String fertWarnRed(String applied, String allowed) {
    return 'Zone roșii: aplicat $applied kg N disponibil, permis $allowed kg';
  }

  @override
  String fertWarnOrganicFarm(String applied, String limit) {
    return '$applied kg N/ha din îngrășăminte organice în fermă, permis $limit';
  }

  @override
  String fertLiveLine(String perHa, String total) {
    return '$perHa · aici $total';
  }

  @override
  String get setupTitle => 'Configurarea Schlagkartei';

  @override
  String get setupIntro =>
      'Creați conducerea fermei. Cu acest cont vă conectați în browser și configurați restul.';

  @override
  String get setupCode => 'Cod de configurare';

  @override
  String get setupCodeHint =>
      'Face parte din linkul afișat de scriptul de instalare sau este codul din șablonul cloud-init.';

  @override
  String get setupRequired => 'Vă rugăm completați';

  @override
  String get setupDisplayName => 'Nume complet';

  @override
  String get setupUsernameHint => 'Doar litere, cifre, punct, cratimă și liniuță jos';

  @override
  String setupPasswordShort(int count) {
    return 'Cel puțin $count caractere';
  }

  @override
  String get setupPasswordRepeat => 'Repetați parola';

  @override
  String get setupPasswordMismatch => 'Parolele nu coincid';

  @override
  String get setupButton => 'Creați conducerea fermei';

  @override
  String get setupCodeInvalid =>
      'Codul de configurare este greșit sau a expirat. Link nou: sudo /opt/schlagkartei/infra/install.sh';

  @override
  String get setupLocked => 'Prea multe încercări greșite. Încercați din nou peste 15 minute.';

  @override
  String get setupClosed =>
      'Această Schlagkartei este deja configurată. Vă rugăm să vă conectați normal.';

  @override
  String get setupToLogin => 'La conectare';

  @override
  String get setupUsernameTaken => 'Acest nume de utilizator este deja folosit.';

  @override
  String get setupLoginHint =>
      'Schlagkartei nouă: mai întâi creați conducerea fermei cu codul de configurare';

  @override
  String setupChecklistTitle(int done, int total) {
    return 'Configurare: $done din $total gata';
  }

  @override
  String get setupChecklistHide => 'Ascunde';

  @override
  String get setupChecklistShow => 'Afișează lista de configurare';

  @override
  String get setupStepFarm => 'Introduceți ferma și adresa';

  @override
  String get setupStepFarmHint => 'Apar pe exporturi și evidențe';

  @override
  String get setupStepPlots => 'Preluați parcelele din cerere';

  @override
  String get setupStepPlotsHint => 'Încărcați declarația de suprafețe sau registrul viticol ca PDF';

  @override
  String get setupStepOutlines => 'Verificați contururile';

  @override
  String setupStepOutlinesOpen(int count) {
    return 'Verificați contururile: mai sunt $count parcele';
  }

  @override
  String get setupStepOutlinesHint =>
      'Redesenați pe hartă parcelele care acoperă doar o parte a unei parcele cadastrale';

  @override
  String get setupStepProducts => 'Adăugați produse';

  @override
  String get setupStepProductsHint =>
      'Alegeți produse fitosanitare din lista BVL, adăugați îngrășăminte și altele';

  @override
  String get setupStepMachines => 'Adăugați utilaje';

  @override
  String get setupStepMachinesHint => 'Tractoare, echipamente și mașini de stropit';

  @override
  String get setupStepDevices => 'Conectați telefoanele';

  @override
  String get setupStepDevicesHint =>
      'Adăugați persoane, creați un cod de conectare și scanați-l cu aplicația';

  @override
  String get setupStepBackup => 'Configurați copia de siguranță';

  @override
  String get setupStepBackupHint =>
      'Introduceți o destinație în alt loc și faceți o copie de probă';

  @override
  String get serverTitle => 'Server și copie de siguranță';

  @override
  String get serverHint => 'Destinația copiei, copie de probă, actualizări automate, parola copiei';

  @override
  String get serverHelperMissing => 'Lipsește asistentul serverului. Rulați o dată pe server:';

  @override
  String get serverRunning => 'Rulează pe server …';

  @override
  String get serverPasswordTitle => 'Parola copiei de siguranță';

  @override
  String get serverPasswordHint =>
      'Fără această parolă nu se poate restaura nicio copie. Tipăriți fișa de urgență sau notați parola și păstrați-o la birou, nu pe server.';

  @override
  String get serverEmergencySheet => 'Fișă de urgență (PDF)';

  @override
  String get serverPasswordNoted => 'Parola notată';

  @override
  String get serverPasswordNotedConfirm =>
      'După aceasta, Schlagkartei nu mai afișează parola. Rămâne doar în infra/.env pe server.';

  @override
  String get serverBackupTitle => 'Copie de siguranță';

  @override
  String get serverBackupNone => 'Nicio copie de siguranță configurată încă.';

  @override
  String get serverTarget => 'Destinația copiei';

  @override
  String get serverTargetHint =>
      'În alt loc decât acest server, de ex.\nsftp://u12345@u12345.your-storagebox.de:23//schlagkartei (Hetzner Storage Box)\nsftp:utilizator@nas.example.ro:/schlagkartei (NAS)\ns3:https://s3.furnizor.ro/galeata/schlagkartei · b2:galeata:schlagkartei';

  @override
  String get serverKeyId => 'Cheie de acces (key ID)';

  @override
  String get serverKeySecret => 'Cheie secretă';

  @override
  String get serverRegion => 'Regiune (dacă e necesar)';

  @override
  String get serverOwnPassword => 'Parola dvs.';

  @override
  String get serverOwnPasswordHint =>
      'Pentru siguranță, ca nimeni să nu schimbe destinația dintr-o sesiune preluată';

  @override
  String get serverPasswordWrong => 'Parola este greșită.';

  @override
  String get serverTargetSave => 'Salvați destinația';

  @override
  String get serverBackupTest => 'Porniți copia de probă';

  @override
  String get serverPublicKey => 'Cheia pentru destinația copiei';

  @override
  String get serverPublicKeyHint =>
      'Adăugați-o la destinație (authorized_keys sau cheile SSH ale Storage Box), apoi porniți copia de probă.';

  @override
  String get serverCopy => 'Copiați';

  @override
  String get serverCopied => 'Copiat';

  @override
  String get serverAutoUpdate => 'Actualizări automate';

  @override
  String get serverAutoUpdateHint => 'Versiuni noi lansate duminica la ora 4, cu copie înainte';

  @override
  String get navProductsStock => 'Produse și stoc';

  @override
  String get modulesTitle => 'Module';

  @override
  String get modulesHint => 'Ce folosește ferma. Oprirea doar ascunde, datele rămân.';

  @override
  String get farmSetupModules => 'Ce doriți să folosiți?';

  @override
  String get moduleSpray => 'Protecția plantelor';

  @override
  String get moduleSprayHint =>
      'Produse cu autorizare BVL, produse și umpleri de rezervor în sarcină, tratamente și export pentru evidență';

  @override
  String get moduleStock => 'Stoc';

  @override
  String get moduleStockHint =>
      'Stocul produselor cu intrări și inventar; oprit, consumul se înregistrează în continuare';

  @override
  String get moduleMachines => 'Utilaje și întreținere';

  @override
  String get moduleMachinesHint =>
      'Utilaje și echipamente la lucru, ore de funcționare, întreținere și defecte';

  @override
  String get moduleAlerts => 'Semnalări';

  @override
  String get moduleAlertsHint =>
      'Raportarea bolilor, dăunătorilor, pagubelor sau problemelor de spalier cu fotografie și locație';

  @override
  String get moduleGps => 'GPS și linii de parcurs';

  @override
  String get moduleGpsHint =>
      'Atribuirea parcelelor prin GPS în timpul lucrului, linii de parcurs și poziția colegilor; oprit, se înregistrează prin atingere';

  @override
  String get moduleCosts => 'Costuri';

  @override
  String get moduleCostsHint =>
      'Tarife pentru persoane și utilaje, tariful utilajelor, costuri în rapoarte';

  @override
  String get moduleResearch => 'Comparație între ferme';

  @override
  String get moduleResearchHint =>
      'Comparați orele de lucru pe hectar cu alte ferme, fără nume; datele sunt păstrate și pentru cercetare. Se trimite doar după acord (doar viticultură, în aplicația web)';

  @override
  String get moduleWeingut => 'Sincronizare cu Weingut.db';

  @override
  String get moduleWeingutHint =>
      'Sincronizarea parcelelor, utilajelor și arendelor cu baza Weingut de pe iMac';

  @override
  String get researchAlsoTitle => 'În plus: cercetare';

  @override
  String researchAlso(String researcher) {
    return '$researcher păstrează de asemenea datele trimise pentru a le evalua științific mai târziu, de exemplu privind necesarul de muncă în viticultură. Și atunci rămân fără nume; se publică doar rezultate agregate.';
  }

  @override
  String get researchOpenComparison => 'Vedeți comparația';

  @override
  String get researchOpenComparisonHint =>
      'Orele dvs. de lucru pe hectar lângă cele ale altor ferme și valorile KTBL';

  @override
  String get moduleAssistant => 'Asistent AI';

  @override
  String get moduleAssistantHint =>
      'Puneți întrebări despre datele dvs. și primiți propuneri de înregistrări, cu propria cheie API de la Anthropic (Claude) sau OpenAI (ChatGPT). Datele părăsesc astfel serverul; nimic nu este trimis înainte de confirmarea dvs.';

  @override
  String get assistantTitle => 'Asistent AI';

  @override
  String get assistantSettingsHint => 'Furnizor, cheie API, cine poate întreba, limită lunară';

  @override
  String get assistantSettingsIntro =>
      'Asistentul AI răspunde la întrebări despre parcele, muncă, sarcini, protecția plantelor, stoc și sesizări și propune înregistrări noi. Nu salvează niciodată nimic singur: o propunere deschide formularul obișnuit. Aveți nevoie de propria cheie API; costurile le facturează furnizorul direct către dvs.';

  @override
  String get assistantProvider => 'Furnizor';

  @override
  String get assistantModel => 'Model';

  @override
  String get assistantModelHint =>
      'Modelele mai mici sunt mai ieftine și mai rapide, cele mai mari răspund mai temeinic.';

  @override
  String get assistantKey => 'Cheie API';

  @override
  String get assistantKeyHint =>
      'Din consola furnizorului (console.anthropic.com sau platform.openai.com). Este stocată criptat pe server și nu mai este afișată niciodată.';

  @override
  String assistantKeyStored(String hint) {
    return 'Salvată ($hint). Lăsați gol pentru a o păstra.';
  }

  @override
  String get assistantKeyUnreadable =>
      'Cheia salvată nu mai poate fi citită (setare de server modificată). Introduceți-o din nou.';

  @override
  String get assistantKeyRemove => 'Ștergeți cheia';

  @override
  String get assistantTest => 'Testați conexiunea';

  @override
  String get assistantTestOk => 'Conexiunea funcționează.';

  @override
  String get assistantWho => 'Cine poate întreba?';

  @override
  String get assistantAllowStaff => 'Angajați permanenți';

  @override
  String get assistantAllowSeasonal => 'Lucrători sezonieri';

  @override
  String get assistantLimit => 'Cereri pe lună';

  @override
  String get assistantLimitHint =>
      'Pentru întreaga fermă. Când limita este atinsă, asistentul nu mai răspunde până la sfârșitul lunii.';

  @override
  String get assistantLimitInvalid => 'Un număr de la 1 la 100000';

  @override
  String assistantUsage(int used, int limit, int input, int output) {
    return 'Luna aceasta: $used din $limit cereri ($input tokeni trimiși, $output tokeni răspuns).';
  }

  @override
  String get assistantCheckFields => 'Verificați modelul și limita lunară.';

  @override
  String get assistantNoticeTitle => 'Informare privind transferul datelor';

  @override
  String assistantNoticeTransfer(String provider) {
    return 'Pentru fiecare întrebare, serverul trimite date ale fermei dvs. către $provider (SUA), ca modelul să poată răspunde.';
  }

  @override
  String get assistantNoticeWhat =>
      'Se trimit întrebarea și ce caută modelul pentru ea: parcele cu nume și suprafețe, munca înregistrată, sarcini, tratamente fitosanitare, stocul și sesizările. Costurile, arendele și datele de acces nu sunt trimise niciodată.';

  @override
  String get assistantNoticeNames =>
      'Numele persoanelor sunt înlocuite înainte de trimitere cu prescurtări precum „Person 3” și repuse abia în răspuns. Ce scrieți dvs. în câmpurile de text poate totuși conține nume.';

  @override
  String assistantNoticeTraining(String provider) {
    return 'Conform condițiilor $provider, datele trimise prin API nu sunt folosite pentru antrenare. Verificați condițiile actuale în contul dvs.';
  }

  @override
  String assistantNoticeContract(String provider) {
    return 'Dacă sunt prelucrate date ale angajaților, ferma are de regulă nevoie de un contract de prelucrare a datelor (DPA) cu $provider; furnizorii îl pun la dispoziție în cont.';
  }

  @override
  String get assistantNoticeSaving =>
      'Asistentul nu salvează nimic singur. Serverul dvs. reține pentru fiecare cerere doar cine a întrebat și câți tokeni au fost, nu conținutul.';

  @override
  String get assistantNoticeAccept => 'Am înțeles, permit trimiterea';

  @override
  String get assistantIntro =>
      'Întrebați despre datele dvs. sau spuneți ce s-a lucrat. Propunerile deschid formularul obișnuit; salvarea se face abia acolo.';

  @override
  String get assistantExample1 => 'Ce s-a lucrat săptămâna trecută?';

  @override
  String get assistantExample2 => 'Ce sarcini sunt scadente săptămâna aceasta?';

  @override
  String get assistantExample3 => 'Azi am mulcit 3 ore';

  @override
  String get assistantInputHint => 'Întrebare sau ce s-a lucrat …';

  @override
  String get assistantSend => 'Trimite';

  @override
  String get assistantNewChat => 'Conversație nouă';

  @override
  String get assistantCloudNote =>
      'Răspunsurile vin de la furnizor din cloud și pot conține greșeli.';

  @override
  String assistantRemaining(int count) {
    return 'Cereri rămase luna aceasta: $count.';
  }

  @override
  String get assistantProposalWork => 'Propunere: înregistrare de muncă';

  @override
  String get assistantProposalTask => 'Propunere: sarcină';

  @override
  String get assistantProposalAlert => 'Propunere: sesizare';

  @override
  String get assistantProposalHint => 'Încă nesalvat.';

  @override
  String get assistantProposalOpen => 'Deschide în formular';

  @override
  String assistantHours(double hours) {
    final intl.NumberFormat hoursNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String hoursString = hoursNumberFormat.format(hours);

    return '$hoursString h';
  }

  @override
  String get assistantLimitReached => 'Limita lunară pentru asistentul AI a fost atinsă.';

  @override
  String get assistantNotAllowed =>
      'Conducerea fermei nu a activat asistentul AI pentru rolul dvs.';

  @override
  String get assistantNotConfigured =>
      'Asistentul AI nu este încă configurat (Setări → Asistent AI).';

  @override
  String get assistantKeyInvalid => 'Cheia API a fost respinsă. Verificați setările.';

  @override
  String get assistantNoCredit => 'Nu mai există credit la furnizor.';

  @override
  String get assistantModelUnknown => 'Furnizorul nu cunoaște acest model. Alegeți altul.';

  @override
  String get assistantProviderBusy =>
      'Furnizorul este momentan supraîncărcat. Încercați din nou în curând.';

  @override
  String get assistantProviderUnreachable => 'Furnizorul nu poate fi contactat.';

  @override
  String get assistantRefused => 'Modelul a refuzat această cerere.';

  @override
  String get assistantTooManySteps =>
      'Întrebarea a fost prea amplă. Restrângeți-o, de ex. la o perioadă sau o parcelă.';

  @override
  String get assistantProviderError => 'A apărut o eroare la furnizor.';

  @override
  String get workGroupPruning => 'Tăiere și lemn';

  @override
  String get workGroupCanopy => 'Lucrări în verde';

  @override
  String get workGroupVintage => 'Producție și cules';

  @override
  String get workGroupSoil => 'Lucrarea solului';

  @override
  String get workGroupSowing => 'Semănat și întreținere';

  @override
  String get workGroupProtection => 'Protecția plantelor';

  @override
  String get workGroupFertilising => 'Fertilizare';

  @override
  String get workGroupEstablishment => 'Înființare';

  @override
  String get workGroupHarvest => 'Recoltare';

  @override
  String get workGroupGeneral => 'General';

  @override
  String get workGroupOwn => 'Proprii';

  @override
  String get workTypeGroup => 'Grupă';

  @override
  String get workTypeBranch => 'Ramură';

  @override
  String get connectorTitle => 'Conexiuni AI';

  @override
  String get connectorIntro =>
      'Cu propriul abonament Claude sau ChatGPT puteți pune acolo întrebări despre registrul fermei. Aplicația răspunde cu drepturile dvs.; persoanele apar doar ca prescurtări și nu se salvează nimic.';

  @override
  String get connectorAddress => 'Adresa pentru conector';

  @override
  String get connectorCopy => 'Copiere';

  @override
  String get connectorCopied => 'Adresă copiată';

  @override
  String get connectorStepsClaude =>
      'Claude: Setări → Connectors → adăugați un conector propriu, lipiți adresa, apoi „Conectare”.';

  @override
  String get connectorStepsChatgpt =>
      'ChatGPT: Setări → Aplicații și conectori → creați un conector propriu (în funcție de abonament, în modul dezvoltator), lipiți adresa.';

  @override
  String get connectorEnterCode => 'Introduceți codul';

  @override
  String get connectorCodeHint =>
      'Codul apare pe pagina de conectare pe care o deschide Claude sau ChatGPT.';

  @override
  String get connectorCheck => 'Continuare';

  @override
  String connectorConfirmTitle(String name) {
    return 'Conectați $name?';
  }

  @override
  String connectorConfirmText(String name, String host) {
    return '$name primește acces de citire la registru cu drepturile dvs. Răspunsul merge la $host. Permiteți doar dacă tocmai ați pornit dvs. această conexiune.';
  }

  @override
  String get connectorDeny => 'Refuzare';

  @override
  String get connectorAllow => 'Permitere';

  @override
  String get connectorAllowed => 'Conectat. Pagina de conectare continuă singură.';

  @override
  String get connectorDenied => 'Refuzat.';

  @override
  String connectorRevokeTitle(String name) {
    return 'Deconectați $name?';
  }

  @override
  String get connectorRevokeText =>
      'Conexiunea nu va mai avea acces. Pentru a vă reconecta, autentificați-vă din nou în Claude sau ChatGPT.';

  @override
  String get connectorRevoke => 'Deconectare';

  @override
  String connectorSince(String since, String last) {
    return 'conectat la $since · folosit ultima dată $last';
  }

  @override
  String get connectorMine => 'Conexiunile mele';

  @override
  String get connectorNone => 'Nicio conexiune.';

  @override
  String get connectorEveryone => 'Toate conexiunile fermei';

  @override
  String get connectorPeople => 'Prescurtări persoane';

  @override
  String get connectorPeopleHint => 'Claude și ChatGPT nu văd nume. Așa le citiți răspunsurile:';

  @override
  String get connectorInactive => 'nu mai este activ';

  @override
  String get connectorCodeUnknown => 'Acest cod nu există sau a expirat.';

  @override
  String get connectorTooManyAttempts => 'Prea multe încercări. Așteptați un minut.';

  @override
  String get connectorOff => 'Conexiunea AI este oprită.';

  @override
  String get connectorDraftBroken =>
      'Acest link este incomplet. Cereți o propunere nouă în Claude sau ChatGPT.';

  @override
  String get connectorDraftHome => 'La prezentare';

  @override
  String get connectorSettingsTitle => 'Conector pentru Claude și ChatGPT';

  @override
  String get connectorSettingsIntro =>
      'Fiecare folosește propriul abonament Claude sau ChatGPT, fără cheie API. Cine poate întreba se setează mai sus.';

  @override
  String get connectorNoHttps =>
      'Serverul nu este accesibil prin HTTPS; conectorul are nevoie de o adresă HTTPS publică.';

  @override
  String get connectorSwitch => 'Permiteți conectorul';

  @override
  String get connectorSwitchHint =>
      'Oprirea blochează imediat toate conexiunile; ele rămân în listă.';

  @override
  String get connectorNoticeTitle => 'Notă despre conector';

  @override
  String get connectorNoticeTransfer =>
      'Cine se conectează folosește propriul abonament la Anthropic (Claude) sau OpenAI (ChatGPT). Ce returnează aplicația la o întrebare ajunge la acest furnizor, de obicei în SUA.';

  @override
  String get connectorNoticeWhat =>
      'Se preia doar ce e necesar pentru o întrebare: parcele, lucrări, sarcini, stoc, semnalări, cu drepturile persoanei conectate. Niciodată costuri, arende sau date de acces.';

  @override
  String get connectorNoticeNames =>
      'Numele nu ies niciodată: persoanele se numesc acolo „Person 3”. Cine este cine apare în aplicație la Conexiuni AI.';

  @override
  String get connectorNoticeTraining =>
      'Atenție: la abonamentele personale furnizorii pot folosi conversațiile pentru antrenarea modelelor dacă nu dezactivați acest lucru în setările lor. Cu cheia API de mai sus nu este cazul.';

  @override
  String get connectorNoticeContract =>
      'Un abonament personal nu include de regulă un contract de prelucrare a datelor între fermă și furnizor. Permiteți conectorul doar dacă acest lucru este în regulă pentru ferma dvs.';

  @override
  String get connectorNoticeSaving =>
      'Nu se salvează nimic: propunerile vin ca link care deschide formularul obișnuit. Orice conexiune poate fi încheiată oricând în aplicație.';

  @override
  String get moduleDescription => 'Descrierea parcelei';

  @override
  String get moduleDescriptionHint =>
      'Portaltoi, rânduri și lungimi estimate ale rândurilor; pe ani forma de conducere și întreținerea solului, pe câmpuri cultura, cultura intermediară și lucrarea solului';

  @override
  String descWineYear(int year) {
    return 'Anul viticol $year';
  }

  @override
  String descCropYear(int year) {
    return 'Anul recoltei $year';
  }

  @override
  String get descTraining => 'Formă de conducere';

  @override
  String get descCanes => 'Coarde';

  @override
  String get descSoil => 'Întreținerea solului';

  @override
  String get descTillage => 'Lucrarea solului';

  @override
  String get descCatchCrop => 'Cultură intermediară înaintea culturii';

  @override
  String get descNotEntered => 'Încă nu a fost introdus';

  @override
  String get descEnter => 'Introduceți';

  @override
  String get descChange => 'Modificați';

  @override
  String get descEarlier => 'Ani anteriori';

  @override
  String get descOwn => 'Mențiune proprie …';

  @override
  String get descOwnLabel => 'Mențiune proprie';

  @override
  String get descNone => 'nespecificat';

  @override
  String get trainingFlatBow => 'Arc plat';

  @override
  String get trainingHalfBow => 'Semiarc';

  @override
  String trainingFlatBowCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count arce plate',
      one: '1 arc plat',
    );
    return '$_temp0';
  }

  @override
  String trainingHalfBowCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count semiarce',
      one: '1 semiarc',
    );
    return '$_temp0';
  }

  @override
  String get trainingCordon => 'Cordon';

  @override
  String get trainingMinimal => 'Tăiere minimă';

  @override
  String get trainingReverse => 'Conducere inversată';

  @override
  String get soilAllGreen => 'Toate intervalele înierbate';

  @override
  String get soilAlternateGreen => 'Fiecare al 2-lea interval înierbat';

  @override
  String get soilAllOpen => 'Toate intervalele lucrate';

  @override
  String get tillagePlough => 'Arat';

  @override
  String get tillageMulch => 'Semănat în mulci';

  @override
  String get tillageDirect => 'Semănat direct';

  @override
  String get shapeTitle => 'Estimat din hartă';

  @override
  String shapeHint(String metres) {
    return 'Valori estimate din contur, direcția și numărul rândurilor; la fiecare capăt de rând s-au scăzut $metres m de zonă de întoarcere.';
  }

  @override
  String get shapeWidth => 'Lățimea parcelei';

  @override
  String get shapeLength => 'Lungimea parcelei';

  @override
  String get shapeRowLength => 'Lungimea rândului';

  @override
  String shapeRowRange(String min, String max, String mean) {
    return 'între $min și $max m, în medie $mean m';
  }

  @override
  String get shapeRowMetres => 'Metri de rând';

  @override
  String get shapeVines => 'Butuci';

  @override
  String get shapeDirection => 'Direcția rândurilor';

  @override
  String get shapeFromEntered => 'introdusă';

  @override
  String get shapeFromTracks => 'din trasee GPS';

  @override
  String get shapeFromOutline => 'din contur';

  @override
  String get shapeRowCount => 'Rânduri';

  @override
  String get shapeFromSpacing => 'din distanța dintre rânduri';

  @override
  String get shapeNoRows =>
      'Introduceți numărul de rânduri și aplicația estimează lungimile rândurilor și ascuțirea.';

  @override
  String get shapeTaper => 'Se îngustează';

  @override
  String shapeTaperValue(String side, int rows, String metres) {
    return 'spre $side: $rows rânduri mai scurte, cel mai scurt $metres m';
  }

  @override
  String get shapeNoTaper => 'nu';

  @override
  String get shapeUnavailable => 'Estimarea are nevoie de conexiune la server.';

  @override
  String get compassN => 'nord';

  @override
  String get compassNE => 'nord-est';

  @override
  String get compassE => 'est';

  @override
  String get compassSE => 'sud-est';

  @override
  String get compassS => 'sud';

  @override
  String get compassSW => 'sud-vest';

  @override
  String get compassW => 'vest';

  @override
  String get compassNW => 'nord-vest';

  @override
  String surveyTitle(int year) {
    return 'Descrierea parcelelor $year';
  }

  @override
  String get surveyMenu => 'Verificare anuală';

  @override
  String surveyIntro(int year) {
    return 'Forma de conducere și întreținerea solului se aplică anului viticol $year. Se propune de fiecare dată ultima înregistrare.';
  }

  @override
  String surveyOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parcele deschise',
      one: '1 parcelă deschisă',
      zero: 'Toate parcelele introduse',
    );
    return '$_temp0';
  }

  @override
  String get surveyCopyAll => 'Toate cele deschise ca anul trecut';

  @override
  String surveyCopied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parcele preluate',
      one: '1 parcelă preluată',
      zero: 'Nimic de preluat',
    );
    return '$_temp0';
  }

  @override
  String surveySelected(int count) {
    return '$count selectate';
  }

  @override
  String get surveySetTraining => 'Setați forma de conducere';

  @override
  String get surveySetSoil => 'Setați întreținerea solului';

  @override
  String surveyLastYear(int year, String value) {
    return 'ultima dată $year: $value';
  }

  @override
  String get surveyNoPrevious => 'niciodată introdus';

  @override
  String get surveyCropMissing => 'Lipsește cultura';

  @override
  String surveyCardTitle(int year) {
    return 'Anul $year: descrieți parcelele';
  }

  @override
  String surveyCardBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Introduceți forma de conducere și întreținerea solului pentru $count parcele',
      one: 'Introduceți forma de conducere și întreținerea solului pentru 1 parcelă',
    );
    return '$_temp0';
  }

  @override
  String surveyCardBodyArable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Introduceți cultura și cultura intermediară pentru $count parcele',
      one: 'Introduceți cultura și cultura intermediară pentru 1 parcelă',
    );
    return '$_temp0';
  }

  @override
  String surveyCardBodyBoth(int vineyards, int fields) {
    return 'Deschise: viticultură $vineyards, câmpuri $fields';
  }

  @override
  String surveyIntroArable(int year) {
    return 'Cultura, cultura intermediară și lucrarea solului pentru recolta $year. Este vorba de cultura intermediară dinaintea acestei culturi, adică din iarna precedentă. O parcelă este gata când cultura și cultura intermediară sunt introduse; și „Fără cultură intermediară” este un răspuns.';
  }

  @override
  String get surveyCopyTillage => 'Lucrarea solului ca anul trecut';

  @override
  String get surveySetCrop => 'Setați cultura';

  @override
  String get surveySetCatchCrop => 'Setați cultura intermediară';

  @override
  String get surveySetTillage => 'Setați lucrarea solului';

  @override
  String get surveyCatchCropMissing => 'Lipsește cultura intermediară';

  @override
  String surveyPreviousCrop(int year, String crop) {
    return 'Cultura precedentă $year: $crop';
  }

  @override
  String get surveyAsLastYear => 'Ca anul trecut';

  @override
  String get surveyClear => 'Anulați selecția';

  @override
  String get surveyShortcutOpen => 'Deschise';

  @override
  String surveyShortcut(String name, int chosen, int total) {
    return '$name · $chosen/$total';
  }

  @override
  String surveyShortcutWithOpen(String name, int chosen, int total, int open) {
    return '$name · $chosen/$total · deschise: $open';
  }

  @override
  String surveyShortcutHint(int chosen, int total, int open) {
    return '$chosen din $total parcele selectate, încă deschise: $open';
  }

  @override
  String get surveyMarkOpen => 'deschis';

  @override
  String get surveyMarkDone => 'introdus';

  @override
  String get surveyMarkChosen => 'selectat';

  @override
  String surveyNoOutline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de parcele lipsesc de pe hartă. Arată în listă',
      few: '$count parcele lipsesc de pe hartă. Arată în listă',
      one: '1 parcelă lipsește de pe hartă. Arată în listă',
    );
    return '$_temp0';
  }

  @override
  String get surveyNoOutlineFilter => 'Doar parcele fără contur';

  @override
  String get surveyOverwriteTitle => 'Există deja date introduse';

  @override
  String surveyOverwriteBody(int count, int total, String value) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'La $count din $total parcele este deja introdus altceva. „Suprascrie” înlocuiește cu „$value”.',
      one:
          'La 1 din $total parcele este deja introdus altceva. „Suprascrie” înlocuiește cu „$value”.',
    );
    return '$_temp0';
  }

  @override
  String get surveyOverwrite => 'Suprascrie';

  @override
  String surveyOnlyEmpty(int count) {
    return 'Completează doar cele goale ($count)';
  }

  @override
  String get surveyNothingToChange => 'Este deja introdus peste tot.';

  @override
  String get surveyCropsNeedUpdate =>
      'Cultura se poate introduce aici abia după actualizarea serverului; până atunci în parcelă.';

  @override
  String get catchCropNone => 'Fără cultură intermediară';

  @override
  String get catchCropFrozen => 'neleguminoasă înghețată';

  @override
  String get catchCropAutumn => 'neleguminoasă încorporată toamna';

  @override
  String get catchCropSpring => 'neleguminoasă încorporată primăvara';

  @override
  String get catchCropLegumeFrozen => 'leguminoasă înghețată';

  @override
  String get catchCropLegumeAutumn => 'leguminoasă încorporată toamna';

  @override
  String get catchCropHalfLegumeSpring => '50% leguminoase încorporate primăvara';

  @override
  String get catchCropLegumeSpring => 'leguminoasă încorporată primăvara';

  @override
  String get catchCropFodder => 'neleguminoasă furajeră';

  @override
  String get catchCropLegumeFodder => 'leguminoasă furajeră';

  @override
  String get trainingBow => 'Arc (plat și semiarc)';

  @override
  String benchmarkOnlyTraining(String training) {
    return 'doar $training';
  }

  @override
  String benchmarkOthersShort(String median, int farms) {
    return 'alții mediana $median ($farms ferme)';
  }

  @override
  String get benchmarkTrainingHint =>
      'Rândurile „doar …” numără parcelele cu acest sistem de conducere în anul viticol (descrierea parcelei).';

  @override
  String get cadastreTitle => 'Parcele cadastrale';

  @override
  String get cadastreHint =>
      'Încărcați zone cadastrale sau reîncărcați-le după divizarea parcelelor';

  @override
  String get cadastreIntro =>
      'Parcelele cu contur provin de la oficiul de cadastru din Renania-Palatinat. Zonele din cererea de subvenții se încarcă automat. Aici încărcați altele sau aduceți starea actuală după divizarea parcelelor.';

  @override
  String get cadastreSearch => 'Căutați zona cadastrală';

  @override
  String get cadastreSearchHint => 'Scrieți numele și alegeți-l din listă';

  @override
  String get cadastreLoad => 'Încărcați';

  @override
  String get cadastreReload => 'Reîncărcați';

  @override
  String get cadastreNone => 'Nicio zonă cadastrală încărcată încă.';

  @override
  String cadastreStored(int count, String date) {
    return '$count parcele · la $date';
  }

  @override
  String cadastreResult(String name, int parcels, int removed) {
    return '$name: $parcels parcele încărcate, $removed nu mai există';
  }

  @override
  String get cadastreNotFound => 'Oficiul de cadastru nu cunoaște această zonă.';

  @override
  String get cadastreUnreachable =>
      'Oficiul de cadastru nu poate fi accesat acum. Încercați din nou mai târziu.';

  @override
  String get serverStorageBox => 'Hetzner Storage Box';

  @override
  String get serverOtherTarget => 'Altă destinație';

  @override
  String get serverBoxUser => 'Utilizatorul Storage Box';

  @override
  String get serverBoxUserHint => 'de ex. u12345, afișat la Storage Box în contul Hetzner';

  @override
  String get serverBoxPassword => 'Parola Storage Box';

  @override
  String get serverBoxHint =>
      'Mai întâi activați în contul Hetzner la Storage Box „SSH support” și „External reachability”. Serverul are nevoie de parolă o singură dată, pentru a-și depune cheia acolo. Parola nu este salvată.';

  @override
  String get serverBoxConnect => 'Conectați și faceți o copie de probă';

  @override
  String get serverBoxMissing => 'Introduceți utilizatorul și parola Storage Box.';

  @override
  String get serverUnavailable =>
      'Funcționează abia după ce asistentul rulează pe server (vezi mai sus).';

  @override
  String get serverRefresh => 'Reîncărcați';

  @override
  String get farmSwitchTitle => 'Fermă';

  @override
  String get farmAdd => 'Adaugă încă o fermă';

  @override
  String get farmAddHint =>
      'Scanați codul de conectare al celeilalte ferme. Ferma actuală rămâne conectată pe acest dispozitiv.';

  @override
  String farmPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de înregistrări netrimise',
      few: '$count înregistrări netrimise',
      one: '1 înregistrare netrimisă',
    );
    return '$_temp0';
  }

  @override
  String get farmSwitching => 'Se schimbă ferma …';

  @override
  String get farmSwitchBlocked => 'Terminați mai întâi lucrarea în curs, apoi schimbați ferma.';

  @override
  String farmAlreadyAdded(String farm) {
    return '$farm este deja conectată pe acest dispozitiv. Schimbați la Mai mult → Fermă.';
  }

  @override
  String farmRemovedRevoked(String farm) {
    return '$farm a deconectat acest dispozitiv. Datele acestei ferme au fost șterse de pe dispozitiv.';
  }

  @override
  String farmRemovedLoggedOut(String farm) {
    return 'Deconectat de la $farm.';
  }

  @override
  String logoutFarmBody(String farm) {
    return 'Datele $farm de pe acest dispozitiv vor fi șterse. Celelalte ferme rămân conectate.';
  }

  @override
  String get entryNotFound =>
      'Nu a fost găsit. Poate intrarea a fost ștearsă sau linkul este vechi.';

  @override
  String get entryNotFoundBack => 'Înapoi';

  @override
  String get errorInvalidInput =>
      'Serverul nu a acceptat datele. Verificați dacă un câmp este prea lung sau dacă un număr nu se potrivește.';

  @override
  String get errorModuleOff => 'Această funcție este dezactivată (Setări → Module).';

  @override
  String get errorDemoLocked => 'Această funcție este blocată în versiunea demo publică.';

  @override
  String get errorDemoFull => 'Demo-ul nu mai primește date astăzi. Încercați din nou mâine.';

  @override
  String get demoNotice =>
      'Demo public: nu introduceți date reale. Toți vizitatorii le văd, iar noaptea totul se resetează.';

  @override
  String get discardTitle => 'Renunțați la date?';

  @override
  String get discardBody => 'Ce ați introdus nu a fost încă salvat.';

  @override
  String get discardKeep => 'Continuați editarea';

  @override
  String get discardConfirm => 'Renunțați';

  @override
  String get plotYearInvalid => 'Introduceți un an între 1900 și 2100.';

  @override
  String get plotRowCountInvalid => 'Introduceți un număr întreg de la 1.';

  @override
  String get plotSpacingInvalid => 'Introduceți un număr în metri, de ex. 2,0.';

  @override
  String get plotAzimuthInvalid => 'Introduceți grade de la 0 până sub 360.';

  @override
  String get plotParcelsMissing => 'Alegeți cel puțin o parcelă cadastrală.';

  @override
  String get sprayValueTooLarge => 'Valoarea este foarte mare. Verificați-o.';

  @override
  String get liveNoTaskHint => 'Fără sarcină. Conducerea fermei poate adăuga sarcina mai târziu.';

  @override
  String get liveWhichTask => 'La ce lucrați?';

  @override
  String get workWithoutTask => 'Fără sarcină';

  @override
  String get liveNeedsRecordHint =>
      'Pentru această lucrare trebuie o evidență. Alegeți o sarcină sau creați una după lucru.';

  @override
  String get workAddTask => 'Creați o sarcină pentru aceasta';

  @override
  String get workBookedToTask => 'Sarcina a fost creată și lucrarea atribuită ei.';

  @override
  String get productAddNew => 'Adaugă unul nou';

  @override
  String get productAddOffline =>
      'Produsele noi se pot adăuga doar cu conexiune la server. Datele introduse se păstrează.';

  @override
  String get productDensity => 'Densitate (kg pe litru)';

  @override
  String get productDensityHint =>
      'Se găsește în fișa produsului, de ex. 1,28 pentru UAN. Folosită pentru a converti kg în litri.';

  @override
  String get productDensityMissing =>
      'Lipsește densitatea: kg nu se pot converti în litri, consumul nu se scade din stoc.';

  @override
  String get productDensityEnter => 'Introduceți densitatea';

  @override
  String get productDensityShort => 'Lipsește densitatea';

  @override
  String get productPiecesNoStock =>
      'Ținut la bucată: kg nu se pot converti, consumul nu se scade din stoc.';

  @override
  String get needTitle => 'Necesar de material';

  @override
  String get needOpenPlots => 'Pentru toate parcelele care nu au încă o înregistrare.';

  @override
  String get needNeeded => 'Necesar';

  @override
  String get needStock => 'În stoc';

  @override
  String get needOthers => 'Pentru alte sarcini deschise';

  @override
  String get needToBuy => 'De cumpărat';

  @override
  String get needEnough => 'Nimic, stocul ajunge';

  @override
  String get needOthersIncomplete =>
      'Lipsește aici necesarul altor fertilizări, pentru că lipsește densitatea.';

  @override
  String get fertStockUnit => 'Unitate în stoc';

  @override
  String get stockFromFertRecord => 'din înregistrarea fertilizării';

  @override
  String get priceTitle => 'Prețuri fixe';

  @override
  String get priceHint =>
      'Se aplică atât timp cât nu există o achiziție cu preț. Prețul de achiziție are mereu prioritate.';

  @override
  String get priceNone => 'Niciun preț fix introdus';

  @override
  String get priceMissing => 'Lipsește prețul';

  @override
  String get priceMissingHint =>
      'Fără preț, acest produs lipsește din costuri. Introduceți un preț fix sau înregistrați achiziția cu preț.';

  @override
  String get priceAdd => 'Adaugă preț';

  @override
  String get priceEdit => 'Modifică prețul';

  @override
  String get priceExists => 'Există deja un preț pentru această zi.';

  @override
  String needPackages(String quantity, int count, String size) {
    return '$quantity ($count × $size)';
  }

  @override
  String priceLabel(String unit) {
    return 'Preț (€ pe $unit)';
  }

  @override
  String reportProductsWithoutDensity(int count) {
    return 'Îngrășăminte fără densitate: $count, lipsesc cantitatea și costurile – costuri incomplete';
  }

  @override
  String get treatBranch => 'Pentru ce?';

  @override
  String treatHarvest(int year) {
    return 'Recolta $year';
  }

  @override
  String get treatMoreCrops => 'Altă cultură …';

  @override
  String treatNoneGrown(int year) {
    return 'Pentru recolta $year nu este introdusă nicio cultură pe vreun teren.';
  }

  @override
  String treatNoCrop(int year, String plots) {
    return 'Fără cultură pentru recolta $year, de aceea nu apar în selecție: $plots';
  }

  @override
  String get treatEnterCrops => 'Introdu culturile';

  @override
  String treatPlotMismatch(String plots) {
    return 'Nu se potrivește cu selecția de mai sus: $plots';
  }

  @override
  String treatProductMismatch(String products) {
    return 'Neomologat pentru cultura aleasă: $products';
  }

  @override
  String get treatRemove => 'Elimină';

  @override
  String treatCropChanged(String plot, String planned, String crop) {
    return '$plot: Era planificat pentru $planned, acum este $crop. Vă rugăm să verificați.';
  }

  @override
  String pickFitting(String crops) {
    return 'Doar omologate pentru $crops';
  }

  @override
  String get pickSome => 'neomologat pentru fiecare cultură aleasă';

  @override
  String get pickNone => 'neomologat pentru cultura aleasă';

  @override
  String get pickUnknown => 'omologarea pentru cultură neverificată';

  @override
  String get bbchPlanned => 'BBCH așteptat (opțional)';

  @override
  String get bbchPick => 'Alege stadiul BBCH';

  @override
  String get bbchScaleVine => 'Viță-de-vie';

  @override
  String get bbchScaleBeet => 'Sfeclă';

  @override
  String get bbchScaleRape => 'Rapiță';

  @override
  String get bbchScalePotato => 'Cartof';

  @override
  String get bbchScaleGeneral => 'Scală generală';

  @override
  String bbchScaleLabel(String scale) {
    return 'Scala: $scale';
  }

  @override
  String bbchNotListed(String code, String scale) {
    return '$code nu este descris în scala „$scale”.';
  }

  @override
  String bbchSeveral(String crop) {
    return 'Scala culturii cu cea mai mare suprafață ($crop). Stadiul este valabil pentru toate parcelele; stadiile diferite se înregistrează separat.';
  }

  @override
  String get bbchSource => 'După monografia BBCH (JKI 2018), prescurtat; descrieri în germană';

  @override
  String rulesCrop(String crop) {
    return 'Omologare pentru $crop';
  }

  @override
  String get rulesPick => 'Utilizare împotriva';

  @override
  String get rulesPickNone => 'neales';

  @override
  String get rulesDiffer => 'Depinde de dăunător, vă rugăm să alegeți:';

  @override
  String rulesMoreUses(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'și încă $count de utilizări',
      few: 'și încă $count utilizări',
      one: 'și încă 1 utilizare',
    );
    return '$_temp0';
  }

  @override
  String get rulesConditions => 'Condiții de utilizare';

  @override
  String get rulesConditionsMore => 'În funcție de utilizare se adaugă altele.';

  @override
  String rulesOther(int count) {
    return 'Alte cerințe ($count)';
  }

  @override
  String get rulesDetails => 'Toate detaliile';

  @override
  String rulesNoUse(String crop) {
    return 'Nu este omologată nicio utilizare pentru $crop.';
  }

  @override
  String rulesUnchecked(String what) {
    return 'Neverificat: $what';
  }

  @override
  String get rulesFooter =>
      'Decisivă este eticheta produsului. Nu se verifică niciodată: distanțele, regulile privind rotația culturilor și substanțele active, alte cerințe și tratamentele neînregistrate în aplicație.';

  @override
  String get uncheckedUses => 'omologarea (fără date BVL despre utilizări)';

  @override
  String get uncheckedCrop => 'parcele fără cultură';

  @override
  String get uncheckedDose => 'doza (fără valoare comparabilă)';

  @override
  String get uncheckedStage => 'stadiul BBCH (neintrodus)';

  @override
  String get uncheckedCount => 'numărul de tratamente (fără maxim în date)';

  @override
  String get uncheckedHistory =>
      'numărul și intervalul tratamentelor (înregistrările nu sunt disponibile aici)';

  @override
  String get uncheckedInterval => 'intervalul dintre tratamente';

  @override
  String get uncheckedPerInfestation => 'maximul pe infestare';

  @override
  String get uncheckedPerYear => 'cantitatea maximă pe cultură sau an';

  @override
  String get uncheckedDate => 'cerință cu dată';

  @override
  String get aspectDose => 'doza';

  @override
  String get aspectStage => 'BBCH';

  @override
  String get aspectCount => 'numărul de tratamente';

  @override
  String get aspectInterval => 'intervalul';

  @override
  String get aspectCalendar => 'perioada';

  @override
  String warnCount(String product, int count, int max, String plots) {
    return '$product: Cu acesta sunt $count tratamente, omologate cel mult $max ($plots). Se numără doar ce este înregistrat în aplicație.';
  }

  @override
  String warnInterval(String product, String interval, String plots) {
    return '$product: Intervalul minim de $interval față de alt tratament înregistrat nu este respectat ($plots).';
  }

  @override
  String warnClosed(String product, String code, String text) {
    return '$product: Ziua este în perioada interzisă. $code: $text';
  }

  @override
  String warnConditional(String product, String code, String text) {
    return '$product: Vă rugăm să verificați dacă se aplică suprafeței. $code: $text';
  }

  @override
  String warnDepends(String product, String aspects) {
    return '$product: Nu este omologat astfel pentru orice dăunător ($aspects). Vă rugăm să alegeți utilizarea la produs.';
  }

  @override
  String useCount(int count) {
    return 'max. $count pe cultură sau an';
  }

  @override
  String usePerInfestation(int count) {
    return 'max. $count pe infestare';
  }

  @override
  String useMaxAmount(String amount) {
    return 'max. $amount pe cultură sau an';
  }

  @override
  String get useAnyStage => 'BBCH nespecificat';

  @override
  String get sourceBbch => 'Stadii BBCH';

  @override
  String get fertSkippedAsk =>
      'Se potrivesc mai multe intrări. Vă rugăm să alegeți și să creați unitatea:';

  @override
  String get fertSkippedCreate => 'Creează';

  @override
  String get fertSkippedCreated => 'Creat';

  @override
  String fertNeedsMissing(int count, int year) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mai lipsesc $count de unități din anul de recoltă $year',
      few: 'Mai lipsesc $count unități din anul de recoltă $year',
      one: 'Mai lipsește 1 unitate din anul de recoltă $year',
    );
    return '$_temp0';
  }

  @override
  String get fertNeedsMissingConfirm =>
      'Preluați aceste unități? Cele existente rămân neschimbate.';

  @override
  String get purposeTitle => 'Scopul culturii';

  @override
  String get purposeNone => 'Nespecificat';

  @override
  String get purposeMissing => 'Scopul culturii nespecificat';

  @override
  String get purposeHint =>
      'Unele produse sunt omologate doar pentru un anumit scop. Fără această informație aplicația nu poate verifica.';

  @override
  String get purposeGrain => 'Pentru boabe';

  @override
  String get purposeMaizeGrain => 'Porumb boabe';

  @override
  String get purposeMaizeSilage => 'Porumb siloz';

  @override
  String get purposeMaizeFeed => 'Porumb furajer';

  @override
  String get purposeSilage => 'Pentru siloz';

  @override
  String get purposeCcm => 'Corn-Cob-Mix (CCM)';

  @override
  String get purposeForage => 'Furaj';

  @override
  String get purposeBiofuel => 'Biocombustibil';

  @override
  String get purposeSeed => 'Producere de sămânță';

  @override
  String get purposeSeedPotato => 'Cartof de sămânță';

  @override
  String get purposeWare => 'Cartof de consum';

  @override
  String get purposeProcessing => 'Cartof pentru industrie';

  @override
  String get purposeStarch => 'Cartof pentru amidon';

  @override
  String get purposeQualityAb => 'Grâu de calitate A/B';

  @override
  String get purposeQualityC => 'Grâu de calitate C';

  @override
  String get purposeQualityE => 'Grâu de calitate E';

  @override
  String get purposeBrewing => 'Pentru bere';

  @override
  String get purposeWholecrop => 'Siloz din plante întregi';

  @override
  String get purposeOil => 'Pentru semințe/ulei';

  @override
  String get purposeFibre => 'Pentru fibre';

  @override
  String get purposeWine => 'Struguri de vin';

  @override
  String usePurpose(String purposes) {
    return 'Scop: $purposes';
  }

  @override
  String get uncheckedPurpose => 'scopul culturii (nespecificat la cultura parcelei)';

  @override
  String get uncheckedPurposeUnclear =>
      'scopul culturii (datele BVL nu spun clar dacă se potrivește)';

  @override
  String get uncheckedPurposeData => 'scopul culturii (încă nu este în datele produselor)';

  @override
  String warnPurpose(String product, String plots, String limits) {
    return '$product: neomologat pentru scopul culturii de pe $plots. În date: $limits.';
  }

  @override
  String get settingsTitle => 'Setări';

  @override
  String get settingsSectionAccount => 'Contul meu';

  @override
  String get settingsSectionWork => 'Lucru și liste';

  @override
  String get settingsSectionConnections => 'Conexiuni și server';

  @override
  String get settingsFarm => 'Datele fermei';

  @override
  String get settingsFarmHint => 'Nume, adresă, viticultură sau culturi de câmp';

  @override
  String get settingsModulesHint => 'Afișați sau ascundeți zonele folosite de fermă';

  @override
  String get settingsUsersHint => 'Adăugați angajați, conectați și deconectați telefoane';

  @override
  String get settingsWorkTypesHint => 'Ce lucrări pot fi alese';

  @override
  String get settingsAlertSubtypesHint => 'Ce se poate alege la introducerea unei semnalări';

  @override
  String get settingsCostRatesHint => 'Cost pe oră pentru persoane și utilaje';

  @override
  String get settingsResearchHint => 'Participați, vizualizați sau încheiați';

  @override
  String get settingsGuidance => 'Sistem de ghidare';

  @override
  String get settingsMapsHint => 'Pentru parcele fără semnal';

  @override
  String get settingsConnectorHint => 'Claude sau ChatGPT cu abonament propriu';

  @override
  String get settingsSourcesHint => 'De unde provin hărțile și datele oficiale';

  @override
  String get settingsChecklistHint => 'Primii pași din nou pe pagina de prezentare';

  @override
  String get settingsAdvanced => 'Avansat';

  @override
  String get settingsAdvancedHint => 'Valori tehnice de care aproape nimeni nu are nevoie';

  @override
  String get settingsAdvancedNote =>
      'Modificați doar dacă știți ce faceți. Valorile implicite se potrivesc majorității fermelor.';

  @override
  String get settingsGpsHint => 'Când este recunoscută o parcelă, înregistrare pentru studiu';

  @override
  String get gpsMaxAccuracyHint =>
      'Punctele mai imprecise nu contează. Mai mare: mai multe puncte, dar mai grosier.';

  @override
  String get gpsBufferHint =>
      'Până la această distanță de margine se consideră tot parcela, de ex. la întoarcere.';

  @override
  String get gpsEnterPointsHint => 'Atâtea puncte consecutive în parcelă până este recunoscută.';

  @override
  String get gpsEnterDwellHint =>
      'Atât timp în parcelă până este recunoscută. Trecerea pe lângă ea nu contează.';

  @override
  String get gpsExitAfterHint => 'Atât timp în afara parcelei până se consideră părăsită.';

  @override
  String get gpsIntervalHint => 'Mai scurt: traseu mai exact, dar mai multă baterie.';

  @override
  String get gpsDistanceHint =>
      'Cel târziu după această distanță apare un punct nou. 0 dezactivează.';

  @override
  String gpsDefaultValue(String value) {
    return 'Implicit: $value';
  }

  @override
  String get gpsDefaults => 'Introduceți valorile implicite';

  @override
  String get gpsDefaultsEntered =>
      'Valorile implicite au fost introduse. Salvați pentru a le aplica.';

  @override
  String get listNoMatch => 'Nicio înregistrare nu corespunde selecției.';

  @override
  String get plotsIntro => 'Aici apar viile și câmpurile dvs., cu hartă.';

  @override
  String get plotsIntroOthers => 'Parcelele apar aici după ce le adaugă conducerea fermei.';

  @override
  String get tasksIntro => 'Aici planificați lucrări: ce, pe ce parcelă, până când și cine.';

  @override
  String get tasksIntroOthers => 'Sarcinile dvs. apar aici după ce le adaugă conducerea fermei.';

  @override
  String get workIntro => 'Aici apare ce s-a făcut: cine, când și pe ce parcelă.';

  @override
  String get applIntro =>
      'Aici apare fiecare stropire efectuată, cu produse, cantitate și parcele.';

  @override
  String get productsIntro => 'Aici apar produsele și îngrășămintele folosite de fermă.';

  @override
  String get machinesIntro => 'Aici apar tractoarele și utilajele cu ore, defecte și întreținere.';

  @override
  String get exportShort => 'Exportați';

  @override
  String get selectSearch => 'Căutare';

  @override
  String selectNoMatch(String query) {
    return 'Nu s-a găsit nimic pentru „$query”.';
  }

  @override
  String get selectMissing => 'Nu mai este în listă';

  @override
  String get materialsTitle => 'Produse și cantități';

  @override
  String get materialsHint =>
      'Poate rămâne gol. Ce scrieți aici văd toți în sarcină, iar în înregistrare este deja completat.';

  @override
  String get materialsAddFertiliser => 'Adaugă îngrășământ';

  @override
  String materialsLikeLast(String date) {
    return 'Ca data trecută ($date)';
  }

  @override
  String materialsSkipped(String products) {
    return 'Nu s-au preluat, pentru că nu mai sunt active: $products';
  }

  @override
  String get materialsInactive => 'Acest produs nu mai este activ.';

  @override
  String materialsNoCrop(String plots) {
    return 'Nicio cultură introdusă, de aceea neverificate: $plots';
  }

  @override
  String get materialsDropTitle => 'Eliminați produsele?';

  @override
  String materialsDropBody(String products) {
    return 'Produsele și cantitățile introduse nu se potrivesc cu noul tip de lucrare: $products';
  }

  @override
  String get materialsDrop => 'Elimină și schimbă';

  @override
  String get materialsErrorProduct =>
      'Un produs nu mai există sau nu mai este activ. Alegeți altul.';

  @override
  String get materialsErrorFertiliser =>
      'La fertilizare se folosesc doar îngrășăminte. Eliminați celălalt produs.';

  @override
  String get materialsErrorWorkType =>
      'Acest tip de lucrare nu are produse. Verificați tipul de lucrare.';

  @override
  String get taskVersionConflict => 'Cineva a modificat sarcina între timp. Reîncărcați.';

  @override
  String get taskDraft => 'Ciornă';

  @override
  String get taskDraftHint =>
      'O ciornă este văzută doar de conducerea fermei. Ceilalți o văd abia după aprobare.';

  @override
  String get taskDrafts => 'Ciorne';

  @override
  String taskDraftsAll(int count) {
    return 'Toate ciornele ($count)';
  }

  @override
  String get taskReleased => 'Sarcina a fost aprobată';

  @override
  String get taskMoreShareStage => 'partea tratată, BBCH';

  @override
  String get taskMoreShare => 'partea tratată';

  @override
  String bbchExpected(String stage) {
    return 'Era așteptat BBCH $stage.';
  }

  @override
  String get reportSeasonLabel => 'Sezon';

  @override
  String get taskFinish => 'Efectuat';

  @override
  String get finishPlotsPick => 'Alegeți parcelele terminate';

  @override
  String finishPlotsNone(int count) {
    return 'Care dintre parcelele deschise ($count) sunt terminate?';
  }

  @override
  String finishPlotsAll(int count) {
    return 'Toate parcelele deschise ($count)';
  }

  @override
  String workTaskPlotsPick(int count) {
    return 'Alegeți din parcelele deschise ale sarcinii ($count)';
  }

  @override
  String get finishTimesPerPlot => 'Introduceți orele pe parcelă';

  @override
  String get finishWithoutRecord => 'Salvați fără evidență';

  @override
  String get finishNextSpray => 'Urmează evidența: BBCH, începutul și ce mai lipsește.';

  @override
  String get finishNextFertiliser => 'Urmează evidența: îngrășământul și cantitatea.';

  @override
  String get workTabOpen => 'Deschise';

  @override
  String get workTabDone => 'Efectuate';

  @override
  String workTaskOf(String title) {
    return 'Sarcină: $title';
  }

  @override
  String get harvestTitle => 'Recoltă';

  @override
  String get harvestModuleHint =>
      'Înregistrarea transporturilor cu greutate și recolta fiecărei parcele';

  @override
  String get harvestAdd => 'Înregistrează transport';

  @override
  String get harvestEdit => 'Modifică transportul';

  @override
  String get harvestEditHint => 'Transportul vechi rămâne ca stornare.';

  @override
  String get harvestGone => 'Acest transport a fost deja modificat sau șters.';

  @override
  String get harvestDelete => 'Șterge transportul';

  @override
  String get harvestDeleteHint => 'Transportul este stornat și nu mai contează.';

  @override
  String get harvestLoads => 'Transporturi';

  @override
  String harvestLoadsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de transporturi',
      few: '$count transporturi',
      one: '1 transport',
    );
    return '$_temp0';
  }

  @override
  String harvestLoadNumber(int number) {
    return 'Transportul $number';
  }

  @override
  String get harvestEmpty => 'Nu există încă transporturi pentru acest an de recoltă.';

  @override
  String get harvestFrom => 'De pe care parcele';

  @override
  String harvestSameAsLast(String plots) {
    return 'Ca la ultimul transport: $plots';
  }

  @override
  String get harvestWhole => 'Toată';

  @override
  String get harvestPercent => 'Procent';

  @override
  String get harvestRows => 'Rânduri';

  @override
  String get harvestPercentOfPlot => 'Parte din parcelă';

  @override
  String get harvestRowsCount => 'Rânduri recoltate';

  @override
  String get harvestRowsTotal => 'Rânduri în total';

  @override
  String get harvestPercentInvalid => 'Peste 0, până la 100';

  @override
  String get harvestRowsInvalid => 'Peste 0, cel mult toate rândurile';

  @override
  String get harvestRowsTotalInvalid => 'Introdu un număr întreg';

  @override
  String harvestPartArea(String area) {
    return 'Recoltat: $area';
  }

  @override
  String get harvestFinished => 'Recoltare încheiată';

  @override
  String get harvestFinishedHint =>
      'Abia atunci producția la hectar se calculează pentru toată parcela.';

  @override
  String get harvestWeight => 'Greutate';

  @override
  String get harvestNetOnly => 'Doar net';

  @override
  String get harvestFullEmpty => 'Plin și gol';

  @override
  String get harvestNet => 'Greutate netă';

  @override
  String get harvestGross => 'Cântărit plin';

  @override
  String get harvestTare => 'Cântărit gol';

  @override
  String harvestNetIs(String weight) {
    return 'Net: $weight';
  }

  @override
  String get harvestWeightInvalid => 'Introdu greutatea în kg';

  @override
  String get harvestTareInvalid => 'Trebuie să fie mai mică decât cântărit plin';

  @override
  String get harvestMoreLoads => 'Alt transport de pe aceleași parcele';

  @override
  String get harvestMoreLoadsHint =>
      'Toate transporturile de aici provin împreună de pe parcelele și părțile de mai sus.';

  @override
  String harvestLoadRemove(int number) {
    return 'Elimină transportul $number';
  }

  @override
  String harvestTotal(String weight) {
    return 'Împreună: $weight';
  }

  @override
  String get harvestOechsle => 'Oechsle';

  @override
  String get harvestMoisture => 'Umiditate';

  @override
  String get harvestProtein => 'Proteine';

  @override
  String get harvestSugar => 'Conținut de zahăr';

  @override
  String get harvestValueInvalid => 'Verifică numărul';

  @override
  String get harvestSplit => 'Împărțirea pe parcele';

  @override
  String get harvestSplitArea => 'După suprafață';

  @override
  String get harvestSplitManual => 'Introduc eu';

  @override
  String get harvestSplitAreaHint =>
      'Estimat după suprafața recoltată. Producția reală a fiecărei parcele poate diferi.';

  @override
  String harvestSplitLeft(String weight) {
    return 'Rămas de împărțit: $weight';
  }

  @override
  String harvestSplitOver(String weight) {
    return 'Împărțit prea mult: $weight';
  }

  @override
  String get harvestDay => 'Ziua recoltării';

  @override
  String get harvestWhen => 'Când';

  @override
  String get harvestBuyer => 'Cumpărător';

  @override
  String get harvestTicket => 'Nr. aviz de livrare';

  @override
  String get harvestMoreContents => 'Cumpărător, notă';

  @override
  String get harvestSaveNext => 'Salvează și următorul transport';

  @override
  String harvestSavedNext(String weight) {
    return 'Salvat: $weight. Introdu următorul transport.';
  }

  @override
  String get harvestYield => 'Producție';

  @override
  String get harvestAmount => 'Cantitate';

  @override
  String get harvestArea => 'Suprafață recoltată';

  @override
  String get harvestProvisional => 'provizoriu';

  @override
  String get harvestEstimated => 'estimat';

  @override
  String get harvestLegend =>
      'Provizoriu: parcela nu este încă marcată ca recoltată. Estimat: un transport a venit de pe mai multe parcele și a fost împărțit după suprafață.';

  @override
  String get harvestVineyards => 'Vii';

  @override
  String get harvestFields => 'Culturi arabile';

  @override
  String get harvestNoVariety => 'Fără soi';

  @override
  String get harvestNoCrop => 'Fără cultură';

  @override
  String get harvestAllYears => 'Toți anii';

  @override
  String harvestSeasonHeader(String year) {
    return 'Recolta $year';
  }

  @override
  String get harvestOpen => 'Totul despre recoltă';
}
