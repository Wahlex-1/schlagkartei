import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../api/api_exception.dart';
import '../../api/plot_admin_api.dart';
import '../../assistant/prefill.dart';
import '../../auth/auth_controller.dart';
import '../../core/season.dart';
import '../../core/units.dart';
import '../../farm/modules.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../map/base_map.dart';
import '../../plots/crop_purpose.dart';
import '../../plots/plot.dart';
import '../../sync/server_features.dart';
import '../assistant/assistant_chat.dart';
import '../harvest/harvest_parts.dart';
import '../messages.dart';
import '../tasks/task_texts.dart';
import '../widgets/app_page.dart';
import '../widgets/inset_group.dart';
import '../widgets/not_found_view.dart';
import '../widgets/readable.dart';
import 'plot_admin_dialogs.dart';
import 'plot_description_section.dart';
import 'plot_groups_screen.dart';
import 'plot_layers.dart';
import 'plot_texts.dart';
import 'plots_screen.dart';
import 'purpose_texts.dart';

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

    return AppPage(
      title: plot?.name ?? l10n.plotsTitle,
      large: false,
      backTo: '/',
      actions: [
        if (plot != null)
          AssistantButton(page: {'page': 'plot', 'plot_id': plot.id, 'plot': plot.name}),
        if (plot != null && isAdmin) _AdminActions(plot: plot),
      ],
      body: switch (plots) {
        AsyncError(:final error) => Center(child: Text(errorText(l10n, error))),
        AsyncData() when plot == null => const NotFoundView(fallback: '/'),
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
    Future<void> run(String action) async {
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
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        PageAction(
          label: l10n.plotEdit,
          shortLabel: l10n.landEdit,
          icon: Icons.edit_outlined,
          onPressed: () => run('edit'),
        ),
        PopupMenuButton<String>(
          onSelected: run,
          itemBuilder: (context) => [
            PopupMenuItem(value: 'parcels', child: Text(l10n.plotEditParcels)),
            PopupMenuItem(value: 'outline', child: Text(l10n.plotEditOutline)),
            PopupMenuItem(value: 'period', child: Text(l10n.plotNewPeriod)),
          ],
        ),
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

class _PlotBody extends ConsumerStatefulWidget {
  const _PlotBody({required this.plot, required this.isAdmin});

  final PlotInfo plot;
  final bool isAdmin;

  @override
  ConsumerState<_PlotBody> createState() => _PlotBodyState();
}

class _PlotBodyState extends ConsumerState<_PlotBody> {
  final _controller = MapController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final plot = widget.plot;
    final map = Padding(
      padding: Readable.padding(context, const EdgeInsets.fromLTRB(16, 8, 16, 10)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          height: 320,
          child: BaseMap(
            controller: _controller,
            initialFit: fitPlots([plot], padding: 32),
            layers: parcelLayers(plot),
          ),
        ),
      ),
    );
    final running = ref.watch(liveWorkProvider).value != null;
    return ListView(
      children: [
        map,
        if (plot.needsReview) _ReviewBanner(isAdmin: widget.isAdmin, plotId: plot.id),
        Padding(
          padding: Readable.padding(context, const EdgeInsets.fromLTRB(16, 0, 16, 10)),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (ref.watch(servicesProvider)?.liveWork != null)
                FilledButton.icon(
                  icon: const Icon(Icons.play_arrow),
                  label: Text(running ? l10n.liveOpen : l10n.liveStart),
                  onPressed: () => context.push(running ? '/live' : '/live/start?plot=${plot.id}'),
                ),
              OutlinedButton.icon(
                icon: const Icon(Icons.edit_calendar),
                label: Text(l10n.workAdd),
                onPressed: () => context.push('/work/new', extra: WorkPrefill(plotIds: [plot.id])),
              ),
              if ((ref.watch(farmModulesProvider).value ?? FarmModules.defaults).alerts)
                OutlinedButton.icon(
                  icon: const Icon(Icons.report_outlined),
                  label: Text(l10n.alertNew),
                  onPressed: () => context.push('/alerts/new?plot=${plot.id}'),
                ),
            ],
          ),
        ),
        _Facts(plot: plot),
        if (ref.watch(farmModulesProvider).value?.plotDescription ?? false)
          PlotDescriptionSection(plot: plot, isAdmin: widget.isAdmin),
        if (ref.watch(mayRecordHarvestProvider)) PlotHarvestSection(plot: plot),
        _Parcels(plot: plot),
        if (plot.kind == PlotKind.arable) _Crops(plot: plot, isAdmin: widget.isAdmin),
        SizedBox(height: 24 + MediaQuery.paddingOf(context).bottom),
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
    return InsetGroup(
      children: [
        ListTile(
          leading: const Icon(Icons.edit_location_alt_outlined, color: Colors.orange),
          title: Text(l10n.plotNeedsReviewHint),
        ),
        if (isAdmin)
          InsetRow(
            title: l10n.plotEditOutline,
            onTap: () => context.push('/plots/$plotId/outline'),
          ),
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
      for (final g in ref.watch(allPlotGroupsProvider))
        if (g.plotIds.contains(plot.id)) groupName(l10n, g),
    ];
    String? number(double? v) => v == null ? null : Units.decimal(v, locale);
    final season = seasonOf(DateTime.now());
    final described = ref.watch(farmModulesProvider).value?.plotDescription ?? false;
    final facts = <(String, String?)>[
      if (plot.unitName != plot.name) (l10n.plotUnitName, plot.unitName),
      (l10n.plotFieldName, plot.fieldName),
      (l10n.plotKind, plotKindText(l10n, plot.kind)),
      if (plot.kind == PlotKind.vineyard) ...[
        (l10n.plotVariety, plot.varietyName),
        if (described) ...[
          (l10n.plotRootstock, plot.rootstock),
          (l10n.plotPlantingYear, plot.plantingYear?.toString()),
          (l10n.plotRowCount, plot.rowCount?.toString()),
          (l10n.plotRowSpacing, number(plot.rowSpacingM)),
          (l10n.plotVineSpacing, number(plot.vineSpacingM)),
          (l10n.plotRowAzimuth, number(plot.rowAzimuthDeg)),
        ],
      ] else
        (
          l10n.plotCropIn(season),
          switch (plot.cropIn(season)) {
            final c? => cropInfoTitle(l10n, c),
            null => l10n.plotCropNone,
          },
        ),
      (l10n.plotAreaCalc, Units.area(plot.areaM2Calc, locale)),
      if (plot.areaM2Official != null)
        (l10n.plotAreaOfficial, Units.area(plot.areaM2Official!, locale)),
      (l10n.plotValidFrom, DateFormat.yMd(locale).format(plot.validFrom)),
      if (plot.status == PlotStatus.cleared) (l10n.plotStatus, l10n.plotStatusCleared),
      if (groups.isNotEmpty) (l10n.plotGroups, groups.join(', ')),
      (l10n.plotNotes, plot.notes),
    ];
    return FactGroup([
      for (final (label, value) in facts)
        if (value != null && value.isNotEmpty) (label, value),
    ]);
  }
}

class _Parcels extends StatelessWidget {
  const _Parcels({required this.plot});

  final PlotInfo plot;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    if (plot.parcels.isEmpty) {
      return InsetGroup(
        header: l10n.plotParcels,
        children: [ListTile(title: Text(l10n.plotNoParcels))],
      );
    }
    String yesNo(bool? v) => v == null ? '–' : (v ? l10n.yes : l10n.no);
    // A table needs a wide page; on a phone each parcel is a row of its own.
    if (!Readable.isWide(context)) {
      return InsetGroup(
        header: l10n.plotParcels,
        dividerIndent: 16,
        children: [
          for (final p in plot.parcels)
            ListTile(
              title: Text('${p.district} ${p.parcelNumber}'),
              subtitle: Text(
                [
                  p.isPartial && p.parcelAreaM2 != null
                      ? '${l10n.parcelPartial}: ${l10n.parcelShareOf(Units.squareMetres(p.shareM2, locale), Units.squareMetres(p.parcelAreaM2!, locale))}'
                      : Units.squareMetres(p.shareM2, locale),
                  [
                    if (p.siteName case final site? when site.isNotEmpty)
                      '${l10n.parcelSite}: $site',
                    if (p.owned case final owned?) owned ? l10n.parcelOwned : l10n.parcelLeased,
                    if (p.cooperativeDelivery ?? false) l10n.parcelCooperative,
                  ].join(' · '),
                ].where((t) => t.isNotEmpty).join('\n'),
              ),
            ),
        ],
      );
    }
    return InsetGroup(
      header: l10n.plotParcels,
      children: [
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
    // Loaded before a dialog reads it.
    ref.watch(serverFeaturesProvider);
    return InsetGroup(
      header: l10n.plotCrops,
      children: [
        for (final crop in plot.crops)
          ListTile(
            leading: Text('${crop.season}'),
            title: Text(cropInfoTitle(l10n, crop)),
            subtitle: Text(
              [
                crop.cropEppoCode,
                if (_asksPurpose(ref, crop) && crop.grownFor == null) l10n.purposeMissing,
              ].join(' · '),
            ),
            onTap: _asksPurpose(ref, crop) ? () => _setPurpose(context, ref, crop) : null,
            trailing: isAdmin
                ? IconButton(
                    icon: const Icon(Icons.delete_outline),
                    tooltip: l10n.parcelRemove,
                    onPressed: () =>
                        _run(context, ref, (api) => api.removeCrop(crop.id, crop.version)),
                  )
                : null,
          ),
        if (isAdmin)
          ListTile(
            leading: const Icon(Icons.add),
            title: Text(
              l10n.plotAddCrop,
              style: TextStyle(color: Theme.of(context).colorScheme.primary),
            ),
            onTap: () => _addCrop(context, ref),
          ),
      ],
    );
  }

  bool _asksPurpose(WidgetRef ref, PlotCropInfo crop) =>
      isAdmin && takesPurpose(ref) && purposesOf(crop.cropEppoCode, crop.cropName).isNotEmpty;

  Future<void> _setPurpose(BuildContext context, WidgetRef ref, PlotCropInfo crop) async {
    final picked = await pickPurpose(context, (
      code: crop.cropEppoCode,
      name: crop.cropName,
      purpose: crop.purpose,
    ));
    if (picked == null || picked.purpose == crop.purpose || !context.mounted) return;
    await _run(context, ref, (api) => api.setCropPurpose(crop.id, crop.version, picked.purpose));
  }

  Future<void> _addCrop(BuildContext context, WidgetRef ref) async {
    final services = ref.read(servicesProvider);
    if (services == null) return;
    final added = await showAddCropDialog(
      context,
      services.plotAdmin,
      plot,
      withPurpose:
          ref.read(serverFeaturesProvider).value?.contains(ServerFeature.cropPurpose) ?? false,
    );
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
    // A new crop adds uses to the products (ADR-109).
    await services?.products.refresh();
    await services?.scheduler?.runNow();
  }
}
