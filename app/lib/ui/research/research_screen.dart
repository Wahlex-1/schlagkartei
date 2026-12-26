import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../auth/auth_controller.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../research/research.dart';
import '../messages.dart';
import '../widgets/app_page.dart';
import '../widgets/inset_group.dart';
import '../widgets/readable.dart';
import '../widgets/sheet.dart';
import 'research_consent.dart';

/// The farm's decision on the data donation, what was sent and a preview; admin,
/// web only (ADR-058).
class ResearchScreen extends ConsumerStatefulWidget {
  const ResearchScreen({super.key});

  @override
  ConsumerState<ResearchScreen> createState() => _ResearchScreenState();
}

class _ResearchScreenState extends ConsumerState<ResearchScreen> {
  ResearchState? _state;
  Object? _error;
  var _busy = false;

  ResearchApi? get _api {
    final api = ref.read(servicesProvider)?.api;
    return api == null ? null : ResearchApi(api);
  }

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final state = await _api?.load();
      if (mounted) {
        setState(() {
          _state = state;
          _error = null;
        });
      }
    } on Object catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _decide(bool join) async {
    final api = _api;
    final state = _state;
    if (api == null || state == null) return;
    final l10n = AppLocalizations.of(context);
    if (join) {
      final researcher = state.researcher;
      if (researcher == null || !researcher.isNamed) {
        showSnack(context, l10n.researchUnreachable);
        return;
      }
      if (await askToJoin(context, researcher) != true) return;
    } else {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AppAlert(
          title: Text('${l10n.researchWithdraw}?'),
          content: Text(l10n.researchWithdrawBody),
          destructive: true,
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.researchWithdraw),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }
    setState(() => _busy = true);
    try {
      final next = await api.decide(join: join, consentVersion: state.consentVersion);
      if (mounted) setState(() => _state = next);
      // The deletion runs right after the answer; show its outcome.
      if (!join) await _load();
    } on Object catch (e) {
      if (mounted) showSnack(context, researchErrorText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _preview() async {
    final api = _api;
    if (api == null) return;
    final l10n = AppLocalizations.of(context);
    try {
      final preview = await api.preview();
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AppAlert(
          title: Text(l10n.researchPreviewTitle(preview.quarter)),
          content: SizedBox(
            width: 720,
            child: SingleChildScrollView(child: _PreviewBody(preview: preview)),
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.close))],
        ),
      );
    } on Object catch (e) {
      if (mounted) showSnack(context, errorText(l10n, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final state = _state;
    String day(DateTime d) => DateFormat.yMd(locale).format(d);
    String moment(DateTime d) => DateFormat.yMd(locale).add_Hm().format(d);

    final List<Widget> children;
    if (state == null) {
      children = [
        Padding(
          padding: const EdgeInsets.all(24),
          child: _error == null
              ? const Center(child: CircularProgressIndicator())
              : Text(errorText(l10n, _error!)),
        ),
      ];
    } else if (!state.available) {
      children = [
        Padding(
          padding: Readable.padding(context, const EdgeInsets.all(20)),
          child: Text(l10n.researchUnavailable),
        ),
      ];
    } else {
      final status = switch (state.status) {
        'joined' => l10n.researchStatusJoined,
        'declined' => l10n.researchStatusDeclined,
        'withdrawn' => l10n.researchStatusWithdrawn,
        _ => l10n.researchStatusUndecided,
      };
      final researcher = state.researcher;
      children = [
        // The comparison is what the farm gets; shown first (ADR-094).
        if (state.joined)
          InsetGroup(
            children: [
              ListTile(
                leading: const Icon(Icons.leaderboard_outlined),
                title: Text(l10n.researchOpenComparison),
                subtitle: Text(l10n.researchOpenComparisonHint),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/reports/benchmark'),
              ),
            ],
          ),
        InsetGroup(
          children: [
            ListTile(
              leading: Icon(state.joined ? Icons.check_circle_outline : Icons.block_outlined),
              title: Text(status),
              subtitle: state.decidedAt == null
                  ? null
                  : Text(l10n.researchDecided(day(state.decidedAt!), state.decidedBy ?? '')),
            ),
            if (state.nextSend != null)
              ListTile(
                leading: const Icon(Icons.schedule_outlined),
                title: Text(l10n.researchNextSend(moment(state.nextSend!))),
              ),
            if (state.lastError != null && state.lastAttemptAt != null)
              ListTile(
                leading: const Icon(Icons.error_outline),
                title: Text(l10n.researchLastError(moment(state.lastAttemptAt!), state.lastError!)),
              ),
            if (state.deletePending)
              ListTile(
                leading: const Icon(Icons.hourglass_empty),
                title: Text(l10n.researchDeletePending),
              ),
            if (state.participantId != null)
              ListTile(
                leading: const Icon(Icons.fingerprint),
                title: SelectableText(l10n.researchParticipant(state.participantId!)),
                subtitle: Text(l10n.researchParticipantHint),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              if (state.joined)
                OutlinedButton(
                  onPressed: _busy ? null : () => _decide(false),
                  child: Text(l10n.researchWithdraw),
                )
              else
                FilledButton(
                  onPressed: _busy || state.deletePending ? null : () => _decide(true),
                  child: Text(l10n.researchJoin),
                ),
              OutlinedButton(onPressed: _preview, child: Text(l10n.researchPreview)),
            ],
          ),
        ),
        InsetGroup(
          header: l10n.researchSent,
          children: [
            if (state.exports.isEmpty) ListTile(title: Text(l10n.researchNothingSent)),
            for (final e in state.exports)
              ListTile(
                leading: Icon(e.isDeletion ? Icons.delete_outline : Icons.upload_outlined),
                title: Text(e.isDeletion ? l10n.researchDeleted : e.quarter),
                subtitle: Text(
                  [
                    moment(e.sentAt),
                    if (!e.isDeletion) l10n.researchSentRow(e.rows['work.csv'] ?? 0),
                  ].join(' · '),
                ),
              ),
          ],
        ),
        if (researcher != null && researcher.isNamed)
          Padding(
            padding: Readable.padding(context, const EdgeInsets.fromLTRB(20, 8, 20, 8)),
            child: ResearchConsentText(researcher: researcher),
          )
        else
          Padding(
            padding: Readable.padding(context, const EdgeInsets.all(20)),
            child: Text(l10n.researchUnreachable),
          ),
      ];
    }

    return AppPage(
      title: l10n.researchTitle,
      backTo: '/settings',
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: EdgeInsets.only(bottom: 24 + MediaQuery.paddingOf(context).bottom),
          children: children,
        ),
      ),
    );
  }
}

class _PreviewBody extends StatelessWidget {
  const _PreviewBody({required this.preview});

  final ResearchPreview preview;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final mono = theme.textTheme.bodySmall?.copyWith(fontFamily: 'monospace');
    final farm = preview.meta['farm'] as Map<String, dynamic>? ?? const {};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.researchPreviewHint),
        const SizedBox(height: 12),
        Text('meta.json', style: theme.textTheme.titleSmall),
        SelectableText(
          [for (final e in farm.entries) '${e.key}: ${e.value ?? '–'}'].join('\n'),
          style: mono,
        ),
        for (final file in preview.samples.entries) ...[
          const SizedBox(height: 14),
          Text(
            '${file.key} · ${l10n.researchPreviewRows(preview.rows[file.key] ?? 0)}',
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: 4),
          if (file.value.isNotEmpty)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowHeight: 32,
                dataRowMinHeight: 28,
                dataRowMaxHeight: 32,
                columnSpacing: 16,
                columns: [
                  for (final c in file.value.first.keys) DataColumn(label: Text(c, style: mono)),
                ],
                rows: [
                  for (final r in file.value)
                    DataRow(cells: [for (final v in r.values) DataCell(Text(v, style: mono))]),
                ],
              ),
            ),
        ],
      ],
    );
  }
}
