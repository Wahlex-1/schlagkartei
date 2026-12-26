import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../alerts/alert.dart';
import '../../auth/auth_controller.dart';
import '../../auth/session.dart';
import '../../core/units.dart';
import '../../data/database.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../map/base_map.dart';
import '../../plots/plot.dart';
import '../day_text.dart';
import '../messages.dart';
import '../plots/plot_layers.dart';
import '../plots/plots_screen.dart';
import '../text_input_dialog.dart';
import '../widgets/app_page.dart';
import '../widgets/inset_group.dart';
import '../widgets/readable.dart';
import '../widgets/sheet.dart';
import '../work/work_session_texts.dart';
import 'alert_texts.dart';
import 'alerts_screen.dart';
import 'photo_picker.dart';

/// One alert with photos and history; admin and staff set the status (ADR-038).
class AlertScreen extends ConsumerStatefulWidget {
  const AlertScreen({required this.alertId, super.key});

  final String alertId;

  @override
  ConsumerState<AlertScreen> createState() => _AlertScreenState();
}

class _AlertScreenState extends ConsumerState<AlertScreen> {
  final _controller = MapController();
  var _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action, String done) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) showSnack(context, done);
    } on Object catch (e) {
      if (mounted) showSnack(context, alertErrorText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _event(AlertInfo a, AlertEventKind kind) async {
    final l10n = AppLocalizations.of(context);
    final services = ref.read(servicesProvider);
    if (services == null) return;
    String? text;
    if (kind == AlertEventKind.comment) {
      text = await showTextInputDialog(
        context,
        title: l10n.alertComment,
        label: l10n.alertCommentLabel,
        confirmLabel: l10n.save,
      );
      if (text == null || text.trim().isEmpty) return;
    }
    final bookings = AlertBookings(userId: services.session.user.id);
    await _run(
      () => services.alerts.recordEvent(bookings.event(a.id, kind, text: text?.trim())),
      l10n.saved,
    );
  }

  Future<void> _undoStatus(AlertEventInfo e) async {
    final l10n = AppLocalizations.of(context);
    final services = ref.read(servicesProvider);
    if (services == null) return;
    final bookings = AlertBookings(userId: services.session.user.id);
    await _run(() => services.alerts.recordEvent(bookings.eventReversal(e)), l10n.saved);
  }

  Future<void> _reverse(AlertInfo a) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AppAlert(
        destructive: true,
        content: Text(l10n.alertReverseConfirm),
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
    final services = ref.read(servicesProvider);
    if (services == null) return;
    await _run(
      () => services.alerts.record(AlertBookings(userId: services.session.user.id).reversal(a)),
      l10n.alertReversed,
    );
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final language = Localizations.localeOf(context).languageCode;
    final services = ref.watch(servicesProvider);
    final all = ref.watch(alertsProvider);
    final a = all.value?.where((x) => x.id == widget.alertId).firstOrNull;
    final subtypes = ref.watch(alertSubtypesProvider).value ?? const <AlertSubtypeInfo>[];
    final plotList = ref.watch(plotsProvider).value ?? const <PlotInfo>[];
    final plots = {for (final p in plotList) p.id: p};
    final names = ref.watch(personNamesProvider).value ?? const <String, String>{};

    if (a == null) {
      return Scaffold(
        appBar: PageBar(title: Text(l10n.alertsTitle)),
        body: Center(
          child: switch (all) {
            AsyncError(:final error) => Text(alertErrorText(l10n, error)),
            AsyncData() => Text(l10n.alertsEmpty),
            _ => const CircularProgressIndicator(),
          },
        ),
      );
    }

    final userId = services?.session.user.id ?? '';
    final isAdmin = services?.session.isAdmin ?? false;
    final seasonal = services?.session.user.role == Role.seasonal;
    final reversed = currentAlerts(all.value!).every((x) => x.id != a.id);
    final canReverse = !reversed && mayReverseAlert(a, userId: userId, isAdmin: isAdmin);
    final status = a.status;
    final valid = a.validEvents;
    // The event behind the status may be taken back, e.g. "resolved" by mistake.
    final lastStatus = switch (status) {
      AlertStatus.resolved => valid.where((e) => e.kind == AlertEventKind.resolved).lastOrNull,
      AlertStatus.seen => valid.where((e) => e.kind == AlertEventKind.seen).lastOrNull,
      AlertStatus.open => null,
    };
    String person(String id) => names[id] ?? l10n.sprayUnknown;
    final point = alertPoint(a, plots);
    final facts = <(String, String)>[
      (l10n.alertCategory, categoryLabel(l10n, a.category)),
      if (a.plotId != null) (l10n.alertPlot, plots[a.plotId]?.name ?? l10n.sprayUnknown),
      (l10n.alertWhen, dayTimeWords(l10n, a.ts, locale)),
      if (a.severity != null) (_plain(l10n.alertSeverity), '${a.severity} / 5'),
      if (a.incidencePct != null)
        (_plain(l10n.alertIncidence), '${Units.decimal(a.incidencePct!, locale, digits: 1)} %'),
      if (a.description != null) (_plain(l10n.alertDescription), a.description!),
      (l10n.workRecordedBy, person(a.createdBy)),
    ];

    return AppPage(
      title: alertTitle(a, subtypes, language, l10n),
      large: false,
      actions: [
        if (canReverse)
          PageAction(
            label: l10n.applReverse,
            icon: Icons.undo,
            onPressed: _busy ? null : () => _reverse(a),
          ),
      ],
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          if (reversed || a.syncState != RowSyncState.synced)
            StatusBanner(
              error: a.syncState == RowSyncState.rejected,
              text: [
                if (reversed) l10n.applReversed,
                if (a.syncState == RowSyncState.pending) l10n.stockPending,
                if (a.syncState == RowSyncState.rejected) l10n.alertRejected(a.rejectReason ?? ''),
              ].join(' · '),
            ),
          Padding(
            padding: Readable.padding(context, const EdgeInsets.fromLTRB(16, 6, 16, 0)),
            child: Row(children: [AlertStatusChip(status)]),
          ),
          if (!reversed && a.syncState != RowSyncState.rejected) ...[
            Padding(
              padding: Readable.padding(
                context,
                const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              ),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (maySetStatus(seasonal: seasonal) && status == AlertStatus.open)
                    OutlinedButton.icon(
                      icon: const Icon(Icons.visibility),
                      label: Text(l10n.alertMarkSeen),
                      onPressed: _busy ? null : () => _event(a, AlertEventKind.seen),
                    ),
                  if (maySetStatus(seasonal: seasonal) && status != AlertStatus.resolved)
                    FilledButton.icon(
                      icon: const Icon(Icons.check),
                      label: Text(l10n.alertMarkResolved),
                      onPressed: _busy ? null : () => _event(a, AlertEventKind.resolved),
                    ),
                  if (maySetStatus(seasonal: seasonal) && lastStatus != null)
                    TextButton.icon(
                      icon: const Icon(Icons.undo),
                      label: Text(l10n.alertUndoStatus(statusLabel(l10n, status))),
                      onPressed: _busy ? null : () => _undoStatus(lastStatus),
                    ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.comment_outlined),
                    label: Text(l10n.alertComment),
                    onPressed: _busy ? null : () => _event(a, AlertEventKind.comment),
                  ),
                ],
              ),
            ),
          ],
          FactGroup(facts),
          if (a.validPhotos.isNotEmpty)
            Padding(
              padding: Readable.padding(
                context,
                const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              ),
              child: PhotoThumbnails(a.validPhotos),
            ),
          if (point != null) ...[
            Padding(
              padding: Readable.padding(
                context,
                const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              ),
              child: SizedBox(
                height: 220,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: BaseMap(
                    controller: _controller,
                    initialFit: CameraFit.coordinates(
                      coordinates: [point],
                      padding: const EdgeInsets.all(48),
                      maxZoom: 17,
                    ),
                    layers: [
                      ...plotLayers(plotList, selectedId: a.plotId),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: point,
                            width: 40,
                            height: 40,
                            alignment: Alignment.topCenter,
                            child: Icon(Icons.location_on, size: 40, color: statusColor(status)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
          if (valid.isNotEmpty)
            InsetGroup(
              header: l10n.alertHistory,
              children: [
                for (final e in valid.reversed)
                  ListTile(
                    leading: Icon(switch (e.kind) {
                      AlertEventKind.seen => Icons.visibility,
                      AlertEventKind.resolved => Icons.check_circle_outline,
                      AlertEventKind.comment => Icons.comment_outlined,
                    }),
                    title: Text(switch (e.kind) {
                      AlertEventKind.seen => l10n.alertStatusSeen,
                      AlertEventKind.resolved => l10n.alertStatusResolved,
                      AlertEventKind.comment => e.text ?? '',
                    }),
                    subtitle: Text(
                      [
                        person(e.createdBy),
                        dayTimeWords(l10n, e.ts, locale),
                        if (e.syncState == RowSyncState.pending) l10n.stockPending,
                      ].join(' · '),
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

/// The label of an optional field without the "(optional)" of the form.
String _plain(String label) => label.replaceFirst(RegExp(r'\s*\([^)]*\)$'), '');
