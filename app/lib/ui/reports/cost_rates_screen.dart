import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/admin_api.dart';
import '../../api/api_exception.dart';
import '../../auth/app_services.dart';
import '../../auth/auth_controller.dart';
import '../../core/units.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../reports/cost_rate.dart';
import '../../reports/machine_costs.dart';
import '../../work/work_master.dart';
import '../admin/users_screen.dart';
import '../messages.dart';
import '../products/product_texts.dart';
import '../widgets/app_page.dart';
import '../widgets/inset_group.dart';
import '../widgets/sheet.dart';
import '../work/machines_screen.dart';
import 'cost_providers.dart';
import 'machine_rate_view.dart';

/// Hourly rates of roles, people and machines; admin, online (ADR-034).
final costRatesProvider = FutureProvider.autoDispose<List<CostRateInfo>>((ref) async {
  final api = ref.watch(servicesProvider)?.reports;
  return api == null ? const [] : api.rates();
});

const _roles = ['admin', 'staff', 'seasonal'];

String _rateText(CostRateInfo r, String locale, AppLocalizations l10n) =>
    l10n.costRateFrom(Units.decimal(r.ratePerHour, locale), formatDate(r.validFrom, locale));

class CostRatesScreen extends ConsumerWidget {
  const CostRatesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);
    final rates = ref.watch(costRatesProvider);
    final users = ref.watch(adminUsersProvider).value ?? const <AdminUser>[];
    final machines = ref.watch(adminMachinesProvider).value ?? const <MachineInfo>[];
    final userNames = {for (final u in users) u.id: u.displayName};
    final machineNames = {for (final m in machines) m.id: m.name};

    String subjectName(CostRateInfo r) => switch (r.subjectType) {
      CostSubject.role => roleLabel(l10n, r.role ?? ''),
      CostSubject.user => userNames[r.userId] ?? l10n.sprayUnknown,
      CostSubject.machine => machineNames[r.machineId] ?? l10n.sprayUnknown,
      CostSubject.helper => l10n.costSubjectHelper,
    };

    Widget section(CostSubject type, String title, String hint, List<CostRateInfo> all) {
      final mine =
          [
            for (final r in all)
              if (r.subjectType == type) r,
          ]..sort((a, b) {
            final c = subjectName(a).compareTo(subjectName(b));
            return c != 0 ? c : b.validFrom.compareTo(a.validFrom);
          });
      return InsetGroup(
        header: title,
        footer: hint,
        children: [
          if (mine.isEmpty)
            ListTile(title: Text(l10n.costRatesNone, style: theme.textTheme.bodySmall)),
          for (final r in mine)
            ListTile(
              title: Text(subjectName(r)),
              subtitle: Text(_rateText(r, locale, l10n)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _edit(context, ref, r, subjectName(r)),
            ),
        ],
      );
    }

    return AppPage(
      title: l10n.costRatesTitle,
      backTo: '/settings',
      actions: [
        AddAction(tooltip: l10n.costRateAdd, onPressed: () => _add(context, ref, users, machines)),
      ],
      body: switch (rates) {
        AsyncError(:final error) => Center(child: Text(errorText(l10n, error))),
        AsyncData(:final value) => ListView(
          padding: EdgeInsets.only(bottom: 24 + MediaQuery.paddingOf(context).bottom),
          children: [
            const _DefaultsSection(),
            section(CostSubject.role, l10n.costRatesRoles, l10n.costRatesRolesHint, value),
            section(CostSubject.user, l10n.costRatesPeople, l10n.costRatesPeopleHint, value),
            section(CostSubject.machine, l10n.costRatesMachines, l10n.costRatesMachinesHint, value),
            section(CostSubject.helper, l10n.costRatesHelpers, l10n.costRatesHelpersHint, value),
          ],
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }

  Future<void> _save(
    BuildContext context,
    WidgetRef ref,
    Future<Object?> Function(AppServices s) action,
  ) async {
    final l10n = AppLocalizations.of(context);
    final services = ref.read(servicesProvider);
    if (services == null) return;
    try {
      await action(services);
      ref.invalidate(costRatesProvider);
      if (context.mounted) showSnack(context, l10n.saved);
    } on ApiException catch (e) {
      if (context.mounted) {
        showSnack(context, e.code == 'rate_exists' ? l10n.costRateExists : errorText(l10n, e));
      }
    } on Object catch (e) {
      if (context.mounted) showSnack(context, errorText(l10n, e));
    }
  }

  Future<void> _add(
    BuildContext context,
    WidgetRef ref,
    List<AdminUser> users,
    List<MachineInfo> machines,
  ) async {
    final body = await showAppSheet<Map<String, Object?>>(
      context,
      builder: (_) => _RateDialog(users: users, machines: machines),
    );
    if (body == null || !context.mounted) return;
    await _save(context, ref, (s) => s.reports.createRate(body));
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, CostRateInfo rate, String name) async {
    final body = await showAppSheet<Map<String, Object?>>(
      context,
      builder: (_) => _RateDialog(rate: rate, subjectName: name),
    );
    if (body == null || !context.mounted) return;
    await _save(context, ref, (s) => s.reports.updateRate(rate.id, rate.version, body));
  }
}

class _RateDialog extends StatefulWidget {
  const _RateDialog({this.rate, this.subjectName, this.users = const [], this.machines = const []});

  final CostRateInfo? rate;
  final String? subjectName;
  final List<AdminUser> users;
  final List<MachineInfo> machines;

  @override
  State<_RateDialog> createState() => _RateDialogState();
}

class _RateDialogState extends State<_RateDialog> {
  final _form = GlobalKey<FormState>();
  late var _type = widget.rate?.subjectType ?? CostSubject.role;
  String? _subject;
  late final _rate = TextEditingController(
    text: widget.rate == null
        ? ''
        : widget.rate!.ratePerHour.toStringAsFixed(2).replaceAll('.', ','),
  );
  late DateTime _from = widget.rate?.validFrom ?? DateTime.utc(DateTime.now().year, 1, 1);

  @override
  void dispose() {
    _rate.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final editing = widget.rate != null;
    final options = switch (_type) {
      CostSubject.role => [for (final r in _roles) (r, roleLabel(l10n, r))],
      CostSubject.user => [
        for (final u in widget.users)
          if (u.active) (u.id, u.displayName),
      ],
      CostSubject.machine => [
        for (final m in widget.machines)
          if (m.active) (m.id, m.name),
      ],
      CostSubject.helper => const <(String, String)>[],
    };

    return SheetForm(
      title: Text(editing ? l10n.costRateEdit : l10n.costRateAdd),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (editing)
                  Text(widget.subjectName ?? '', style: Theme.of(context).textTheme.titleMedium)
                else ...[
                  SegmentedButton<CostSubject>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(value: CostSubject.role, label: Text(l10n.costSubjectRole)),
                      ButtonSegment(value: CostSubject.user, label: Text(l10n.costSubjectPerson)),
                      ButtonSegment(
                        value: CostSubject.machine,
                        label: Text(l10n.costSubjectMachine),
                      ),
                      ButtonSegment(value: CostSubject.helper, label: Text(l10n.costSubjectHelper)),
                    ],
                    selected: {_type},
                    onSelectionChanged: (v) => setState(() {
                      _type = v.single;
                      _subject = null;
                    }),
                  ),
                  // The helper rate has no subject to choose.
                  if (_type != CostSubject.helper)
                    DropdownButtonFormField<String>(
                      key: ValueKey(_type),
                      initialValue: _subject,
                      decoration: InputDecoration(labelText: l10n.costRateSubject),
                      items: [
                        for (final (id, name) in options)
                          DropdownMenuItem(value: id, child: Text(name)),
                      ],
                      onChanged: (v) => setState(() => _subject = v),
                      validator: (v) => v == null ? l10n.costRateSubjectRequired : null,
                    ),
                ],
                TextFormField(
                  controller: _rate,
                  autofocus: editing,
                  decoration: InputDecoration(labelText: l10n.costRatePerHour),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  validator: (v) {
                    final value = Units.parse(v ?? '');
                    return value == null || value < 0 ? l10n.stockInvalidNumber : null;
                  },
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  icon: const Icon(Icons.event),
                  label: Text(l10n.costRateValidFrom(formatDate(_from, locale))),
                  onPressed: () async {
                    final picked = await pickDate(
                      context: context,
                      initialDate: _from,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(DateTime.now().year + 5, 12, 31),
                      locale: Locale(locale.split('-').first),
                    );
                    if (picked != null) {
                      setState(() => _from = DateTime.utc(picked.year, picked.month, picked.day));
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        if (editing)
          TextButton(
            onPressed: () => Navigator.pop(context, {'active': false}),
            child: Text(l10n.costRateDelete),
          ),
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(
          onPressed: () {
            if (!(_form.currentState?.validate() ?? false)) return;
            final rate = Units.parse(_rate.text)!;
            Navigator.pop(context, {
              if (!editing) ...{
                'subject_type': _type.name,
                'role': _type == CostSubject.role ? _subject : null,
                'user_id': _type == CostSubject.user ? _subject : null,
                'machine_id': _type == CostSubject.machine ? _subject : null,
              },
              'rate_per_hour': (rate * 100).round() / 100,
              'valid_from': isoDay(_from),
            });
          },
          child: Text(l10n.save),
        ),
      ],
    );
  }
}

/// Labels of the defaults, in the order of [costDefaultKeys].
List<String> costDefaultLabels(AppLocalizations l10n) => [
  l10n.costDefaultDieselPrice,
  l10n.costDefaultOilShare,
  l10n.costDefaultOilPrice,
  l10n.costDefaultInterest,
  l10n.costDefaultHousing,
  l10n.costDefaultInsurance,
  l10n.costDefaultTractorFuel,
  l10n.costDefaultTractorRepair,
];

/// The machine defaults valid today; a new set from a date or a change (ADR-077).
class _DefaultsSection extends ConsumerWidget {
  const _DefaultsSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final all = ref.watch(costDefaultsProvider).value ?? const <CostDefaultsInfo>[];
    final current = ref.watch(currentCostDefaultsProvider);
    final labels = costDefaultLabels(l10n);
    return InsetGroup(
      header: l10n.costDefaultsTitle,
      footer: l10n.costDefaultsHint,
      dividerIndent: 16,
      children: [
        if (current != null) ...[
          for (final (i, key) in costDefaultKeys.indexed)
            FactRow(labels[i], shortNumber(current.values[key]!, locale)),
          ListTile(
            title: Text(l10n.costDefaultsEdit),
            subtitle: Text(l10n.costDefaultsFrom(formatDate(current.validFrom, locale))),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _edit(context, ref, current, all),
          ),
        ],
      ],
    );
  }

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    CostDefaultsInfo current,
    List<CostDefaultsInfo> all,
  ) async {
    final l10n = AppLocalizations.of(context);
    final result = await showAppSheet<(DateTime, Map<String, Object?>)>(
      context,
      builder: (_) => _DefaultsDialog(current: current),
    );
    final services = ref.read(servicesProvider);
    if (result == null || services == null) return;
    final (from, values) = result;
    // The same date changes that set; another date starts a new one.
    final same = all.where((d) => d.validFrom == from).firstOrNull;
    try {
      if (same == null) {
        await services.reports.createCostDefaults({'valid_from': isoDay(from), ...values});
      } else {
        await services.reports.updateCostDefaults(same.id, same.version, values);
      }
      ref
        ..invalidate(costDefaultsProvider)
        ..invalidate(machineRatesProvider);
      if (context.mounted) showSnack(context, l10n.saved);
    } on Object catch (e) {
      if (context.mounted) showSnack(context, errorText(l10n, e));
    }
  }
}

class _DefaultsDialog extends StatefulWidget {
  const _DefaultsDialog({required this.current});

  final CostDefaultsInfo current;

  @override
  State<_DefaultsDialog> createState() => _DefaultsDialogState();
}

class _DefaultsDialogState extends State<_DefaultsDialog> {
  final _form = GlobalKey<FormState>();
  late final _fields = {
    for (final k in costDefaultKeys)
      k: TextEditingController(text: plainNumber(widget.current.values[k])),
  };
  late DateTime _from = berlinToday();

  @override
  void dispose() {
    for (final c in _fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final labels = costDefaultLabels(l10n);
    return SheetForm(
      title: Text(l10n.costDefaultsEdit),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (i, key) in costDefaultKeys.indexed)
                  TextFormField(
                    controller: _fields[key],
                    decoration: InputDecoration(labelText: labels[i]),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    validator: (v) {
                      final value = Units.parse(v ?? '');
                      return value == null || value < 0 ? l10n.stockInvalidNumber : null;
                    },
                  ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  icon: const Icon(Icons.event),
                  label: Text(l10n.costDefaultsFrom(formatDate(_from, locale))),
                  onPressed: () async {
                    final picked = await pickDate(
                      context: context,
                      initialDate: _from,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(DateTime.now().year + 5, 12, 31),
                      locale: Locale(locale.split('-').first),
                    );
                    if (picked != null) {
                      setState(() => _from = DateTime.utc(picked.year, picked.month, picked.day));
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(
          onPressed: () {
            if (!(_form.currentState?.validate() ?? false)) return;
            Navigator.pop(context, (
              _from,
              {
                for (final e in _fields.entries)
                  e.key: (Units.parse(e.value.text)! * 1000).round() / 1000,
              },
            ));
          },
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
