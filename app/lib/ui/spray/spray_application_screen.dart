import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/app_services.dart';
import '../../auth/auth_controller.dart';
import '../../core/time.dart';
import '../../core/units.dart';
import '../../data/database.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../products/product.dart';
import '../../spray/spray_application.dart';
import '../../stock/stock.dart';
import '../../work/work_master.dart';
import '../day_text.dart';
import '../messages.dart';
import '../plots/plots_screen.dart';
import '../plots/purpose_texts.dart';
import '../products/product_texts.dart';
import '../products/products_screen.dart';
import '../stock/stock_section.dart';
import '../stock/stock_texts.dart';
import '../tasks/task_texts.dart';
import '../widgets/app_page.dart';
import '../widgets/inset_group.dart';
import '../widgets/sheet.dart';
import '../work/work_session_texts.dart';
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
    final services = ref.watch(servicesProvider);
    final all = ref.watch(sprayApplicationsProvider);
    final a = all.value?.where((x) => x.id == applicationId).firstOrNull;
    final applicators = ref.watch(applicatorsProvider).value ?? const [];
    final plots = ref.watch(knownPlotsProvider);
    final products = {
      for (final p in ref.watch(productsProvider).value ?? const <ProductInfo>[]) p.id: p,
    };

    if (a == null) {
      return Scaffold(
        appBar: PageBar(title: Text(l10n.applTitle)),
        body: Center(
          child: switch (all) {
            AsyncError(:final error) => Text(errorText(l10n, error)),
            AsyncData() => Text(l10n.applEmpty),
            _ => const CircularProgressIndicator(),
          },
        ),
      );
    }

    final reversed = reversedApplications(all.value!);
    final isReversed = reversed.contains(a.id);
    // Old applications name only the plan their task was made from (ADR-124).
    final taskId =
        a.taskId ??
        (a.planId == null
            ? null
            : ref
                  .watch(tasksProvider)
                  .value
                  ?.where((t) => t.sprayPlanId == a.planId)
                  .firstOrNull
                  ?.id);
    final canReverse = canReverseApplication(services, a, reversed);
    final machines = {
      for (final m in ref.watch(machinesProvider).value ?? const <MachineInfo>[]) m.id: m.name,
    };
    final facts = <(String, String)>[
      (l10n.applStart, longDayTime(l10n, a.startedAt, locale)),
      if (a.endedAt != null) (l10n.applEnd, longDayTime(l10n, a.endedAt!, locale)),
      (l10n.applApplicator, applicatorName(l10n, applicators, a.applicatorUserId)),
      if (a.machineId case final id?) (l10n.machineOne, machines[id] ?? l10n.sprayUnknown),
      if (a.implementId case final id?)
        (l10n.machineKindImplement, machines[id] ?? l10n.sprayUnknown),
      (l10n.applBbch, a.bbchStage),
      if (a.target != null) (l10n.applTarget, a.target!),
      if (a.plantHeightCm != null)
        (l10n.applPlantHeightShort, '${Units.decimal(a.plantHeightCm!, locale, digits: 0)} cm'),
      if (a.waterLPerHa != null)
        (l10n.sprayWater, Units.decimal(a.waterLPerHa!, locale, digits: 0)),
      if (a.weatherNote != null) (l10n.applWeather, a.weatherNote!),
      if (a.notes != null) (l10n.sprayNotes, a.notes!),
    ];

    return AppPage(
      title: l10n.applTitleOne(AppTime.formatDate(a.startedAt, locale)),
      large: false,
      actions: [
        if (canReverse)
          PageAction(
            label: l10n.applReverse,
            icon: Icons.undo,
            onPressed: () => reverseApplication(context, ref, a),
          ),
      ],
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          if (a.isReversal || isReversed || a.syncState != RowSyncState.synced)
            StatusBanner(
              error: a.syncState == RowSyncState.rejected,
              text: [
                if (a.isReversal) l10n.applReversal,
                if (isReversed) l10n.applReversed,
                if (a.syncState == RowSyncState.pending) l10n.stockPending,
                if (a.syncState == RowSyncState.rejected) l10n.applRejected(a.rejectReason ?? ''),
              ].join(' · '),
            ),
          InsetGroup(
            header: l10n.sprayProducts,
            dividerIndent: 16,
            children: [
              for (final i in a.items)
                ListTile(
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
            ],
          ),
          InsetGroup(
            header: '${l10n.sprayPlots} · ${Units.area(a.treatedAreaM2, locale)}',
            dividerIndent: 16,
            children: [
              for (final p in a.plots)
                ListTile(
                  title: Text(plots[p.plotId]?.name ?? l10n.sprayUnknown),
                  subtitle: Text('${l10n.applCrop}: ${recordedCropText(l10n, p)}'),
                  trailing: Text(Units.area(p.treatedAreaM2, locale)),
                ),
            ],
          ),
          FactGroup(facts),
          if (taskId != null)
            InsetGroup(
              children: [
                InsetRow(
                  icon: Icons.task_alt,
                  title: l10n.applOpenTask,
                  onTap: () => context.push('/tasks/$taskId'),
                ),
              ],
            ),
          SizedBox(height: 16 + MediaQuery.paddingOf(context).bottom),
        ],
      ),
    );
  }
}

/// Reversal by `admin` or the applicator, not of a reversal or a rejected entry.
bool canReverseApplication(AppServices? services, SprayApplicationInfo a, Set<String> reversed) =>
    !a.isReversal &&
    !reversed.contains(a.id) &&
    a.syncState != RowSyncState.rejected &&
    ((services?.session.isAdmin ?? false) || a.applicatorUserId == services?.session.user.id);

/// Asks, then books the reversal with the stock it gives back (rule 2).
Future<void> reverseApplication(BuildContext context, WidgetRef ref, SprayApplicationInfo a) async {
  final l10n = AppLocalizations.of(context);
  final locale = Localizations.localeOf(context).toLanguageTag();
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AppAlert(
      destructive: true,
      content: Text(l10n.applReverseConfirm(AppTime.formatDateTime(a.startedAt, locale))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l10n.applReverse)),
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
    // The server opens the plots of its task again; the web has to ask for it.
    if (a.taskId != null) await services.tasks.refresh();
    if (!context.mounted) return;
    refreshStock(ref);
    showSnack(context, l10n.applReversedSnack);
  } on Object catch (e) {
    if (context.mounted) showSnack(context, applicationErrorText(l10n, e));
  }
}
