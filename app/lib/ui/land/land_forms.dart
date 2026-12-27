import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../auth/auth_controller.dart';
import '../../export/file_saver.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../land/land.dart';
import '../messages.dart';
import '../plots/parcel_picker.dart';
import '../widgets/app_page.dart';
import '../widgets/form_parts.dart';
import 'land_texts.dart';

// --- shared ---------------------------------------------------------------------------

double? _number(String text) {
  final t = text.trim().replaceAll(' ', '').replaceAll(',', '.');
  return t.isEmpty ? null : double.tryParse(t);
}

int? _int(String text) => int.tryParse(text.trim());

/// Typed, but not a number of 0 or more.
bool _badNumber(TextEditingController c, {bool whole = false}) {
  if (c.text.trim().isEmpty) return false;
  final value = whole ? _int(c.text) : _number(c.text);
  return value == null || value < 0;
}

String? _text(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

String _numberText(double? v) => v == null
    ? ''
    : (v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString()).replaceAll('.', ',');

/// A form page with a save button in the bar.
class _FormPage extends StatelessWidget {
  const _FormPage({
    required this.title,
    required this.children,
    required this.onSave,
    this.busy = false,
    this.onDelete,
  });

  final String title;
  final List<Widget> children;
  final VoidCallback? onSave;
  final VoidCallback? onDelete;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: PageBar(
        title: Text(title),
        actions: [
          if (onDelete != null)
            IconButton(
              tooltip: l10n.landDelete,
              icon: const Icon(Icons.delete_outline),
              onPressed: busy ? null : onDelete,
            ),
          SaveAction(label: l10n.save, onPressed: busy ? null : onSave),
        ],
      ),
      body: FormBody(
        children: [
          ...children,
          SaveAtEnd(label: l10n.save, onPressed: busy ? null : onSave),
        ],
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({required this.label, required this.value, required this.onChanged});

  final String label;
  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;

  @override
  Widget build(BuildContext context) => DateField(
    label: label,
    value: switch (value) {
      final d? => DateTime.utc(d.year, d.month, d.day),
      null => null,
    },
    first: DateTime(1950),
    last: DateTime(2100),
    onChanged: onChanged,
    onClear: () => onChanged(null),
  );
}

/// A number, with its error once saving was tried.
class _NumberField extends StatelessWidget {
  const _NumberField({
    required this.controller,
    required this.label,
    required this.submitted,
    this.helper,
    this.whole = false,
    this.onChanged,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final String? helper;
  final bool whole;
  final bool submitted;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    decoration: InputDecoration(
      labelText: label,
      helperText: helper,
      helperMaxLines: 3,
      errorText: submitted && _badNumber(controller, whole: whole)
          ? AppLocalizations.of(context).stockInvalidNumber
          : null,
    ),
    keyboardType: whole
        ? TextInputType.number
        : const TextInputType.numberWithOptions(decimal: true),
    onChanged: onChanged,
  );
}

/// Choose one of the farm's parcels, searchable.
class _ParcelChoice extends StatelessWidget {
  const _ParcelChoice({
    required this.label,
    required this.parcels,
    required this.value,
    required this.onChanged,
    this.allowNone = false,
    this.error,
  });

  final String label;
  final List<LandParcel> parcels;
  final String? value;
  final ValueChanged<String?> onChanged;
  final bool allowNone;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DropdownMenu<String?>(
      key: ValueKey(value),
      expandedInsets: EdgeInsets.zero,
      label: Text(label),
      errorText: error,
      initialSelection: value,
      enableFilter: true,
      requestFocusOnTap: true,
      menuHeight: 320,
      dropdownMenuEntries: [
        if (allowNone) DropdownMenuEntry(value: null, label: l10n.landNone),
        for (final p in parcels) DropdownMenuEntry(value: p.id, label: p.label),
      ],
      onSelected: onChanged,
    );
  }
}

mixin _Saving<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  var busy = false;

  /// Saving was tried; from now on errors show at their fields.
  var submitted = false;

  /// Runs [change]; reloads the module's data and returns its result, or null
  /// after showing the error.
  Future<R?> saving<R>(Future<R> Function(LandApi api) change) async {
    final api = landApi(ref);
    if (api == null) return null;
    final l10n = AppLocalizations.of(context);
    setState(() => busy = true);
    try {
      final result = await change(api);
      ref.invalidate(landDataProvider);
      return result;
    } on Object catch (e) {
      if (mounted) showSnack(context, landErrorText(l10n, e));
      return null;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}

// --- parcels --------------------------------------------------------------------------

/// Adds parcels from the cadastre: district, numbers, then what they are.
class LandParcelsAddScreen extends ConsumerStatefulWidget {
  const LandParcelsAddScreen({super.key});

  @override
  ConsumerState<LandParcelsAddScreen> createState() => _LandParcelsAddScreenState();
}

class _LandParcelsAddScreenState extends ConsumerState<LandParcelsAddScreen>
    with _Saving<LandParcelsAddScreen> {
  final _picked = <PickedParcel>[];
  final _picker = GlobalKey();
  var _tenure = Tenure.leased;

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    setState(() => submitted = true);
    if (showFirstError(context, {_picker: _picked.isEmpty})) return;
    var added = 0;
    final failed = <String>[];
    await saving((api) async {
      for (final p in _picked) {
        try {
          await api.create('parcels', {
            if (p.cadastralParcelId != null)
              'cadastral_parcel_id': p.cadastralParcelId
            else ...{
              'district_number': p.districtNumber,
              'parcel_number': p.parcelNumber,
              'district': p.district,
              'area_m2': p.parcelAreaM2,
            },
            'tenure': _tenure.json,
          });
          added++;
        } on Object catch (e) {
          failed.add('${p.parcelNumber}: ${landErrorText(l10n, e)}');
        }
      }
    });
    if (!mounted) return;
    showSnack(context, [l10n.landParcelsAdded(added), ...failed].join('\n'));
    if (failed.isEmpty) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final plotAdmin = ref.watch(servicesProvider)?.plotAdmin;
    return _FormPage(
      title: l10n.landAddParcels,
      busy: busy,
      onSave: _save,
      children: [
        FormSection(
          key: _picker,
          title: l10n.landSwapParcels,
          hint: l10n.landAddParcelsHint,
          children: [
            if (submitted && _picked.isEmpty) FieldNote(l10n.landPickParcels, error: true),
            if (plotAdmin != null)
              ParcelPicker(
                api: plotAdmin,
                parcels: _picked,
                details: false,
                onChanged: () => setState(() {}),
              ),
          ],
        ),
        FormSection(
          title: l10n.landTenure,
          children: [
            // Chips wrap; four parts in one bar would break inside the words.
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final t in Tenure.values)
                  ChoiceChip(
                    label: Text(tenureLabel(l10n, t)),
                    selected: _tenure == t,
                    onSelected: (_) => setState(() => _tenure = t),
                  ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

// --- lessors --------------------------------------------------------------------------

class _LessorFormBody extends ConsumerStatefulWidget {
  const _LessorFormBody({this.lessorId});

  final String? lessorId;

  @override
  ConsumerState<_LessorFormBody> createState() => _LessorFormScreenState();
}

class _LessorFormScreenState extends ConsumerState<_LessorFormBody> with _Saving<_LessorFormBody> {
  final _name = TextEditingController();
  final _nameField = GlobalKey();
  final _address = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _note = TextEditingController();
  Lessor? _lessor;

  @override
  void initState() {
    super.initState();
    final lessor = ref.read(landDataProvider).value?.lessor(widget.lessorId);
    if (lessor != null) {
      _lessor = lessor;
      _name.text = lessor.name;
      _address.text = lessor.address ?? '';
      _phone.text = lessor.phone ?? '';
      _email.text = lessor.email ?? '';
      _note.text = lessor.note ?? '';
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _address, _phone, _email, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => submitted = true);
    if (showFirstError(context, {_nameField: _text(_name) == null})) return;
    final body = {
      'name': _text(_name),
      'address': _text(_address),
      'phone': _text(_phone),
      'email': _text(_email),
      'note': _text(_note),
    };
    final lessor = _lessor;
    final saved = await saving(
      (api) => lessor == null
          ? api.create('lessors', body)
          : api.update('lessors', lessor.id, lessor.version, body),
    );
    if (saved != null && mounted) context.pop(saved['id'] as String);
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final lessor = _lessor!;
    if (!await confirm(context, l10n.landDeleteAsk(lessor.name))) return;
    final done = await saving((api) async {
      await api.remove('lessors', lessor.id);
      return true;
    });
    if (done == true && mounted) context.go('/admin/land');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _FormPage(
      title: _lessor == null ? l10n.landAddLessor : l10n.landEditLessor,
      busy: busy,
      onSave: _save,
      onDelete: _lessor == null ? null : _delete,
      children: [
        FormSection(
          children: [
            TextField(
              key: _nameField,
              controller: _name,
              decoration: InputDecoration(
                labelText: l10n.landName,
                errorText: submitted && _text(_name) == null ? l10n.landNameRequired : null,
              ),
              inputFormatters: [LengthLimitingTextInputFormatter(200)],
              onChanged: (_) => setState(() {}),
            ),
          ],
        ),
        FormSection(
          title: l10n.landContact,
          children: [
            TextField(
              controller: _address,
              decoration: InputDecoration(labelText: l10n.landAddress),
              inputFormatters: [LengthLimitingTextInputFormatter(500)],
              maxLines: 3,
              minLines: 1,
            ),
            FieldRow(
              children: [
                TextField(
                  controller: _phone,
                  decoration: InputDecoration(labelText: l10n.landPhone),
                  inputFormatters: [LengthLimitingTextInputFormatter(100)],
                  keyboardType: TextInputType.phone,
                ),
                TextField(
                  controller: _email,
                  decoration: InputDecoration(labelText: l10n.landEmail),
                  inputFormatters: [LengthLimitingTextInputFormatter(200)],
                  keyboardType: TextInputType.emailAddress,
                ),
              ],
            ),
            TextField(
              controller: _note,
              decoration: InputDecoration(labelText: l10n.landNote),
              maxLines: 4,
              minLines: 1,
            ),
          ],
        ),
      ],
    );
  }
}

// --- leases ---------------------------------------------------------------------------

class _LeaseFormBody extends ConsumerStatefulWidget {
  const _LeaseFormBody({this.leaseId, this.parcelId});

  final String? leaseId;
  final String? parcelId;

  @override
  ConsumerState<_LeaseFormBody> createState() => _LeaseFormScreenState();
}

class _LeaseFormScreenState extends ConsumerState<_LeaseFormBody> with _Saving<_LeaseFormBody> {
  final _rentPerA = TextEditingController();
  final _rentPerYear = TextEditingController();
  final _area = TextEditingController();
  final _renews = TextEditingController();
  final _notice = TextEditingController();
  final _note = TextEditingController();
  Lease? _lease;
  String? _parcelId;
  String? _lessorId;
  DateTime? _start;
  DateTime? _end;

  // Where saving goes when one of them is missing or wrong.
  final _parcelField = GlobalKey();
  final _renewsField = GlobalKey();
  final _noticeField = GlobalKey();
  final _rentPerAField = GlobalKey();
  final _rentPerYearField = GlobalKey();
  final _areaField = GlobalKey();

  @override
  void initState() {
    super.initState();
    final data = ref.read(landDataProvider).value;
    final lease = data?.leases.where((l) => l.id == widget.leaseId).firstOrNull;
    _parcelId = lease?.landParcelId ?? widget.parcelId;
    if (lease != null) {
      _lease = lease;
      _lessorId = lease.lessorId;
      _start = lease.startsOn;
      _end = lease.endsOn;
      _rentPerA.text = _numberText(lease.rentPerA);
      _rentPerYear.text = _numberText(lease.rentPerYear);
      _area.text = _numberText(lease.leasedAreaM2);
      _renews.text = lease.renewsYears?.toString() ?? '';
      _notice.text = lease.noticeMonths?.toString() ?? '';
      _note.text = lease.note ?? '';
    }
  }

  @override
  void dispose() {
    for (final c in [_rentPerA, _rentPerYear, _area, _renews, _notice, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final parcelId = _parcelId;
    setState(() => submitted = true);
    if (showFirstError(context, {
          _parcelField: parcelId == null,
          _renewsField: _badNumber(_renews, whole: true),
          _noticeField: _badNumber(_notice, whole: true),
          _rentPerAField: _badNumber(_rentPerA),
          _rentPerYearField: _badNumber(_rentPerYear),
          _areaField: _badNumber(_area),
        }) ||
        parcelId == null) {
      return;
    }
    final body = {
      'land_parcel_id': parcelId,
      'lessor_id': _lessorId,
      'starts_on': dateJson(_start),
      'ends_on': dateJson(_end),
      'renews_years': _int(_renews.text),
      'notice_months': _int(_notice.text),
      'rent_per_a': _number(_rentPerA.text),
      'rent_per_year': _number(_rentPerYear.text),
      'leased_area_m2': _number(_area.text),
      'note': _text(_note),
    };
    final lease = _lease;
    final saved = await saving(
      (api) => lease == null
          ? api.create('leases', body)
          : api.update('leases', lease.id, lease.version, body),
    );
    if (saved != null && mounted) context.pop();
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    if (!await confirm(context, l10n.landDeleteLeaseAsk)) return;
    final lease = _lease!;
    final done = await saving((api) async {
      await api.remove('leases', lease.id);
      return true;
    });
    if (done == true && mounted) context.pop();
  }

  Future<void> _newLessor() async {
    final id = await context.push<String>('/admin/land/lessors/new');
    if (id != null && mounted) setState(() => _lessorId = id);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final data = ref.watch(landDataProvider).value ?? LandData.empty;
    return _FormPage(
      title: _lease == null ? l10n.landAddLease : l10n.landEditLease,
      busy: busy,
      onSave: _save,
      onDelete: _lease == null ? null : _delete,
      children: [
        FormSection(
          title: l10n.formWhat,
          children: [
            KeyedSubtree(
              key: _parcelField,
              child: _ParcelChoice(
                label: l10n.landParcel,
                parcels: data.parcels,
                value: _parcelId,
                error: submitted && _parcelId == null ? l10n.landPickParcel : null,
                onChanged: (v) => setState(() => _parcelId = v),
              ),
            ),
            DropdownMenu<String?>(
              key: ValueKey(_lessorId),
              expandedInsets: EdgeInsets.zero,
              label: Text(l10n.landLessor),
              initialSelection: _lessorId,
              enableFilter: true,
              requestFocusOnTap: true,
              menuHeight: 320,
              dropdownMenuEntries: [
                DropdownMenuEntry(value: null, label: l10n.landNoLessor),
                for (final l in data.lessors) DropdownMenuEntry(value: l.id, label: l.name),
              ],
              onSelected: (v) => setState(() => _lessorId = v),
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                icon: const Icon(Icons.person_add_alt),
                label: Text(l10n.landAddLessor),
                onPressed: _newLessor,
              ),
            ),
          ],
        ),
        FormSection(
          title: l10n.landTerm,
          children: [
            FieldRow(
              children: [
                _DateField(
                  label: l10n.landStart,
                  value: _start,
                  onChanged: (v) => setState(() => _start = v),
                ),
                _DateField(
                  label: l10n.landEnd,
                  value: _end,
                  onChanged: (v) => setState(() => _end = v),
                ),
              ],
            ),
            _NumberField(
              key: _renewsField,
              controller: _renews,
              label: l10n.landRenews,
              helper: l10n.landRenewsHint,
              whole: true,
              submitted: submitted,
              onChanged: (_) => setState(() {}),
            ),
            _NumberField(
              key: _noticeField,
              controller: _notice,
              label: l10n.landNoticeMonths,
              whole: true,
              submitted: submitted,
              onChanged: (_) => setState(() {}),
            ),
          ],
        ),
        FormSection(
          title: l10n.landRentTitle,
          hint: l10n.landRentHint,
          children: [
            FieldRow(
              children: [
                _NumberField(
                  key: _rentPerAField,
                  controller: _rentPerA,
                  label: l10n.landRentPerA,
                  submitted: submitted,
                  onChanged: (_) => setState(() {}),
                ),
                _NumberField(
                  key: _rentPerYearField,
                  controller: _rentPerYear,
                  label: l10n.landRentPerYearEuro,
                  submitted: submitted,
                  onChanged: (_) => setState(() {}),
                ),
              ],
            ),
          ],
        ),
        MoreFields(
          contents: l10n.landPartContents,
          hasValue: _area.text.isNotEmpty || _note.text.isNotEmpty,
          children: [
            _NumberField(
              key: _areaField,
              controller: _area,
              label: l10n.landLeasedArea,
              helper: l10n.landLeasedAreaHint,
              submitted: submitted,
              onChanged: (_) => setState(() {}),
            ),
            TextField(
              controller: _note,
              decoration: InputDecoration(labelText: l10n.landNote),
              maxLines: 4,
              minLines: 1,
            ),
          ],
        ),
      ],
    );
  }
}

// --- plough swaps ---------------------------------------------------------------------

class _SwapFormBody extends ConsumerStatefulWidget {
  const _SwapFormBody({this.swapId, this.parcelId});

  final String? swapId;
  final String? parcelId;

  @override
  ConsumerState<_SwapFormBody> createState() => _SwapFormScreenState();
}

class _SwapFormScreenState extends ConsumerState<_SwapFormBody> with _Saving<_SwapFormBody> {
  final _partner = TextEditingController();
  final _givenArea = TextEditingController();
  final _receivedArea = TextEditingController();
  final _compensation = TextEditingController();
  final _note = TextEditingController();
  PloughSwap? _swap;
  String? _given;
  String? _received;
  DateTime? _start;
  DateTime? _end;
  CompensationPayer _payer = CompensationPayer.farm;

  // Where saving goes when one of them is missing or wrong.
  final _parcelField = GlobalKey();
  final _givenAreaField = GlobalKey();
  final _receivedAreaField = GlobalKey();
  final _compensationField = GlobalKey();

  @override
  void initState() {
    super.initState();
    final data = ref.read(landDataProvider).value;
    final swap = data?.swaps.where((s) => s.id == widget.swapId).firstOrNull;
    if (swap != null) {
      _swap = swap;
      _given = swap.givenParcelId;
      _received = swap.receivedParcelId;
      _partner.text = swap.partner ?? '';
      _start = swap.startsOn;
      _end = swap.endsOn;
      _givenArea.text = _numberText(swap.givenAreaM2);
      _receivedArea.text = _numberText(swap.receivedAreaM2);
      _compensation.text = _numberText(swap.compensationPerYear);
      _payer = swap.compensationPayer ?? CompensationPayer.farm;
      _note.text = swap.note ?? '';
    } else if (widget.parcelId case final id?) {
      // From a parcel the farm holds, it is usually the one given away.
      final parcel = data?.parcel(id);
      if (parcel?.tenure == Tenure.swappedIn) {
        _received = id;
      } else {
        _given = id;
      }
    }
  }

  @override
  void dispose() {
    for (final c in [_partner, _givenArea, _receivedArea, _compensation, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => submitted = true);
    if (showFirstError(context, {
      _parcelField: _given == null && _received == null,
      _givenAreaField: _badNumber(_givenArea),
      _receivedAreaField: _badNumber(_receivedArea),
      _compensationField: _badNumber(_compensation),
    })) {
      return;
    }
    final compensation = _number(_compensation.text);
    final body = {
      'given_parcel_id': _given,
      'received_parcel_id': _received,
      'partner': _text(_partner),
      'starts_on': dateJson(_start),
      'ends_on': dateJson(_end),
      'given_area_m2': _number(_givenArea.text),
      'received_area_m2': _number(_receivedArea.text),
      'compensation_per_year': compensation,
      'compensation_payer': compensation == null ? null : _payer.name,
      'note': _text(_note),
    };
    final swap = _swap;
    final saved = await saving(
      (api) => swap == null
          ? api.create('swaps', body)
          : api.update('swaps', swap.id, swap.version, body),
    );
    if (saved != null && mounted) context.pop();
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    if (!await confirm(context, l10n.landDeleteSwapAsk)) return;
    final swap = _swap!;
    final done = await saving((api) async {
      await api.remove('swaps', swap.id);
      return true;
    });
    if (done == true && mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final data = ref.watch(landDataProvider).value ?? LandData.empty;
    return _FormPage(
      title: _swap == null ? l10n.landAddSwap : l10n.landEditSwap,
      busy: busy,
      onSave: _save,
      onDelete: _swap == null ? null : _delete,
      children: [
        FormSection(
          title: l10n.landSwapParcels,
          hint: l10n.landSwapFormHint,
          children: [
            KeyedSubtree(
              key: _parcelField,
              child: _ParcelChoice(
                label: l10n.landGiven,
                parcels: data.parcels,
                value: _given,
                allowNone: true,
                error: submitted && _given == null && _received == null
                    ? l10n.landPickParcel
                    : null,
                onChanged: (v) => setState(() => _given = v),
              ),
            ),
            _ParcelChoice(
              label: l10n.landReceived,
              parcels: data.parcels,
              value: _received,
              allowNone: true,
              onChanged: (v) => setState(() => _received = v),
            ),
          ],
        ),
        FormSection(
          title: l10n.landSwapWhom,
          children: [
            TextField(
              controller: _partner,
              inputFormatters: [LengthLimitingTextInputFormatter(300)],
              decoration: InputDecoration(
                labelText: l10n.landPartner,
                helperText: l10n.landPartnerHint,
              ),
            ),
            FieldRow(
              children: [
                _DateField(
                  label: l10n.landStart,
                  value: _start,
                  onChanged: (v) => setState(() => _start = v),
                ),
                _DateField(
                  label: l10n.landEnd,
                  value: _end,
                  onChanged: (v) => setState(() => _end = v),
                ),
              ],
            ),
          ],
        ),
        MoreFields(
          contents: l10n.landSwapMore,
          hasValue: [_givenArea, _receivedArea, _compensation, _note].any((c) => c.text.isNotEmpty),
          children: [
            FieldRow(
              children: [
                _NumberField(
                  key: _givenAreaField,
                  controller: _givenArea,
                  label: l10n.landGivenArea,
                  submitted: submitted,
                  onChanged: (_) => setState(() {}),
                ),
                _NumberField(
                  key: _receivedAreaField,
                  controller: _receivedArea,
                  label: l10n.landReceivedArea,
                  submitted: submitted,
                  onChanged: (_) => setState(() {}),
                ),
              ],
            ),
            _NumberField(
              key: _compensationField,
              controller: _compensation,
              label: l10n.landCompensation,
              submitted: submitted,
              onChanged: (_) => setState(() {}),
            ),
            // Who pays matters only with an amount.
            if (_compensation.text.trim().isNotEmpty)
              SegmentedButton<CompensationPayer>(
                segments: [
                  ButtonSegment(value: CompensationPayer.farm, label: Text(l10n.landWePay)),
                  ButtonSegment(
                    value: CompensationPayer.partner,
                    label: Text(l10n.landPartnerPays),
                  ),
                ],
                selected: {_payer},
                showSelectedIcon: false,
                onSelectionChanged: (s) => setState(() => _payer = s.single),
              ),
            TextField(
              controller: _note,
              decoration: InputDecoration(
                labelText: l10n.landNote,
                helperText: l10n.landFreeTextHint,
              ),
              maxLines: 6,
              minLines: 2,
            ),
          ],
        ),
      ],
    );
  }
}

// --- agreements -----------------------------------------------------------------------

/// A contract with its files, or an oral agreement. New ones from a lease or
/// swap are linked to it on saving.
class _AgreementBody extends ConsumerStatefulWidget {
  const _AgreementBody({
    this.agreementId,
    this.leaseId,
    this.swapId,
    this.kind = AgreementKind.written,
  });

  final String? agreementId;
  final String? leaseId;
  final String? swapId;
  final AgreementKind kind;

  @override
  ConsumerState<_AgreementBody> createState() => _AgreementScreenState();
}

class _AgreementScreenState extends ConsumerState<_AgreementBody> with _Saving<_AgreementBody> {
  final _title = TextEditingController();
  final _partner = TextEditingController();
  final _note = TextEditingController();
  late AgreementKind _kind = widget.kind;
  String? _id;
  int? _version;
  DateTime? _concluded;
  final _titleField = GlobalKey();
  var _superseded = false;

  @override
  void initState() {
    super.initState();
    final data = ref.read(landDataProvider).value;
    final a = data?.agreement(widget.agreementId);
    if (a != null) {
      _fill(a);
    } else if (data != null) {
      // Suggest a title and the partner from what it belongs to.
      final lease = data.leases.where((l) => l.id == widget.leaseId).firstOrNull;
      final swap = data.swaps.where((s) => s.id == widget.swapId).firstOrNull;
      final lessor = data.lessor(lease?.lessorId)?.name;
      final partner = lessor ?? swap?.partner;
      _partner.text = partner ?? '';
      final parcel = data.parcel(
        lease?.landParcelId ?? swap?.receivedParcelId ?? swap?.givenParcelId,
      );
      _title.text = [?partner, ?parcel?.label].join(' – ');
    }
  }

  void _fill(Agreement a) {
    _id = a.id;
    _version = a.version;
    _kind = a.kind;
    _title.text = a.title;
    _partner.text = a.partner ?? '';
    _note.text = a.note ?? '';
    _concluded = a.concludedOn;
    _superseded = a.superseded;
  }

  @override
  void dispose() {
    for (final c in [_title, _partner, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  Map<String, Object?> get _body => {
    'kind': _kind.name,
    'title': _text(_title),
    'partner': _text(_partner),
    'concluded_on': dateJson(_concluded),
    'note': _text(_note),
    'superseded': _superseded,
  };

  /// Saves and links; true when there is a saved agreement afterwards.
  Future<bool> _store() async {
    setState(() => submitted = true);
    if (showFirstError(context, {_titleField: _text(_title) == null})) return false;
    final data = ref.read(landDataProvider).value;
    final saved = await saving((api) async {
      final id = _id;
      final version = _version;
      final row = id == null || version == null
          ? await api.create('agreements', _body)
          : await api.update('agreements', id, version, _body);
      if (id == null) {
        final lease = data?.leases.where((l) => l.id == widget.leaseId).firstOrNull;
        final swap = data?.swaps.where((s) => s.id == widget.swapId).firstOrNull;
        if (lease != null) {
          await api.update('leases', lease.id, lease.version, {'agreement_id': row['id']});
        }
        if (swap != null) {
          await api.update('swaps', swap.id, swap.version, {'agreement_id': row['id']});
        }
      }
      return Agreement.fromJson(row);
    });
    if (saved == null) return false;
    setState(() => _fill(saved));
    return true;
  }

  Future<void> _save() async {
    if (await _store() && mounted) context.pop();
  }

  Future<void> _upload({required bool camera}) async {
    final l10n = AppLocalizations.of(context);
    if (_id == null && !await _store()) return;
    final id = _id!;
    ({String name, List<int> bytes})? file;
    if (camera) {
      final photo = await ImagePicker().pickImage(source: ImageSource.camera, imageQuality: 85);
      if (photo != null) file = (name: photo.name, bytes: await photo.readAsBytes());
    } else {
      final picked = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'heic'],
      );
      if (picked != null) file = (name: picked.name, bytes: await picked.readAsBytes());
    }
    if (file == null || !mounted) return;
    final chosen = file;
    final done = await saving(
      (api) => api.upload(id, chosen.name, Uint8List.fromList(chosen.bytes)),
    );
    if (done != null && mounted) showSnack(context, l10n.landUploaded);
  }

  Future<void> _open(AgreementFile f) async {
    final l10n = AppLocalizations.of(context);
    final api = landApi(ref);
    if (api == null) return;
    try {
      final bytes = await api.download(f.id);
      await openFile(bytes, f.filename, f.contentType);
    } on Object catch (e) {
      if (mounted) showSnack(context, landErrorText(l10n, e));
    }
  }

  Future<void> _removeFile(AgreementFile f) async {
    final l10n = AppLocalizations.of(context);
    if (!await confirm(context, l10n.landDeleteAsk(f.filename))) return;
    await saving((api) async {
      await api.remove('files', f.id);
      return true;
    });
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    if (!await confirm(context, l10n.landDeleteAsk(_title.text))) return;
    final id = _id!;
    final done = await saving((api) async {
      await api.remove('agreements', id);
      return true;
    });
    if (done == true && mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final data = ref.watch(landDataProvider).value;
    final files = data?.agreement(_id)?.files ?? const <AgreementFile>[];
    final theme = Theme.of(context);
    return _FormPage(
      title: _id == null
          ? (_kind == AgreementKind.oral ? l10n.landAddOral : l10n.landUploadContract)
          : l10n.landAgreement,
      busy: busy,
      onSave: _save,
      onDelete: _id == null ? null : _delete,
      children: spaced([
        SegmentedButton<AgreementKind>(
          segments: [
            ButtonSegment(
              value: AgreementKind.written,
              icon: const Icon(Icons.description_outlined),
              label: Text(l10n.landWritten),
            ),
            ButtonSegment(
              value: AgreementKind.oral,
              icon: const Icon(Icons.record_voice_over_outlined),
              label: Text(l10n.landOral),
            ),
          ],
          selected: {_kind},
          showSelectedIcon: false,
          onSelectionChanged: (s) => setState(() => _kind = s.single),
        ),
        TextField(
          key: _titleField,
          controller: _title,
          decoration: InputDecoration(
            labelText: l10n.landTitleField,
            errorText: submitted && _text(_title) == null ? l10n.landTitleRequired : null,
          ),
          inputFormatters: [LengthLimitingTextInputFormatter(200)],
          onChanged: (_) => setState(() {}),
        ),
        TextField(
          controller: _partner,
          inputFormatters: [LengthLimitingTextInputFormatter(300)],
          decoration: InputDecoration(
            labelText: l10n.landPartner,
            helperText: l10n.landPartnerHint,
          ),
        ),
        _DateField(
          label: _kind == AgreementKind.oral ? l10n.landAgreedOn : l10n.landSignedOn,
          value: _concluded,
          onChanged: (v) => setState(() => _concluded = v),
        ),
        TextField(
          controller: _note,
          decoration: InputDecoration(
            labelText: _kind == AgreementKind.oral ? l10n.landWhatAgreed : l10n.landNote,
            helperText: l10n.landFreeTextHint,
          ),
          maxLines: 8,
          minLines: 3,
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.landSuperseded),
          subtitle: Text(l10n.landSupersededHint),
          value: _superseded,
          onChanged: (v) => setState(() => _superseded = v),
        ),
        if (_kind == AgreementKind.written) ...[
          Text(l10n.landFilesTitle, style: theme.textTheme.titleSmall),
          for (final f in files)
            Card(
              child: ListTile(
                leading: Icon(
                  f.contentType == 'application/pdf'
                      ? Icons.picture_as_pdf_outlined
                      : Icons.image_outlined,
                ),
                title: Text(f.filename),
                subtitle: Text('${(f.sizeBytes / 1024).ceil()} KB'),
                onTap: () => _open(f),
                trailing: IconButton(
                  tooltip: l10n.landDelete,
                  icon: const Icon(Icons.delete_outline),
                  onPressed: busy ? null : () => _removeFile(f),
                ),
              ),
            ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.tonalIcon(
                onPressed: busy ? null : () => _upload(camera: false),
                icon: const Icon(Icons.upload_file),
                label: Text(l10n.landUploadFile),
              ),
              if (!kIsWeb)
                FilledButton.tonalIcon(
                  onPressed: busy ? null : () => _upload(camera: true),
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: Text(l10n.landTakePhoto),
                ),
            ],
          ),
          Text(l10n.landUploadHint, style: theme.textTheme.bodySmall),
        ],
      ]),
    );
  }
}

// --- public screens: wait for the data, then open the form with its values ------------

class _Loaded extends ConsumerWidget {
  const _Loaded({required this.child});

  final Widget Function() child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return switch (ref.watch(landDataProvider)) {
      AsyncData() => child(),
      AsyncError(:final error) => Scaffold(
        appBar: PageBar(),
        body: Center(child: Text(landErrorText(l10n, error))),
      ),
      _ => const Scaffold(body: Center(child: CircularProgressIndicator())),
    };
  }
}

class LessorFormScreen extends StatelessWidget {
  const LessorFormScreen({this.lessorId, super.key});

  final String? lessorId;

  @override
  Widget build(BuildContext context) => _Loaded(child: () => _LessorFormBody(lessorId: lessorId));
}

class LeaseFormScreen extends StatelessWidget {
  const LeaseFormScreen({this.leaseId, this.parcelId, super.key});

  final String? leaseId;
  final String? parcelId;

  @override
  Widget build(BuildContext context) => _Loaded(
    child: () => _LeaseFormBody(leaseId: leaseId, parcelId: parcelId),
  );
}

class SwapFormScreen extends StatelessWidget {
  const SwapFormScreen({this.swapId, this.parcelId, super.key});

  final String? swapId;
  final String? parcelId;

  @override
  Widget build(BuildContext context) => _Loaded(
    child: () => _SwapFormBody(swapId: swapId, parcelId: parcelId),
  );
}

class AgreementScreen extends StatelessWidget {
  const AgreementScreen({
    this.agreementId,
    this.leaseId,
    this.swapId,
    this.kind = AgreementKind.written,
    super.key,
  });

  final String? agreementId;
  final String? leaseId;
  final String? swapId;
  final AgreementKind kind;

  @override
  Widget build(BuildContext context) => _Loaded(
    child: () =>
        _AgreementBody(agreementId: agreementId, leaseId: leaseId, swapId: swapId, kind: kind),
  );
}
