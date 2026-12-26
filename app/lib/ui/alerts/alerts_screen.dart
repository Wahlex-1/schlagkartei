import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../alerts/alert.dart';
import '../../auth/auth_controller.dart';
import '../../data/database.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../map/base_map.dart';
import '../../plots/geometry.dart';
import '../../plots/plot.dart';
import '../day_text.dart';
import '../plots/plot_layers.dart';
import '../plots/plots_screen.dart';
import '../widgets/app_page.dart';
import '../widgets/grouped_list.dart';
import 'alert_texts.dart';

/// Where an alert sits on the map: tapped there, or in the middle of its plot.
LatLng? alertPoint(AlertInfo a, Map<String, PlotInfo> plots) => a.lat != null && a.lon != null
    ? LatLng(a.lat!, a.lon!)
    : labelPoint(plots[a.plotId]?.polygons ?? const []);

/// Whether photos also go out over mobile data on this device.
final _photosOnMobileDataProvider = FutureProvider.autoDispose<bool>((ref) async {
  final db = ref.watch(servicesProvider)?.db;
  return db != null && await db.keyValue(AppDatabase.photosOnMobileDataKey) == 'true';
});

/// Alerts from the field as list or map, open ones by default (ADR-038).
class AlertsScreen extends ConsumerStatefulWidget {
  const AlertsScreen({super.key});

  @override
  ConsumerState<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends ConsumerState<AlertsScreen> {
  var _showResolved = false;
  var _map = false;
  final _controller = MapController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final language = Localizations.localeOf(context).languageCode;
    final services = ref.watch(servicesProvider);
    ref.watch(_photosOnMobileDataProvider);
    final all = ref.watch(alertsProvider);
    final subtypes = ref.watch(alertSubtypesProvider).value ?? const <AlertSubtypeInfo>[];
    final plotList = ref.watch(plotsProvider).value ?? const <PlotInfo>[];
    final plots = {for (final p in plotList) p.id: p};
    final alerts = [
      for (final a in currentAlerts(all.value ?? const []))
        if (_showResolved || a.status != AlertStatus.resolved) a,
    ];

    final Widget body;
    if (all.value == null) {
      body = Center(
        child: all.hasError
            ? Text(alertErrorText(l10n, all.error!))
            : const CircularProgressIndicator(),
      );
    } else if (_map) {
      body = BaseMap(
        controller: _controller,
        initialFit: fitPlots(plotList),
        layers: [
          ...plotLayers(plotList),
          MarkerLayer(
            markers: [
              for (final a in alerts)
                if (alertPoint(a, plots) case final point?)
                  Marker(
                    point: point,
                    width: 36,
                    height: 36,
                    child: GestureDetector(
                      onTap: () => context.push('/alerts/${a.id}'),
                      child: Tooltip(
                        message: alertTitle(a, subtypes, language, l10n),
                        child: _Pin(a),
                      ),
                    ),
                  ),
            ],
          ),
        ],
      );
    } else if (alerts.isEmpty) {
      body = EmptyState(
        icon: Icons.report_outlined,
        text: l10n.alertsEmpty,
        actionLabel: l10n.alertNew,
        onAction: () => context.push('/alerts/new'),
      );
    } else {
      body = GroupedList(
        itemCount: alerts.length,
        itemBuilder: (context, i) {
          final a = alerts[i];
          return ListTile(
            leading: Icon(categoryIcon(a.category), color: statusColor(a.status)),
            title: Text(alertTitle(a, subtypes, language, l10n)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (plots[a.plotId]?.name case final name?) Text(name),
                Text(
                  [
                    dayTimeWords(l10n, a.ts, locale),
                    if (a.severity != null) l10n.alertSeverityShort(a.severity!),
                    if (a.syncState == RowSyncState.pending) l10n.stockPending,
                  ].join(' · '),
                ),
              ],
            ),
            trailing: AlertStatusChip(a.status),
            onTap: () => context.push('/alerts/${a.id}'),
          );
        },
      );
    }

    return AppPage(
      title: l10n.alertsTitle,
      large: !_map,
      fullWidth: _map,
      actions: [
        PageAction(
          label: _map ? l10n.alertsAsList : l10n.alertsOnMap,
          icon: _map ? Icons.list : Icons.map_outlined,
          onPressed: () => setState(() => _map = !_map),
        ),
        if (services?.db case final db?)
          PopupMenuButton<String>(
            onSelected: (v) async {
              if (v == 'sync') return unawaited(services!.scheduler?.runNow());
              final on = !(ref.read(_photosOnMobileDataProvider).value ?? false);
              await db.setKeyValue(AppDatabase.photosOnMobileDataKey, on ? 'true' : null);
              ref.invalidate(_photosOnMobileDataProvider);
              if (on) unawaited(services!.scheduler?.runNow());
            },
            itemBuilder: (_) => [
              if (services?.scheduler != null)
                PopupMenuItem(value: 'sync', child: Text(l10n.syncNow)),
              CheckedPopupMenuItem(
                value: 'photos',
                checked: ref.read(_photosOnMobileDataProvider).value ?? false,
                child: Text(l10n.alertPhotosOnMobileData),
              ),
            ],
          ),
        AddAction(tooltip: l10n.alertNew, onPressed: () => context.push('/alerts/new')),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              FilterChip(
                label: Text(l10n.alertsShowResolved),
                selected: _showResolved,
                onSelected: (v) => setState(() => _showResolved = v),
              ),
            ],
          ),
        ),
      ),
      body: body,
    );
  }
}

class _Pin extends StatelessWidget {
  const _Pin(this.alert);

  final AlertInfo alert;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: statusColor(alert.status),
      shape: BoxShape.circle,
      border: Border.all(color: Colors.white, width: 2),
    ),
    child: Icon(categoryIcon(alert.category), size: 20, color: Colors.white),
  );
}
