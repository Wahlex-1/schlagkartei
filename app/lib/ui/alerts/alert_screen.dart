import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../alerts/alert.dart';
import '../../auth/auth_controller.dart';
import '../../auth/session.dart';
import '../../core/time.dart';
import '../../core/units.dart';
import '../../data/database.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../map/base_map.dart';
import '../../plots/plot.dart';
import '../messages.dart';
import '../plots/plot_layers.dart';
import '../plots/plots_screen.dart';
import '../text_input_dialog.dart';
import '../work/work_session_texts.dart';
import 'alert_texts.dart';
import 'alerts_screen.dart';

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
      builder: (context) => AlertDialog(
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

  void _showPhoto(AlertPhotoInfo photo) => showDialog<void>(
    context: context,
    builder: (context) => Dialog.fullscreen(
      child: Stack(
        children: [
          InteractiveViewer(
            maxScale: 6,
            child: Center(child: AlertPhotoView(photo, fit: BoxFit.contain)),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: IconButton.filledTonal(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final language = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final services = ref.watch(servicesProvider);
    final all = ref.watch(alertsProvider);
    final a = all.value?.where((x) => x.id == widget.alertId).firstOrNull;
    final subtypes = ref.watch(alertSubtypesProvider).value ?? const <AlertSubtypeInfo>[];
    final plotList = ref.watch(plotsProvider).value ?? const <PlotInfo>[];
    final plots = {for (final p in plotList) p.id: p};
    final names = ref.watch(personNamesProvider).value ?? const <String, String>{};

    if (a == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.alertsTitle)),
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
      (l10n.alertWhen, AppTime.formatDateTime(a.ts, locale)),
      if (a.severity != null) (l10n.alertSeverity, '${a.severity} / 5'),
      if (a.incidencePct != null)
        (l10n.alertIncidence, '${Units.decimal(a.incidencePct!, locale, digits: 1)} %'),
      if (a.description != null) (l10n.alertDescription, a.description!),
      (l10n.workRecordedBy, person(a.createdBy)),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(alertTitle(a, subtypes, language, l10n)),
        actions: [
          if (canReverse)
            IconButton(
              tooltip: l10n.applReverse,
              icon: const Icon(Icons.undo),
              onPressed: _busy ? null : () => _reverse(a),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (reversed || a.syncState != RowSyncState.synced)
            Card(
              color: a.syncState == RowSyncState.rejected ? theme.colorScheme.errorContainer : null,
              child: ListTile(
                title: Text(
                  [
                    if (reversed) l10n.applReversed,
                    if (a.syncState == RowSyncState.pending) l10n.stockPending,
                    if (a.syncState == RowSyncState.rejected)
                      l10n.alertRejected(a.rejectReason ?? ''),
                  ].join(' · '),
                ),
              ),
            ),
          Row(children: [AlertStatusChip(status)]),
          const SizedBox(height: 8),
          for (final (label, value) in facts)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 140, child: Text(label, style: theme.textTheme.bodySmall)),
                  Expanded(child: SelectableText(value)),
                ],
              ),
            ),
          if (a.validPhotos.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final p in a.validPhotos)
                  InkWell(
                    onTap: () => _showPhoto(p),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: SizedBox(width: 110, height: 110, child: AlertPhotoView(p)),
                    ),
                  ),
              ],
            ),
          ],
          if (point != null) ...[
            const SizedBox(height: 12),
            SizedBox(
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
          ],
          if (!reversed && a.syncState != RowSyncState.rejected) ...[
            const SizedBox(height: 16),
            Wrap(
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
          ],
          if (valid.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(l10n.alertHistory, style: theme.textTheme.titleMedium),
            for (final e in valid.reversed)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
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
                    AppTime.formatDateTime(e.ts, locale),
                    if (e.syncState == RowSyncState.pending) l10n.stockPending,
                  ].join(' · '),
                ),
              ),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
