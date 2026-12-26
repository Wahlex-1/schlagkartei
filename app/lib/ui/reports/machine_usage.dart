import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/auth_controller.dart';
import '../../core/units.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../reports/cost_rate.dart';
import '../../reports/machine_costs.dart';
import '../../reports/report.dart';
import '../messages.dart';
import '../products/product_texts.dart';
import '../widgets/form_parts.dart';
import '../widgets/sheet.dart';
import 'machine_rate_view.dart';

/// Hours added by hand, all machines; admin, online (ADR-077).
final machineHoursProvider = FutureProvider.autoDispose<List<MachineHoursInfo>>((ref) async {
  final api = ref.watch(servicesProvider)?.reports;
  return api == null ? const [] : api.machineHours();
});

String _hours(double h, String locale) => '${Units.decimal(h, locale, digits: 1)} h';

/// Planned against actual use per machine, with real costs per hour and the hours
/// added by hand (ADR-077). [onChanged] reloads the report.
class MachineUsageSection extends ConsumerWidget {
  const MachineUsageSection({required this.data, required this.onChanged, super.key});

  final ReportData data;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final added = ref.watch(machineHoursProvider).value ?? const <MachineHoursInfo>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.reportUsageTitle, style: theme.textTheme.titleMedium),
        Text(l10n.reportUsageHint, style: theme.textTheme.bodySmall),
        const SizedBox(height: 8),
        for (final y in data.machineYears)
          _MachineCard(
            name: data.machineNames[y.machineId] ?? '',
            year: y,
            added: [
              for (final a in added)
                if (a.machineId == y.machineId &&
                    !a.day.isBefore(data.firstDay) &&
                    !a.day.isAfter(data.lastDay))
                  a,
            ],
            lastDay: data.lastDay,
            onChanged: () {
              ref.invalidate(machineHoursProvider);
              onChanged();
            },
          ),
      ],
    );
  }
}

class _MachineCard extends ConsumerWidget {
  const _MachineCard({
    required this.name,
    required this.year,
    required this.added,
    required this.lastDay,
    required this.onChanged,
  });

  final String name;
  final MachineYear year;
  final List<MachineHoursInfo> added;
  final DateTime lastDay;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);
    final small = theme.textTheme.bodySmall;
    final y = year;
    final balance = y.balance;
    final gap = y.meterGap;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name, style: theme.textTheme.titleSmall),
            const SizedBox(height: 4),
            Text(
              l10n.reportUsageHours(
                y.plannedHours == null ? '–' : _hours(y.plannedHours!, locale),
                _hours(y.recordedHours, locale),
                _hours(y.addedHours, locale),
              ),
              style: small,
            ),
            if (y.meterHours case final meter?)
              Text(l10n.reportUsageMeter(_hours(meter, locale)), style: small),
            if (y.rate case final rate? when y.actualRate != null)
              Text(
                l10n.reportUsageRates(
                  euroPerHour(rate, locale),
                  euroPerHour(y.actualRate!, locale),
                ),
                style: small,
              ),
            if (y.rateEntered) Text(l10n.reportUsageEntered, style: small),
            if (balance != null && balance.abs() >= 1)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  balance < 0
                      ? l10n.reportUsageUnder(euro(-balance, locale))
                      : l10n.reportUsageOver(euro(balance, locale)),
                  style: small?.copyWith(
                    color: balance < 0 ? theme.colorScheme.error : theme.colorScheme.primary,
                  ),
                ),
              ),
            for (final a in added)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      [
                        '+ ${_hours(a.hours, locale)}',
                        formatDate(a.day, locale),
                        if (a.note case final note? when note.isNotEmpty) note,
                      ].join(' · '),
                      style: small,
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.machineHoursRemove,
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.delete_outline, size: 18),
                    onPressed: () => _remove(context, ref, a),
                  ),
                ],
              ),
            Wrap(
              spacing: 8,
              children: [
                TextButton.icon(
                  icon: const Icon(Icons.more_time),
                  label: Text(l10n.machineHoursAdd),
                  onPressed: () => _add(context, ref, null),
                ),
                if (gap != null)
                  TextButton(
                    onPressed: () => _add(context, ref, gap),
                    child: Text(l10n.machineHoursAddGap(_hours(gap, locale))),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _add(BuildContext context, WidgetRef ref, double? hours) async {
    final l10n = AppLocalizations.of(context);
    final today = berlinToday();
    final body = await showAppSheet<Map<String, Object?>>(
      context,
      builder: (_) => _HoursDialog(hours: hours, day: lastDay.isAfter(today) ? today : lastDay),
    );
    final services = ref.read(servicesProvider);
    if (body == null || services == null) return;
    try {
      await services.reports.addMachineHours({'machine_id': year.machineId, ...body});
      onChanged();
      if (context.mounted) showSnack(context, l10n.saved);
    } on Object catch (e) {
      if (context.mounted) showSnack(context, errorText(l10n, e));
    }
  }

  Future<void> _remove(BuildContext context, WidgetRef ref, MachineHoursInfo a) async {
    final l10n = AppLocalizations.of(context);
    final services = ref.read(servicesProvider);
    if (services == null) return;
    try {
      await services.reports.removeMachineHours(a.id, a.version);
      onChanged();
    } on Object catch (e) {
      if (context.mounted) showSnack(context, errorText(l10n, e));
    }
  }
}

class _HoursDialog extends StatefulWidget {
  const _HoursDialog({required this.day, this.hours});

  final DateTime day;
  final double? hours;

  @override
  State<_HoursDialog> createState() => _HoursDialogState();
}

class _HoursDialogState extends State<_HoursDialog> {
  final _form = GlobalKey<FormState>();
  late final _hours = TextEditingController(text: plainNumber(widget.hours));
  final _note = TextEditingController();
  late DateTime _day = widget.day;

  @override
  void dispose() {
    _hours.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    return SheetForm(
      title: Text(l10n.machineHoursAdd),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.machineHoursAddHint, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 12),
              TextFormField(
                controller: _hours,
                autofocus: widget.hours == null,
                decoration: InputDecoration(labelText: l10n.machineHoursField),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: (v) {
                  final value = Units.parse(v ?? '');
                  return value == null || value <= 0 ? l10n.stockInvalidNumber : null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _note,
                decoration: InputDecoration(labelText: l10n.machineHoursNote),
                maxLength: 500,
                buildCounter: counterNearLimit,
              ),
              const SizedBox(height: 12),
              PickField(
                label: l10n.stockDate,
                value: fullDayText(l10n, _day, locale),
                onTap: () async {
                  final picked = await pickDate(
                    context: context,
                    initialDate: _day,
                    firstDate: DateTime(2000),
                    lastDate: berlinToday(),
                    locale: Locale(locale.split('-').first),
                  );
                  if (picked != null) {
                    setState(() => _day = DateTime.utc(picked.year, picked.month, picked.day));
                  }
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(
          onPressed: () {
            if (!(_form.currentState?.validate() ?? false)) return;
            Navigator.pop(context, {
              'day': isoDay(_day),
              'hours': (Units.parse(_hours.text)! * 10).round() / 10,
              'note': _note.text.trim().isEmpty ? null : _note.text.trim(),
            });
          },
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
