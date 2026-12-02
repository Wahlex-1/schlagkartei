import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/units.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../reports/machine_costs.dart';

/// Without trailing zeros, e.g. 6 or 1,8.
String shortNumber(double v, String locale) => NumberFormat.decimalPattern(locale).format(v);

String euro(double v, String locale) => '${Units.decimal(v, locale, digits: 2)} €';

String euroPerHour(double v, String locale) => '${Units.decimal(v, locale, digits: 2)} €/h';

/// How a machine's rate comes about: fixed costs per year, per hour, running costs
/// per hour and the rate, as in the cost accounting scheme (ADR-077).
class MachineRateView extends StatelessWidget {
  const MachineRateView({required this.rate, super.key});

  final MachineRateInfo rate;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);
    final small = theme.textTheme.bodySmall;
    final bold = theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600);

    Widget line(String label, String value, {TextStyle? style, bool indent = true}) => Padding(
      padding: EdgeInsets.only(left: indent ? 12 : 0, top: 2),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style ?? small)),
          Text(value, style: style ?? small),
        ],
      ),
    );

    final fixed = rate.fixedPerYear;
    final hours = rate.annualHours;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (fixed != null && hours != null) ...[
              line(l10n.machineRateDepreciation, euro(rate.depreciation!, locale)),
              line(l10n.machineRateInterest, euro(rate.interest!, locale)),
              line(l10n.machineRateHousing, euro(rate.housing!, locale)),
              line(l10n.machineRateInsurance, euro(rate.insurance!, locale)),
              line(l10n.machineRateFixed, euro(fixed, locale), style: bold, indent: false),
              const SizedBox(height: 6),
              line(
                l10n.machineRateFixedPerHour(shortNumber(hours.toDouble(), locale)),
                euroPerHour(fixed / hours, locale),
              ),
              line(l10n.machineRateRepair, euroPerHour(rate.repairPerH!, locale)),
              line(
                l10n.machineRateFuel(shortNumber(rate.fuelLPerH!, locale)),
                euroPerHour(rate.fuelPerH!, locale),
              ),
              const Divider(height: 16),
              line(
                l10n.machineRateTotal,
                euroPerHour(rate.rate!, locale),
                style: bold,
                indent: false,
              ),
            ] else
              Text(l10n.machineRateMissing, style: small),
            if (rate.enteredRate case final entered?) ...[
              const SizedBox(height: 6),
              Text(
                l10n.machineRateEntered(euroPerHour(entered, locale)),
                style: small?.copyWith(color: theme.colorScheme.primary),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
