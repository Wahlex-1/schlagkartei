import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/gen/app_localizations.dart';
import '../../land/land.dart';
import '../messages.dart';
import '../widgets/app_page.dart';
import '../widgets/inset_group.dart';
import '../widgets/readable.dart';
import 'land_texts.dart';

/// One parcel: ownership, leases with their agreements, and plough swaps with
/// the whole chain each belongs to (ADR-089).
class LandParcelScreen extends ConsumerWidget {
  const LandParcelScreen({required this.parcelId, super.key});

  final String parcelId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final data = ref.watch(landDataProvider);
    return switch (data) {
      AsyncData(:final value) when value.parcel(parcelId) != null => _ParcelPage(
        data: value,
        parcel: value.parcel(parcelId)!,
      ),
      AsyncData() => Scaffold(
        appBar: PageBar(),
        body: Center(child: Text(l10n.landParcelUnknown)),
      ),
      AsyncError(:final error) => Scaffold(
        appBar: PageBar(),
        body: Center(child: Text(landErrorText(l10n, error))),
      ),
      _ => const Scaffold(body: Center(child: CircularProgressIndicator())),
    };
  }
}

class _ParcelPage extends ConsumerWidget {
  const _ParcelPage({required this.data, required this.parcel});

  final LandData data;
  final LandParcel parcel;

  Future<void> _editTenure(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final note = TextEditingController(text: parcel.note);
    var tenure = parcel.tenure;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(l10n.landTenure),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final t in Tenure.values)
                ListTile(
                  title: Text(tenureLabel(l10n, t)),
                  leading: Icon(t == tenure ? Icons.radio_button_checked : Icons.radio_button_off),
                  onTap: () => setState(() => tenure = t),
                ),
              TextField(
                controller: note,
                decoration: InputDecoration(labelText: l10n.landNote),
                maxLines: 3,
                minLines: 1,
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l10n.save)),
          ],
        ),
      ),
    );
    final text = note.text;
    note.dispose();
    if (ok != true || !context.mounted) return;
    await _run(context, ref, (api) async {
      await api.update('parcels', parcel.id, parcel.version, {
        'tenure': tenure.json,
        'note': text.trim().isEmpty ? null : text.trim(),
      });
    });
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    if (!await confirm(context, l10n.landDeleteParcelAsk(parcel.label))) return;
    if (!context.mounted) return;
    final done = await _run(context, ref, (api) => api.remove('parcels', parcel.id));
    if (done && context.mounted) context.pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final leases = data.leasesOf(parcel.id);
    final swaps = data.swapsOf(parcel.id);
    final chains = <List<PloughSwap>>[];
    for (final s in swaps) {
      if (chains.any((c) => c.contains(s))) continue;
      chains.add(data.chainOf(s));
    }
    return AppPage(
      title: '${l10n.landParcelShort} ${parcel.parcelNumber}',
      large: false,
      actions: [
        PopupMenuButton<String>(
          onSelected: (v) => switch (v) {
            'edit' => unawaited(_editTenure(context, ref)),
            _ => unawaited(_delete(context, ref)),
          },
          itemBuilder: (_) => [
            PopupMenuItem(value: 'edit', child: Text(l10n.landEditTenure)),
            PopupMenuItem(value: 'delete', child: Text(l10n.landDeleteParcel)),
          ],
        ),
      ],
      body: ListView(
        padding: Readable.padding(context, const EdgeInsets.symmetric(vertical: 8)),
        children: [
          FactGroup([
            (l10n.landDistrict, '${parcel.district} (${parcel.districtNumber})'),
            if (parcel.flur != 0) (l10n.landFlur, '${parcel.flur}'),
            (l10n.landParcelShort, parcel.parcelNumber),
            (l10n.landArea, areaText(parcel.areaM2, locale)),
            (l10n.landTenure, stateLabel(l10n, data.stateOf(parcel))),
            if (parcel.plots.isNotEmpty) (l10n.landPlots, parcel.plots.join(', ')),
            if (parcel.note != null) (l10n.landNote, parcel.note!),
          ]),
          InsetGroup(
            header: l10n.landLeases,
            dividerIndent: 16,
            children: [
              for (final lease in leases) _LeaseTile(data: data, lease: lease),
              InsetRow(
                title: l10n.landAddLease,
                icon: Icons.add,
                onTap: () => context.push('/admin/land/leases/new?parcel=${parcel.id}'),
              ),
            ],
          ),
          InsetGroup(
            header: l10n.landSwaps,
            footer: l10n.landSwapsHint,
            dividerIndent: 16,
            children: [
              for (final chain in chains) _ChainTile(data: data, chain: chain, focus: parcel.id),
              InsetRow(
                title: l10n.landAddSwap,
                icon: Icons.add,
                onTap: () => context.push('/admin/land/swaps/new?parcel=${parcel.id}'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Runs a change, reloads and reports errors; true when it worked.
Future<bool> _run(
  BuildContext context,
  WidgetRef ref,
  Future<void> Function(LandApi api) change,
) async {
  final api = landApi(ref);
  if (api == null) return false;
  final l10n = AppLocalizations.of(context);
  try {
    await change(api);
    ref.invalidate(landDataProvider);
    return true;
  } on Object catch (e) {
    if (context.mounted) showSnack(context, landErrorText(l10n, e));
    return false;
  }
}

class _LeaseTile extends StatelessWidget {
  const _LeaseTile({required this.data, required this.lease});

  final LandData data;
  final Lease lease;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final agreement = data.agreement(lease.agreementId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          title: Text(data.lessor(lease.lessorId)?.name ?? l10n.landNoLessor),
          subtitle: Text(
            [
              leaseStatusLabel(l10n, lease.status),
              if (lease.startsOn != null || lease.currentEnd != null)
                '${lease.startsOn == null ? '' : day(lease.startsOn!, locale)}–'
                    '${lease.currentEnd == null ? l10n.landOpenEnded : day(lease.currentEnd!, locale)}',
              if (lease.renewsYears != null) l10n.landRenewsYears(lease.renewsYears!),
              if (lease.noticeBy != null) l10n.landNoticeBy(day(lease.noticeBy!, locale)),
              if (lease.leasedAreaM2 != null)
                l10n.landPartArea(areaText(lease.leasedAreaM2, locale)),
              if (lease.note != null) lease.note!,
            ].join(' · '),
          ),
          trailing: lease.yearlyRent == null
              ? null
              : Text(
                  l10n.landPerYear(money(lease.yearlyRent!, locale)),
                  style: Theme.of(context).textTheme.titleSmall,
                ),
          onTap: () => context.push('/admin/land/leases/${lease.id}'),
        ),
        _AgreementLine(
          agreement: agreement,
          newPath: '/admin/land/agreements/new?lease=${lease.id}',
        ),
      ],
    );
  }
}

/// The agreement behind a lease or swap, or the ways to add one.
class _AgreementLine extends StatelessWidget {
  const _AgreementLine({required this.agreement, required this.newPath});

  final Agreement? agreement;
  final String newPath;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final a = agreement;
    if (a != null) {
      return ListTile(
        dense: true,
        leading: Icon(
          a.kind == AgreementKind.oral
              ? Icons.record_voice_over_outlined
              : Icons.description_outlined,
        ),
        title: Text(a.title),
        subtitle: Text(
          [
            if (a.kind == AgreementKind.oral) l10n.landOral else l10n.landFiles(a.files.length),
            if (a.superseded) l10n.landSuperseded,
          ].join(' · '),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.push('/admin/land/agreements/${a.id}'),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          ActionChip(
            avatar: const Icon(Icons.upload_file, size: 18),
            label: Text(l10n.landUploadContract),
            onPressed: () => context.push('$newPath&kind=written'),
          ),
          ActionChip(
            avatar: const Icon(Icons.record_voice_over_outlined, size: 18),
            label: Text(l10n.landAddOral),
            onPressed: () => context.push('$newPath&kind=oral'),
          ),
        ],
      ),
    );
  }
}

class _ChainTile extends StatelessWidget {
  const _ChainTile({required this.data, required this.chain, required this.focus});

  final LandData data;
  final List<PloughSwap> chain;

  /// The parcel the page is about, in bold.
  final String focus;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);
    String name(String? id) =>
        id == null ? l10n.landParcelUnknown : parcelTitle(data.parcel(id), l10n);
    TextStyle? style(String? id) =>
        id == focus ? const TextStyle(fontWeight: FontWeight.w700) : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (chain.length > 1)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: Text(l10n.landChain(chain.length), style: theme.textTheme.labelMedium),
          ),
        for (final (i, s) in chain.indexed) ...[
          ListTile(
            leading: CircleAvatar(radius: 12, child: Text('${i + 1}')),
            title: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: name(s.givenParcelId), style: style(s.givenParcelId)),
                  const TextSpan(text: '  →  '),
                  TextSpan(text: name(s.receivedParcelId), style: style(s.receivedParcelId)),
                ],
              ),
            ),
            subtitle: Text(
              [
                if (s.partner != null) l10n.landWith(s.partner!),
                if (s.startsOn != null) l10n.landSince(day(s.startsOn!, locale)),
                if (s.endsOn != null) l10n.landUntil(day(s.endsOn!, locale)),
                if (s.ended) l10n.landEnded,
                if (s.givenAreaM2 != null || s.receivedAreaM2 != null)
                  '${areaText(s.givenAreaM2, locale)} ↔ ${areaText(s.receivedAreaM2, locale)}',
                if (s.compensationPerYear != null)
                  s.compensationPayer == CompensationPayer.partner
                      ? l10n.landCompensationIn(money(s.compensationPerYear!, locale))
                      : l10n.landCompensationOut(money(s.compensationPerYear!, locale)),
                if (s.note != null) s.note!,
              ].join(' · '),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/admin/land/swaps/${s.id}'),
          ),
          _AgreementLine(
            agreement: data.agreement(s.agreementId),
            newPath: '/admin/land/agreements/new?swap=${s.id}',
          ),
        ],
      ],
    );
  }
}

/// A lessor with contact and all leases.
class LessorScreen extends ConsumerWidget {
  const LessorScreen({required this.lessorId, super.key});

  final String lessorId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final data = ref.watch(landDataProvider).value;
    final lessor = data?.lessor(lessorId);
    if (data == null || lessor == null) {
      return Scaffold(
        appBar: PageBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final leases = data.leases.where((l) => l.lessorId == lessor.id).toList();
    final rent = leases.where((l) => l.current).fold(0.0, (s, l) => s + (l.yearlyRent ?? 0));
    return AppPage(
      title: lessor.name,
      large: false,
      actions: [
        IconButton(
          tooltip: l10n.landEdit,
          icon: const Icon(Icons.edit_outlined),
          onPressed: () => context.push('/admin/land/lessors/${lessor.id}/edit'),
        ),
      ],
      body: ListView(
        padding: Readable.padding(context, const EdgeInsets.symmetric(vertical: 8)),
        children: [
          FactGroup([
            if (lessor.address != null) (l10n.landAddress, lessor.address!),
            if (lessor.phone != null) (l10n.landPhone, lessor.phone!),
            if (lessor.email != null) (l10n.landEmail, lessor.email!),
            (l10n.landRentPerYear, money(rent, locale)),
            if (lessor.note != null) (l10n.landNote, lessor.note!),
          ]),
          InsetGroup(
            header: l10n.landLeases,
            dividerIndent: 16,
            children: [
              for (final lease in leases)
                ListTile(
                  title: Text(parcelTitle(data.parcel(lease.landParcelId), l10n)),
                  subtitle: Text(
                    [
                      leaseStatusLabel(l10n, lease.status),
                      if (lease.currentEnd != null) l10n.landUntil(day(lease.currentEnd!, locale)),
                    ].join(' · '),
                  ),
                  trailing: lease.yearlyRent == null
                      ? null
                      : Text(money(lease.yearlyRent!, locale)),
                  onTap: () => context.push('/admin/land/parcels/${lease.landParcelId}'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
