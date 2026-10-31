import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../api/api_exception.dart';
import '../../api/plot_admin_api.dart';
import '../../auth/auth_controller.dart';
import '../../core/units.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../map/base_map.dart';
import '../../plots/plot.dart';
import '../../plots/plot_group.dart';
import '../messages.dart';
import 'plot_admin_dialogs.dart';
import 'plot_groups_screen.dart';
import 'plot_layers.dart';
import 'plot_texts.dart';
import 'plots_screen.dart';

/// One plot with its data and the parcels it consists of (Flurstücksebene).
class PlotDetailScreen extends ConsumerWidget {
  const PlotDetailScreen({required this.plotId, super.key});

  final String plotId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final plots = ref.watch(plotsProvider);
    final isAdmin = ref.watch(servicesProvider)?.session.isAdmin ?? false;
    final plot = plots.value?.where((p) => p.id == plotId).firstOrNull;

    return Scaffold(
      appBar: AppBar(
        title: Text(plot?.name ?? l10n.plotsTitle),
        actions: [if (plot != null && isAdmin) _AdminActions(plot: plot)],
      ),
      body: switch (plots) {
        AsyncError(:final error) => Center(child: Text(errorText(l10n, error))),
        _ when plot == null => const Center(child: CircularProgressIndicator()),
        _ => _PlotBody(plot: plot, isAdmin: isAdmin),
      },
    );
  }
}

class _AdminActions extends ConsumerWidget {
  const _AdminActions({required this.plot});

  final PlotInfo plot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return PopupMenuButton<String>(
      onSelected: (action) async {
        final services = ref.read(servicesProvider);
        if (services == null) return;
        try {
          final changed = await _perform(context, action, services.plotAdmin);
          if (changed ?? false) {
            await services.plots.refresh();
            await services.scheduler?.runNow();
            if (context.mounted) showSnack(context, l10n.saved);
          }
        } on ApiException catch (e) {
          if (context.mounted) {
            showSnack(
              context,
              e.code == 'version_conflict' ? l10n.versionConflict : errorText(l10n, e),
            );
          }
        } on Object catch (e) {
          if (context.mounted) showSnack(context, errorText(l10n, e));
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(value: 'edit', child: Text(l10n.plotEdit)),
        PopupMenuItem(value: 'parcels', child: Text(l10n.plotEditParcels)),
        PopupMenuItem(value: 'outline', child: Text(l10n.plotEditOutline)),
        PopupMenuItem(value: 'period', child: Text(l10n.plotNewPeriod)),
      ],
    );
  }

  Future<bool?> _perform(BuildContext context, String action, PlotAdminApi api) => switch (action) {
    'edit' => showPlotFieldsDialog(context, api, plot),
    'parcels' => context.push<bool>('/plots/${plot.id}/parcels'),
    'outline' => context.push<bool>('/plots/${plot.id}/outline'),
    'period' => showNewPeriodDialog(context, api, plot),
    _ => Future.value(false),
  };
}

class _PlotBody extends StatefulWidget {
  const _PlotBody({required this.plot, required this.isAdmin});

  final PlotInfo plot;
  final bool isAdmin;

  @override
  State<_PlotBody> createState() => _PlotBodyState();
}

class _PlotBodyState extends State<_PlotBody> {
  final _controller = MapController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final plot = widget.plot;
    final map = SizedBox(
      height: 320,
      child: BaseMap(
        controller: _controller,
        initialFit: fitPlots([plot], padding: 32),
        layers: parcelLayers(plot),
      ),
    );
    return ListView(
      children: [
        map,
        if (plot.needsReview) _ReviewBanner(isAdmin: widget.isAdmin, plotId: plot.id),
        _Facts(plot: plot),
        _Parcels(plot: plot),
        if (plot.kind == PlotKind.arable) _Crops(plot: plot, isAdmin: widget.isAdmin),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _ReviewBanner extends StatelessWidget {
  const _ReviewBanner({required this.isAdmin, required this.plotId});

  final bool isAdmin;
  final String plotId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return MaterialBanner(
      leading: const Icon(Icons.edit_location_alt_outlined, color: Colors.orange),
      content: Text(l10n.plotNeedsReviewHint),
      actions: [
        if (isAdmin)
          TextButton(
            onPressed: () => context.push('/plots/$plotId/outline'),
            child: Text(l10n.plotEditOutline),
          )
        else
          const SizedBox.shrink(),
      ],
    );
  }
}

class _Facts extends ConsumerWidget {
  const _Facts({required this.plot});

  final PlotInfo plot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final groups = [
      for (final g in ref.watch(plotGroupsProvider).value ?? const <PlotGroupInfo>[])
        if (g.plotIds.contains(plot.id)) g.name,
    ];
    String? number(double? v) => v == null ? null : Units.decimal(v, locale);
    final season = DateTime.now().year;
    final facts = <(String, String?)>[
      (l10n.plotKind, plotKindText(l10n, plot.kind)),
      if (plot.kind == PlotKind.vineyard) ...[
        (l10n.plotVariety, plot.varietyName),
        (l10n.plotRootstock, plot.rootstock),
        (l10n.plotPlantingYear, plot.plantingYear?.toString()),
        (l10n.plotRowCount, plot.rowCount?.toString()),
        (l10n.plotRowSpacing, number(plot.rowSpacingM)),
        (l10n.plotVineSpacing, number(plot.vineSpacingM)),
        (l10n.plotRowAzimuth, number(plot.rowAzimuthDeg)),
        (l10n.plotTrainingSystem, plot.trainingSystem),
      ] else
        (l10n.plotCropIn(season), plot.cropIn(season)?.cropName ?? l10n.plotCropNone),
      (l10n.plotAreaCalc, Units.area(plot.areaM2Calc, locale)),
      if (plot.areaM2Official != null)
        (l10n.plotAreaOfficial, Units.area(plot.areaM2Official!, locale)),
      (l10n.plotValidFrom, DateFormat.yMd(locale).format(plot.validFrom)),
      if (plot.status == PlotStatus.cleared) (l10n.plotStatus, l10n.plotStatusCleared),
      if (groups.isNotEmpty) (l10n.plotGroups, groups.join(', ')),
      (l10n.plotNotes, plot.notes),
    ];
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Wrap(
        spacing: 32,
        runSpacing: 12,
        children: [
          for (final (label, value) in facts)
            if (value != null && value.isNotEmpty)
              SizedBox(
                width: 200,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: Theme.of(context).textTheme.labelMedium),
                    Text(value, style: Theme.of(context).textTheme.bodyLarge),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

class _Parcels extends StatelessWidget {
  const _Parcels({required this.plot});

  final PlotInfo plot;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final text = Theme.of(context).textTheme;
    if (plot.parcels.isEmpty) {
      return ListTile(title: Text(l10n.plotParcels), subtitle: Text(l10n.plotNoParcels));
    }
    String yesNo(bool? v) => v == null ? '–' : (v ? l10n.yes : l10n.no);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Text(l10n.plotParcels, style: text.titleMedium),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: DataTable(
            columnSpacing: 20,
            columns: [
              DataColumn(label: Text(l10n.parcelDistrict)),
              DataColumn(label: Text(l10n.parcelNumber)),
              DataColumn(label: Text(l10n.parcelSite)),
              DataColumn(label: Text(l10n.parcelShare), numeric: true),
              DataColumn(label: Text(l10n.parcelArea), numeric: true),
              DataColumn(label: Text(l10n.parcelOwned)),
              DataColumn(label: Text(l10n.parcelCooperative)),
            ],
            rows: [
              for (final p in plot.parcels)
                DataRow(
                  cells: [
                    DataCell(Text(p.district)),
                    DataCell(
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(p.parcelNumber),
                          if (p.isPartial) ...[
                            const SizedBox(width: 6),
                            Chip(
                              label: Text(l10n.parcelPartial),
                              visualDensity: VisualDensity.compact,
                            ),
                          ],
                        ],
                      ),
                    ),
                    DataCell(Text(p.siteName ?? '')),
                    DataCell(Text(Units.squareMetres(p.shareM2, locale))),
                    DataCell(
                      Text(
                        p.parcelAreaM2 == null ? '' : Units.squareMetres(p.parcelAreaM2!, locale),
                      ),
                    ),
                    DataCell(Text(yesNo(p.owned))),
                    DataCell(Text(yesNo(p.cooperativeDelivery))),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Crops extends ConsumerWidget {
  const _Crops({required this.plot, required this.isAdmin});

  final PlotInfo plot;
  final bool isAdmin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListTile(
          title: Text(l10n.plotCrops, style: Theme.of(context).textTheme.titleMedium),
          trailing: isAdmin
              ? TextButton.icon(
                  icon: const Icon(Icons.add),
                  label: Text(l10n.plotAddCrop),
                  onPressed: () => _addCrop(context, ref),
                )
              : null,
        ),
        for (final crop in plot.crops)
          ListTile(
            dense: true,
            leading: Text('${crop.season}'),
            title: Text(crop.cropName),
            subtitle: Text(crop.cropEppoCode),
            trailing: isAdmin
                ? IconButton(
                    icon: const Icon(Icons.delete_outline),
                    tooltip: l10n.parcelRemove,
                    onPressed: () =>
                        _run(context, ref, (api) => api.removeCrop(crop.id, crop.version)),
                  )
                : null,
          ),
      ],
    );
  }

  Future<void> _addCrop(BuildContext context, WidgetRef ref) async {
    final services = ref.read(servicesProvider);
    if (services == null) return;
    final added = await showAddCropDialog(context, services.plotAdmin, plot);
    if ((added ?? false) && context.mounted) await _refresh(context, ref);
  }

  Future<void> _run(
    BuildContext context,
    WidgetRef ref,
    Future<void> Function(PlotAdminApi api) action,
  ) async {
    final services = ref.read(servicesProvider);
    if (services == null) return;
    try {
      await action(services.plotAdmin);
      if (context.mounted) await _refresh(context, ref);
    } on Object catch (e) {
      if (context.mounted) showSnack(context, errorText(AppLocalizations.of(context), e));
    }
  }

  Future<void> _refresh(BuildContext context, WidgetRef ref) async {
    final services = ref.read(servicesProvider);
    await services?.plots.refresh();
    await services?.scheduler?.runNow();
  }
}
