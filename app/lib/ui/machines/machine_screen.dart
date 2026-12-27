import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/auth_controller.dart';
import '../../auth/session.dart';
import '../../core/time.dart';
import '../../core/units.dart';
import '../../data/database.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../machines/machine_upkeep.dart';
import '../alerts/alert_texts.dart';
import '../alerts/photo_picker.dart';
import '../day_text.dart';
import '../messages.dart';
import '../widgets/app_page.dart';
import '../widgets/form_parts.dart';
import '../widgets/grouped_list.dart';
import '../widgets/inset_group.dart';
import '../widgets/not_found_view.dart';
import '../widgets/sheet.dart';
import '../work/work_session_texts.dart';
import '../work/work_texts.dart';
import 'machine_texts.dart';

/// One machine: hour meter, open defects, maintenance and history (ADR-039).
class MachineScreen extends ConsumerStatefulWidget {
  const MachineScreen({required this.machineId, super.key});

  final String machineId;

  @override
  ConsumerState<MachineScreen> createState() => _MachineScreenState();
}

class _MachineScreenState extends ConsumerState<MachineScreen> {
  var _busy = false;

  MachineBookings get _bookings =>
      MachineBookings(userId: ref.read(servicesProvider)!.session.user.id);

  Future<void> _record(MachineEventInfo event, String done) async {
    final l10n = AppLocalizations.of(context);
    final services = ref.read(servicesProvider);
    if (services == null) return;
    setState(() => _busy = true);
    try {
      await services.machineUpkeep.record(event);
      if (mounted) showSnack(context, done);
    } on Object catch (e) {
      if (mounted) showSnack(context, alertErrorText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reading(double? estimate) async {
    final l10n = AppLocalizations.of(context);
    final result = await showAppSheet<_Entry>(
      context,
      builder: (_) => _EntryDialog(
        title: l10n.machineReadingAdd,
        hours: estimate,
        hoursRequired: true,
        withNote: false,
      ),
    );
    if (result == null) return;
    await _record(
      _bookings.create(widget.machineId, MachineEventKind.hourMeterReading, hours: result.hours),
      l10n.saved,
    );
  }

  Future<void> _maintenance(MaintenanceItemInfo item, double? estimate) async {
    final l10n = AppLocalizations.of(context);
    final result = await showAppSheet<_Entry>(
      context,
      builder: (_) => _EntryDialog(title: item.title, hours: estimate, hoursRequired: false),
    );
    if (result == null) return;
    await _record(
      _bookings.create(
        widget.machineId,
        MachineEventKind.maintenanceDone,
        maintenanceItemId: item.id,
        hours: result.hours,
        text: result.note,
      ),
      l10n.saved,
    );
  }

  Future<void> _resolve(MachineEventInfo defect) async {
    final l10n = AppLocalizations.of(context);
    final result = await showAppSheet<_Entry>(
      context,
      builder: (_) => _EntryDialog(title: l10n.machineDefectResolve, withHours: false),
    );
    if (result == null) return;
    await _record(
      _bookings.create(
        widget.machineId,
        MachineEventKind.defectResolved,
        defectId: defect.id,
        text: result.note,
      ),
      l10n.saved,
    );
  }

  Future<void> _reverse(MachineEventInfo event) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AppAlert(
        destructive: true,
        content: Text(l10n.machineEventReverseConfirm),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.applReverse),
          ),
        ],
      ),
    );
    if (!(confirmed ?? false) || !mounted) return;
    await _record(_bookings.reversal(event), l10n.applReversed);
  }

  Future<void> _editItem(MaintenanceItemInfo? item) async {
    final l10n = AppLocalizations.of(context);
    final body = await showAppSheet<Map<String, Object?>>(
      context,
      builder: (_) => _ItemDialog(item: item),
    );
    final services = ref.read(servicesProvider);
    if (body == null || services == null) return;
    const path = '/api/v1/admin/maintenance-items';
    try {
      if (item == null) {
        await services.api.post(path, body: {'machine_id': widget.machineId, ...body});
      } else {
        await services.api.patch('$path/${item.id}', body: {'version': item.version, ...body});
      }
      unawaited(services.scheduler?.runNow());
      unawaited(services.machineUpkeep.refresh());
      if (mounted) showSnack(context, l10n.saved);
    } on Object catch (e) {
      if (mounted) showSnack(context, errorText(l10n, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);
    final services = ref.watch(servicesProvider);
    final userId = services?.session.user.id ?? '';
    final isAdmin = services?.session.isAdmin ?? false;
    final seasonal = services?.session.user.role == Role.seasonal;
    final machine = ref
        .watch(machinesProvider)
        .value
        ?.where((m) => m.id == widget.machineId)
        .firstOrNull;
    final all = ref.watch(machineEventsProvider).value ?? const <MachineEventInfo>[];
    final valid = ref.watch(validMachineEventsProvider);
    final items = [
      for (final i in ref.watch(maintenanceItemsProvider).value ?? const <MaintenanceItemInfo>[])
        if (i.machineId == widget.machineId) i,
    ];
    final meter = ref.watch(hourMetersProvider)[widget.machineId];
    final names = ref.watch(personNamesProvider).value ?? const <String, String>{};
    final now = AppTime.nowUtc();

    if (machine == null) {
      return Scaffold(
        appBar: PageBar(title: Text(l10n.machinesTitle)),
        body: ref.watch(machinesProvider).hasValue
            ? const NotFoundView(fallback: '/machines')
            : const Center(child: CircularProgressIndicator()),
      );
    }

    String person(String id) => names[id] ?? l10n.sprayUnknown;
    final estimate = seasonal || meter == null ? null : meter.at(now);
    final defects = openDefects(machine.id, valid);
    final mine = [
      for (final e in valid.reversed)
        if (e.machineId == machine.id) e,
    ];
    final pending = [
      for (final e in all)
        if (e.machineId == machine.id && e.syncState != RowSyncState.synced) e,
    ];
    final itemTitles = {for (final i in items) i.id: i.title};

    return AppPage(
      title: machine.name,
      large: false,
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          InsetGroup(
            children: [
              ListTile(
                leading: const Icon(Icons.agriculture),
                title: Text(
                  estimate == null
                      ? machineKindText(l10n, machine.kind)
                      : l10n.machineHoursNow(formatMeter(estimate, locale)),
                  style: estimate == null ? null : theme.textTheme.titleMedium,
                ),
                subtitle: estimate == null
                    ? null
                    : Text(
                        [
                          machineKindText(l10n, machine.kind),
                          switch (meter?.lastReading) {
                            final r? => l10n.machineLastReading(
                              formatMeter(r.hours!, locale),
                              AppTime.formatDate(r.ts, locale),
                            ),
                            null => l10n.machineNoReading,
                          },
                        ].join(' · '),
                      ),
              ),
              InsetRow(
                icon: Icons.speed,
                title: l10n.machineReadingAdd,
                onTap: _busy ? null : () => _reading(estimate),
              ),
              InsetRow(
                icon: Icons.report_problem_outlined,
                title: l10n.machineDefectReport,
                onTap: _busy ? null : () => context.push('/machines/${machine.id}/defect'),
              ),
            ],
          ),
          for (final e in pending)
            if (e.syncState == RowSyncState.rejected)
              StatusBanner(
                error: true,
                text:
                    '${machineEventLabel(l10n, e.kind)} · ${l10n.alertRejected(e.rejectReason ?? '')}',
              ),
          InsetGroup(
            header: l10n.machineOpenDefects,
            dividerIndent: 16,
            children: [
              if (defects.isEmpty)
                ListTile(title: Text(l10n.machineNoDefects, style: theme.textTheme.bodySmall)),
              for (final d in defects)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(d.text ?? '', style: theme.textTheme.bodyLarge),
                      const SizedBox(height: 4),
                      Text(
                        [
                          dayTimeWords(l10n, d.ts, locale),
                          person(d.createdBy),
                          if (d.syncState == RowSyncState.pending) l10n.stockPending,
                        ].join(' · '),
                        style: theme.textTheme.bodySmall,
                      ),
                      if (d.validPhotos.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        PhotoThumbnails(d.validPhotos, size: 88),
                      ],
                      if (mayCloseUpkeep(seasonal: seasonal)) ...[
                        const SizedBox(height: 8),
                        FilledButton.icon(
                          icon: const Icon(Icons.check),
                          label: Text(l10n.machineDefectResolve),
                          onPressed: _busy ? null : () => _resolve(d),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
          if (!seasonal)
            InsetGroup(
              header: l10n.maintenanceTitle,
              children: [
                if (items.isEmpty)
                  ListTile(title: Text(l10n.maintenanceEmpty, style: theme.textTheme.bodySmall)),
                for (final item in items)
                  if (meter != null)
                    Builder(
                      builder: (context) {
                        final state = maintenanceState(item, valid, meter, now);
                        return ListTile(
                          leading: Icon(Icons.build, color: dueColor(state.due)),
                          title: Text(item.title),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                dueText(l10n, state, locale),
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                              Text(
                                [
                                  intervalText(l10n, item, locale),
                                  if (state.last case final last?)
                                    l10n.maintenanceLast(AppTime.formatDate(last.ts, locale)),
                                ].join(' · '),
                              ),
                              const SizedBox(height: 8),
                              OutlinedButton.icon(
                                icon: const Icon(Icons.task_alt),
                                label: Text(l10n.machineMaintenanceDone),
                                onPressed: _busy ? null : () => _maintenance(item, estimate),
                              ),
                              const SizedBox(height: 4),
                            ],
                          ),
                          trailing: isAdmin ? const Icon(Icons.edit_outlined) : null,
                          onTap: isAdmin ? () => _editItem(item) : null,
                        );
                      },
                    ),
                if (isAdmin)
                  ListTile(
                    leading: const Icon(Icons.add),
                    title: Text(
                      l10n.maintenanceAdd,
                      style: TextStyle(color: theme.colorScheme.primary),
                    ),
                    onTap: () => _editItem(null),
                  ),
              ],
            ),
          InsetGroup(
            header: l10n.alertHistory,
            children: [
              if (mine.isEmpty)
                ListTile(title: Text(l10n.machineNoEvents, style: theme.textTheme.bodySmall)),
              for (final e in mine)
                SwipeToReverse(
                  key: ValueKey('reverse-${e.id}'),
                  enabled: !_busy && mayReverseMachineEvent(e, userId: userId, isAdmin: isAdmin),
                  onReverse: () => _reverse(e),
                  child: ListTile(
                    leading: Icon(machineEventIcon(e.kind)),
                    title: Text(
                      [
                        machineEventLabel(l10n, e.kind),
                        if (e.maintenanceItemId case final id?) itemTitles[id] ?? '',
                        if (e.hours case final h?) formatMeter(h, locale),
                      ].where((s) => s.isNotEmpty).join(' · '),
                    ),
                    subtitle: Text(
                      [
                        if (e.text case final t? when t.isNotEmpty) t,
                        '${dayTimeWords(l10n, e.ts, locale)} · ${person(e.createdBy)}',
                        if (e.syncState == RowSyncState.pending) l10n.stockPending,
                      ].join('\n'),
                    ),
                    trailing: mayReverseMachineEvent(e, userId: userId, isAdmin: isAdmin)
                        ? IconButton(
                            tooltip: l10n.applReverse,
                            icon: const Icon(Icons.undo),
                            onPressed: _busy ? null : () => _reverse(e),
                          )
                        : null,
                  ),
                ),
            ],
          ),
          SizedBox(height: 16 + MediaQuery.paddingOf(context).bottom),
        ],
      ),
    );
  }
}

typedef _Entry = ({double? hours, String? note});

/// Hours and/or a note for a reading, a maintenance or a resolution.
class _EntryDialog extends StatefulWidget {
  const _EntryDialog({
    required this.title,
    this.hours,
    this.hoursRequired = false,
    this.withHours = true,
    this.withNote = true,
  });

  final String title;

  /// Proposed hours, e.g. the current estimate.
  final double? hours;
  final bool hoursRequired;
  final bool withHours;
  final bool withNote;

  @override
  State<_EntryDialog> createState() => _EntryDialogState();
}

class _EntryDialogState extends State<_EntryDialog> {
  final _form = GlobalKey<FormState>();
  late final _hours = TextEditingController(
    text: widget.hours == null ? '' : widget.hours!.toStringAsFixed(1).replaceAll('.', ','),
  );
  final _note = TextEditingController();

  @override
  void dispose() {
    _hours.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SheetForm(
      title: Text(widget.title),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _form,
          autovalidateMode: AutovalidateMode.onUserInteractionIfError,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: spaced([
              if (widget.withHours)
                TextFormField(
                  controller: _hours,
                  autofocus: true,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: widget.hoursRequired
                        ? l10n.machineHourMeter
                        : l10n.machineHourMeterOptional,
                    helperText: widget.hours == null ? null : l10n.machineHoursEstimateHint,
                    suffixText: 'h',
                  ),
                  validator: (v) {
                    final text = (v ?? '').trim();
                    if (text.isEmpty) return widget.hoursRequired ? l10n.machineHoursInvalid : null;
                    final value = Units.parse(text);
                    return value == null || value < 0 ? l10n.machineHoursInvalid : null;
                  },
                ),
              if (widget.withNote)
                TextFormField(
                  controller: _note,
                  maxLines: 3,
                  minLines: 1,
                  decoration: InputDecoration(labelText: l10n.machineNote),
                ),
            ]),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(
          onPressed: () {
            if (!checkForm(context, _form)) return;
            final note = _note.text.trim();
            Navigator.pop<_Entry>(context, (
              hours: widget.withHours ? Units.parse(_hours.text) : null,
              note: note.isEmpty ? null : note,
            ));
          },
          child: Text(l10n.save),
        ),
      ],
    );
  }
}

/// A maintenance item for `admin` (online, rule 4).
class _ItemDialog extends StatefulWidget {
  const _ItemDialog({this.item});

  final MaintenanceItemInfo? item;

  @override
  State<_ItemDialog> createState() => _ItemDialogState();
}

class _ItemDialogState extends State<_ItemDialog> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.item?.title);
  late final _hours = TextEditingController(
    text: widget.item?.intervalHours?.toStringAsFixed(0) ?? '',
  );
  late final _days = TextEditingController(text: widget.item?.intervalDays?.toString() ?? '');
  late var _active = widget.item?.active ?? true;

  @override
  void dispose() {
    _title.dispose();
    _hours.dispose();
    _days.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isNew = widget.item == null;
    String? positive(String? v, {bool whole = false}) {
      final text = (v ?? '').trim();
      if (text.isEmpty) return null;
      final value = whole ? int.tryParse(text)?.toDouble() : Units.parse(text);
      return value == null || value <= 0 ? l10n.machineHoursInvalid : null;
    }

    return SheetForm(
      title: Text(isNew ? l10n.maintenanceAdd : l10n.maintenanceEdit),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _form,
          autovalidateMode: AutovalidateMode.onUserInteractionIfError,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: spaced([
                TextFormField(
                  controller: _title,
                  autofocus: isNew,
                  maxLength: 200,
                  buildCounter: counterNearLimit,
                  decoration: InputDecoration(
                    labelText: l10n.maintenanceItemTitle,
                    hintText: l10n.maintenanceItemTitleHint,
                  ),
                  validator: (v) => (v ?? '').trim().isEmpty ? l10n.workNameRequired : null,
                ),
                TextFormField(
                  controller: _hours,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: l10n.maintenanceIntervalHours,
                    suffixText: 'h',
                  ),
                  validator: positive,
                ),
                TextFormField(
                  controller: _days,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: l10n.maintenanceIntervalDays,
                    helperText: l10n.maintenanceIntervalHint,
                  ),
                  validator: (v) {
                    if (positive(v, whole: true) case final error?) return error;
                    return _hours.text.trim().isEmpty && (v ?? '').trim().isEmpty
                        ? l10n.maintenanceIntervalMissing
                        : null;
                  },
                ),
                if (!isNew)
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.workActive),
                    value: _active,
                    onChanged: (v) => setState(() => _active = v),
                  ),
              ]),
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(
          onPressed: () {
            if (!checkForm(context, _form)) return;
            final days = _days.text.trim();
            Navigator.pop(context, {
              'title': _title.text.trim(),
              'interval_hours': Units.parse(_hours.text),
              'interval_days': days.isEmpty ? null : int.parse(days),
              if (!isNew) 'active': _active,
            });
          },
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
