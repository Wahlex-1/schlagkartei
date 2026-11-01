import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/auth_controller.dart';
import '../../core/units.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../work/work_master.dart';
import '../messages.dart';
import '../products/product_texts.dart';
import 'work_texts.dart';

/// All machines with purchase data; admin, online (rule 4, ADR-030).
final adminMachinesProvider = FutureProvider.autoDispose<List<MachineInfo>>((ref) async {
  final api = ref.watch(servicesProvider)?.workAdmin;
  return api == null ? const [] : api.machines();
});

class MachinesScreen extends ConsumerWidget {
  const MachinesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);
    final machines = ref.watch(adminMachinesProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.machinesTitle)),
      body: switch (machines) {
        AsyncError(:final error) => Center(child: Text(errorText(l10n, error))),
        AsyncData(:final value) when value.isEmpty => Center(child: Text(l10n.machinesEmpty)),
        AsyncData(:final value) => ListView.separated(
          padding: const EdgeInsets.only(bottom: 88),
          itemCount: value.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, i) {
            final m = value[i];
            return ListTile(
              enabled: m.active,
              leading: Icon(
                m.kind == null ? Icons.help_outline : Icons.agriculture,
                color: m.kind == null ? Colors.orange : null,
              ),
              title: Text(m.name),
              subtitle: Text(
                [
                  machineKindText(l10n, m.kind),
                  if (m.purchaseDate != null) formatDate(m.purchaseDate!, locale),
                  if (m.purchasePrice != null)
                    '${Units.decimal(m.purchasePrice!, locale, digits: 0)} €',
                  if (!m.active) l10n.workInactive,
                ].join(' · '),
                style: m.kind == null ? TextStyle(color: theme.colorScheme.error) : null,
              ),
              onTap: () => _edit(context, ref, m),
            );
          },
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(context, ref, null),
        icon: const Icon(Icons.add),
        label: Text(l10n.machineAdd),
      ),
    );
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, MachineInfo? machine) async {
    final l10n = AppLocalizations.of(context);
    final body = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (_) => _MachineDialog(machine: machine),
    );
    final services = ref.read(servicesProvider);
    if (body == null || services == null) return;
    try {
      if (machine == null) {
        await services.workAdmin.createMachine(body);
      } else {
        await services.workAdmin.updateMachine(machine.id, machine.version, body);
      }
      ref.invalidate(adminMachinesProvider);
      unawaited(services.scheduler?.runNow());
      if (context.mounted) showSnack(context, l10n.saved);
    } on Object catch (e) {
      if (context.mounted) showSnack(context, errorText(l10n, e));
    }
  }
}

String _plain(double? v) => v == null
    ? ''
    : (v == v.roundToDouble() ? v.toInt().toString() : v.toString()).replaceAll('.', ',');

class _MachineDialog extends StatefulWidget {
  const _MachineDialog({this.machine});

  final MachineInfo? machine;

  @override
  State<_MachineDialog> createState() => _MachineDialogState();
}

class _MachineDialogState extends State<_MachineDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.machine?.name);
  late final _hours = TextEditingController(text: _plain(widget.machine?.hourMeterStart));
  late final _price = TextEditingController(text: _plain(widget.machine?.purchasePrice));
  late final _life = TextEditingController(text: widget.machine?.serviceLifeYears?.toString());
  late final _annual = TextEditingController(text: widget.machine?.annualHours?.toString());
  late final _notes = TextEditingController(text: widget.machine?.notes);
  late MachineKind? _kind = widget.machine?.kind;
  late DateTime? _bought = widget.machine?.purchaseDate;
  late var _active = widget.machine?.active ?? true;

  @override
  void dispose() {
    for (final c in [_name, _hours, _price, _life, _annual, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _number(String? v, {bool whole = false}) {
    final text = (v ?? '').trim();
    if (text.isEmpty) return null;
    final value = whole ? int.tryParse(text) : Units.parse(text);
    return value == null || value < 0 ? AppLocalizations.of(context).stockInvalidNumber : null;
  }

  String? _text(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    return AlertDialog(
      title: Text(widget.machine == null ? l10n.machineAdd : l10n.machineEdit),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: _name,
                  autofocus: widget.machine == null,
                  decoration: InputDecoration(labelText: l10n.machineName),
                  maxLength: 100,
                  validator: (v) => (v ?? '').trim().isEmpty ? l10n.workNameRequired : null,
                ),
                DropdownButtonFormField<MachineKind?>(
                  initialValue: _kind,
                  decoration: InputDecoration(labelText: l10n.machineKind),
                  items: [
                    DropdownMenuItem(value: null, child: Text(l10n.machineKindNone)),
                    for (final k in MachineKind.values)
                      DropdownMenuItem(value: k, child: Text(machineKindText(l10n, k))),
                  ],
                  onChanged: (v) => setState(() => _kind = v),
                ),
                TextFormField(
                  controller: _hours,
                  decoration: InputDecoration(labelText: l10n.machineHourMeterStart),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  validator: _number,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.event),
                        label: Text(
                          '${l10n.machinePurchaseDate}: '
                          '${_bought == null ? '–' : formatDate(_bought!, locale)}',
                        ),
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _bought ?? DateTime.now(),
                            firstDate: DateTime(1950),
                            lastDate: DateTime.now(),
                            locale: Locale(locale.split('-').first),
                          );
                          if (picked != null) {
                            setState(
                              () => _bought = DateTime.utc(picked.year, picked.month, picked.day),
                            );
                          }
                        },
                      ),
                    ),
                    if (_bought != null)
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(() => _bought = null),
                      ),
                  ],
                ),
                TextFormField(
                  controller: _price,
                  decoration: InputDecoration(labelText: l10n.machinePurchasePrice),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  validator: _number,
                ),
                TextFormField(
                  controller: _life,
                  decoration: InputDecoration(labelText: l10n.machineServiceLife),
                  keyboardType: TextInputType.number,
                  validator: (v) => _number(v, whole: true),
                ),
                TextFormField(
                  controller: _annual,
                  decoration: InputDecoration(
                    labelText: l10n.machineAnnualHours,
                    helperText: l10n.machineAnnualHoursHint,
                    helperMaxLines: 3,
                  ),
                  keyboardType: TextInputType.number,
                  validator: (v) => _number(v, whole: true),
                ),
                TextFormField(
                  controller: _notes,
                  decoration: InputDecoration(labelText: l10n.sprayNotes),
                  minLines: 1,
                  maxLines: 3,
                ),
                if (widget.machine != null)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.workActive),
                    value: _active,
                    onChanged: (v) => setState(() => _active = v),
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
            final bought = _bought;
            Navigator.pop(context, {
              'name': _name.text.trim(),
              'kind': _kind?.name,
              'hour_meter_start': Units.parse(_hours.text),
              'purchase_date': bought == null
                  ? null
                  : '${bought.year.toString().padLeft(4, '0')}-'
                        '${bought.month.toString().padLeft(2, '0')}-'
                        '${bought.day.toString().padLeft(2, '0')}',
              'purchase_price': Units.parse(_price.text),
              'service_life_years': int.tryParse(_life.text.trim()),
              'annual_hours': int.tryParse(_annual.text.trim()),
              'notes': _text(_notes),
              if (widget.machine != null) 'active': _active,
            });
          },
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
