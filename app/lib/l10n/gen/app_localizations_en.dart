// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Open-Schlagkartei';

  @override
  String get loading => 'Loading …';

  @override
  String get save => 'Save';

  @override
  String get formMore => 'More details';

  @override
  String get fertFertiliserMoreContents => 'Active, note';

  @override
  String get fertNeedMoreContents => 'Determined on, own values, note';

  @override
  String get applMoreContents => 'Pest, plant height, note';

  @override
  String formCheck(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Please check $count more entries, they are marked in red.',
      one: 'Please check one more entry, it is marked in red.',
    );
    return '$_temp0';
  }

  @override
  String get formWhenWho => 'When and who';

  @override
  String get formWhen => 'When';

  @override
  String get dayToday => 'Today';

  @override
  String get dayYesterday => 'Yesterday';

  @override
  String get dayTomorrow => 'Tomorrow';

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
  String get loginUsernameMissing => 'Please enter your username.';

  @override
  String get loginPasswordMissing => 'Please enter your password.';

  @override
  String get passwordShow => 'Show password';

  @override
  String get passwordHide => 'Hide password';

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
  String get adminUsersTitle => 'People and devices';

  @override
  String get adminAddUser => 'Add person';

  @override
  String get adminDisplayName => 'Name';

  @override
  String get adminNameRequired => 'Please enter a name';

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
  String adminDeviceTokenReused(String time) {
    return 'On $time an old sign-in of this device was used. If the device may be lost or copied: revoke it and sign it in again.';
  }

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
  String get plotsFilter => 'Filter';

  @override
  String get plotsFilterShow => 'Show';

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
  String get plotAdd => 'Add plot';

  @override
  String get plotNeedsReview => 'Check outline';

  @override
  String get plotNeedsReviewHint =>
      'Only part of a cadastral parcel belongs to this plot. Please trace the outline on the map.';

  @override
  String get plotStatusCleared => 'fallow (cleared)';

  @override
  String get plotFallow => 'Fallow';

  @override
  String get plotFallowHint =>
      'Cleared but not yet replanted. The plot can still be chosen but leaves the variety and planting groups.';

  @override
  String get plotName => 'Name';

  @override
  String get plotFieldName => 'Gewann (field name)';

  @override
  String get plotFieldNameOptional => 'Field name (optional)';

  @override
  String get plotUnitName => 'Unit name';

  @override
  String get plotKind => 'Use';

  @override
  String get plotVariety => 'Variety';

  @override
  String get plotVarietyNone => 'none';

  @override
  String get plotVarietySearch => 'Search variety';

  @override
  String get plotVarietyOwn => 'On the farm';

  @override
  String get plotVarietyMore => 'More varieties';

  @override
  String plotVarietyNewWhite(String name) {
    return 'Add “$name” as a white variety';
  }

  @override
  String plotVarietyNewRed(String name) {
    return 'Add “$name” as a red variety';
  }

  @override
  String get plotRootstock => 'Rootstock';

  @override
  String get plotPlantingYear => 'Planting year';

  @override
  String get plotRowCount => 'Rows';

  @override
  String get plotRowSpacing => 'Row spacing (m)';

  @override
  String get plotVineSpacing => 'Vine spacing (m)';

  @override
  String get plotRowAzimuth => 'Row direction (°)';

  @override
  String plotCropIn(int season) {
    return 'Crop $season';
  }

  @override
  String get plotCropNone => 'not entered';

  @override
  String get plotNotes => 'Notes';

  @override
  String get plotMoreContents => 'Rootstock, rows and spacing';

  @override
  String get plotStatus => 'Status';

  @override
  String get plotAreaCalc => 'Area (measured)';

  @override
  String get plotAreaOfficial => 'Area (cadastre)';

  @override
  String get plotValidFrom => 'Valid since';

  @override
  String get plotParcels => 'Parcels';

  @override
  String get plotNoParcels => 'No cadastral parcels assigned.';

  @override
  String get plotCrops => 'Crops per year';

  @override
  String get plotAddCrop => 'Enter crop';

  @override
  String get plotCropSeason => 'Harvest year';

  @override
  String get plotCropName => 'Crop';

  @override
  String get cropSearch => 'Search crop or EPPO code';

  @override
  String get cropSearchBvl => 'More crops (BVL)';

  @override
  String get cropSearchBvlFailed => 'More crops cannot be searched right now.';

  @override
  String get cropSearchNone => 'No crop found';

  @override
  String get cropGroupCereals => 'Cereals';

  @override
  String get cropGroupMaize => 'Maize';

  @override
  String get cropGroupRootCrops => 'Root crops';

  @override
  String get cropGroupOilseeds => 'Oilseeds';

  @override
  String get cropGroupLegumes => 'Legumes';

  @override
  String get cropGroupForage => 'Forage and grassland';

  @override
  String get cropGroupOther => 'Other crops';

  @override
  String get plotEdit => 'Edit details';

  @override
  String get plotEditParcels => 'Edit cadastral parcels';

  @override
  String get plotEditOutline => 'Edit outline';

  @override
  String get plotNewPeriod => 'New period';

  @override
  String get plotNewPeriodHint =>
      'For clearing, replanting or a changed area. The previous state is kept for old entries.';

  @override
  String get plotNewPeriodFrom => 'New period from';

  @override
  String get parcelDistrict => 'District';

  @override
  String get parcelDistrictSearch => 'Search district';

  @override
  String get parcelNumber => 'Parcel';

  @override
  String get parcelNumbers => 'Parcel numbers';

  @override
  String get parcelNumbersHint => 'e.g. 447, 448, 1230/2';

  @override
  String get parcelLookup => 'Look up parcels';

  @override
  String get parcelDistrictMissing => 'Please choose a district from the list.';

  @override
  String get parcelNumbersMissing => 'Please enter parcel numbers.';

  @override
  String get parcelShareInvalid => 'Please enter a number above 0.';

  @override
  String parcelShareOf(String share, String total) {
    return '$share of $total';
  }

  @override
  String parcelNotFound(String numbers) {
    return 'Not found in the cadastre: $numbers';
  }

  @override
  String get parcelShare => 'Share (m²)';

  @override
  String get parcelArea => 'Parcel (m²)';

  @override
  String get parcelSite => 'Site';

  @override
  String get parcelOwned => 'Owned';

  @override
  String get parcelLeased => 'Leased';

  @override
  String get parcelCooperative => 'ZGM';

  @override
  String get parcelPartial => 'Part of the parcel';

  @override
  String get parcelRemove => 'Remove';

  @override
  String get outlineTitle => 'Edit outline';

  @override
  String get outlineHelpEdit =>
      'Drag the points. Tapping a midpoint adds a point, a long press deletes it.';

  @override
  String get outlineHelpDraw => 'Tap the points of the new outline on the map one after another.';

  @override
  String get outlineDraw => 'Draw anew';

  @override
  String get outlineUndo => 'Remove last point';

  @override
  String get outlineReset => 'Reset to cadastral parcels';

  @override
  String get outlineTooFewPoints => 'An outline needs at least three points.';

  @override
  String get saved => 'Saved.';

  @override
  String get add => 'Add';

  @override
  String get versionConflict => 'Someone has changed the plot in the meantime. Please reload.';

  @override
  String get plotGroupVersionConflict =>
      'Someone changed the group in the meantime. Please reload.';

  @override
  String get yes => 'yes';

  @override
  String get no => 'no';

  @override
  String get productsTitle => 'Products';

  @override
  String get productsEmpty => 'No products in the list yet.';

  @override
  String get productsSearch => 'Search products';

  @override
  String get productKind => 'Type';

  @override
  String get productKindPpp => 'Plant protection';

  @override
  String get productKindFertilizer => 'Fertiliser';

  @override
  String get productKindOther => 'Other';

  @override
  String get productUnit => 'Unit';

  @override
  String get productUnitL => 'l';

  @override
  String get productUnitKg => 'kg';

  @override
  String get productUnitPcs => 'pcs';

  @override
  String get productName => 'Name';

  @override
  String get productRegistrationNumber => 'Registration number';

  @override
  String get productManufacturer => 'Manufacturer';

  @override
  String get productNotes => 'Notes';

  @override
  String get productActiveSubstances => 'Active substances';

  @override
  String get productAdd => 'Add product';

  @override
  String get productAddFromBvl => 'From the BVL database';

  @override
  String get productAddManual => 'Create own product';

  @override
  String get productEdit => 'Edit';

  @override
  String get productDeactivate => 'Remove from list';

  @override
  String productDeactivateConfirm(String name) {
    return 'Remove “$name” from the list? Existing records are kept.';
  }

  @override
  String productAuthorizedUntil(String date) {
    return 'Authorised until $date';
  }

  @override
  String productUseBy(String date) {
    return 'Authorisation ended, use by $date';
  }

  @override
  String get productNotUsable => 'Must no longer be applied';

  @override
  String get productUnknown => 'No longer in the BVL database';

  @override
  String get productOwn => 'Own product';

  @override
  String get productUses => 'Uses for your crops';

  @override
  String get productNoUses => 'No use is authorised for your crops.';

  @override
  String get productRestrictions => 'Conditions of the product';

  @override
  String get productExists => 'The product is already in the list.';

  @override
  String get productRegistrationRequired => 'Plant protection products need a registration number.';

  @override
  String get productNameRequired => 'Please enter a name.';

  @override
  String get productVersionConflict =>
      'Someone changed the product in the meantime. Please reload.';

  @override
  String useStage(String from, String to) {
    return 'BBCH $from to $to';
  }

  @override
  String get useDose => 'Dose';

  @override
  String useWater(String range) {
    return 'Water $range';
  }

  @override
  String useApplications(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'at most $count applications per crop or year',
      one: 'at most 1 application per crop or year',
    );
    return '$_temp0';
  }

  @override
  String useInterval(String range) {
    return 'Interval $range';
  }

  @override
  String get useWaitingPeriod => 'Pre-harvest interval';

  @override
  String useWaitingDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String useExcluded(String name) {
    return 'except $name';
  }

  @override
  String get usePests => 'Pests';

  @override
  String get useRestrictions => 'Conditions';

  @override
  String useDistance(String distance) {
    return '$distance m';
  }

  @override
  String get bvlSearchTitle => 'BVL database';

  @override
  String get bvlSearchHint => 'Name or registration number';

  @override
  String bvlStatus(String date) {
    return 'BVL data of $date';
  }

  @override
  String get bvlNotLoaded =>
      'The BVL data is not loaded yet. The server fetches it within the next minutes.';

  @override
  String bvlFarmUses(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count uses for your crops',
      one: '1 use for your crops',
      zero: 'no use for your crops',
    );
    return '$_temp0';
  }

  @override
  String get bvlInList => 'In the list';

  @override
  String get bvlAdd => 'Add to list';

  @override
  String get bvlNoResults => 'Nothing found.';

  @override
  String get bvlSource => 'Data: Federal Office of Consumer Protection and Food Safety (BVL)';

  @override
  String get navPlots => 'Plots';

  @override
  String get navProducts => 'Products';

  @override
  String productPackageSize(String unit) {
    return 'Package size ($unit, optional)';
  }

  @override
  String get productPackageSizeHint => 'e.g. 5 for a 5 l can';

  @override
  String get stockTitle => 'Stock';

  @override
  String stockInStore(String quantity) {
    return '$quantity in stock';
  }

  @override
  String get stockMovements => 'Bookings';

  @override
  String stockQuantity(String quantity) {
    return 'In stock: $quantity';
  }

  @override
  String get stockNegative => 'Stock is negative – please check purchases and inventory.';

  @override
  String get stockPurchase => 'Purchase';

  @override
  String get stockConsumption => 'Consumption';

  @override
  String get stockInventory => 'Inventory';

  @override
  String get stockGiveBack => 'Return to dealer';

  @override
  String get stockDisposal => 'Disposal';

  @override
  String get stockEmpty => 'No bookings yet.';

  @override
  String get stockDate => 'Date';

  @override
  String get stockPackageCount => 'Number of packages';

  @override
  String stockPackageSize(String unit) {
    return 'Package size ($unit)';
  }

  @override
  String stockAmount(String unit) {
    return 'Quantity ($unit)';
  }

  @override
  String stockTotal(String quantity) {
    return 'Quantity: $quantity';
  }

  @override
  String stockUnitPrice(String unit) {
    return 'Price per $unit in € (optional)';
  }

  @override
  String get stockNotes => 'Note (optional)';

  @override
  String stockCounted(String unit) {
    return 'Counted stock ($unit)';
  }

  @override
  String stockBooked(String quantity) {
    return 'According to bookings: $quantity';
  }

  @override
  String stockDifference(String quantity) {
    return 'Correction: $quantity';
  }

  @override
  String get stockNoDifference => 'Stock matches, nothing will be booked.';

  @override
  String get stockInvalidNumber => 'Please enter a number greater than 0.';

  @override
  String get stockInvalidCount => 'Please enter a whole number from 1.';

  @override
  String get stockInvalidPrice => 'Please enter a price from 0.';

  @override
  String get stockBook => 'Book';

  @override
  String get stockBookedSnack => 'Booked.';

  @override
  String get stockReverse => 'Reverse';

  @override
  String stockReverseConfirm(String text) {
    return 'Reverse the booking “$text”? It stays visible, struck through.';
  }

  @override
  String get stockReversal => 'Reversal';

  @override
  String get stockReversed => 'reversed';

  @override
  String get stockPending => 'Not sent yet';

  @override
  String stockRejected(String reason) {
    return 'Rejected by the server: $reason';
  }

  @override
  String stockCountedText(String quantity) {
    return 'counted $quantity';
  }

  @override
  String stockPackagesText(int count, String size) {
    return '$count × $size';
  }

  @override
  String stockPriceText(String price, String unit) {
    return '€$price/$unit';
  }

  @override
  String get sprayRelease => 'Release';

  @override
  String get sprayPlots => 'Plots';

  @override
  String get sprayPlotsChoose => 'Choose plots';

  @override
  String sprayProductRemove(String product) {
    return 'Remove $product';
  }

  @override
  String sprayPlotsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count plots',
      one: '1 plot',
    );
    return '$_temp0';
  }

  @override
  String get sprayPlotsRequired => 'Please choose at least one plot.';

  @override
  String get sprayShare => 'Treated share (%)';

  @override
  String get sprayShareHint => 'e.g. 33 for the under-vine strip';

  @override
  String get sprayShareInvalid => 'Please enter 1 to 100.';

  @override
  String get sprayWater => 'Water (l/ha)';

  @override
  String get sprayTank => 'Tank volume (l)';

  @override
  String get sprayProducts => 'Products';

  @override
  String get sprayProductAdd => 'Add product';

  @override
  String get sprayProductsRequired => 'Please add at least one product.';

  @override
  String sprayDose(String unit) {
    return 'Dose ($unit/ha)';
  }

  @override
  String get sprayAuthorisedDoses => 'Authorised:';

  @override
  String get sprayNotes => 'Note (optional)';

  @override
  String sprayTotalArea(String area) {
    return 'Treated area: $area';
  }

  @override
  String sprayShareText(String pct) {
    return 'Share $pct %';
  }

  @override
  String sprayWaterTotal(String quantity) {
    return 'Water in total: $quantity';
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
      other: '$count fillings',
      one: '1 filling',
      zero: 'No filling',
    );
    return '$_temp0';
  }

  @override
  String sprayFill(int n, String water) {
    return 'Filling $n: $water water';
  }

  @override
  String sprayFillRest(String water) {
    return 'Rest filling: $water water';
  }

  @override
  String get sprayWarnings => 'Notes';

  @override
  String sprayWarnNotUsable(String product) {
    return '$product: no valid authorisation.';
  }

  @override
  String sprayWarnDose(String product, String dose, String max) {
    return '$product: dose $dose is above the authorised maximum $max.';
  }

  @override
  String sprayWarnCrop(String product, String plots) {
    return '$product: not authorised for the crop of $plots.';
  }

  @override
  String sprayWarnStock(String product, String needed, String available) {
    return '$product: $needed needed, $available in stock.';
  }

  @override
  String get sprayPickProduct => 'Choose product';

  @override
  String get sprayUnknown => 'Unknown';

  @override
  String get sprayDone => 'Done';

  @override
  String get sprayPlotsSearch => 'Search plots';

  @override
  String get plotPickMap => 'Map';

  @override
  String get plotPickList => 'List';

  @override
  String get plotPickTapHint => 'Tap plots on the map';

  @override
  String get plotPickNone => 'No plot chosen yet';

  @override
  String plotPickSummary(int count, String area) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count plots · $area',
      one: '1 plot · $area',
    );
    return '$_temp0';
  }

  @override
  String get plotGroups => 'Groups';

  @override
  String get plotGroupsTitle => 'Plot groups';

  @override
  String get plotGroupsEmpty => 'No groups yet.';

  @override
  String get plotGroupAdd => 'New group';

  @override
  String get plotGroupEdit => 'Edit group';

  @override
  String get plotGroupName => 'Name';

  @override
  String get plotGroupNameRequired => 'Please enter a name.';

  @override
  String get plotGroupColor => 'Colour';

  @override
  String get plotGroupPlots => 'Plots of the group';

  @override
  String get plotGroupDelete => 'Delete group';

  @override
  String plotGroupDeleteConfirm(String name) {
    return 'Delete the group “$name”? The plots are kept.';
  }

  @override
  String get plotGroupExists => 'A group with this name already exists.';

  @override
  String get plotGroupFilterAll => 'All groups';

  @override
  String get plotGroupsHint => 'Tap a group to choose all its plots, tap again to remove them.';

  @override
  String plotGroupNewPlanting(String year) {
    return 'Planted this year ($year)';
  }

  @override
  String plotGroupLastPlanting(String year) {
    return 'Planted last year ($year)';
  }

  @override
  String get plotGroupsOwn => 'Own groups';

  @override
  String get plotGroupsAuto => 'Automatic groups';

  @override
  String get plotGroupsAutoHint =>
      'Follow from the variety and planting year of the vineyards and keep themselves up to date.';

  @override
  String get navApplications => 'Applications';

  @override
  String get applTitle => 'Plant protection applications';

  @override
  String get applEmpty => 'No applications recorded yet.';

  @override
  String get applAdd => 'Record application';

  @override
  String get applStageWeather => 'Growth stage and weather';

  @override
  String applWarningsOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notes are shown at the products above.',
      one: '1 note is shown at the product above.',
    );
    return '$_temp0';
  }

  @override
  String applTitleOne(String date) {
    return 'Application of $date';
  }

  @override
  String get applApplicator => 'Applicator';

  @override
  String get applStart => 'Start';

  @override
  String get applEnd => 'End';

  @override
  String get applEndNone => 'End (optional)';

  @override
  String get applEndBeforeStart => 'The end is before the start.';

  @override
  String get applBbch => 'BBCH stage';

  @override
  String get applBbchHint => 'two digits, e.g. 61';

  @override
  String get applBbchInvalid => 'Please enter a two-digit BBCH stage.';

  @override
  String get applTarget => 'Target organism (optional)';

  @override
  String get applWeather => 'Weather (optional)';

  @override
  String get applWater => 'Water in l/ha (optional)';

  @override
  String get applStartHint => 'Day and time are part of the record.';

  @override
  String get applCrop => 'Crop';

  @override
  String get applPlotRecorded => 'already recorded';

  @override
  String applTotal(String unit) {
    return 'Total used ($unit)';
  }

  @override
  String get applTotalHint => 'calculated, can be changed';

  @override
  String get applTotalReset => 'Calculate again';

  @override
  String get applTotalNoArea => 'Calculated once plots are chosen.';

  @override
  String applNoCrop(String plot) {
    return '$plot: no crop is entered for this season. Please enter the crop on the plot first.';
  }

  @override
  String get applCropChoice => 'Which crop was the treatment for?';

  @override
  String applCropOption(String crop, int season) {
    return '$crop (harvest $season)';
  }

  @override
  String applCropNext(int year, String crop) {
    return 'No crop is entered for $year. The following crop $crop is recorded.';
  }

  @override
  String applNoRegistration(String product) {
    return '$product: the registration number is missing. Please add it to the product.';
  }

  @override
  String get applSaved => 'Application saved';

  @override
  String applRejected(String reason) {
    return 'Rejected by the server: $reason';
  }

  @override
  String get applReverse => 'Reverse';

  @override
  String applReverseConfirm(String date) {
    return 'Reverse the application of $date? The quantities go back into stock.';
  }

  @override
  String get applReversedSnack => 'Application reversed';

  @override
  String get applReversal => 'Reversal';

  @override
  String get applReversed => 'reversed';

  @override
  String applWarnBbch(String product, String stage, String ranges) {
    return '$product: BBCH $stage is outside the authorised range ($ranges).';
  }

  @override
  String get exportTitle => 'Export plant protection record';

  @override
  String get exportPeriod => 'Period';

  @override
  String get exportAllPlots => 'All plots';

  @override
  String get exportFormat => 'Format';

  @override
  String get exportPdf => 'PDF for inspections';

  @override
  String get exportCsv => 'CSV for Excel';

  @override
  String get exportOrder => 'Order of the PDF';

  @override
  String get exportByDate => 'by date';

  @override
  String get exportByPlot => 'by plot';

  @override
  String get exportHint =>
      'One row per application, plot and product. Reversed applications are left out. The export needs an internet connection.';

  @override
  String get exportStart => 'Export';

  @override
  String get workTypesTitle => 'Work types';

  @override
  String get workTypeAdd => 'New work type';

  @override
  String get workTypeEdit => 'Edit work type';

  @override
  String get workTypeNameDe => 'Name (German)';

  @override
  String get workTypeCategory => 'Category';

  @override
  String get workTypeCountsArea => 'Counts area';

  @override
  String get workTypeCountsAreaHint => 'Off for work without plot area, e.g. workshop';

  @override
  String get workTypeNoArea => 'no area';

  @override
  String get workCategoryManual => 'Manual work';

  @override
  String get workCategoryMachine => 'Machine work';

  @override
  String get workCategorySpray => 'Plant protection';

  @override
  String get workCategoryHarvest => 'Harvest';

  @override
  String get workCategoryOther => 'Other';

  @override
  String get workActive => 'Active';

  @override
  String get workInactive => 'deactivated';

  @override
  String get workNameRequired => 'Please enter a name.';

  @override
  String get machinesTitle => 'Machines';

  @override
  String get machineAdd => 'New machine';

  @override
  String get machineEdit => 'Edit machine';

  @override
  String get machineName => 'Name';

  @override
  String get machineKind => 'Type';

  @override
  String get machineMoreContents => 'Purchase, use and costs';

  @override
  String get machineOne => 'Machine';

  @override
  String get machineKindNone => 'Type not set';

  @override
  String get machineKindTractor => 'Tractor';

  @override
  String get machineKindImplement => 'Implement';

  @override
  String get machineKindSprayer => 'Sprayer';

  @override
  String get machineKindHarvester => 'Harvester';

  @override
  String get machineKindVehicle => 'Vehicle';

  @override
  String get machineKindOther => 'Other equipment';

  @override
  String get machineHourMeterStart => 'Hour meter at takeover (optional)';

  @override
  String get machinePurchaseDate => 'Purchase date';

  @override
  String get machinePurchasePrice => 'Purchase price in € (optional)';

  @override
  String get machineServiceLife => 'Service life in years (optional)';

  @override
  String get navWork => 'Work';

  @override
  String get workTitle => 'Work records';

  @override
  String get workAdd => 'Enter work';

  @override
  String get workChange => 'Change work';

  @override
  String get workChangeHint => 'Saving reverses the previous entry and books the changed one.';

  @override
  String workCrewCount(int count) {
    return '$count people';
  }

  @override
  String workRejected(String reason) {
    return 'Rejected by the server: $reason';
  }

  @override
  String get workType => 'Work type';

  @override
  String get workTypeRequired => 'Please choose a work type.';

  @override
  String get workDay => 'Day';

  @override
  String get workCrew => 'People';

  @override
  String get workCrewChoose => 'Choose people';

  @override
  String get workCrewHint => 'Everyone gets the same plots and times.';

  @override
  String get workHelpers => 'Helpers without a name';

  @override
  String get workHelpersHint => 'Counted in the report at the helper rate.';

  @override
  String workHelpersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count helpers',
      one: '1 helper',
    );
    return '$_temp0';
  }

  @override
  String get workHelpersLess => 'One less';

  @override
  String get workHelpersMore => 'One more';

  @override
  String workCrewApply(int count) {
    return 'Apply $count';
  }

  @override
  String get workTask => 'Task (optional)';

  @override
  String get workTaskPick => 'Choose task';

  @override
  String get workTaskHint => 'Is the work part of a planned task? Then it counts towards it.';

  @override
  String get workBranch => 'Work in';

  @override
  String workTaskPlots(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Add $count open plots of the task',
      one: 'Add the open plot of the task',
    );
    return '$_temp0';
  }

  @override
  String get workMachine => 'Machine (optional)';

  @override
  String get workImplement => 'Implement (optional)';

  @override
  String get workMachineNone => 'none';

  @override
  String get workSegments => 'Plots and times';

  @override
  String get workAddTimeSpan => 'Time span';

  @override
  String get workSegmentsRequired => 'Please add at least one plot with from–to times.';

  @override
  String get workNoPlot => 'no plot';

  @override
  String get workAreaFull => 'full';

  @override
  String get workAreaRows => 'rows';

  @override
  String get workAreaShare => 'percent';

  @override
  String workRowsOf(int total) {
    return 'Rows (of $total)';
  }

  @override
  String get workSharePct => 'Share in %';

  @override
  String workRowsInvalid(int total) {
    return 'Please enter a row count between 1 and $total.';
  }

  @override
  String workRowsCount(int count) {
    return '$count rows';
  }

  @override
  String get workEndNotAfterStart => 'The end must be after the start.';

  @override
  String get workOverlap => 'The time overlaps with another plot.';

  @override
  String get workPlotMissing => 'Please choose a plot for this work type.';

  @override
  String workFieldTime(String time) {
    return 'Per person $time';
  }

  @override
  String workCrewTime(String time) {
    return 'together $time';
  }

  @override
  String get workSaved => 'Work saved';

  @override
  String get workTimes => 'Time';

  @override
  String get workFieldTimeLabel => 'Time per person';

  @override
  String get workCrewTimeLabel => 'Total working hours';

  @override
  String get workArea => 'Worked area';

  @override
  String get workRecordedBy => 'Recorded by';

  @override
  String workReverseConfirm(String date) {
    return 'Reverse the work of $date? It then counts as not recorded for everyone.';
  }

  @override
  String get workReversedSnack => 'Work reversed – can be restored under ⋮ › Deleted work';

  @override
  String get workDeleted => 'Deleted work';

  @override
  String get workDeletedEmpty => 'No deleted work.';

  @override
  String get workDeletedHint => 'Deleted – counts nowhere. Restore it if needed.';

  @override
  String get workRestore => 'Restore';

  @override
  String get workRestoredSnack => 'Work restored';

  @override
  String get workChangedHint => 'Changed – see the earlier version';

  @override
  String get workRestoredHint => 'Restored – see the deleted version';

  @override
  String get workReplacedHint => 'Earlier version, replaced – see the current one';

  @override
  String get adminCanLeadCrew => 'May lead a crew';

  @override
  String get adminCanLeadCrewHint => 'May also enter work for other people.';

  @override
  String get tasksTitle => 'Tasks';

  @override
  String get tasksEmpty => 'No tasks.';

  @override
  String get tasksAllDone => 'All tasks done.';

  @override
  String get taskAdd => 'New task';

  @override
  String get taskEdit => 'Edit task';

  @override
  String get taskSaved => 'Task saved';

  @override
  String get taskTitleLabel => 'Title (optional)';

  @override
  String get taskTitleHint => 'Empty: name of the work type';

  @override
  String get taskFromPlanHint =>
      'Work type, plots and date come from a plan on the server. They can be changed once the server is updated.';

  @override
  String taskDue(String date) {
    return 'due $date';
  }

  @override
  String get taskDueLabel => 'Due';

  @override
  String get taskDoneSwitch => 'Already done';

  @override
  String get taskPlanned => 'Still to do';

  @override
  String get taskMoreContents => 'Title, priority, note';

  @override
  String get taskMoreContentsDone => 'Title, note';

  @override
  String get taskDueDay => 'Due on (optional)';

  @override
  String taskDueOn(String date) {
    return 'Due on $date';
  }

  @override
  String taskDoneOnDay(String date) {
    return 'Done: $date';
  }

  @override
  String taskStateOpen(String area) {
    return 'Not started · $area';
  }

  @override
  String taskStateStarted(String done) {
    return 'Started · $done done';
  }

  @override
  String get taskStateCancelled => 'Cancelled';

  @override
  String get taskStateUrgent => 'Urgent';

  @override
  String get tasksSoon => 'Today and in the next days';

  @override
  String get tasksLater => 'Later';

  @override
  String get tasksNoDate => 'Without a date';

  @override
  String get taskDescription => 'About the task';

  @override
  String get taskAddDone => 'Record a finished task';

  @override
  String taskDoneOn(String date) {
    return 'done on $date';
  }

  @override
  String get taskDoneOnLabel => 'Done on';

  @override
  String get taskDoneTime => 'Working time';

  @override
  String get taskDoneTimeOptional =>
      'May stay empty. The task is then done and the hours stay unknown.';

  @override
  String get taskDoneTimeOptionalRecord =>
      'May stay empty. Without a time, people and machine are not booked as work; the record is still complete.';

  @override
  String get taskDoneTimeSpan => 'From – to';

  @override
  String get taskDoneTimeHours => 'Number of hours';

  @override
  String get taskDoneTimeSplit => 'shared evenly among the plots';

  @override
  String get taskDoneSpanIncomplete => 'Please enter start and end, or clear both.';

  @override
  String get taskDoneFuture => 'That is in the future.';

  @override
  String get doneHoursPerPerson => 'Hours per person';

  @override
  String get doneHoursInvalid => 'More than 0 and at most 24 hours, e.g. 1.5';

  @override
  String get workHoursOnly => 'number of hours only, no clock times';

  @override
  String get taskDoneNext => 'Next';

  @override
  String get taskDoneNextSpray =>
      'Next comes the record: BBCH, start and whatever is still missing. Only then is the task saved.';

  @override
  String get taskDoneNextFertiliser =>
      'Next comes the record. What you enter here is already filled in there. Only then is the task saved.';

  @override
  String get taskDoneSaved => 'Task saved as done';

  @override
  String get taskDoneOffline =>
      'No connection to the server. Your entries stay here; please save again later, nothing will be stored twice.';

  @override
  String get taskDoneConflict =>
      'This task is already saved with other details. Please check the task list.';

  @override
  String get taskDoneRecordRequired =>
      'This work needs a record. Please open the task form again and fill in the record.';

  @override
  String get taskPlotDoneByRecord => 'done (record entered)';

  @override
  String get taskNeedsRecordHint =>
      'Only the record counts here: a plot is done once it has one. If the record is reversed, the plot is open again.';

  @override
  String get applStartRequired =>
      'The start of the application belongs in the record. Please enter the time.';

  @override
  String get applOpenTask => 'Open task';

  @override
  String get fertMore => 'Another fertiliser';

  @override
  String fertPlotRemove(String plot) {
    return 'Remove $plot';
  }

  @override
  String get fertMoreRemove => 'Remove fertiliser';

  @override
  String get fertTwice => 'This fertiliser is already listed.';

  @override
  String get recordDueTitle => 'A record belongs to this';

  @override
  String get recordDueSpray =>
      'What is known is filled in. You enter the BBCH stage, and the start if it is missing.';

  @override
  String get recordDueFert =>
      'What is known is filled in. You enter the fertiliser and the amount.';

  @override
  String recordForPlots(String plots) {
    return 'Enter record: $plots';
  }

  @override
  String get recordWithoutHint =>
      'For example if it is kept elsewhere. The task then says “Record missing”.';

  @override
  String get recordLater => 'Enter later';

  @override
  String get recordWithoutTask => 'Record without a task';

  @override
  String get recordTaskHint =>
      'Something coming up? Create a task with product, amount and plots. Finishing it makes the record.';

  @override
  String get recordMissing => 'Record missing';

  @override
  String recordMissingFor(String plots) {
    return 'Not recorded yet: $plots';
  }

  @override
  String get recordAddMissing => 'Add the record';

  @override
  String recordMaybeThere(String day, String plots) {
    return 'There already is a record without a task on $day for: $plots. Please do not enter it twice.';
  }

  @override
  String get recordTickHint => 'Ticking a plot leads straight to its record.';

  @override
  String get recordMoreDetails => 'More details';

  @override
  String get formTranslations => 'Translations';

  @override
  String get formTranslationsHint => 'Empty: the German name';

  @override
  String formClear(String field) {
    return '$field: clear';
  }

  @override
  String get formWhatWhere => 'What and where';

  @override
  String get formWhat => 'What';

  @override
  String get formWhereWhen => 'Where and when';

  @override
  String get formWhere => 'Where';

  @override
  String get formWho => 'Who';

  @override
  String get formWithWhat => 'With what';

  @override
  String get formHow => 'How';

  @override
  String get workPlotsNone => 'No plot chosen yet';

  @override
  String get workPlotsPick => 'Choose plots';

  @override
  String workRemovePlot(String name) {
    return 'Remove $name';
  }

  @override
  String get timeFrom => 'From';

  @override
  String get timeTo => 'To';

  @override
  String get noteLabel => 'Note';

  @override
  String get taskPriority => 'Priority';

  @override
  String get taskPriorityLow => 'low';

  @override
  String get taskPriorityNormal => 'normal';

  @override
  String get taskPriorityHigh => 'urgent';

  @override
  String get taskStatusOpen => 'open';

  @override
  String get taskStatusInProgress => 'in progress';

  @override
  String get taskStatusDone => 'done';

  @override
  String get taskStatusCancelled => 'cancelled';

  @override
  String get taskAssigned => 'Assigned';

  @override
  String get taskAssignedNobody => 'nobody in particular';

  @override
  String get taskAssignedHint =>
      'Seasonal workers only see tasks assigned to them. Farm management and staff see all.';

  @override
  String taskAreaDone(String done, String total) {
    return '$done of $total ha';
  }

  @override
  String get taskTickHint =>
      'A plot is done once its whole area is recorded. You can also tick it by hand.';

  @override
  String get taskPlotOpen => 'open';

  @override
  String get taskPlotStarted => 'started (part of the area)';

  @override
  String get taskPlotDoneByWork => 'done (work recorded)';

  @override
  String get taskPlotDoneByApplication => 'done (application recorded)';

  @override
  String taskPlotDoneByHand(String name) {
    return 'ticked by hand: $name';
  }

  @override
  String get taskComment => 'Comment';

  @override
  String get taskCommentLabel => 'Text';

  @override
  String get taskComments => 'Comments';

  @override
  String get taskMarkDone => 'Mark as done';

  @override
  String get taskCancel => 'Cancel task';

  @override
  String get taskReopen => 'Reopen';

  @override
  String get taskDelete => 'Delete task';

  @override
  String get taskDeleteConfirm => 'Delete the task? Work already recorded is kept.';

  @override
  String get taskProvisional => 'Provisional';

  @override
  String taskProvisionalHint(String name, String until) {
    return 'Created by $name. The farm manager can delete the task completely until $until; after that it is final.';
  }

  @override
  String taskProvisionalUntil(String until) {
    return 'can be deleted until $until';
  }

  @override
  String get taskProvisionalFormHint =>
      'Your task is provisional for 7 days. Until then the farm manager can delete it completely; after that it is final.';

  @override
  String get taskProvisionalBlockHint =>
      'Created by staff. After 7 days they are final and can no longer be deleted.';

  @override
  String taskEraseConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: ' ($count entries)',
      one: ' (1 entry)',
      zero: '',
    );
    return 'Delete the task completely? Everything that belongs to it goes too: working hours$_temp0, records and stock bookings. This cannot be undone.';
  }

  @override
  String get taskFixed =>
      'The 7 days are over: the task is final. It can only be cancelled, no longer deleted.';

  @override
  String get workNeedsRecordHint =>
      'This work needs a record. As a finished task you enter hours and record together.';

  @override
  String workForTask(String task) {
    return 'For task: $task';
  }

  @override
  String get liveTitle => 'Work running';

  @override
  String get liveStart => 'Start work';

  @override
  String get liveStartButton => 'Start';

  @override
  String get liveHint =>
      'After the start you see the map. Tap the plot you work on, and the next one when you move on; the times are taken then. The time in between counts as transit time.';

  @override
  String get liveAlreadyRunning => 'Work is already running on this device.';

  @override
  String get liveOpen => 'Open running work';

  @override
  String get liveNone => 'No work running.';

  @override
  String get livePickPlot => 'Choose plot';

  @override
  String get liveOtherPlot => 'Other plot …';

  @override
  String get livePaused => 'Paused';

  @override
  String get livePause => 'Pause';

  @override
  String get liveResume => 'Resume';

  @override
  String get liveFinish => 'Finish';

  @override
  String get liveCheck => 'Please check and save';

  @override
  String get liveTooShort =>
      'No plot was worked for at least one minute, so there is nothing to save. You can continue or discard the work.';

  @override
  String get liveContinue => 'Keep working';

  @override
  String get liveDiscard => 'Discard';

  @override
  String get liveBlockedLegend => 'Red dashed: blocked area, not part of this task';

  @override
  String get taskBranch => 'Task for';

  @override
  String get liveCrewChange => 'Change people';

  @override
  String get liveShowTracks => 'Show track lines';

  @override
  String get taskTracks => 'Track lines';

  @override
  String get taskTracksNone =>
      'No track lines yet. They appear when someone works on this task with GPS.';

  @override
  String taskTracksCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count track lines',
      one: '1 track line',
    );
    return '$_temp0';
  }

  @override
  String taskTracksNow(String names) {
    return 'Working now: $names';
  }

  @override
  String get liveCrewChangeHint =>
      'New people count from now, removed ones up to now. On saving, the work is split into several entries for this.';

  @override
  String get liveDiscardConfirm => 'Discard the running work? The times are lost.';

  @override
  String get machineAnnualHours => 'Hours per year (optional)';

  @override
  String get machineAnnualHoursHint =>
      'Estimated hours of use per year. With purchase price and service life this gives a machine rate if none is entered.';

  @override
  String get costRatesTitle => 'Hourly rates';

  @override
  String get costRatesRoles => 'Roles';

  @override
  String get costRatesRolesHint => 'Applies to everyone in the role without an own rate.';

  @override
  String get costRatesPeople => 'People';

  @override
  String get costRatesPeopleHint => 'An own rate goes before the rate of the role.';

  @override
  String get costRatesMachines => 'Machines';

  @override
  String get costRatesMachinesHint =>
      'Without a rate: purchase price ÷ service life ÷ hours per year.';

  @override
  String get costRatesNone => 'No rate yet';

  @override
  String costRateFrom(String rate, String date) {
    return '$rate €/h from $date';
  }

  @override
  String get costRateAdd => 'New rate';

  @override
  String get costRateEdit => 'Edit rate';

  @override
  String get costRateDelete => 'Delete';

  @override
  String get costSubjectRole => 'Role';

  @override
  String get costSubjectPerson => 'Person';

  @override
  String get costSubjectMachine => 'Machine';

  @override
  String get costSubjectHelper => 'Helper';

  @override
  String get costRatesHelpers => 'Helpers without a name';

  @override
  String get costRatesHelpersHint => 'For all helpers who are only counted when recording.';

  @override
  String get costRateSubject => 'For';

  @override
  String get costRateSubjectRequired => 'Please choose';

  @override
  String get costRatePerHour => 'Euro per hour';

  @override
  String costRateValidFrom(String date) {
    return 'Valid from $date';
  }

  @override
  String get costRateValidFromLabel => 'Valid from';

  @override
  String get costRateExists => 'There is already a rate for this day.';

  @override
  String get reportsTitle => 'Reports';

  @override
  String reportSeason(int season) {
    return 'Season $season';
  }

  @override
  String reportSeasonHint(String from, String to) {
    return '$from to $to';
  }

  @override
  String get reportPeriod => 'Choose period';

  @override
  String get reportIncludeTransit => 'Transit time in costs';

  @override
  String get reportExportCsv => 'Save as CSV';

  @override
  String get reportEmpty => 'No entries in this period.';

  @override
  String get reportTableMore => 'More columns: swipe to the right';

  @override
  String get reportEnterRates => 'Enter hourly rates';

  @override
  String get reportViewPlots => 'Plots';

  @override
  String get reportViewVarieties => 'Varieties';

  @override
  String get reportViewWorkTypes => 'Work types';

  @override
  String get reportViewMachines => 'Machines';

  @override
  String get reportViewMaterial => 'Products';

  @override
  String get reportNoVariety => 'no variety';

  @override
  String get reportAreaHa => 'Area';

  @override
  String get reportHours => 'Labour hours';

  @override
  String get reportTransitHours => 'Transit time';

  @override
  String get reportTransitShare => 'Transit share';

  @override
  String get reportWorkedAreaHa => 'Worked';

  @override
  String get reportAkhPerHa => 'Labour h/ha';

  @override
  String get reportMachineHours => 'Machine hours';

  @override
  String get reportQuantity => 'Quantity';

  @override
  String get reportUnit => 'Unit';

  @override
  String get reportLabourCost => 'Labour costs';

  @override
  String get reportMachineCost => 'Machine costs';

  @override
  String get reportMaterialCost => 'Product costs';

  @override
  String get reportTotalCost => 'Total costs';

  @override
  String get reportCostPerHa => 'Costs/ha';

  @override
  String reportHoursWithoutRate(String hours) {
    return '$hours labour hours without an hourly rate – costs incomplete';
  }

  @override
  String reportMachineHoursWithoutRate(String hours) {
    return '$hours machine hours without a rate – costs incomplete';
  }

  @override
  String reportProductsWithoutPrice(int count) {
    return '$count products without a price – costs incomplete';
  }

  @override
  String reportChartTop(int shown, int total) {
    return 'The $shown largest of $total';
  }

  @override
  String get reportPerPlotHint =>
      'Labour h/ha and costs/ha per hectare of plot area in the period. Work without a plot (e.g. workshop) only counts for work types and machines.';

  @override
  String get reportPerPassHint => 'Labour h/ha per worked hectare, i.e. per pass.';

  @override
  String get gpsNotificationTitle => 'Schlagkartei: work running';

  @override
  String get gpsNotificationText => 'Location is recorded for this work.';

  @override
  String get gpsServiceOff => 'Location is switched off on the device. Please switch it on.';

  @override
  String get gpsDenied =>
      'Without location permission only work without GPS is possible. Allow it in the device settings or switch GPS off.';

  @override
  String get gpsUse => 'Record with GPS';

  @override
  String get gpsUseHint => 'The app recognises the plots itself.';

  @override
  String get gpsLiveHint =>
      'Location is only recorded while this work runs, not during pauses or afterwards. A plot counts after a short time in it; time on several plots at once is shared.';

  @override
  String get gpsNoPlots =>
      'GPS did not find you in any plot, so there is nothing to save. You can continue or discard the work.';

  @override
  String gpsVisitTimes(String field, String transit) {
    return 'Field time $field, transit $transit';
  }

  @override
  String get gpsNoPlotNow => 'No plot';

  @override
  String get gpsWaiting => 'Waiting for GPS …';

  @override
  String gpsStatus(int count, int accuracy, String time) {
    return '$count points · ± $accuracy m · $time';
  }

  @override
  String get gpsSettingsTitle => 'GPS settings';

  @override
  String get gpsSettingsHint =>
      'Apply to all devices after the next sync. Adjust when calibrating against stopwatch measurements.';

  @override
  String get gpsMaxAccuracy => 'Drop points less accurate than (m)';

  @override
  String get gpsBuffer => 'Buffer around the plot (m)';

  @override
  String get gpsEnterPoints => 'Enter: consecutive points';

  @override
  String get gpsEnterDwell => 'Enter: at least seconds';

  @override
  String get gpsExitAfter => 'Leave: seconds without a point';

  @override
  String get gpsInterval => 'Recording: every seconds';

  @override
  String get gpsDistance => 'Recording: every metres';

  @override
  String get gpsStudy => 'Study recording';

  @override
  String get gpsStudyHint =>
      'A point every second, plus turn rate and vibration from the phone sensors. These points are not deleted after 90 days but kept for analysis until you release them. Please inform the staff first. Uses more battery.';

  @override
  String get gpsStudyRunning => 'Study recording';

  @override
  String gpsStudyKept(int sessions, int points) {
    return 'Kept: $sessions work entries, $points points';
  }

  @override
  String get gpsStudyExport => 'Export as CSV';

  @override
  String get gpsStudyRelease => 'Stop keeping';

  @override
  String get gpsStudyReleaseConfirm =>
      'The study points then fall under the normal retention period again: points older than 90 days are deleted the next night. Export first?';

  @override
  String gpsRange(String min, String max) {
    return 'Between $min and $max';
  }

  @override
  String liveNowOn(String plot) {
    return 'Now: $plot';
  }

  @override
  String get liveTapPlot => 'Tap the plot you are working on';

  @override
  String get liveCenterMe => 'To my position';

  @override
  String get liveList => 'List';

  @override
  String get liveOnTheWay => 'On the way';

  @override
  String get workTrack => 'GPS track';

  @override
  String get workTrackGone =>
      'The GPS track is no longer stored (retention period) or was never uploaded.';

  @override
  String workTrackPoints(int count, int meters) {
    return '$count points, average accuracy $meters m';
  }

  @override
  String get workAlreadyBookedTitle => 'Already recorded?';

  @override
  String workAlreadyBooked(String names) {
    return 'Other work is already recorded for $names at this time. The same work may have been entered twice. Save anyway?';
  }

  @override
  String get workSaveAnyway => 'Save anyway';

  @override
  String get enrollOtherServer =>
      'This code belongs to another server. Please scan a code from your own farm records.';

  @override
  String get enrollConfirmTitle => 'Connect to this server?';

  @override
  String enrollConfirmBody(String server) {
    return 'This code signs the device in at:\n$server\n\nOnly connect if this is your farm\'s server.';
  }

  @override
  String get enrollConfirmAction => 'Connect';

  @override
  String get navAlerts => 'Notes';

  @override
  String get alertsTitle => 'Notes';

  @override
  String get alertsEmpty =>
      'No open notes. If you notice something outside, you can enter it here.';

  @override
  String get alertsAsList => 'As list';

  @override
  String get alertsOnMap => 'On the map';

  @override
  String get alertsShowResolved => 'Show resolved';

  @override
  String get alertNew => 'New note';

  @override
  String get alertDetailsPhotos => 'Description and photos';

  @override
  String get liveAlert => 'Note';

  @override
  String get alertCategoryDisease => 'Disease';

  @override
  String get alertCategoryPest => 'Pest';

  @override
  String get alertCategoryDamage => 'Damage';

  @override
  String get alertCategoryInfrastructure => 'Trellis & infrastructure';

  @override
  String get alertCategoryOther => 'Other';

  @override
  String get alertStatusOpen => 'Open';

  @override
  String get alertStatusSeen => 'Seen';

  @override
  String get alertStatusResolved => 'Resolved';

  @override
  String alertRejected(String reason) {
    return 'Rejected by the server: $reason';
  }

  @override
  String get alertPhotoNotJpeg => 'The photo is not a JPEG image.';

  @override
  String alertSeverityShort(int severity) {
    return 'Level $severity';
  }

  @override
  String get alertTapMap =>
      'Tap the map where you noticed something. Without a point the whole plot counts.';

  @override
  String get alertPlot => 'Plot';

  @override
  String get alertPlaceMissing => 'Please pick a point on the map or a plot.';

  @override
  String get alertNoPlot => 'No plot';

  @override
  String get alertCategory => 'Kind';

  @override
  String get alertCategoryMissing => 'Please choose the kind.';

  @override
  String get alertSubtype => 'What exactly?';

  @override
  String get alertSubtypeNone => 'Not specified';

  @override
  String get alertSubtypeOther => 'Something else (type in)';

  @override
  String get alertSubtypeText => 'What is it?';

  @override
  String get alertSubtypeTextMissing => 'Please type briefly what it is.';

  @override
  String get alertSeverity => 'Severity (optional)';

  @override
  String get alertSeverityHint => '0 = none, 5 = very strong';

  @override
  String get alertIncidence => 'Incidence (optional)';

  @override
  String get alertIncidenceHint => 'Share of affected vines or bunches';

  @override
  String get alertIncidenceInvalid => 'Please enter a number from 0 to 100.';

  @override
  String get alertDescription => 'Description (optional)';

  @override
  String get alertPhotos => 'Photos';

  @override
  String get alertPhotoRemove => 'Remove photo';

  @override
  String get alertPhotoCamera => 'Take photo';

  @override
  String get alertPhotoGallery => 'From gallery';

  @override
  String get alertPhotosOnMobileData => 'Upload photos over mobile data too';

  @override
  String get alertSaved => 'Note saved.';

  @override
  String get alertComment => 'Comment';

  @override
  String get alertCommentLabel => 'Your comment';

  @override
  String get alertReverseConfirm => 'Cancel this note? It stays in the history.';

  @override
  String get alertReversed => 'Note cancelled.';

  @override
  String get alertWhen => 'When';

  @override
  String get alertMarkSeen => 'Seen';

  @override
  String get alertMarkResolved => 'Resolved';

  @override
  String alertUndoStatus(String status) {
    return 'Undo “$status”';
  }

  @override
  String get alertHistory => 'History';

  @override
  String get alertSubtypesTitle => 'Note choices';

  @override
  String get alertSubtypesHint =>
      'Everyone sees these choices when entering a note. Deactivated entries stay visible on old notes.';

  @override
  String get alertSubtypeAdd => 'Add entry';

  @override
  String get alertSubtypeEdit => 'Edit entry';

  @override
  String get alertPhotoPending => 'Photo still on its way';

  @override
  String get machinesMasterData => 'Edit master data';

  @override
  String get machineReading => 'Hour meter reading';

  @override
  String get machineReadingAdd => 'Enter hour meter';

  @override
  String get machineMaintenanceDone => 'Maintenance done';

  @override
  String get machineDefect => 'Defect';

  @override
  String get machineDefectResolved => 'Defect fixed';

  @override
  String get machineDefectReport => 'Report defect';

  @override
  String get machineDefectResolve => 'Fixed';

  @override
  String get machineDefectSaved => 'Defect reported.';

  @override
  String get machineDefectText => 'What is broken?';

  @override
  String get machineDefectTextHint => 'e.g. hydraulics losing oil';

  @override
  String get machineDefectTextMissing => 'Please describe briefly what is broken.';

  @override
  String machineDefectWarning(String machine, String text) {
    return '$machine has an open defect: $text';
  }

  @override
  String get machineEventReverseConfirm => 'Cancel this entry? It stays in the history.';

  @override
  String get machineHourMeter => 'Hour meter';

  @override
  String get machineHourMeterOptional => 'Hour meter (optional)';

  @override
  String get machineHoursEstimateHint => 'The proposal is the reading from the work entries.';

  @override
  String get machineHoursInvalid => 'Please enter a number above 0.';

  @override
  String machineHoursNow(String hours) {
    return 'Operating hours approx. $hours';
  }

  @override
  String machineLastReading(String hours, String date) {
    return 'Last read: $hours on $date';
  }

  @override
  String get machineNoReading => 'No reading yet; estimated from the start value and work entries.';

  @override
  String get machineNote => 'Note (optional)';

  @override
  String get machineOpenDefects => 'Open defects';

  @override
  String machineDefectsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count open defects',
      one: '1 open defect',
    );
    return '$_temp0';
  }

  @override
  String machineMaintenanceDueCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count maintenances due',
      one: '1 maintenance due',
    );
    return '$_temp0';
  }

  @override
  String machineMaintenanceSoonCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count maintenances due soon',
      one: '1 maintenance due soon',
    );
    return '$_temp0';
  }

  @override
  String get machineNoDefects => 'No open defects.';

  @override
  String get machineNoEvents => 'No entries yet.';

  @override
  String get maintenanceTitle => 'Maintenance';

  @override
  String get maintenanceEmpty => 'No maintenance items.';

  @override
  String get maintenanceAdd => 'Add maintenance item';

  @override
  String get maintenanceEdit => 'Edit maintenance item';

  @override
  String get maintenanceItemTitle => 'Title';

  @override
  String get maintenanceItemTitleHint => 'e.g. oil change';

  @override
  String get maintenanceIntervalHours => 'Every … hours';

  @override
  String get maintenanceIntervalDays => 'Every … days';

  @override
  String get maintenanceIntervalHint => 'Hours, days or both; due is whatever comes first.';

  @override
  String get maintenanceIntervalMissing => 'Please enter hours or days.';

  @override
  String maintenanceEvery(String interval) {
    return 'every $interval';
  }

  @override
  String maintenanceDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceDue => 'due';

  @override
  String get maintenanceSoon => 'due soon';

  @override
  String get maintenanceOk => 'ok';

  @override
  String get maintenanceNotRecorded => 'never recorded';

  @override
  String maintenanceHoursLeft(String hours) {
    return '$hours h left';
  }

  @override
  String maintenanceHoursOver(String hours) {
    return '$hours h overdue';
  }

  @override
  String maintenanceDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days left',
      one: '1 day left',
    );
    return '$_temp0';
  }

  @override
  String maintenanceDaysOver(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days overdue',
      one: '1 day overdue',
    );
    return '$_temp0';
  }

  @override
  String maintenanceLast(String date) {
    return 'last $date';
  }

  @override
  String get menuLanguage => 'Language';

  @override
  String get languageNeedsNetwork => 'The language can only be changed with a network connection.';

  @override
  String get menuPlotNaming => 'Name plots by Gewann';

  @override
  String get menuPlotNamingHint => 'Instead of the unit name, e.g. “Bierkeller Riesling”';

  @override
  String get plotNamingNeedsNetwork => 'Plot names can only be switched with a network connection.';

  @override
  String nameInLanguage(String language) {
    return 'Name ($language, optional)';
  }

  @override
  String get farmTitle => 'Farm';

  @override
  String get farmHint => 'Shown in the plant protection export.';

  @override
  String get farmName => 'Name of the farm';

  @override
  String get farmAddress => 'Address';

  @override
  String get navSpray => 'Spraying';

  @override
  String get sprayAreaTitle => 'Plant protection';

  @override
  String get navMore => 'More';

  @override
  String get sourcesTitle => 'Data sources';

  @override
  String get sourcesIntro =>
      'The app uses open data from public authorities. Their licences require these notices.';

  @override
  String get sourceLvermgeo =>
      'Aerial images (DOP20), parcels and Gewann names (ALKIS) – Rhineland-Palatinate surveying office';

  @override
  String get sourceBasemap => 'Base map basemap.de – Federal Agency for Cartography and Geodesy';

  @override
  String get sourceGn250 => 'Place names GN250 – Federal Agency for Cartography and Geodesy';

  @override
  String get sourceFertiliser =>
      'Nitrate-polluted areas (fertiliser ordinance) – Rhineland-Palatinate environment office';

  @override
  String get sourceBvl =>
      'Approved plant protection products – Federal Office of Consumer Protection and Food Safety';

  @override
  String get sourcesSoftware => 'Software licences';

  @override
  String get done => 'Done';

  @override
  String get adminActive => 'Active';

  @override
  String get adminActiveHint => 'Only active people can sign in.';

  @override
  String adminDeactivateConfirm(String name) {
    return 'Deactivate $name? All of their devices will be signed out.';
  }

  @override
  String get adminDeactivate => 'Deactivate';

  @override
  String get adminDelete => 'Delete person';

  @override
  String adminDeleteConfirm(String name) {
    return 'Delete $name? They can no longer sign in and disappear from the list. Earlier records keep their name.';
  }

  @override
  String get adminDeleteButton => 'Delete';

  @override
  String get adminDeleted => 'Person deleted';

  @override
  String get plotsWhereAmI => 'Where am I?';

  @override
  String get plotsHideMe => 'Hide my location';

  @override
  String get liveCannotSave => 'Cannot save yet – please check the details marked in red.';

  @override
  String liveProgress(String done, String total) {
    return '$done of $total';
  }

  @override
  String get checkMode => 'Tick off only';

  @override
  String get checkModeHint =>
      'Without times: tap the plots that are done. Counts for tasks, but not in the reports.';

  @override
  String get checkTapPlot => 'Tap the plots that are done';

  @override
  String checkCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count plots ticked off',
      one: '1 plot ticked off',
    );
    return '$_temp0';
  }

  @override
  String checkOn(String name) {
    return '$name ticked off';
  }

  @override
  String checkOff(String name) {
    return '$name no longer ticked off';
  }

  @override
  String get checkFinish => 'Done';

  @override
  String get checkNone => 'No plot ticked off yet.';

  @override
  String checkTickedAt(String time) {
    return 'ticked off $time';
  }

  @override
  String get checkTicked => 'Ticked off – without times';

  @override
  String get checkNotInReports => 'Only ticked off: without times, not in the reports.';

  @override
  String get workCheckOnly => 'Without times – tick off only';

  @override
  String get workCheckOnlyHint => 'Counts for tasks, but not in the reports.';

  @override
  String get plotImportAction => 'Import plots from applications';

  @override
  String get plotFillFieldNames => 'Fill in Gewann names';

  @override
  String get plotFillFieldNamesRunning => 'Asking the cadastre for Gewann names …';

  @override
  String plotFillFieldNamesDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count plots',
      one: '1 plot',
    );
    return 'Gewann filled in for $_temp0';
  }

  @override
  String get plotFillFieldNamesNone =>
      'Nothing to fill in: all plots have a Gewann, or their parcels are not in the Rhineland-Palatinate cadastre.';

  @override
  String get plotFillFieldNamesFailed =>
      'The cadastre service cannot be reached right now. Please try again later.';

  @override
  String get plotImportTitle => 'Import from applications';

  @override
  String get plotImportHint =>
      'Upload the land use statement (FNN) of the agricultural application and the vineyard register of the Weinbaukartei as PDF. The app proposes plots from them; parcels that already belong to a plot are skipped.';

  @override
  String get plotImportFnn => 'Land use statement (FNN)';

  @override
  String get plotImportWip => 'Weinbaukartei: vineyard register';

  @override
  String get plotImportChoose => 'Choose PDF';

  @override
  String get plotImportPrivacy =>
      'The PDFs are only read, not stored. This works with the forms of Rhineland-Palatinate.';

  @override
  String get plotImportRead => 'Read';

  @override
  String get plotImportReading => 'Reading the PDFs …';

  @override
  String get plotImportVineyards => 'Vineyards';

  @override
  String get plotImportArable => 'Arable land';

  @override
  String plotImportExisting(int count) {
    return 'Already there: $count';
  }

  @override
  String get plotImportNothing => 'No new plots found.';

  @override
  String plotImportSkipped(String uses) {
    return 'Not taken over: $uses';
  }

  @override
  String plotImportDistrictsLoaded(String names) {
    return 'Parcels loaded from the land survey office: $names';
  }

  @override
  String plotImportDistrictsFailed(String numbers) {
    return 'Parcels not loaded for district $numbers. Read the documents again later.';
  }

  @override
  String plotImportSelected(int count, String area) {
    return 'Selected: $count plots, $area';
  }

  @override
  String plotImportCreate(int count) {
    return 'Create plots: $count';
  }

  @override
  String plotImportCreated(int count) {
    return 'Plots created: $count';
  }

  @override
  String plotImportParcels(String parcels) {
    return 'Parcels $parcels';
  }

  @override
  String get plotImportNewVariety => 'new variety';

  @override
  String get plotImportWarnParcelNotInCadastre => 'Parcel not in the cadastre';

  @override
  String get plotImportWarnPartialParcel => 'only part of a parcel, check the outline';

  @override
  String get plotImportWarnParcelTaken => 'Parcel already belongs to a plot';

  @override
  String get plotImportWarnVarietyColourUnknown =>
      'Colour of the variety unknown, created as white';

  @override
  String get plotImportWarnVarietyMissing => 'without variety, please add it';

  @override
  String get plotImportWarnCropUnknown => 'Crop unknown, please add it';

  @override
  String get plotImportWarnNoGeometry => 'no outline in the cadastre, not created';

  @override
  String get plotImportWarnVineCleared => 'cleared according to the Weinbaukartei';

  @override
  String get plotImportPdfUnreadable => 'The file cannot be read as a PDF.';

  @override
  String get plotImportPdfTooLarge => 'The file is too large (30 MB at most).';

  @override
  String get plotImportNotFnn => 'This is not a land use statement (FNN).';

  @override
  String get plotImportNotWip => 'This is not a vineyard register of the Weinbaukartei.';

  @override
  String get plotImportParcelTaken =>
      'A parcel has been added to a plot in the meantime. Please read the PDFs again.';

  @override
  String get researchTitle => 'Farm comparison';

  @override
  String get researchPromptTitle => 'Join the farm comparison?';

  @override
  String researchPromptIntro(String researcher) {
    return 'The farm comparison shows how your working hours per hectare compare with other vineyards. For this your server sends data of your Schlagkartei without names to the comparison service of $researcher. Other farms never see your data, only combined figures. Nothing is sent without your consent.';
  }

  @override
  String get researchWhatTitle => 'What is sent';

  @override
  String get researchWhat =>
      '• Working times: type of work, date, field and travel time, area, kind of machine and the person\'s role (management, permanent, seasonal)\n• Plots: rounded area, variety, rootstock, planting year, spacing, crop; per vintage training system, soil management or tillage and catch crop\n• Farm: district and size class';

  @override
  String get researchNotTitle => 'What is never sent';

  @override
  String get researchNot =>
      'Names of people, farm and plots, address, cadastral parcels, maps and GPS tracks, notes and plant protection.';

  @override
  String get researchSecurityTitle => 'How your data is protected';

  @override
  String researchSecurity(String researcher) {
    return '• Without names (pseudonymised): farm, plots and entries appear only under random identifiers. Your own server keeps the key; at the comparison service nobody can link the data to your farm.\n• Sent encrypted (HTTPS) and only to the comparison service of $researcher.\n• Used only for the farm comparison and research, not sold and not passed on to third parties.\n• You can stop at any time under Farm comparison. Everything already sent is then deleted at the comparison service.';
  }

  @override
  String get researchWhenTitle => 'When data is sent';

  @override
  String get researchWhen =>
      'Automatically once a quarter, at night on a fixed day of your farm. The first time also the working times recorded so far.';

  @override
  String researchPurpose(String purpose) {
    return 'Purpose: $purpose';
  }

  @override
  String researchContact(String contact) {
    return 'Contact: $contact';
  }

  @override
  String get researchJoin => 'Yes, take part';

  @override
  String get researchDecline => 'No, thanks';

  @override
  String get researchStatusJoined => 'Your farm takes part in the farm comparison.';

  @override
  String get researchStatusDeclined => 'Your farm does not take part.';

  @override
  String get researchStatusWithdrawn => 'Your farm has stopped taking part.';

  @override
  String get researchStatusUndecided => 'Not decided yet.';

  @override
  String researchDecided(String date, String name) {
    return 'Decided on $date by $name';
  }

  @override
  String researchNextSend(String date) {
    return 'Next sending: $date';
  }

  @override
  String researchLastError(String date, String error) {
    return 'Last attempt on $date failed, will be repeated: $error';
  }

  @override
  String get researchDeletePending =>
      'The deletion at the comparison service is still pending and will be retried.';

  @override
  String researchParticipant(String id) {
    return 'Your farm\'s identifier: $id';
  }

  @override
  String get researchParticipantHint =>
      'Your data are stored under this identifier at the comparison service. With it they can also be deleted by hand on request.';

  @override
  String get researchWithdraw => 'Stop taking part';

  @override
  String get researchWithdrawBody =>
      'Nothing more is sent, and everything already sent is deleted at the comparison service. You will then no longer see the comparison with other farms.';

  @override
  String get researchSent => 'Sent';

  @override
  String researchSentRow(int count) {
    return 'Work records: $count';
  }

  @override
  String get researchDeleted => 'Deleted at the comparison service';

  @override
  String get researchNothingSent => 'Nothing sent yet.';

  @override
  String get researchPreview => 'Preview of the dataset';

  @override
  String researchPreviewTitle(String quarter) {
    return 'Dataset $quarter';
  }

  @override
  String researchPreviewRows(int count) {
    return 'Rows: $count';
  }

  @override
  String get researchPreviewHint =>
      'This is how the dataset of the last quarter looks, the first rows of each file.';

  @override
  String get researchUnavailable => 'The farm comparison is not set up on this server.';

  @override
  String get researchUnreachable =>
      'The comparison service cannot be reached right now. Please try again later.';

  @override
  String get researchConsentOutdated => 'The consent text has changed. Please reload the page.';

  @override
  String get researchDeleteStillPending =>
      'Deletion of the earlier data is still running. Please join again later.';

  @override
  String get benchmarkTitle => 'Farm comparison';

  @override
  String get benchmarkHint =>
      'Working hours per hectare and pass (AKh/ha), field time only, without travel. The KTBL values assume standard conditions: row length 100 m, plot 0.2 ha, vine spacing 1 m, 1 km to the yard.';

  @override
  String get benchmarkOwn => 'Your farm';

  @override
  String get benchmarkOwnNone => 'no entries';

  @override
  String benchmarkOwnDetail(String hours, String area) {
    return '$hours h on $area ha';
  }

  @override
  String get benchmarkOthers => 'Other farms';

  @override
  String benchmarkOthersValue(String median, String p25, String p75, int farms) {
    return 'Median $median, middle half $p25–$p75 · farms: $farms';
  }

  @override
  String get benchmarkOthersTooFew => 'too few farms yet';

  @override
  String get benchmarkThesis => 'Master\'s thesis (2 farms, Southern Palatinate)';

  @override
  String get benchmarkKtbl => 'KTBL';

  @override
  String get benchmarkBelow => 'below KTBL';

  @override
  String get benchmarkWithin => 'within KTBL';

  @override
  String get benchmarkAbove => 'above KTBL';

  @override
  String get benchmarkJoinHint =>
      'Only farms that take part themselves see the comparison with other farms (in the web version under Settings → Farm comparison).';

  @override
  String get benchmarkUnreachable => 'The values of other farms cannot be reached right now.';

  @override
  String benchmarkPrivacy(int count) {
    return 'Other farms are shown only as median and middle half, from $count farms on, so no single farm can be recognised.';
  }

  @override
  String get researchBenefit =>
      'Under Reports → Farm comparison your figures stand next to the median and middle half of the other farms and the KTBL values. Other farms appear only as combined figures from five farms on, so no single farm can be recognised.';

  @override
  String get loginLocked =>
      'Too many failed attempts. Sign-in for this name is locked for 15 minutes.';

  @override
  String get benchmarkAwaitingApproval =>
      'Your farm takes part. You will see the figures of other farms once your farm has been approved for the comparison.';

  @override
  String get farmSetupTitle => 'What do you use the Schlagkartei for?';

  @override
  String get farmSetupHint =>
      'The Schlagkartei then only shows what you need. You can change this later under Settings → Modules.';

  @override
  String get farmTypeVineyard => 'Viticulture';

  @override
  String get farmTypeArable => 'Arable farming';

  @override
  String get farmTypeBoth => 'Both';

  @override
  String get farmTypeVineyardHint => 'Vineyards with variety, rootstock and planting year';

  @override
  String get farmTypeArableHint => 'Fields with the crop of each year';

  @override
  String get farmTypeBothHint => 'Vineyards and fields';

  @override
  String get farmSetupDetails => 'Your farm';

  @override
  String get farmSetupStart => 'Get started';

  @override
  String get farmSetupTypeMissing => 'Please choose viticulture, arable farming or both.';

  @override
  String get farmTypeLabel => 'The farm uses the Schlagkartei for';

  @override
  String get farmTypeChangeHint =>
      'Existing plots and entries are kept; they are only shown or hidden.';

  @override
  String get navOverview => 'Overview';

  @override
  String overviewSeenAlerts(int count) {
    return 'Seen, not resolved: $count';
  }

  @override
  String get overviewReportAlert => 'Report an alert';

  @override
  String overviewAllTasks(int count) {
    return 'All open tasks ($count)';
  }

  @override
  String overviewStockNegative(String available) {
    return 'Stock $available: please check the bookings';
  }

  @override
  String overviewStockShort(String available, String needed) {
    return 'Stock $available, open tasks need $needed';
  }

  @override
  String overviewMaintenanceDue(int count) {
    return 'Maintenance due: $count';
  }

  @override
  String overviewMaintenanceSoon(int count) {
    return 'Maintenance due soon: $count';
  }

  @override
  String overviewOpenDefects(int count) {
    return 'Open defects: $count';
  }

  @override
  String overviewSeasonSoFar(int season) {
    return 'Season $season to date';
  }

  @override
  String get overviewIncomplete => 'Costs incomplete: rates or prices missing';

  @override
  String get overviewOnlineOnly => 'Season figures need a connection to the server.';

  @override
  String get overviewToReports => 'Go to reports';

  @override
  String get overviewAttention => 'What needs doing';

  @override
  String get overviewNothingDue => 'Nothing is due right now';

  @override
  String overviewChecked(String areas) {
    return 'Checked: $areas';
  }

  @override
  String overviewNotLoaded(String areas) {
    return 'Not loaded: $areas';
  }

  @override
  String get overviewNotLoadedHint => 'Something may be missing here.';

  @override
  String get overviewRetry => 'Try again';

  @override
  String get overviewNeverSynced => 'No data from the server yet';

  @override
  String get overviewNeverSyncedHint => 'It arrives as soon as this device has been online once.';

  @override
  String overviewOverdueSince(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Overdue for $days days',
      one: 'Overdue since yesterday',
    );
    return '$_temp0';
  }

  @override
  String get overviewDueNow => 'Due today';

  @override
  String overviewDueIn(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Due in $days days',
      one: 'Due tomorrow',
    );
    return '$_temp0';
  }

  @override
  String get overviewKindOverdue => 'Overdue';

  @override
  String get overviewKindDueSoon => 'Due in the next days';

  @override
  String get overviewAlertOpen => 'Open note';

  @override
  String get overviewAlertNew => 'New note';

  @override
  String get overviewStockTooLow => 'Not enough in stock';

  @override
  String get overviewStockBelowZero => 'Stock below zero';

  @override
  String overviewMore(int count) {
    return '$count more';
  }

  @override
  String overviewShowAll(int count) {
    return 'Show all ($count)';
  }

  @override
  String get overviewShowLess => 'Show less';

  @override
  String get overviewOtherTasks => 'Other tasks';

  @override
  String get overviewRecords => 'Records';

  @override
  String get overviewSetupAll => 'Show all steps';

  @override
  String get mapDownloadTitle => 'Save maps offline';

  @override
  String get mapDownloadIntro =>
      'Loads the aerial image and the map around all plots in every zoom level onto this device. The map then shows up there at once, also without network. Best over Wi-Fi.';

  @override
  String get mapDownloadPlots => 'Plots with outline';

  @override
  String get mapDownloadTiles => 'Map tiles';

  @override
  String get mapDownloadStored => 'Already saved';

  @override
  String get mapDownloadSize => 'Still to load, about';

  @override
  String get mapDownloadCounting => 'Calculating …';

  @override
  String get mapDownloadNoPlots => 'No plots with an outline yet.';

  @override
  String get mapDownloadStart => 'Download';

  @override
  String get mapDownloadCancel => 'Stop';

  @override
  String mapDownloadProgress(int done, int total) {
    return '$done of $total';
  }

  @override
  String get mapDownloadDone => 'The maps around all plots are saved.';

  @override
  String mapDownloadFailed(int count) {
    return 'Not loaded: $count. Download again later; only these are fetched then.';
  }

  @override
  String mapDownloadNoWifi(String size) {
    return 'You are not on Wi-Fi. Load about $size over mobile data anyway?';
  }

  @override
  String get mapDownloadHint =>
      'Saved maps are deleted on sign-out. Sources: LVermGeo RLP (aerial image), BKG (map).';

  @override
  String get fertiliserAreas => 'Red and yellow areas (fertiliser ordinance)';

  @override
  String get fertiliserAreasNitrate => 'Nitrate (red)';

  @override
  String get fertiliserAreasPhosphate => 'Phosphate (yellow)';

  @override
  String get updateAvailable => 'New version available';

  @override
  String updateAvailableText(String version) {
    return 'Version $version is on the website. Download it and install it over the old one; sign-in and entries stay.';
  }

  @override
  String get updateDownload => 'Download';

  @override
  String get updateLater => 'Later';

  @override
  String get farmManager => 'Farm manager';

  @override
  String get farmManagerHint =>
      'Named as the person responsible for every plant protection application.';

  @override
  String get applPlantHeight => 'Plant height in cm (optional)';

  @override
  String get applPlantHeightInvalid => 'Please enter a height between 0 and 1000 cm.';

  @override
  String get applPlantHeightShort => 'Plant height';

  @override
  String get machineCostsSection => 'Cost per hour';

  @override
  String get machineCostsHint => 'Empty fields use the defaults (Costs → Defaults).';

  @override
  String get machineResidualValue => 'Residual value at the end in €';

  @override
  String get machineFuel => 'Diesel consumption in l/h';

  @override
  String get machineRepair => 'Repairs in €/h';

  @override
  String get machineHousing => 'Housing in €/year';

  @override
  String get machineInsurance => 'Insurance in €/year';

  @override
  String machineDefaultValue(String value) {
    return 'Empty: $value';
  }

  @override
  String get machineRateDepreciation => 'Depreciation';

  @override
  String get machineRateInterest => 'Interest';

  @override
  String get machineRateHousing => 'Housing';

  @override
  String get machineRateInsurance => 'Insurance';

  @override
  String get machineRateFixed => 'Fixed costs per year';

  @override
  String machineRateFixedPerHour(String hours) {
    return 'Fixed costs per hour (at $hours h/year)';
  }

  @override
  String get machineRateRepair => 'Repairs per hour';

  @override
  String machineRateFuel(String litres) {
    return 'Diesel and oil per hour ($litres l/h)';
  }

  @override
  String get machineRateTotal => 'Machine cost per hour';

  @override
  String machineRateEntered(String rate) {
    return 'The entered rate of $rate is used instead.';
  }

  @override
  String get machineRateMissing =>
      'A rate needs the purchase price, service life and hours per year.';

  @override
  String get costDefaultsTitle => 'Machine defaults';

  @override
  String get costDefaultsHint =>
      'Used for every machine without its own value. A new set counts for work from its date on.';

  @override
  String get costDefaultsEdit => 'Change defaults';

  @override
  String costDefaultsFrom(String date) {
    return 'valid from $date';
  }

  @override
  String get costDefaultDieselPrice => 'Diesel price in €/l';

  @override
  String get costDefaultOilShare => 'Lubricating oil in % of diesel';

  @override
  String get costDefaultOilPrice => 'Oil price in €/l';

  @override
  String get costDefaultInterest => 'Interest rate in %';

  @override
  String get costDefaultHousing => 'Housing in % of the purchase price';

  @override
  String get costDefaultInsurance => 'Insurance in % of the purchase price';

  @override
  String get costDefaultTractorFuel => 'Tractor: diesel consumption in l/h';

  @override
  String get costDefaultTractorRepair => 'Tractor: repairs in €/h';

  @override
  String get reportUsageTitle => 'Machine use';

  @override
  String reportUsageHours(String planned, String recorded, String added) {
    return 'Planned $planned · recorded $recorded · added $added';
  }

  @override
  String reportUsageMeter(String hours) {
    return 'Hour meter: $hours';
  }

  @override
  String reportUsageRates(String rate, String actual) {
    return 'Charged $rate per hour, actually $actual';
  }

  @override
  String reportUsageUnder(String amount) {
    return 'Under-recovery $amount: the work carries less than the machine costs.';
  }

  @override
  String reportUsageOver(String amount) {
    return 'Over-recovery $amount: the work carries more than the machine costs.';
  }

  @override
  String get reportUsageEntered => 'Entered rate: not split into fixed and running costs.';

  @override
  String get reportUsageHint =>
      'Fixed costs arise however much the machine runs. If it runs less than planned, every hour costs more.';

  @override
  String get reportAddedHours => 'added';

  @override
  String get machineHoursAdd => 'Add hours';

  @override
  String machineHoursAddGap(String hours) {
    return 'Add $hours from the meter';
  }

  @override
  String get machineHoursAddHint =>
      'E.g. work that was not recorded. The hours count for machine costs, but for no plot.';

  @override
  String get machineHoursField => 'Hours';

  @override
  String get machineHoursNote => 'Note (optional)';

  @override
  String get machineHoursRemove => 'Remove added hours';

  @override
  String machineDefaultPercent(String pct) {
    return '$pct % of the purchase price';
  }

  @override
  String get exportApplications => 'Applications';

  @override
  String exportAllApplications(int count) {
    return 'All in the period ($count)';
  }

  @override
  String exportApplicationsCount(int count) {
    return '$count selected';
  }

  @override
  String get exportChooseApplications => 'Choose applications';

  @override
  String get exportSelectAll => 'All';

  @override
  String get exportSelectNone => 'None';

  @override
  String get exportApply => 'Apply';

  @override
  String backupFailingSince(String date) {
    return 'Backup failing since $date';
  }

  @override
  String backupLastSuccess(String date) {
    return 'Last successful backup: $date';
  }

  @override
  String get backupNeverSucceeded => 'No successful backup yet';

  @override
  String workPlotsMore(int count) {
    return '+$count more';
  }

  @override
  String get reportEstimatedHint =>
      '* Includes estimated costs for work only ticked off, based on the recorded time of the task.';

  @override
  String get landTitle => 'Leases';

  @override
  String get landModule => 'Leases and plough swaps';

  @override
  String get landModuleHint =>
      'Map of owned, leased and swapped parcels with contracts and the rent due on 11 November. Farm manager only. Switching off only hides it; the data stay.';

  @override
  String get landRefresh => 'Reload';

  @override
  String get landAdd => 'Add';

  @override
  String get landAddParcels => 'Add parcels';

  @override
  String get landAddParcelsHint =>
      'Search the district and enter parcel numbers, several separated by commas. Missing districts are fetched by the server.';

  @override
  String get landAddLessor => 'Add lessor';

  @override
  String get landEditLessor => 'Edit lessor';

  @override
  String get landAddLease => 'Add lease';

  @override
  String get landEditLease => 'Edit lease';

  @override
  String get landAddSwap => 'Add plough swap';

  @override
  String get landEditSwap => 'Edit plough swap';

  @override
  String get landAddOral => 'Oral agreement';

  @override
  String get landUploadContract => 'Upload contract';

  @override
  String get landAgreement => 'Agreement';

  @override
  String get landWritten => 'Written';

  @override
  String get landOral => 'Oral';

  @override
  String get landViewMap => 'Map';

  @override
  String get landViewList => 'List';

  @override
  String get landViewPayday => '11 Nov';

  @override
  String get landLegend => 'Legend';

  @override
  String get landEmpty => 'No parcels yet. Add parcels with +.';

  @override
  String get landTenure => 'Tenure';

  @override
  String get landEditTenure => 'Change tenure and note';

  @override
  String get landTenureOwned => 'Owned';

  @override
  String get landTenureLeased => 'Leased';

  @override
  String get landTenureSwappedIn => 'Plough swap (worked)';

  @override
  String get landTenureOther => 'Other';

  @override
  String get landStateLeased => 'Leased with contract';

  @override
  String get landStateEnding => 'Lease ending soon';

  @override
  String get landStateNoContract => 'Lease without contract';

  @override
  String get landStateNoLease => 'Lease missing';

  @override
  String get landStateSwappedOut => 'Swapped away';

  @override
  String get landLeaseUpcoming => 'starts later';

  @override
  String get landLeaseRunning => 'running';

  @override
  String get landLeaseEnding => 'ending soon';

  @override
  String get landLeaseRenewed => 'renewed silently';

  @override
  String get landLeaseEnded => 'ended';

  @override
  String get landRentPerYear => 'Rent per year';

  @override
  String get landRentTitle => 'Rent';

  @override
  String get landRentPerYearEuro => 'Rent per year (€)';

  @override
  String get landRentPerA => 'Rent per are (€/a)';

  @override
  String get landRentHint => 'Either per are or per year; the total is worked out.';

  @override
  String get landLeasedArea => 'Leased part (m²)';

  @override
  String get landLeasedAreaHint => 'Leave empty when the whole parcel is leased.';

  @override
  String get landRenews => 'Renews by years';

  @override
  String get landRenewsHint => 'Silent renewal when nobody gives notice; empty = it ends.';

  @override
  String get landNoticeMonths => 'Notice period (months)';

  @override
  String get landStart => 'Start';

  @override
  String get landEnd => 'End';

  @override
  String get landNote => 'Note';

  @override
  String get landFreeTextHint => 'Free text, e.g. what exactly was agreed';

  @override
  String get landParcel => 'Parcel';

  @override
  String get landParcelShort => 'Parcel';

  @override
  String get landParcelUnknown => 'Parcel not found';

  @override
  String get landDistrict => 'District';

  @override
  String get landFlur => 'Flur';

  @override
  String get landArea => 'Area';

  @override
  String get landPlots => 'Plots';

  @override
  String get landLeases => 'Leases';

  @override
  String get landTerm => 'Term';

  @override
  String get landPartContents => 'Part of the parcel and note';

  @override
  String get landSwapParcels => 'Parcels';

  @override
  String get landSwapWhom => 'With whom and since when';

  @override
  String get landSwapMore => 'Part areas, compensation, note';

  @override
  String get landContact => 'Contact';

  @override
  String get landSwaps => 'Plough swaps';

  @override
  String get landSwapsHint =>
      'Given → worked. When a swapped parcel is swapped on, the chain shows every step.';

  @override
  String get landSwapFormHint =>
      'We hand over one parcel and work another instead. One of both is enough if the other is not in the app.';

  @override
  String get landGiven => 'Given (our parcel)';

  @override
  String get landReceived => 'Worked instead';

  @override
  String get landGivenArea => 'Given m²';

  @override
  String get landReceivedArea => 'Worked m²';

  @override
  String get landPartner => 'With whom';

  @override
  String get landPartnerHint => 'Name, several possible';

  @override
  String get landCompensation => 'Compensation per year (€)';

  @override
  String get landWePay => 'We pay';

  @override
  String get landPartnerPays => 'We receive';

  @override
  String get landLessor => 'Lessor';

  @override
  String get landLessors => 'Lessors';

  @override
  String get landNoLessor => 'Without lessor';

  @override
  String get landNone => 'None';

  @override
  String get landName => 'Name (surname first name)';

  @override
  String get landNameRequired => 'Please enter a name.';

  @override
  String get landAddress => 'Address';

  @override
  String get landPhone => 'Phone';

  @override
  String get landEmail => 'Email';

  @override
  String get landEdit => 'Edit';

  @override
  String get landDelete => 'Delete';

  @override
  String get landDeleteParcel => 'Remove parcel';

  @override
  String get landDeleteLeaseAsk => 'Delete this lease?';

  @override
  String get landDeleteSwapAsk => 'Delete this plough swap?';

  @override
  String get landTitleField => 'Title';

  @override
  String get landTitleRequired => 'Please enter a title.';

  @override
  String get landSignedOn => 'Signed on';

  @override
  String get landAgreedOn => 'Agreed on';

  @override
  String get landWhatAgreed => 'What was agreed';

  @override
  String get landSuperseded => 'Superseded';

  @override
  String get landSupersededHint => 'Replaced by a newer agreement; kept for reference.';

  @override
  String get landFilesTitle => 'Files';

  @override
  String get landUploadFile => 'Upload file';

  @override
  String get landTakePhoto => 'Take photo';

  @override
  String get landUploadHint => 'PDF, JPEG, PNG or HEIC, up to 40 MB.';

  @override
  String get landUploaded => 'Uploaded';

  @override
  String get landPickParcels => 'Please look up parcels first.';

  @override
  String get landPickParcel => 'Please choose a parcel.';

  @override
  String get landFilterAll => 'All';

  @override
  String get landFilterNoContract => 'Without contract';

  @override
  String get landFilterSwaps => 'Plough swaps';

  @override
  String get landOpenEnded => 'open-ended';

  @override
  String get landEnded => 'ended';

  @override
  String get landPaydayDay => 'Day';

  @override
  String get landPaydayHint =>
      'What each lessor would get on that day, from the running leases. Payments are not booked.';

  @override
  String get landPaydayWho => 'Who gets how much';

  @override
  String get landPaydayTotal => 'Total';

  @override
  String get landErrorParcelInUse => 'A lease or plough swap still refers to this parcel.';

  @override
  String get landErrorLessorInUse => 'The lessor still has leases.';

  @override
  String get landErrorParcelExists => 'The parcel is already there.';

  @override
  String get landErrorParcelNotFound => 'Parcel not found in the cadastre.';

  @override
  String get landErrorFileType => 'Only PDF, JPEG, PNG or HEIC.';

  @override
  String get landErrorFileTooLarge => 'The file is larger than 40 MB.';

  @override
  String get landErrorModuleOff => 'Leases are switched off (Settings → Modules).';

  @override
  String landDeleteAsk(String name) {
    return 'Delete “$name”?';
  }

  @override
  String landDeleteParcelAsk(String name) {
    return 'Remove parcel $name? It only leaves the lease overview.';
  }

  @override
  String landUntil(String date) {
    return 'until $date';
  }

  @override
  String landSince(String date) {
    return 'since $date';
  }

  @override
  String landWith(String name) {
    return 'with $name';
  }

  @override
  String landNoticeBy(String date) {
    return 'notice by $date';
  }

  @override
  String landPartArea(String area) {
    return 'part $area';
  }

  @override
  String landPerYear(String amount) {
    return '$amount/year';
  }

  @override
  String landCompensationOut(String amount) {
    return 'we pay $amount/year';
  }

  @override
  String landCompensationIn(String amount) {
    return 'we receive $amount/year';
  }

  @override
  String landChain(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Chain of $count steps',
      one: '1 step',
    );
    return '$_temp0';
  }

  @override
  String landFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files',
      one: '1 file',
      zero: 'no file',
    );
    return '$_temp0';
  }

  @override
  String landLessorLeases(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count leases',
      one: '1 lease',
      zero: 'no lease',
    );
    return '$_temp0';
  }

  @override
  String landParcelsAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parcels added',
      one: '1 parcel added',
    );
    return '$_temp0';
  }

  @override
  String landWithoutRent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count without rent',
      one: '1 without rent',
    );
    return '$_temp0';
  }

  @override
  String landRenewsYears(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'renews by $count years',
      one: 'renews by 1 year',
    );
    return '$_temp0';
  }

  @override
  String get guidanceTitle => 'Export fields for steering systems';

  @override
  String get guidanceHint =>
      'Cadastral parcel boundaries as a file for the tractor\'s RTK steering system';

  @override
  String get guidanceFormat => 'File format';

  @override
  String get guidanceFormatFendt => 'FendtONE – one field per plot (USB stick at the terminal)';

  @override
  String get guidanceFormatIsoxml => 'ISO-XML – Claas, Müller, Topcon, other ISOBUS terminals';

  @override
  String get guidanceFormatShapefile => 'Shapefile – John Deere Operations Center, general';

  @override
  String get guidanceFormatTrimble => 'Shapefile for Trimble (AgGPS folder)';

  @override
  String get guidanceFormatCnh => 'Shapefile for Case IH / New Holland (Shapefile folder)';

  @override
  String get guidanceFormatKml => 'KML – Google Earth, Raven, apps';

  @override
  String get guidanceTapHint =>
      'Tap the plots to export on the map. The official parcel boundaries are exported, not the drawn plot outlines.';

  @override
  String get guidanceUsbHint =>
      'Unzip the contents of the ZIP file straight onto an empty USB stick. FendtONE: the stick then holds one Field_….zip per plot – do not unzip these, import them at the terminal as fields. John Deere: upload the ZIP in Operations Center under Boundaries.';

  @override
  String get guidanceSelectAll => 'Select all';

  @override
  String get guidanceSelectNone => 'Clear selection';

  @override
  String get guidanceExport => 'Export';

  @override
  String get guidanceNothingChosen => 'No plot selected yet';

  @override
  String guidanceNoParcels(String name) {
    return '$name: no cadastral parcel recorded. Without one the boundary cannot be exported.';
  }

  @override
  String guidanceNotInCadastre(String name) {
    return '$name: a parcel is missing from the cadastre. Without an official boundary the plot cannot be exported.';
  }

  @override
  String guidancePartial(String name, String parcels) {
    return '$name holds only part of parcel $parcels. The whole parcel is exported.';
  }

  @override
  String get guidancePartOnly => 'Export only the plot\'s part';

  @override
  String guidanceBlocked(String names) {
    return 'No cadastral parcel, not exported: $names';
  }

  @override
  String get fertTitle => 'Fertilising';

  @override
  String get fertModule => 'Fertilising';

  @override
  String get fertModuleHint =>
      'Fertiliser need, records, evaluation and export under the DüV, with red and yellow areas';

  @override
  String fertSeasonShort(int year) {
    return 'Harvest $year';
  }

  @override
  String get fertSeasonLabel => 'Harvest year';

  @override
  String get fertRecords => 'Records';

  @override
  String get fertNeeds => 'Need';

  @override
  String get fertEvaluation => 'Evaluation';

  @override
  String get fertFertilisers => 'Fertilisers';

  @override
  String get fertZones => 'Red and yellow areas';

  @override
  String get fertRules => 'Rules and deadlines';

  @override
  String get fertExportPdf => 'Export as PDF';

  @override
  String get fertExportXlsx => 'Export as Excel';

  @override
  String get fertRecordAdd => 'Record fertilising';

  @override
  String get fertRecordEdit => 'Change record';

  @override
  String get fertRecordEditHint => 'The old record is kept as a reversal.';

  @override
  String get fertRecordGone => 'This record has already been changed or deleted.';

  @override
  String get fertRecordDelete => 'Delete record';

  @override
  String get fertRecordDeleteHint => 'The record is reversed and no longer counts.';

  @override
  String get fertRecordsEmpty => 'No fertilising recorded for this harvest year yet.';

  @override
  String fertRecordsHeader(int count, String total) {
    return '$count records · $total';
  }

  @override
  String fertRejected(String reason) {
    return 'Rejected by the server: $reason';
  }

  @override
  String get fertDate => 'Date';

  @override
  String get fertFertiliser => 'Fertiliser';

  @override
  String get fertWhat => 'Fertiliser and amount';

  @override
  String get fertFertiliserRequired => 'Choose a fertiliser';

  @override
  String get fertNoFertilisers =>
      'The farm manager adds fertilisers under Fertilising → Fertilisers.';

  @override
  String get fertAmountPerHa => 'Amount per ha';

  @override
  String get fertAmountRequired => 'Enter the amount in kg/ha';

  @override
  String get fertAmountTotal => 'Total amount';

  @override
  String get fertAreaHa => 'Area';

  @override
  String get fertAreaInvalid => 'Enter an area above 0, or leave empty for the whole plot';

  @override
  String get fertApplicator => 'Applied by';

  @override
  String get fertNeedAdd => 'Determine need';

  @override
  String get fertNeedInputs => 'Values for the calculation';

  @override
  String get fertNeedResult => 'Result';

  @override
  String get fertNeedDelete => 'Delete need';

  @override
  String fertNeedDeleteHint(String name) {
    return '“$name” will be deleted.';
  }

  @override
  String get fertNeedsEmpty => 'No fertiliser need determined for this harvest year yet.';

  @override
  String fertNeedsCopy(int year) {
    return 'Copy from harvest $year';
  }

  @override
  String fertSkippedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Enter $count units anew',
      one: 'Enter 1 unit anew',
    );
    return '$_temp0';
  }

  @override
  String get fertSkippedHint =>
      'These units were not taken over because their crops for the new year are not clear:';

  @override
  String fertSkippedMissing(String field) {
    return '$field: not entered for all plots';
  }

  @override
  String fertSkippedDifferent(String field) {
    return '$field: the plots differ';
  }

  @override
  String fertSkippedChoose(String field) {
    return '$field: please choose more precisely';
  }

  @override
  String get fertSkippedKind => 'The plots now belong in another determination';

  @override
  String get fertSkippedYearly => 'Second and catch crops are entered anew each year';

  @override
  String fertNeedsHeader(int count, String area) {
    return '$count units · $area';
  }

  @override
  String get fertNeedsHint =>
      'Plots with the same crop and management may form one unit. Records are kept per plot.';

  @override
  String fertDeterminedOn(String date) {
    return 'Determined on $date';
  }

  @override
  String get fertDeterminedLabel => 'Determined on (optional)';

  @override
  String get fertUnitName => 'Unit / plot';

  @override
  String get fertKind => 'Use';

  @override
  String get fertKindVineyard => 'Vineyard';

  @override
  String get fertKindArable => 'Arable';

  @override
  String get fertKindGrassland => 'Grassland';

  @override
  String get fertKindFieldForage => 'Field forage';

  @override
  String get fertKindCatchCrop => 'Second and catch crop';

  @override
  String get fertFieldYieldClass => 'Grape yield';

  @override
  String get fertFieldSoil => 'Soil type and humus';

  @override
  String get fertFieldGrowth => 'Vine growth';

  @override
  String get fertFieldSoilCare => 'Soil management';

  @override
  String get fertFieldAlleys => 'Alleys';

  @override
  String get fertFieldOrganicPrev => 'N from last year’s organic fertiliser';

  @override
  String get fertFieldP2o5Removal => 'P2O5 removal';

  @override
  String get fertFieldCrop => 'Crop';

  @override
  String get fertFieldTargetYield => 'Target yield (empty: base yield)';

  @override
  String get fertFieldPreviousCrop => 'Previous crop';

  @override
  String get fertFieldCatchCrop => 'Catch crop';

  @override
  String get fertFieldNmin => 'Nmin';

  @override
  String get fertFieldHumus => 'Humus content';

  @override
  String get fertFieldPasture24 => 'Share of 24-hour pasture';

  @override
  String get fertFieldPasture12 => 'Share of 12-hour pasture';

  @override
  String get fertFieldYieldDm => 'Yield (dry matter)';

  @override
  String get fertFieldProtein => 'Crude protein in dry matter';

  @override
  String get fertFieldLegumes => 'Legumes';

  @override
  String get fertFieldSoilSupply => 'Supply from the soil';

  @override
  String get fertFieldPureStand => 'Pure legume stand';

  @override
  String get fertStepBase => 'N need value';

  @override
  String get fertStepYield => 'Yield';

  @override
  String get fertStepCap => 'Limit';

  @override
  String get fertNLimit => 'N limit';

  @override
  String get fertP2o5Removal => 'P2O5 removal';

  @override
  String fertNminDepth(int depth) {
    return 'Nmin to $depth cm depth';
  }

  @override
  String fertForArea(String amount) {
    return 'At most $amount N on the area';
  }

  @override
  String get fertOverrides => 'Set by hand';

  @override
  String get fertOverridesHint => 'Leave empty to use the computed value.';

  @override
  String fertPlotsInOtherUnit(String plots) {
    return 'Already in another unit: $plots';
  }

  @override
  String get fertRequired => 'Required';

  @override
  String fertSuggestValue(String found) {
    return 'Taken from the plot: $found';
  }

  @override
  String get fertSuggestKind => 'Suggested from the chosen plots';

  @override
  String fertSuggestChoose(String found) {
    return 'The plot says “$found”. Please choose more precisely here.';
  }

  @override
  String fertSuggestDifferent(String found) {
    return 'The plots differ: $found. Please choose, or determine the need separately.';
  }

  @override
  String fertSuggestIncomplete(String found) {
    return 'Not entered for all plots (otherwise: $found). Please choose.';
  }

  @override
  String get fertSuggestMissing => 'Not entered for the plot';

  @override
  String get fertSuggestMixed =>
      'The chosen plots do not belong in the same determination, so nothing is suggested.';

  @override
  String get fertChooseFirst => 'First choose the marked values.';

  @override
  String get fertNumber => 'Not a valid number';

  @override
  String fertNLine(String before, String planned, String limit) {
    return 'Available N: $before + $planned of $limit';
  }

  @override
  String fertRemaining(String amount) {
    return 'Then $amount left';
  }

  @override
  String get fertPlotRecorded => 'Already recorded';

  @override
  String get fertNoContent => 'Nutrient content missing – please enter it under Fertilisers';

  @override
  String get fertWarnings => 'Notes';

  @override
  String get fertFarm => 'Farm';

  @override
  String get fertAreaWithNeed => 'Area with determined need';

  @override
  String get fertOrganicAverage => 'N from organic fertilisers on average';

  @override
  String fertAtMost(String value) {
    return 'at most $value';
  }

  @override
  String get fertSummaryDeadline => 'Record the year’s totals by';

  @override
  String get fertRedAreas => 'Red areas (nitrate)';

  @override
  String get fertArea => 'Area';

  @override
  String get fertLimitSum => 'Sum of N limits';

  @override
  String fertAllowed(String pct) {
    return 'Allowed (minus $pct %)';
  }

  @override
  String get fertAppliedAvailable => 'Applied (available N)';

  @override
  String fertAlternative(String mineral, String total) {
    return 'Or on average at most $mineral mineral N / $total total N per ha';
  }

  @override
  String get fertResult => 'Result';

  @override
  String get fertResultOk => 'complied with';

  @override
  String get fertResultExceeded => 'exceeded';

  @override
  String get fertUnits => 'Units';

  @override
  String get fertNAvailable => 'Available N';

  @override
  String get fertP2o5 => 'P2O5';

  @override
  String get fertK2o => 'K2O';

  @override
  String get fertN => 'Total N';

  @override
  String get fertEffect => 'N efficiency';

  @override
  String get fertName => 'Name';

  @override
  String get fertContent => 'Nutrient content';

  @override
  String get fertFertiliserAdd => 'Add own fertiliser';

  @override
  String get fertFertilisersEmpty =>
      'No fertilisers yet. Add your own or take them from the RLP list.';

  @override
  String get fertFromCatalog => 'Take from the RLP list';

  @override
  String fertAddCount(int count) {
    return 'Add $count';
  }

  @override
  String fertContentLine(String n, String effect, String p, String k) {
    return 'N $n % · efficiency $effect % · P2O5 $p % · K2O $k %';
  }

  @override
  String get fertContentHint =>
      'Content in kg per dt (= %). Efficiency 100 % = mineral, less = organic.';

  @override
  String get fertSolid => 'Solid manure or compost';

  @override
  String get fertSolidHint => 'Has its own shorter closed period.';

  @override
  String get fertActive => 'Active';

  @override
  String fertApplyToSeason(int year) {
    return 'Update the records of harvest $year';
  }

  @override
  String get fertApplyToSeasonHint =>
      'Each record affected is reversed and written again with the new content.';

  @override
  String fertCorrected(int count) {
    return '$count records updated';
  }

  @override
  String get fertRed => 'Red';

  @override
  String get fertYellow => 'Yellow';

  @override
  String get fertByHand => 'by hand';

  @override
  String get fertZonesRefresh => 'Check against the state map';

  @override
  String get fertZonesNever => 'Not checked yet';

  @override
  String fertZonesChecked(String date) {
    return 'Checked on $date';
  }

  @override
  String get fertZonesHint =>
      'From half of its area on, a plot counts as inside. Tap to set it by hand.';

  @override
  String get fertZoneAuto => 'By the state map';

  @override
  String get fertZoneInside => 'Inside';

  @override
  String get fertZoneOutside => 'Outside';

  @override
  String get fertRulesHint =>
      'Defaults after the DüV and the RLP state ordinance. Each value can be changed per harvest year; the evaluation always uses the current values, also for the past.';

  @override
  String get fertRulesReset => 'Reset to defaults';

  @override
  String fertRuleDefault(String value) {
    return 'Default: $value';
  }

  @override
  String fertRuleChanged(String value) {
    return 'Changed, default: $value';
  }

  @override
  String get fertRuleVineCap => 'Highest N limit in vineyards';

  @override
  String get fertRuleRedReduction => 'Red areas: reduction';

  @override
  String get fertRuleRedMineral => 'Red areas: or mineral N on average at most';

  @override
  String get fertRuleRedTotal => 'Red areas: and total N on average at most';

  @override
  String get fertRuleOrganic => 'N from organic fertilisers at most';

  @override
  String get fertRuleRecordDays => 'Record within';

  @override
  String get fertRuleNeedDeadline => 'Red areas: need determined by';

  @override
  String get fertRuleSummary => 'Year’s totals by (following year)';

  @override
  String get fertClosedPeriods => 'Closed periods for N fertilisers';

  @override
  String get fertLimits => 'Limits';

  @override
  String get fertDeadlines => 'Deadlines';

  @override
  String get fertRuleClosedArable => 'Arable land';

  @override
  String get fertRuleClosedVineyard => 'Vineyard';

  @override
  String get fertRuleClosedGrassland => 'Grassland and field forage';

  @override
  String get fertRuleClosedGrasslandRed => 'Grassland in red areas';

  @override
  String get fertRuleClosedSolid => 'Solid manure and compost';

  @override
  String get fertFrom => 'from';

  @override
  String get fertTo => 'to';

  @override
  String get fertDays => 'days';

  @override
  String get fertMonthDay => 'Enter days as DD.MM., e.g. 31.03.';

  @override
  String get fertWarnNoNeed => 'No need determined';

  @override
  String fertWarnNLimit(String applied, String limit) {
    return 'N limit exceeded: $applied of $limit kg N/ha';
  }

  @override
  String fertWarnP2o5(String applied, String limit) {
    return 'P2O5 removal exceeded in a yellow area: $applied of $limit kg/ha';
  }

  @override
  String fertWarnClosed(String start, String end) {
    return 'In the closed period ($start to $end)';
  }

  @override
  String get fertWarnInputs => 'Inputs incomplete';

  @override
  String get fertWarnPartlyRed => 'Only partly in a red area';

  @override
  String get fertWarnUndated => 'Date of the need is missing';

  @override
  String fertWarnAfterDeadline(String deadline) {
    return 'Need determined after $deadline';
  }

  @override
  String fertWarnAfterFirstDose(String first) {
    return 'Need determined after the first dose on $first';
  }

  @override
  String fertWarnMissingDeadline(String deadline) {
    return 'Need missing, the deadline was $deadline';
  }

  @override
  String fertWarnOrganicPlot(String plot, String applied, String limit) {
    return '$plot: $applied kg N/ha from organic fertilisers, allowed $limit';
  }

  @override
  String fertWarnLate(String days) {
    return 'Recorded $days days after fertilising';
  }

  @override
  String fertWarnRecordsWithoutNeed(String plots) {
    return 'Fertilised without a need: $plots';
  }

  @override
  String fertWarnPlotsWithoutNeed(String plots) {
    return 'Plots without a need: $plots';
  }

  @override
  String fertWarnZonesUnchecked(String count) {
    return '$count plots not checked against red/yellow areas';
  }

  @override
  String fertWarnTwoUnits(String plot, String units) {
    return '$plot is in two units: $units';
  }

  @override
  String fertWarnRed(String applied, String allowed) {
    return 'Red areas: $applied kg available N applied, allowed $allowed kg';
  }

  @override
  String fertWarnOrganicFarm(String applied, String limit) {
    return '$applied kg N/ha from organic fertilisers on the farm, allowed $limit';
  }

  @override
  String fertLiveLine(String perHa, String total) {
    return '$perHa · here $total';
  }

  @override
  String get setupTitle => 'Set up the Schlagkartei';

  @override
  String get setupIntro =>
      'Create the farm manager. You will use it to sign in on the browser and set up everything else.';

  @override
  String get setupCode => 'Setup code';

  @override
  String get setupCodeHint =>
      'It is part of the link the setup script showed, or the code from your cloud-init template.';

  @override
  String get setupRequired => 'Please fill in';

  @override
  String get setupDisplayName => 'Full name';

  @override
  String get setupUsernameHint => 'Only letters, digits, dot, hyphen and underscore';

  @override
  String setupPasswordShort(int count) {
    return 'At least $count characters';
  }

  @override
  String get setupPasswordRepeat => 'Repeat password';

  @override
  String get setupPasswordMismatch => 'The passwords do not match';

  @override
  String get setupButton => 'Create farm manager';

  @override
  String get setupCodeInvalid =>
      'The setup code is wrong or has expired. A new link: sudo /opt/schlagkartei/infra/install.sh';

  @override
  String get setupLocked => 'Too many wrong attempts. Please try again in 15 minutes.';

  @override
  String get setupClosed => 'This Schlagkartei is already set up. Please sign in as usual.';

  @override
  String get setupToLogin => 'To sign-in';

  @override
  String get setupUsernameTaken => 'This username is already taken.';

  @override
  String get setupLoginHint =>
      'New Schlagkartei: first create the farm manager with the setup code';

  @override
  String setupChecklistTitle(int done, int total) {
    return 'Setup: $done of $total done';
  }

  @override
  String get setupChecklistHide => 'Hide';

  @override
  String get setupChecklistShow => 'Show setup checklist';

  @override
  String get setupStepFarm => 'Enter farm and address';

  @override
  String get setupStepFarmHint => 'Shown on exports and records';

  @override
  String get setupStepPlots => 'Take plots from the application';

  @override
  String get setupStepPlotsHint => 'Upload the land use statement or the vineyard register as PDF';

  @override
  String get setupStepOutlines => 'Check outlines';

  @override
  String setupStepOutlinesOpen(int count) {
    return 'Check outlines: $count plots left';
  }

  @override
  String get setupStepOutlinesHint => 'Redraw plots that only cover part of a parcel on the map';

  @override
  String get setupStepProducts => 'Add products';

  @override
  String get setupStepProductsHint =>
      'Choose plant protection products from the BVL list, add fertilisers and others';

  @override
  String get setupStepMachines => 'Add machines';

  @override
  String get setupStepMachinesHint => 'Tractors, implements and sprayers';

  @override
  String get setupStepDevices => 'Sign in phones';

  @override
  String get setupStepDevicesHint => 'Add people, create a sign-in code and scan it with the app';

  @override
  String get setupStepBackup => 'Set up backup';

  @override
  String get setupStepBackupHint => 'Enter a target at another place and run a test backup';

  @override
  String get serverTitle => 'Server and backup';

  @override
  String get serverHint => 'Backup target, test backup, automatic updates, backup password';

  @override
  String get serverHelperMissing => 'The server helper is missing. Run once on the server:';

  @override
  String get serverRunning => 'Running on the server …';

  @override
  String get serverPasswordTitle => 'Backup password';

  @override
  String get serverPasswordHint =>
      'Without this password no backup can be restored. Print the emergency sheet or write it down and keep it in the office, not on the server.';

  @override
  String get serverEmergencySheet => 'Emergency sheet (PDF)';

  @override
  String get serverPasswordNoted => 'Password noted';

  @override
  String get serverPasswordNotedConfirm =>
      'After this the Schlagkartei no longer shows the backup password. It then only remains in infra/.env on the server.';

  @override
  String get serverBackupTitle => 'Backup';

  @override
  String get serverBackupNone => 'No backup set up yet.';

  @override
  String get serverTarget => 'Backup target';

  @override
  String get serverTargetHint =>
      'At another place than this server, e.g.\nsftp://u12345@u12345.your-storagebox.de:23//schlagkartei (Hetzner Storage Box)\nsftp:user@nas.example.com:/schlagkartei (NAS)\ns3:https://s3.provider.com/bucket/schlagkartei · b2:bucket:schlagkartei';

  @override
  String get serverKeyId => 'Access key (key ID)';

  @override
  String get serverKeySecret => 'Secret key';

  @override
  String get serverRegion => 'Region (if needed)';

  @override
  String get serverOwnPassword => 'Your password';

  @override
  String get serverOwnPasswordHint =>
      'For safety, so nobody redirects the target from a taken-over session';

  @override
  String get serverPasswordWrong => 'The password is wrong.';

  @override
  String get serverTargetSave => 'Save target';

  @override
  String get serverBackupTest => 'Start test backup';

  @override
  String get serverPublicKey => 'Key for the backup target';

  @override
  String get serverPublicKeyHint =>
      'Add it at the target (authorized_keys or the Storage Box SSH keys), then start the test backup.';

  @override
  String get serverCopy => 'Copy';

  @override
  String get serverCopied => 'Copied';

  @override
  String get serverAutoUpdate => 'Automatic updates';

  @override
  String get serverAutoUpdateHint =>
      'New released versions on Sundays at 4 am, with a backup first';

  @override
  String get navProductsStock => 'Products and stock';

  @override
  String get modulesTitle => 'Modules';

  @override
  String get modulesHint => 'What the farm uses. Switching off only hides; the data stay.';

  @override
  String get farmSetupModules => 'What do you want to use?';

  @override
  String get moduleSpray => 'Plant protection';

  @override
  String get moduleSprayHint =>
      'Products with BVL approval, products and tank fillings in the task, applications and export for the records';

  @override
  String get moduleStock => 'Stock';

  @override
  String get moduleStockHint =>
      'Stock of products with deliveries and stocktaking; when off, use is still booked';

  @override
  String get moduleMachines => 'Machines and maintenance';

  @override
  String get moduleMachinesHint =>
      'Machines and implements at work, operating hours, maintenance and defects';

  @override
  String get moduleAlerts => 'Notes';

  @override
  String get moduleAlertsHint =>
      'Report disease, pests, damage or trellis problems with photo and location';

  @override
  String get moduleGps => 'GPS and track lines';

  @override
  String get moduleGpsHint =>
      'Assign plots by GPS while working, track lines and colleagues\' position; when off, work is booked by tapping';

  @override
  String get moduleCosts => 'Costs';

  @override
  String get moduleCostsHint =>
      'Cost rates for people and machines, machine rate, costs in the reports';

  @override
  String get moduleResearch => 'Farm comparison';

  @override
  String get moduleResearchHint =>
      'Compare working hours per hectare with other farms without names; the data are also kept for research. Nothing is sent before you agree (vineyards only, in the web app)';

  @override
  String get moduleWeingut => 'Reconciliation with Weingut.db';

  @override
  String get moduleWeingutHint =>
      'Reconcile plots, machines and leases with the Weingut database from the iMac';

  @override
  String get researchAlsoTitle => 'Also: research';

  @override
  String researchAlso(String researcher) {
    return '$researcher also keeps the data sent in order to evaluate them scientifically later, for example on the labour needed in viticulture. They stay without names for this too; only combined results are published.';
  }

  @override
  String get researchOpenComparison => 'View the comparison';

  @override
  String get researchOpenComparisonHint =>
      'Your working hours per hectare next to those of other farms and the KTBL values';

  @override
  String get moduleAssistant => 'AI assistant';

  @override
  String get moduleAssistantHint =>
      'Ask about your data and get suggested entries, with your own API key from Anthropic (Claude) or OpenAI (ChatGPT). Data leave the server for this; nothing is sent before you confirm';

  @override
  String get assistantTitle => 'AI assistant';

  @override
  String get assistantSettingsHint => 'Provider, API key, who may ask, monthly limit';

  @override
  String get assistantSettingsIntro =>
      'The AI assistant answers questions about plots, work, tasks, plant protection, stock and alerts and suggests new entries. It never saves anything by itself: a suggestion opens the normal form. You need your own API key; the provider bills you directly.';

  @override
  String get assistantProvider => 'Provider';

  @override
  String get assistantModel => 'Model';

  @override
  String get assistantModelHint =>
      'Smaller models are cheaper and faster, larger ones answer more thoroughly.';

  @override
  String get assistantKey => 'API key';

  @override
  String get assistantKeyHint =>
      'From the provider\'s console (console.anthropic.com or platform.openai.com). It is stored encrypted on the server and never shown again.';

  @override
  String assistantKeyStored(String hint) {
    return 'Stored ($hint). Leave empty to keep it.';
  }

  @override
  String get assistantKeyUnreadable =>
      'The stored key can no longer be read (server setting changed). Please enter it again.';

  @override
  String get assistantKeyRemove => 'Delete key';

  @override
  String get assistantTest => 'Test connection';

  @override
  String get assistantTestOk => 'Connection works.';

  @override
  String get assistantWho => 'Who may ask?';

  @override
  String get assistantAllowStaff => 'Permanent staff';

  @override
  String get assistantAllowSeasonal => 'Seasonal workers';

  @override
  String get assistantLimit => 'Requests per month';

  @override
  String get assistantLimitHint =>
      'For the whole farm. Once reached, the assistant stops answering until the end of the month.';

  @override
  String get assistantLimitInvalid => 'A number from 1 to 100000';

  @override
  String assistantUsage(int used, int limit, int input, int output) {
    return 'This month: $used of $limit requests ($input tokens sent, $output tokens answered).';
  }

  @override
  String get assistantCheckFields => 'Please check model and monthly limit.';

  @override
  String get assistantNoticeTitle => 'Notice on data transfer';

  @override
  String assistantNoticeTransfer(String provider) {
    return 'For every question the server sends data of your farm to $provider (USA) so the model can answer.';
  }

  @override
  String get assistantNoticeWhat =>
      'Sent are the question and what the model looks up for it: plots with names and areas, recorded work, tasks, plant protection applications, stock and alerts. Costs, leases and credentials are never sent.';

  @override
  String get assistantNoticeNames =>
      'Names of people are replaced by refs like \"Person 3\" before sending and put back only in the answer. What you type into free text may still contain names.';

  @override
  String assistantNoticeTraining(String provider) {
    return 'Under $provider\'s terms, data sent through the API are not used for training. Check the current terms in your account.';
  }

  @override
  String assistantNoticeContract(String provider) {
    return 'If staff data are processed, your farm usually needs a data processing agreement (DPA) with $provider; providers offer it in the account.';
  }

  @override
  String get assistantNoticeSaving =>
      'The assistant saves nothing itself. Your server only records per request who asked and how many tokens it took, not the content.';

  @override
  String get assistantNoticeAccept => 'Understood, allow sending';

  @override
  String get assistantIntro =>
      'Ask about your data or tell what was done. Suggestions open the normal form; saving happens there.';

  @override
  String get assistantExample1 => 'What was done last week?';

  @override
  String get assistantExample2 => 'Which tasks are due this week?';

  @override
  String get assistantExample3 => 'I mulched for 3 hours today';

  @override
  String get assistantInputHint => 'Question or what was done …';

  @override
  String get assistantSend => 'Send';

  @override
  String get assistantNewChat => 'New conversation';

  @override
  String get assistantCloudNote =>
      'Answers come from the provider in the cloud and may contain mistakes.';

  @override
  String assistantRemaining(int count) {
    return '$count requests left this month.';
  }

  @override
  String get assistantProposalWork => 'Suggestion: work entry';

  @override
  String get assistantProposalTask => 'Suggestion: task';

  @override
  String get assistantProposalAlert => 'Suggestion: alert';

  @override
  String get assistantProposalHint => 'Not saved yet.';

  @override
  String get assistantProposalOpen => 'Open in form';

  @override
  String assistantHours(double hours) {
    final intl.NumberFormat hoursNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String hoursString = hoursNumberFormat.format(hours);

    return '$hoursString h';
  }

  @override
  String get assistantLimitReached => 'The monthly limit for the AI assistant has been reached.';

  @override
  String get assistantNotAllowed =>
      'The farm manager has not enabled the AI assistant for your role.';

  @override
  String get assistantNotConfigured =>
      'The AI assistant is not set up yet (Settings → AI assistant).';

  @override
  String get assistantKeyInvalid => 'The API key was rejected. Please check the settings.';

  @override
  String get assistantNoCredit => 'There is no credit left with the provider.';

  @override
  String get assistantModelUnknown =>
      'The provider does not know this model. Please choose another.';

  @override
  String get assistantProviderBusy => 'The provider is busy right now. Please try again shortly.';

  @override
  String get assistantProviderUnreachable => 'The provider cannot be reached.';

  @override
  String get assistantRefused => 'The model declined this request.';

  @override
  String get assistantTooManySteps =>
      'The question was too broad. Please narrow it, e.g. by period or plot.';

  @override
  String get assistantProviderError => 'An error occurred at the provider.';

  @override
  String get workGroupPruning => 'Pruning & wood';

  @override
  String get workGroupCanopy => 'Canopy work';

  @override
  String get workGroupVintage => 'Crop load & harvest';

  @override
  String get workGroupSoil => 'Tillage';

  @override
  String get workGroupSowing => 'Sowing & crop care';

  @override
  String get workGroupProtection => 'Plant protection';

  @override
  String get workGroupFertilising => 'Fertilising';

  @override
  String get workGroupEstablishment => 'Establishment';

  @override
  String get workGroupHarvest => 'Harvest';

  @override
  String get workGroupGeneral => 'General';

  @override
  String get workGroupOwn => 'Own';

  @override
  String get workTypeGroup => 'Group';

  @override
  String get workTypeBranch => 'Branch';

  @override
  String get connectorTitle => 'AI connections';

  @override
  String get connectorIntro =>
      'With your own Claude or ChatGPT subscription you can ask questions about the farm records there. The app answers with your rights; people only appear as references, and nothing is saved.';

  @override
  String get connectorAddress => 'Address for the connector';

  @override
  String get connectorCopy => 'Copy';

  @override
  String get connectorCopied => 'Address copied';

  @override
  String get connectorStepsClaude =>
      'Claude: Settings → Connectors → add custom connector, paste the address, then “Connect”.';

  @override
  String get connectorStepsChatgpt =>
      'ChatGPT: Settings → Apps and connectors → create a custom connector (developer mode, depending on the plan), paste the address.';

  @override
  String get connectorEnterCode => 'Enter code';

  @override
  String get connectorCodeHint =>
      'The code is shown on the sign-in page that Claude or ChatGPT opens when connecting.';

  @override
  String get connectorCheck => 'Continue';

  @override
  String connectorConfirmTitle(String name) {
    return 'Connect $name?';
  }

  @override
  String connectorConfirmText(String name, String host) {
    return '$name gets read access to the farm records with your rights. The answer goes to $host. Only allow if you started this connection yourself just now.';
  }

  @override
  String get connectorDeny => 'Deny';

  @override
  String get connectorAllow => 'Allow';

  @override
  String get connectorAllowed => 'Connected. The sign-in page continues by itself.';

  @override
  String get connectorDenied => 'Denied.';

  @override
  String connectorRevokeTitle(String name) {
    return 'Disconnect $name?';
  }

  @override
  String get connectorRevokeText =>
      'This connection then has no access any more. To connect again, sign in again in Claude or ChatGPT.';

  @override
  String get connectorRevoke => 'Disconnect';

  @override
  String connectorSince(String since, String last) {
    return 'connected $since · last used $last';
  }

  @override
  String get connectorMine => 'My connections';

  @override
  String get connectorNone => 'No connections.';

  @override
  String get connectorEveryone => 'All connections of the farm';

  @override
  String get connectorPeople => 'Person references';

  @override
  String get connectorPeopleHint =>
      'Claude and ChatGPT never see names. How to read their answers:';

  @override
  String get connectorInactive => 'no longer active';

  @override
  String get connectorCodeUnknown => 'This code does not exist or has expired.';

  @override
  String get connectorTooManyAttempts => 'Too many attempts. Please wait a minute.';

  @override
  String get connectorOff => 'The AI connection is switched off.';

  @override
  String get connectorDraftBroken =>
      'This link is incomplete. Please ask Claude or ChatGPT for a new suggestion.';

  @override
  String get connectorDraftHome => 'To the overview';

  @override
  String get connectorSettingsTitle => 'Connector for Claude and ChatGPT';

  @override
  String get connectorSettingsIntro =>
      'Everyone uses their own Claude or ChatGPT subscription, without an API key. Who may ask is set above.';

  @override
  String get connectorNoHttps =>
      'The server is not reachable over HTTPS; the connector needs a public HTTPS address.';

  @override
  String get connectorSwitch => 'Allow connector';

  @override
  String get connectorSwitchHint =>
      'Switching off blocks all connections at once; they stay listed.';

  @override
  String get connectorNoticeTitle => 'Notice on the connector';

  @override
  String get connectorNoticeTransfer =>
      'Whoever connects uses their own subscription with Anthropic (Claude) or OpenAI (ChatGPT). What the app returns for a question goes to that provider, usually in the USA.';

  @override
  String get connectorNoticeWhat =>
      'Only what a question needs is fetched: plots, work, tasks, stock, alerts, with the rights of the person who connected. Never costs, leases or credentials.';

  @override
  String get connectorNoticeNames =>
      'Names never leave: people are called “Person 3” there. Who is who is listed in the app under AI connections.';

  @override
  String get connectorNoticeTraining =>
      'Note: with personal plans the providers may use conversations to train their models unless this is switched off in their settings. With the API key above this is not the case.';

  @override
  String get connectorNoticeContract =>
      'A personal plan usually comes without a data processing agreement between the farm and the provider. Only allow the connector if that is acceptable for your farm.';

  @override
  String get connectorNoticeSaving =>
      'Nothing is saved: suggestions come as a link that opens the normal form. Every connection can be ended in the app at any time.';

  @override
  String get moduleDescription => 'Plot description';

  @override
  String get moduleDescriptionHint =>
      'Rootstock, rows and estimated row lengths; per year training and soil management, on fields crop, catch crop and tillage';

  @override
  String descWineYear(int year) {
    return 'Wine year $year';
  }

  @override
  String descCropYear(int year) {
    return 'Harvest year $year';
  }

  @override
  String get descTraining => 'Training system';

  @override
  String get descCanes => 'Canes';

  @override
  String get descSoil => 'Soil management';

  @override
  String get descTillage => 'Tillage';

  @override
  String get descCatchCrop => 'Catch crop before the crop';

  @override
  String get descNotEntered => 'Not entered yet';

  @override
  String get descEnter => 'Enter';

  @override
  String get descChange => 'Change';

  @override
  String get descEarlier => 'Earlier years';

  @override
  String get descOwn => 'Own entry …';

  @override
  String get descOwnLabel => 'Own entry';

  @override
  String get descNone => 'not given';

  @override
  String get trainingFlatBow => 'Flat bow';

  @override
  String get trainingHalfBow => 'Half bow';

  @override
  String trainingFlatBowCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count flat bows',
      one: '1 flat bow',
    );
    return '$_temp0';
  }

  @override
  String trainingHalfBowCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count half bows',
      one: '1 half bow',
    );
    return '$_temp0';
  }

  @override
  String get trainingCordon => 'Cordon';

  @override
  String get trainingMinimal => 'Minimal pruning';

  @override
  String get trainingReverse => 'Reverse training';

  @override
  String get soilAllGreen => 'All alleys green';

  @override
  String get soilAlternateGreen => 'Every 2nd alley green';

  @override
  String get soilAllOpen => 'All alleys open';

  @override
  String get tillagePlough => 'Plough';

  @override
  String get tillageMulch => 'Mulch tillage';

  @override
  String get tillageDirect => 'Direct drilling';

  @override
  String get shapeTitle => 'Estimated from the map';

  @override
  String shapeHint(String metres) {
    return 'Estimates from the outline, row direction and number of rows; $metres m of headland are taken off each row end.';
  }

  @override
  String get shapeWidth => 'Plot width';

  @override
  String get shapeLength => 'Plot length';

  @override
  String get shapeRowLength => 'Row length';

  @override
  String shapeRowRange(String min, String max, String mean) {
    return '$min to $max m, $mean m on average';
  }

  @override
  String get shapeRowMetres => 'Row metres';

  @override
  String get shapeVines => 'Vines';

  @override
  String get shapeDirection => 'Row direction';

  @override
  String get shapeFromEntered => 'entered';

  @override
  String get shapeFromTracks => 'from GPS tracks';

  @override
  String get shapeFromOutline => 'from the outline';

  @override
  String get shapeRowCount => 'Rows';

  @override
  String get shapeFromSpacing => 'from the row spacing';

  @override
  String get shapeNoRows =>
      'Enter the number of rows and the app estimates row lengths and a pointed end.';

  @override
  String get shapeTaper => 'Runs to a point';

  @override
  String shapeTaperValue(String side, int rows, String metres) {
    return 'towards the $side: $rows shorter rows, the shortest $metres m';
  }

  @override
  String get shapeNoTaper => 'no';

  @override
  String get shapeUnavailable => 'The estimate needs a connection to the server.';

  @override
  String get compassN => 'north';

  @override
  String get compassNE => 'north-east';

  @override
  String get compassE => 'east';

  @override
  String get compassSE => 'south-east';

  @override
  String get compassS => 'south';

  @override
  String get compassSW => 'south-west';

  @override
  String get compassW => 'west';

  @override
  String get compassNW => 'north-west';

  @override
  String surveyTitle(int year) {
    return 'Plot description $year';
  }

  @override
  String get surveyMenu => 'Yearly check';

  @override
  String surveyIntro(int year) {
    return 'Training and soil management apply to the wine year $year. The last entry is suggested each time.';
  }

  @override
  String surveyOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count plots open',
      one: '1 plot open',
      zero: 'All plots entered',
    );
    return '$_temp0';
  }

  @override
  String get surveyCopyAll => 'All open ones as last year';

  @override
  String surveyCopied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count plots taken over',
      one: '1 plot taken over',
      zero: 'Nothing to take over',
    );
    return '$_temp0';
  }

  @override
  String surveySelected(int count) {
    return '$count selected';
  }

  @override
  String get surveySetTraining => 'Set training';

  @override
  String get surveySetSoil => 'Set soil management';

  @override
  String surveyLastYear(int year, String value) {
    return 'last $year: $value';
  }

  @override
  String get surveyNoPrevious => 'never entered';

  @override
  String get surveyCropMissing => 'Crop missing';

  @override
  String surveyCardTitle(int year) {
    return 'Year $year: describe the plots';
  }

  @override
  String surveyCardBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Enter training and soil management for $count plots',
      one: 'Enter training and soil management for 1 plot',
    );
    return '$_temp0';
  }

  @override
  String surveyCardBodyArable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Enter crop and catch crop for $count plots',
      one: 'Enter crop and catch crop for 1 plot',
    );
    return '$_temp0';
  }

  @override
  String surveyCardBodyBoth(int vineyards, int fields) {
    return 'Open: viticulture $vineyards, arable $fields';
  }

  @override
  String surveyIntroArable(int year) {
    return 'Crop, catch crop and tillage for the harvest $year. The catch crop meant is the one before this crop, i.e. in the winter before. A plot is done once crop and catch crop are entered; “No catch crop” is an answer too.';
  }

  @override
  String get surveyCopyTillage => 'Tillage as last year';

  @override
  String get surveySetCrop => 'Set crop';

  @override
  String get surveySetCatchCrop => 'Set catch crop';

  @override
  String get surveySetTillage => 'Set tillage';

  @override
  String get surveyCatchCropMissing => 'Catch crop missing';

  @override
  String surveyPreviousCrop(int year, String crop) {
    return 'Previous crop $year: $crop';
  }

  @override
  String get surveyAsLastYear => 'As last year';

  @override
  String get surveyClear => 'Clear selection';

  @override
  String get surveyShortcutOpen => 'Open ones';

  @override
  String surveyShortcut(String name, int chosen, int total) {
    return '$name · $chosen/$total';
  }

  @override
  String surveyShortcutWithOpen(String name, int chosen, int total, int open) {
    return '$name · $chosen/$total · $open open';
  }

  @override
  String surveyShortcutHint(int chosen, int total, int open) {
    return '$chosen of $total plots selected, $open still open';
  }

  @override
  String get surveyMarkOpen => 'open';

  @override
  String get surveyMarkDone => 'entered';

  @override
  String get surveyMarkChosen => 'selected';

  @override
  String surveyNoOutline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count plots are not on the map. Show in the list',
      one: '1 plot is not on the map. Show in the list',
    );
    return '$_temp0';
  }

  @override
  String get surveyNoOutlineFilter => 'Only plots without an outline';

  @override
  String get surveyOverwriteTitle => 'Something is already entered';

  @override
  String surveyOverwriteBody(int count, int total, String value) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count of $total plots already have something else. “Overwrite” replaces it with “$value”.',
      one: '1 of $total plots already has something else. “Overwrite” replaces it with “$value”.',
    );
    return '$_temp0';
  }

  @override
  String get surveyOverwrite => 'Overwrite';

  @override
  String surveyOnlyEmpty(int count) {
    return 'Only fill empty ones ($count)';
  }

  @override
  String get surveyNothingToChange => 'It is already entered everywhere.';

  @override
  String get surveyCropsNeedUpdate =>
      'The crop can be entered here once the server is updated; until then in the plot itself.';

  @override
  String get catchCropNone => 'No catch crop';

  @override
  String get catchCropFrozen => 'winter-killed non-legume';

  @override
  String get catchCropAutumn => 'non-legume incorporated in autumn';

  @override
  String get catchCropSpring => 'non-legume incorporated in spring';

  @override
  String get catchCropLegumeFrozen => 'winter-killed legume';

  @override
  String get catchCropLegumeAutumn => 'legume incorporated in autumn';

  @override
  String get catchCropHalfLegumeSpring => '50% legume incorporated in spring';

  @override
  String get catchCropLegumeSpring => 'legume incorporated in spring';

  @override
  String get catchCropFodder => 'non-legume used as fodder';

  @override
  String get catchCropLegumeFodder => 'legume used as fodder';

  @override
  String get trainingBow => 'Cane (flat and half bow)';

  @override
  String benchmarkOnlyTraining(String training) {
    return 'only $training';
  }

  @override
  String benchmarkOthersShort(String median, int farms) {
    return 'others median $median ($farms farms)';
  }

  @override
  String get benchmarkTrainingHint =>
      'The “only …” lines count the plots with this training system in the vintage (plot description).';

  @override
  String get cadastreTitle => 'Cadastral parcels';

  @override
  String get cadastreHint => 'Load districts, or reload them after parcels were split';

  @override
  String get cadastreIntro =>
      'Parcels with their outlines come from the surveying office of Rhineland-Palatinate. Districts named in the subsidy application are loaded automatically. Here you load more, or fetch the current state after parcels were split.';

  @override
  String get cadastreSearch => 'Search district';

  @override
  String get cadastreSearchHint => 'Type the name and choose it from the list';

  @override
  String get cadastreLoad => 'Load';

  @override
  String get cadastreReload => 'Reload';

  @override
  String get cadastreNone => 'No district loaded yet.';

  @override
  String cadastreStored(int count, String date) {
    return '$count parcels · as of $date';
  }

  @override
  String cadastreResult(String name, int parcels, int removed) {
    return '$name: $parcels parcels loaded, $removed no longer exist';
  }

  @override
  String get cadastreNotFound => 'The surveying office does not know this district.';

  @override
  String get cadastreUnreachable =>
      'The surveying office cannot be reached right now. Please try again later.';

  @override
  String get serverStorageBox => 'Hetzner Storage Box';

  @override
  String get serverOtherTarget => 'Other target';

  @override
  String get serverBoxUser => 'Storage Box username';

  @override
  String get serverBoxUserHint => 'e.g. u12345, shown with the Storage Box in your Hetzner account';

  @override
  String get serverBoxPassword => 'Storage Box password';

  @override
  String get serverBoxHint =>
      'First switch on “SSH support” and “External reachability” for the Storage Box in your Hetzner account. The server needs the box password only once, to put its key there. It is not stored.';

  @override
  String get serverBoxConnect => 'Connect and test backup';

  @override
  String get serverBoxMissing => 'Enter the user and the password of the Storage Box.';

  @override
  String get serverUnavailable => 'Only works once the helper runs on the server (see above).';

  @override
  String get serverRefresh => 'Reload';

  @override
  String get farmSwitchTitle => 'Farm';

  @override
  String get farmAdd => 'Add another farm';

  @override
  String get farmAddHint =>
      'Scan the sign-in code of the other farm. The current farm stays signed in on this device.';

  @override
  String farmPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries not sent',
      one: '1 entry not sent',
    );
    return '$_temp0';
  }

  @override
  String get farmSwitching => 'Switching farm …';

  @override
  String get farmSwitchBlocked => 'Please finish the running work first, then switch the farm.';

  @override
  String farmAlreadyAdded(String farm) {
    return '$farm is already signed in on this device. Switch under More → Farm.';
  }

  @override
  String farmRemovedRevoked(String farm) {
    return '$farm signed this device out. This farm\'s data was deleted from the device.';
  }

  @override
  String farmRemovedLoggedOut(String farm) {
    return 'Signed out of $farm.';
  }

  @override
  String logoutFarmBody(String farm) {
    return 'The data of $farm on this device will be deleted. The other farms stay signed in.';
  }

  @override
  String get entryNotFound =>
      'Not found. The entry may have been deleted or the link is out of date.';

  @override
  String get entryNotFoundBack => 'Back';

  @override
  String get errorInvalidInput =>
      'The server did not accept the input. Please check whether a field is too long or a number does not fit.';

  @override
  String get errorModuleOff => 'This feature is switched off (Settings → Modules).';

  @override
  String get errorDemoLocked => 'This is locked in the public demo.';

  @override
  String get errorDemoFull => 'The demo takes no more entries today. Please try again tomorrow.';

  @override
  String get demoNotice =>
      'Public demo: please do not enter real data. All visitors can see it, and everything is reset at night.';

  @override
  String get discardTitle => 'Discard input?';

  @override
  String get discardBody => 'What you entered has not been saved yet.';

  @override
  String get discardKeep => 'Keep editing';

  @override
  String get discardConfirm => 'Discard';

  @override
  String get plotYearInvalid => 'Please enter a year between 1900 and 2100.';

  @override
  String get plotRowCountInvalid => 'Please enter a whole number from 1.';

  @override
  String get plotSpacingInvalid => 'Please enter a number in metres, e.g. 2.0.';

  @override
  String get plotAzimuthInvalid => 'Please enter degrees from 0 to below 360.';

  @override
  String get plotParcelsMissing => 'Please choose at least one parcel.';

  @override
  String get sprayValueTooLarge => 'This value is very large. Please check it.';

  @override
  String get liveNoTaskHint => 'Without a task. The farm manager can add the task later.';

  @override
  String get liveWhichTask => 'What are you working on?';

  @override
  String get workWithoutTask => 'Without a task';

  @override
  String get liveNeedsRecordHint =>
      'This work needs a record. Choose a task, or create one for it after the work.';

  @override
  String get workAddTask => 'Create a task for it';

  @override
  String get workBookedToTask => 'Task created and the work booked to it.';

  @override
  String get productAddNew => 'Add new';

  @override
  String get productAddOffline =>
      'New products can only be added with a connection to the server. Your entries are kept.';

  @override
  String get productDensity => 'Density (kg per litre)';

  @override
  String get productDensityHint =>
      'See the data sheet, e.g. 1.28 for UAN solution. Used to convert kg into litres.';

  @override
  String get productDensityMissing =>
      'Density missing: kg cannot be converted into litres, the consumption is not taken from the stock.';

  @override
  String get productDensityEnter => 'Enter density';

  @override
  String get productDensityShort => 'Density missing';

  @override
  String get productPiecesNoStock =>
      'Kept in pieces: kg cannot be converted, the consumption is not taken from the stock.';

  @override
  String get needTitle => 'Material needed';

  @override
  String get needOpenPlots => 'For all plots that have no record yet.';

  @override
  String get needNeeded => 'Needed';

  @override
  String get needStock => 'In stock';

  @override
  String get needOthers => 'For other open tasks';

  @override
  String get needToBuy => 'Still to buy';

  @override
  String get needEnough => 'Nothing, stock is enough';

  @override
  String get needOthersIncomplete =>
      'The need of other fertilising tasks is missing here because the density is missing.';

  @override
  String get fertStockUnit => 'Stock unit';

  @override
  String get stockFromFertRecord => 'from fertiliser record';

  @override
  String get priceTitle => 'Fixed prices';

  @override
  String get priceHint =>
      'Used as long as no purchase with a price has been booked. A purchase price always goes first.';

  @override
  String get priceNone => 'No fixed price entered';

  @override
  String get priceMissing => 'Price missing';

  @override
  String get priceMissingHint =>
      'Without a price this product is missing from the costs. Enter a fixed price or book the purchase with its price.';

  @override
  String get priceAdd => 'Add price';

  @override
  String get priceEdit => 'Edit price';

  @override
  String get priceExists => 'There is already a price for this day.';

  @override
  String needPackages(String quantity, int count, String size) {
    return '$quantity ($count × $size)';
  }

  @override
  String priceLabel(String unit) {
    return 'Price (€ per $unit)';
  }

  @override
  String reportProductsWithoutDensity(int count) {
    return '$count fertilisers without density: quantity and costs missing – costs incomplete';
  }

  @override
  String get treatBranch => 'What for?';

  @override
  String treatHarvest(int year) {
    return 'Harvest $year';
  }

  @override
  String get treatMoreCrops => 'Other crop …';

  @override
  String treatNoneGrown(int year) {
    return 'No field has a crop entered for harvest $year.';
  }

  @override
  String treatNoCrop(int year, String plots) {
    return 'Without a crop for harvest $year and therefore not offered: $plots';
  }

  @override
  String get treatEnterCrops => 'Enter crops';

  @override
  String treatPlotMismatch(String plots) {
    return 'Does not match the choice above: $plots';
  }

  @override
  String treatProductMismatch(String products) {
    return 'Not authorised for the chosen crop: $products';
  }

  @override
  String get treatRemove => 'Remove';

  @override
  String treatCropChanged(String plot, String planned, String crop) {
    return '$plot: It was planned for $planned, now it is $crop. Please check.';
  }

  @override
  String pickFitting(String crops) {
    return 'Only authorised for $crops';
  }

  @override
  String get pickSome => 'not authorised for every chosen crop';

  @override
  String get pickNone => 'not authorised for the chosen crop';

  @override
  String get pickUnknown => 'authorisation for the crop not checked';

  @override
  String get bbchPlanned => 'Expected BBCH (optional)';

  @override
  String get bbchPick => 'Choose growth stage';

  @override
  String get bbchScaleVine => 'Grapevine';

  @override
  String get bbchScaleBeet => 'Beet';

  @override
  String get bbchScaleRape => 'Oilseed rape';

  @override
  String get bbchScalePotato => 'Potato';

  @override
  String get bbchScaleGeneral => 'General scale';

  @override
  String bbchScaleLabel(String scale) {
    return 'Scale: $scale';
  }

  @override
  String bbchNotListed(String code, String scale) {
    return '$code is not described in the scale “$scale”.';
  }

  @override
  String bbchSeveral(String crop) {
    return 'Scale of the crop with the largest area ($crop). The stage applies to all plots; record different stages separately.';
  }

  @override
  String get bbchSource => 'After the BBCH monograph (JKI 2018), shortened; descriptions in German';

  @override
  String rulesCrop(String crop) {
    return 'Authorisation for $crop';
  }

  @override
  String get rulesPick => 'Use against';

  @override
  String get rulesPickNone => 'not chosen';

  @override
  String get rulesDiffer => 'Depends on the pest, please choose:';

  @override
  String rulesMoreUses(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'and $count more uses',
      one: 'and 1 more use',
    );
    return '$_temp0';
  }

  @override
  String get rulesConditions => 'Conditions of use';

  @override
  String get rulesConditionsMore => 'Depending on the use, more apply.';

  @override
  String rulesOther(int count) {
    return 'Other requirements ($count)';
  }

  @override
  String get rulesDetails => 'All details';

  @override
  String rulesNoUse(String crop) {
    return 'No use is authorised for $crop.';
  }

  @override
  String rulesUnchecked(String what) {
    return 'Not checked: $what';
  }

  @override
  String get rulesFooter =>
      'The product label is decisive. Never checked: distances, rules on crop rotation and active substances, other requirements, and applications not recorded in this app.';

  @override
  String get uncheckedUses => 'authorisation (no BVL data on the uses)';

  @override
  String get uncheckedCrop => 'plots without a crop';

  @override
  String get uncheckedDose => 'dose (no comparable figure)';

  @override
  String get uncheckedStage => 'growth stage (not entered)';

  @override
  String get uncheckedCount => 'number of applications (no maximum in the data)';

  @override
  String get uncheckedHistory => 'number and interval of applications (records not available here)';

  @override
  String get uncheckedInterval => 'interval between applications';

  @override
  String get uncheckedPerInfestation => 'maximum per infestation';

  @override
  String get uncheckedPerYear => 'maximum amount per crop or year';

  @override
  String get uncheckedDate => 'requirement with a date';

  @override
  String get aspectDose => 'dose';

  @override
  String get aspectStage => 'BBCH';

  @override
  String get aspectCount => 'number of applications';

  @override
  String get aspectInterval => 'interval';

  @override
  String get aspectCalendar => 'period';

  @override
  String warnCount(String product, int count, int max, String plots) {
    return '$product: This makes $count applications, at most $max are authorised ($plots). Only what is recorded in this app is counted.';
  }

  @override
  String warnInterval(String product, String interval, String plots) {
    return '$product: The minimum interval of $interval to another recorded application is not kept ($plots).';
  }

  @override
  String warnClosed(String product, String code, String text) {
    return '$product: The day is in the closed period. $code: $text';
  }

  @override
  String warnConditional(String product, String code, String text) {
    return '$product: Please check whether this applies to the land. $code: $text';
  }

  @override
  String warnDepends(String product, String aspects) {
    return '$product: Not authorised like this for every pest ($aspects). Please choose the use at the product.';
  }

  @override
  String useCount(int count) {
    return 'max. $count per crop or year';
  }

  @override
  String usePerInfestation(int count) {
    return 'max. $count per infestation';
  }

  @override
  String useMaxAmount(String amount) {
    return 'max. $amount per crop or year';
  }

  @override
  String get useAnyStage => 'BBCH not stated';

  @override
  String get sourceBbch => 'Growth stages (BBCH)';

  @override
  String get fertSkippedAsk => 'Several entries fit here. Please choose and create the unit:';

  @override
  String get fertSkippedCreate => 'Create';

  @override
  String get fertSkippedCreated => 'Created';

  @override
  String fertNeedsMissing(int count, int year) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count units from harvest year $year are still missing',
      one: '1 unit from harvest year $year is still missing',
    );
    return '$_temp0';
  }

  @override
  String get fertNeedsMissingConfirm => 'Take over these units? Existing ones stay unchanged.';

  @override
  String get purposeTitle => 'Intended use';

  @override
  String get purposeNone => 'Not stated';

  @override
  String get purposeMissing => 'Intended use not stated';

  @override
  String get purposeHint =>
      'Some products are authorised for one use only. Without it the app cannot check that.';

  @override
  String get purposeGrain => 'Grain';

  @override
  String get purposeMaizeGrain => 'Grain maize';

  @override
  String get purposeMaizeSilage => 'Silage maize';

  @override
  String get purposeMaizeFeed => 'Fodder maize';

  @override
  String get purposeSilage => 'Silage';

  @override
  String get purposeCcm => 'Corn cob mix (CCM)';

  @override
  String get purposeForage => 'Forage';

  @override
  String get purposeBiofuel => 'Biofuel';

  @override
  String get purposeSeed => 'Seed production';

  @override
  String get purposeSeedPotato => 'Seed potato';

  @override
  String get purposeWare => 'Ware potato';

  @override
  String get purposeProcessing => 'Processing potato';

  @override
  String get purposeStarch => 'Starch potato';

  @override
  String get purposeQualityAb => 'Wheat, quality A/B';

  @override
  String get purposeQualityC => 'Wheat, quality C';

  @override
  String get purposeQualityE => 'Wheat, quality E';

  @override
  String get purposeBrewing => 'Brewing';

  @override
  String get purposeWholecrop => 'Whole-crop silage';

  @override
  String get purposeOil => 'Seed or oil';

  @override
  String get purposeFibre => 'Fibre';

  @override
  String get purposeWine => 'Wine grape';

  @override
  String usePurpose(String purposes) {
    return 'Use: $purposes';
  }

  @override
  String get uncheckedPurpose => 'intended use (not stated for the plot\'s crop)';

  @override
  String get uncheckedPurposeUnclear =>
      'intended use (the BVL wording leaves open whether it fits)';

  @override
  String get uncheckedPurposeData => 'intended use (not yet in the product data)';

  @override
  String warnPurpose(String product, String plots, String limits) {
    return '$product: not authorised for the intended use on $plots. The data say: $limits.';
  }

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsSectionAccount => 'My account';

  @override
  String get settingsSectionWork => 'Work and choices';

  @override
  String get settingsSectionConnections => 'Connections and server';

  @override
  String get settingsFarm => 'Farm details';

  @override
  String get settingsFarmHint => 'Name, address, vineyard or arable';

  @override
  String get settingsModulesHint => 'Show or hide the areas the farm uses';

  @override
  String get settingsUsersHint => 'Add workers, sign phones in and out';

  @override
  String get settingsWorkTypesHint => 'Which kinds of work can be chosen';

  @override
  String get settingsAlertSubtypesHint => 'What can be chosen when entering a note';

  @override
  String get settingsCostRatesHint => 'Cost per hour of people and machines';

  @override
  String get settingsResearchHint => 'Join, look at it or leave';

  @override
  String get settingsGuidance => 'Steering system';

  @override
  String get settingsMapsHint => 'For plots without a signal';

  @override
  String get settingsConnectorHint => 'Claude or ChatGPT with your own subscription';

  @override
  String get settingsSourcesHint => 'Where maps and official data come from';

  @override
  String get settingsChecklistHint => 'The first steps on the overview again';

  @override
  String get settingsAdvanced => 'Advanced';

  @override
  String get settingsAdvancedHint => 'Technical values hardly anybody needs';

  @override
  String get settingsAdvancedNote =>
      'Only change this if you know what you are doing. The defaults suit most farms.';

  @override
  String get settingsGpsHint => 'When a plot is recognised, study recording';

  @override
  String get gpsMaxAccuracyHint =>
      'Less accurate points do not count. Higher: more points, but coarser.';

  @override
  String get gpsBufferHint =>
      'This far beyond the edge still counts as the plot, e.g. when turning.';

  @override
  String get gpsEnterPointsHint => 'This many points in a row in the plot until it is recognised.';

  @override
  String get gpsEnterDwellHint =>
      'This long in the plot until it is recognised. Keeps driving past from counting.';

  @override
  String get gpsExitAfterHint => 'This long outside until the plot counts as left.';

  @override
  String get gpsIntervalHint => 'Shorter: a more exact track, but more battery.';

  @override
  String get gpsDistanceHint =>
      'A new point after this distance at the latest. 0 switches this off.';

  @override
  String gpsDefaultValue(String value) {
    return 'Default: $value';
  }

  @override
  String get gpsDefaults => 'Enter defaults';

  @override
  String get gpsDefaultsEntered => 'Defaults entered. Save to apply them.';

  @override
  String get listNoMatch => 'No entry matches this selection.';

  @override
  String get plotsIntro => 'Your vineyards and fields go here, with a map.';

  @override
  String get plotsIntroOthers => 'Plots appear here once the farm manager adds them.';

  @override
  String get tasksIntro => 'Plan work here: what, on which plot, by when and who.';

  @override
  String get tasksIntroOthers => 'Your tasks appear here once the farm manager adds some.';

  @override
  String get workIntro => 'What was done is listed here: who, when and on which plot.';

  @override
  String get applIntro =>
      'Every spraying carried out is listed here with products, amounts and plots.';

  @override
  String get productsIntro => 'The products and fertilisers the farm uses are listed here.';

  @override
  String get machinesIntro =>
      'Tractors and implements are listed here with hours, defects and maintenance.';

  @override
  String get exportShort => 'Export';

  @override
  String get selectSearch => 'Search';

  @override
  String selectNoMatch(String query) {
    return 'Nothing found for “$query”.';
  }

  @override
  String get selectMissing => 'No longer on the list';

  @override
  String get materialsTitle => 'Products and amounts';

  @override
  String get materialsHint =>
      'May stay empty. What you enter here everyone sees in the task, and it is already filled in in the record.';

  @override
  String get materialsAddFertiliser => 'Add fertiliser';

  @override
  String materialsLikeLast(String date) {
    return 'Like last time ($date)';
  }

  @override
  String materialsSkipped(String products) {
    return 'Not taken over because no longer active: $products';
  }

  @override
  String get materialsInactive => 'This product is no longer active.';

  @override
  String materialsNoCrop(String plots) {
    return 'No crop entered, therefore not checked: $plots';
  }

  @override
  String get materialsDropTitle => 'Remove the products?';

  @override
  String materialsDropBody(String products) {
    return 'The products and amounts entered do not fit the new type of work: $products';
  }

  @override
  String get materialsDrop => 'Remove and change';

  @override
  String get materialsErrorProduct =>
      'A product no longer exists or is no longer active. Please choose another one.';

  @override
  String get materialsErrorFertiliser =>
      'A fertilising task takes fertilisers only. Please remove the other product.';

  @override
  String get materialsErrorWorkType =>
      'This type of work takes no products. Please check the type of work.';

  @override
  String get taskVersionConflict => 'Someone has changed the task in the meantime. Please reload.';

  @override
  String get taskDraft => 'Draft';

  @override
  String get taskDraftHint =>
      'Only the farm manager sees a draft. The others see it once it is released.';

  @override
  String get taskDrafts => 'Drafts';

  @override
  String taskDraftsAll(int count) {
    return 'All $count drafts';
  }

  @override
  String get taskReleased => 'Task released';

  @override
  String get taskMoreShareStage => 'treated share, BBCH';

  @override
  String get taskMoreShare => 'treated share';

  @override
  String bbchExpected(String stage) {
    return 'BBCH $stage was expected.';
  }

  @override
  String get reportSeasonLabel => 'Season';

  @override
  String get taskFinish => 'Done';

  @override
  String get finishPlotsPick => 'Choose finished plots';

  @override
  String finishPlotsNone(int count) {
    return 'Which of the $count open plots are finished?';
  }

  @override
  String finishPlotsAll(int count) {
    return 'All $count open plots';
  }

  @override
  String workTaskPlotsPick(int count) {
    return 'Choose from $count open plots of the task';
  }

  @override
  String get finishTimesPerPlot => 'Enter times per plot';

  @override
  String get finishWithoutRecord => 'Save without a record';

  @override
  String get finishNextSpray => 'The record comes next: BBCH, start and whatever is still missing.';

  @override
  String get finishNextFertiliser => 'The record comes next: fertiliser and amount.';

  @override
  String get workTabOpen => 'Open';

  @override
  String get workTabDone => 'Done';

  @override
  String workTaskOf(String title) {
    return 'Task: $title';
  }

  @override
  String get harvestTitle => 'Harvest';

  @override
  String get harvestModuleHint => 'Record loads with their weight and see what each plot gave';

  @override
  String get harvestAdd => 'Record load';

  @override
  String get harvestEdit => 'Change load';

  @override
  String get harvestEditHint => 'The old load is kept as a reversal.';

  @override
  String get harvestGone => 'This load has already been changed or deleted.';

  @override
  String get harvestDelete => 'Delete load';

  @override
  String get harvestDeleteHint => 'The load is reversed and no longer counts.';

  @override
  String get harvestLoads => 'Loads';

  @override
  String harvestLoadsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count loads',
      one: '1 load',
    );
    return '$_temp0';
  }

  @override
  String harvestLoadNumber(int number) {
    return 'Load $number';
  }

  @override
  String get harvestEmpty => 'No load recorded for this harvest year yet.';

  @override
  String get harvestFrom => 'From which plots';

  @override
  String harvestSameAsLast(String plots) {
    return 'As for the last load: $plots';
  }

  @override
  String get harvestWhole => 'All';

  @override
  String get harvestPercent => 'Percent';

  @override
  String get harvestRows => 'Rows';

  @override
  String get harvestPercentOfPlot => 'Share of the plot';

  @override
  String get harvestRowsCount => 'Rows harvested';

  @override
  String get harvestRowsTotal => 'Rows in total';

  @override
  String get harvestPercentInvalid => 'More than 0, up to 100';

  @override
  String get harvestRowsInvalid => 'More than 0, at most all rows';

  @override
  String get harvestRowsTotalInvalid => 'Enter a whole number';

  @override
  String harvestPartArea(String area) {
    return 'Harvested: $area';
  }

  @override
  String get harvestFinished => 'Harvest finished';

  @override
  String get harvestFinishedHint =>
      'Only then does the yield per hectare count for the whole plot.';

  @override
  String get harvestWeight => 'Weight';

  @override
  String get harvestNetOnly => 'Net only';

  @override
  String get harvestFullEmpty => 'Full and empty';

  @override
  String get harvestNet => 'Net weight';

  @override
  String get harvestGross => 'Weighed full';

  @override
  String get harvestTare => 'Weighed empty';

  @override
  String harvestNetIs(String weight) {
    return 'Net: $weight';
  }

  @override
  String get harvestWeightInvalid => 'Enter the weight in kg';

  @override
  String get harvestTareInvalid => 'Must be less than weighed full';

  @override
  String get harvestMoreLoads => 'Another load from the same plots';

  @override
  String get harvestMoreLoadsHint => 'All loads here come together from the plots and parts above.';

  @override
  String harvestLoadRemove(int number) {
    return 'Remove load $number';
  }

  @override
  String harvestTotal(String weight) {
    return 'Together: $weight';
  }

  @override
  String get harvestOechsle => 'Oechsle';

  @override
  String get harvestMoisture => 'Moisture';

  @override
  String get harvestProtein => 'Protein';

  @override
  String get harvestSugar => 'Sugar content';

  @override
  String get harvestValueInvalid => 'Check the number';

  @override
  String get harvestSplit => 'Split between the plots';

  @override
  String get harvestSplitArea => 'By area';

  @override
  String get harvestSplitManual => 'Enter myself';

  @override
  String get harvestSplitAreaHint =>
      'Estimated by the harvested area. What each plot really gave may differ.';

  @override
  String harvestSplitLeft(String weight) {
    return 'Left to share out: $weight';
  }

  @override
  String harvestSplitOver(String weight) {
    return 'Shared out too much: $weight';
  }

  @override
  String get harvestDay => 'Day of harvest';

  @override
  String get harvestWhen => 'When';

  @override
  String get harvestBuyer => 'Buyer';

  @override
  String get harvestTicket => 'Delivery note no.';

  @override
  String get harvestMoreContents => 'Buyer, note';

  @override
  String get harvestSaveNext => 'Save and next load';

  @override
  String harvestSavedNext(String weight) {
    return 'Saved: $weight. Enter the next load.';
  }

  @override
  String get harvestYield => 'Yield';

  @override
  String get harvestAmount => 'Amount';

  @override
  String get harvestArea => 'Harvested area';

  @override
  String get harvestProvisional => 'provisional';

  @override
  String get harvestEstimated => 'estimated';

  @override
  String get harvestLegend =>
      'Provisional: the plot is not marked as finished yet. Estimated: a load came from several plots and was split by area.';

  @override
  String get harvestVineyards => 'Vineyards';

  @override
  String get harvestFields => 'Arable';

  @override
  String get harvestNoVariety => 'No variety';

  @override
  String get harvestNoCrop => 'No crop';

  @override
  String get harvestAllYears => 'All years';

  @override
  String harvestSeasonHeader(String year) {
    return 'Harvest $year';
  }

  @override
  String get harvestOpen => 'All about the harvest';
}
