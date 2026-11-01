import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../alerts/alert.dart';
import '../../auth/auth_controller.dart';
import '../../core/time.dart';
import '../../data/database.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../map/base_map.dart';
import '../../plots/geometry.dart';
import '../../plots/plot.dart';
import '../app_menu.dart';
import '../main_navigation.dart';
import '../plots/plot_layers.dart';
import '../plots/plots_screen.dart';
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
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(l10n.alertsEmpty, textAlign: TextAlign.center),
        ),
      );
    } else {
      body = ListView(
        children: [
          for (final a in alerts)
            ListTile(
              leading: Icon(categoryIcon(a.category), color: statusColor(a.status)),
              title: Text(alertTitle(a, subtypes, language, l10n)),
              subtitle: Text(
                [
                  ?plots[a.plotId]?.name,
                  AppTime.formatDateTime(a.ts, locale),
                  if (a.severity != null) l10n.alertSeverityShort(a.severity!),
                  if (a.syncState == RowSyncState.pending) l10n.stockPending,
                ].join(' · '),
              ),
              trailing: AlertStatusChip(a.status),
              onTap: () => context.push('/alerts/${a.id}'),
            ),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.alertsTitle),
        actions: [
          IconButton(
            tooltip: _map ? l10n.alertsAsList : l10n.alertsOnMap,
            icon: Icon(_map ? Icons.list : Icons.map_outlined),
            onPressed: () => setState(() => _map = !_map),
          ),
          if (services?.scheduler != null)
            IconButton(
              tooltip: l10n.syncNow,
              icon: const Icon(Icons.sync),
              onPressed: () => unawaited(services!.scheduler!.runNow()),
            ),
          if (services?.db case final db?)
            PopupMenuButton<bool>(
              icon: const Icon(Icons.photo_camera_back_outlined),
              tooltip: l10n.alertPhotosOnMobileData,
              onSelected: (v) async {
                await db.setKeyValue(AppDatabase.photosOnMobileDataKey, v ? 'true' : null);
                ref.invalidate(_photosOnMobileDataProvider);
                if (v) unawaited(services!.scheduler?.runNow());
              },
              itemBuilder: (_) {
                final on = ref.read(_photosOnMobileDataProvider).value ?? false;
                return [
                  CheckedPopupMenuItem(
                    value: !on,
                    checked: on,
                    child: Text(l10n.alertPhotosOnMobileData),
                  ),
                ];
              },
            ),
          const AppMenu(),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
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
      ),
      body: body,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        icon: const Icon(Icons.add_alert),
        label: Text(l10n.alertNew),
        onPressed: () => context.push('/alerts/new'),
      ),
      bottomNavigationBar: const MainNavigation(current: MainTab.alerts),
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
