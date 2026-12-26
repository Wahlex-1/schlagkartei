import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../assistant/prefill.dart';
import '../../auth/auth_controller.dart';
import '../../core/units.dart';
import '../../data/database.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../../products/product.dart';
import '../../spray/spray_application.dart';
import '../../sync/server_features.dart';
import '../home_screen.dart';
import '../messages.dart';
import '../plots/plots_screen.dart';
import '../products/products_screen.dart';
import '../widgets/app_page.dart';
import '../widgets/form_parts.dart';
import '../widgets/grouped_list.dart';
import 'application_texts.dart';
import 'export_dialog.dart';
import 'spray_application_screen.dart';
import 'spray_area_switcher.dart';

/// Plant protection applications, newest first (docs/SPEC.md §8, ADR-028).
class SprayApplicationsScreen extends ConsumerWidget {
  const SprayApplicationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final services = ref.watch(servicesProvider);
    final applications = ref.watch(sprayApplicationsProvider);

    return AppPage(
      title: l10n.sprayAreaTitle,
      bottom: const SprayAreaSwitcher(current: SprayPart.applications),
      actions: [
        if (services?.session.isAdmin ?? false)
          PageAction(
            label: l10n.exportTitle,
            shortLabel: l10n.exportShort,
            icon: Icons.download_outlined,
            onPressed: () => showExportDialog(context),
          ),
        if (services?.scheduler != null)
          IconButton(
            tooltip: l10n.syncNow,
            icon: const Icon(Icons.sync),
            onPressed: () => unawaited(services!.scheduler!.runNow()),
          ),
        // A finished task with its application and working hours (ADR-112).
        if ((services?.session.isAdmin ?? false) &&
            (ref.watch(serverFeaturesProvider).value?.contains(ServerFeature.doneTasks) ?? false))
          IconButton(
            tooltip: l10n.taskAddDone,
            icon: const Icon(Icons.add_task),
            onPressed: () => context.push(
              '/tasks/new',
              extra: const TaskPrefill(done: true, workTypeKey: 'plant_protection'),
            ),
          ),
        AddAction(tooltip: l10n.applAdd, onPressed: () => context.push('/spray-applications/new')),
      ],
      body: Column(
        children: [
          if (services?.sync != null) const SyncStatusBar(),
          Expanded(
            child: switch (applications) {
              AsyncError(:final error) => Center(child: Text(errorText(l10n, error))),
              AsyncData(:final value) when value.isEmpty => EmptyState(
                icon: Icons.water_drop_outlined,
                text: l10n.applIntro,
                actionLabel: l10n.applAdd,
                onAction: () => context.push('/spray-applications/new'),
              ),
              AsyncData(:final value) => _ApplicationList(applications: value),
              _ => const Center(child: CircularProgressIndicator()),
            },
          ),
        ],
      ),
    );
  }
}

class _ApplicationList extends ConsumerWidget {
  const _ApplicationList({required this.applications});

  final List<SprayApplicationInfo> applications;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final plots = {for (final p in ref.watch(plotsProvider).value ?? const <PlotInfo>[]) p.id: p};
    final products = {
      for (final p in ref.watch(productsProvider).value ?? const <ProductInfo>[]) p.id: p,
    };
    final services = ref.watch(servicesProvider);
    final reversed = reversedApplications(applications);
    return GroupedList(
      itemCount: applications.length,
      itemBuilder: (context, i) {
        final a = applications[i];
        final strike = reversed.contains(a.id)
            ? const TextStyle(decoration: TextDecoration.lineThrough)
            : null;
        final plotNames = [for (final p in a.plots) plots[p.plotId]?.name ?? l10n.sprayUnknown];
        return SwipeToReverse(
          key: ValueKey('reverse-${a.id}'),
          enabled: canReverseApplication(services, a, reversed),
          onReverse: () => reverseApplication(context, ref, a),
          child: ListTile(
            leading: Icon(switch (a.syncState) {
              RowSyncState.rejected => Icons.error_outline,
              RowSyncState.pending => Icons.cloud_upload_outlined,
              _ when a.isReversal => Icons.undo,
              _ => Icons.water_drop_outlined,
            }),
            // What, where, when; the state in words where it is not the usual one.
            title: Text(
              [
                for (final item in a.items)
                  products[item.productId]?.name ?? item.productName ?? l10n.sprayUnknown,
              ].join(' + '),
              style: strike,
            ),
            subtitle: Text(
              [
                plotNames.join(', '),
                [
                  momentText(l10n, a.startedAt, locale),
                  Units.area(a.treatedAreaM2, locale),
                  if (a.isReversal) l10n.applReversal,
                  if (reversed.contains(a.id)) l10n.applReversed,
                  if (a.syncState == RowSyncState.pending) l10n.stockPending,
                ].join(' · '),
                if (a.syncState == RowSyncState.rejected) l10n.applRejected(a.rejectReason ?? ''),
              ].join('\n'),
              style: strike,
            ),
            isThreeLine: true,
            onTap: () => context.push('/spray-applications/${a.id}'),
          ),
        );
      },
    );
  }
}
