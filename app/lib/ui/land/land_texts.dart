import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../api/api_exception.dart';
import '../../auth/auth_controller.dart';
import '../../core/units.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../land/land.dart';
import '../messages.dart';

/// Everything of the module, loaded online; invalidated after each change.
final landDataProvider = FutureProvider.autoDispose<LandData>((ref) async {
  final api = ref.watch(servicesProvider)?.api;
  if (api == null) return LandData.empty;
  return LandApi(api).load();
});

LandApi? landApi(WidgetRef ref) {
  final api = ref.read(servicesProvider)?.api;
  return api == null ? null : LandApi(api);
}

String tenureLabel(AppLocalizations l10n, Tenure t) => switch (t) {
  Tenure.owned => l10n.landTenureOwned,
  Tenure.leased => l10n.landTenureLeased,
  Tenure.swappedIn => l10n.landTenureSwappedIn,
  Tenure.other => l10n.landTenureOther,
};

String stateLabel(AppLocalizations l10n, ParcelState s) => switch (s) {
  ParcelState.owned => l10n.landTenureOwned,
  ParcelState.leased => l10n.landStateLeased,
  ParcelState.leaseEnding => l10n.landStateEnding,
  ParcelState.leaseWithoutContract => l10n.landStateNoContract,
  ParcelState.leaseMissing => l10n.landStateNoLease,
  ParcelState.swappedIn => l10n.landTenureSwappedIn,
  ParcelState.swappedOut => l10n.landStateSwappedOut,
  ParcelState.other => l10n.landTenureOther,
};

Color stateColor(ParcelState s) => switch (s) {
  ParcelState.owned => const Color(0xFF2E7D32),
  ParcelState.leased => const Color(0xFF1E88E5),
  ParcelState.leaseEnding => const Color(0xFFFB8C00),
  ParcelState.leaseWithoutContract => const Color(0xFFFDD835),
  ParcelState.leaseMissing => const Color(0xFFE53935),
  ParcelState.swappedIn => const Color(0xFF8E24AA),
  ParcelState.swappedOut => const Color(0xFFCE93D8),
  ParcelState.other => const Color(0xFF757575),
};

String leaseStatusLabel(AppLocalizations l10n, LeaseStatus s) => switch (s) {
  LeaseStatus.upcoming => l10n.landLeaseUpcoming,
  LeaseStatus.running => l10n.landLeaseRunning,
  LeaseStatus.ending => l10n.landLeaseEnding,
  LeaseStatus.renewed => l10n.landLeaseRenewed,
  LeaseStatus.ended => l10n.landLeaseEnded,
};

String money(double value, String locale) =>
    NumberFormat.currency(locale: locale, symbol: '€', decimalDigits: 2).format(value);

String day(DateTime d, String locale) => DateFormat.yMd(locale).format(d);

String areaText(double? m2, String locale) => m2 == null ? '–' : Units.area(m2, locale);

String parcelTitle(LandParcel? p, AppLocalizations l10n) =>
    p == null ? l10n.landParcelUnknown : p.label;

Future<bool> confirm(BuildContext context, String question) async {
  final l10n = AppLocalizations.of(context);
  return await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          content: Text(question),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.landDelete),
            ),
          ],
        ),
      ) ??
      false;
}

/// Errors of the module in words; others as usual.
String landErrorText(AppLocalizations l10n, Object error) => switch (error) {
  ApiException(code: 'parcel_in_use') => l10n.landErrorParcelInUse,
  ApiException(code: 'lessor_in_use') => l10n.landErrorLessorInUse,
  ApiException(code: 'parcel_exists') => l10n.landErrorParcelExists,
  ApiException(code: 'parcel_not_found') => l10n.landErrorParcelNotFound,
  ApiException(code: 'file_type') => l10n.landErrorFileType,
  ApiException(code: 'file_too_large') => l10n.landErrorFileTooLarge,
  ApiException(code: 'module_off') => l10n.landErrorModuleOff,
  _ => errorText(l10n, error),
};
