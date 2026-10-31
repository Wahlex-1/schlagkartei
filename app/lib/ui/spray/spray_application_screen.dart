import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/auth_controller.dart';
import '../../core/time.dart';
import '../../core/units.dart';
import '../../data/database.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../../products/product.dart';
import '../../spray/spray_application.dart';
import '../../stock/stock.dart';
import '../messages.dart';
import '../plots/plots_screen.dart';
import '../products/product_texts.dart';
import '../products/products_screen.dart';
import '../stock/stock_texts.dart';
import 'application_texts.dart';

/// One application with all record fields of docs/SPEC.md §8; reversal by
/// `admin` or the applicator (rule 2).
class SprayApplicationScreen extends ConsumerWidget {
  const SprayApplicationScreen({required this.applicationId, super.key});

  final String applicationId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);
    final services = ref.watch(servicesProvider);
    final all = ref.watch(sprayApplicationsProvider);
    final a = all.value?.where((x) => x.id == applicationId).firstOrNull;
    final applicators = ref.watch(applicatorsProvider).value ?? const [];
    final plots = {for (final p in ref.watch(plotsProvider).value ?? const <PlotInfo>[]) p.id: p};
    final products = {
      for (final p in ref.watch(productsProvider).value ?? const <ProductInfo>[]) p.id: p,
    };

    if (a == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.applTitle)),
        body: Center(
          child: switch (all) {
            AsyncError(:final error) => Text(errorText(l10n, error)),
            AsyncData() => Text(l10n.applEmpty),
            _ => const CircularProgressIndicator(),
          },
        ),
      );
    }

    final me = services?.session.user.id;
    final isReversed = reversedApplications(all.value!).contains(a.id);
    final canReverse =
        !a.isReversal &&
        !isReversed &&
        a.syncState != RowSyncState.rejected &&
        ((services?.session.isAdmin ?? false) || a.applicatorUserId == me);
    final facts = <(String, String)>[
      (l10n.applApplicator, applicatorName(l10n, applicators, a.applicatorUserId)),
      (l10n.applStart, AppTime.formatDateTime(a.startedAt, locale)),
      if (a.endedAt != null) (l10n.applEnd, AppTime.formatDateTime(a.endedAt!, locale)),
      (l10n.applBbch, a.bbchStage),
      if (a.target != null) (l10n.applTarget, a.target!),
      if (a.waterLPerHa != null)
        (l10n.sprayWater, Units.decimal(a.waterLPerHa!, locale, digits: 0)),
      if (a.weatherNote != null) (l10n.applWeather, a.weatherNote!),
      if (a.notes != null) (l10n.sprayNotes, a.notes!),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.applTitleOne(AppTime.formatDate(a.startedAt, locale))),
        actions: [
          if (canReverse)
            IconButton(
              tooltip: l10n.applReverse,
              icon: const Icon(Icons.undo),
              onPressed: () => _reverse(context, ref, a),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (a.isReversal || isReversed || a.syncState != RowSyncState.synced)
            Card(
              color: a.syncState == RowSyncState.rejected ? theme.colorScheme.errorContainer : null,
              child: ListTile(
                title: Text(
                  [
                    if (a.isReversal) l10n.applReversal,
                    if (isReversed) l10n.applReversed,
                    if (a.syncState == RowSyncState.pending) l10n.stockPending,
                    if (a.syncState == RowSyncState.rejected)
                      l10n.applRejected(a.rejectReason ?? ''),
                  ].join(' · '),
                ),
              ),
            ),
          for (final (label, value) in facts)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 180, child: Text(label, style: theme.textTheme.bodySmall)),
                  Expanded(child: SelectableText(value)),
                ],
              ),
            ),
          if (a.planId != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                icon: const Icon(Icons.water_drop_outlined),
                label: Text(l10n.applOpenPlan),
                onPressed: () => context.push('/spray-plans/${a.planId}'),
              ),
            ),
          const SizedBox(height: 12),
          Text(
            '${l10n.sprayPlots} · ${Units.area(a.treatedAreaM2, locale)}',
            style: theme.textTheme.titleMedium,
          ),
          for (final p in a.plots)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(plots[p.plotId]?.name ?? l10n.sprayUnknown),
              subtitle: Text('${l10n.applCrop}: ${p.cropEppoCode}'),
              trailing: Text(Units.area(p.treatedAreaM2, locale)),
            ),
          const SizedBox(height: 12),
          Text(l10n.sprayProducts, style: theme.textTheme.titleMedium),
          for (final i in a.items)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(
                [
                  products[i.productId]?.name ?? i.productName ?? l10n.sprayUnknown,
                  ?(i.registrationNumber ?? products[i.productId]?.registrationNumber),
                ].join(' · '),
              ),
              subtitle: switch (products[i.productId]) {
                final p? => Text(
                  l10n.sprayProductTotal(
                    quantityText(i.dosePerHa, p.unit, l10n, locale),
                    quantityText(i.totalQuantity, p.unit, l10n, locale),
                  ),
                ),
                null => Text(
                  '${formatNumber(i.dosePerHa, locale)} · ${formatNumber(i.totalQuantity, locale)}',
                ),
              },
            ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Future<void> _reverse(BuildContext context, WidgetRef ref, SprayApplicationInfo a) async {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(l10n.applReverseConfirm(AppTime.formatDateTime(a.startedAt, locale))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.applReverse),
          ),
        ],
      ),
    );
    if (!(confirmed ?? false)) return;
    final services = ref.read(servicesProvider);
    if (services == null) return;
    try {
      final booked = await services.sprayApplications.consumptionOf(a.id);
      final reversed = reversedIds(booked);
      final open = [
        for (final m in booked)
          if (!m.isReversal && !reversed.contains(m.id) && m.syncState != RowSyncState.rejected) m,
      ];
      final record = ApplicationBookings(userId: services.session.user.id).reversal(a, open);
      await services.sprayApplications.record(record);
      if (context.mounted) showSnack(context, l10n.applReversedSnack);
    } on Object catch (e) {
      if (context.mounted) showSnack(context, applicationErrorText(l10n, e));
    }
  }
}
