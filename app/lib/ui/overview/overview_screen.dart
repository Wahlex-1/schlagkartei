import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/auth_controller.dart';
import '../../auth/session.dart';
import '../../core/time.dart';
import '../../farm/modules.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../machines/machine_upkeep.dart';
import '../../overview/overview.dart';
import '../../plots/plot.dart';
import '../../products/product.dart';
import '../../reports/report.dart';
import '../../spray/spray_plan.dart';
import '../../tasks/task.dart';
import '../alerts/alert_texts.dart';
import '../assistant/assistant_chat.dart';
import '../machines/machine_texts.dart';
import '../plots/plots_screen.dart';
import '../products/product_texts.dart';
import '../products/products_screen.dart';
import '../reports/reports_screen.dart';
import '../shell/farm_switcher.dart';
import '../spray/spray_texts.dart';
import '../stock/stock_section.dart';
import '../stock/stock_texts.dart';
import '../tasks/task_texts.dart';
import '../widgets/app_page.dart';
import '../widgets/inset_group.dart';
import '../work/work_session_texts.dart';
import 'backup_notice.dart';
import 'plot_season_notice.dart';
import 'setup_checklist.dart';
import 'update_notice.dart';

/// How many entries a block lists before "All …".
const _shown = 3;

/// What needs doing and how the season runs, at a glance (ADR-067). Built from
/// the local data, so it works offline; only the season figures need the server.
class OverviewScreen extends ConsumerWidget {
  const OverviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final role = ref.watch(servicesProvider)?.session.user.role ?? Role.seasonal;
    final modules = ref.watch(farmModulesProvider).value ?? FarmModules.defaults;
    return AppPage(
      // With several farms on the device the open one is named (ADR-103).
      title: ref.watch(openFarmLabelProvider) ?? l10n.navOverview,
      actions: const [
        AssistantButton(page: {'page': 'overview'}),
      ],
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          const SetupChecklistCard(),
          const BackupNotice(),
          const UpdateNotice(),
          if (role == Role.admin && modules.plotDescription) const PlotSeasonNotice(),
          if (modules.alerts) const _AlertsBlock(),
          const _TasksBlock(),
          if (role != Role.seasonal) ...[
            if (modules.spray) const _SprayBlock(),
            if (modules.stock) const _StockBlock(),
            if (modules.machines) const _MachinesBlock(),
          ],
          if (role == Role.admin) const _SeasonBlock(),
        ],
      ),
    );
  }
}

/// A line of counts such as "Überfällig: 2 · Heute: 1"; empty parts are left out.
String _counts(Map<String Function(int), int> parts) => [
  for (final e in parts.entries)
    if (e.value > 0) e.key(e.value),
].join(' · ');

class _AlertsBlock extends ConsumerWidget {
  const _AlertsBlock();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final language = Localizations.localeOf(context).languageCode;
    final all = ref.watch(alertsProvider).value ?? const [];
    final subtypes = ref.watch(alertSubtypesProvider).value ?? const [];
    final plots = {for (final p in ref.watch(plotsProvider).value ?? const <PlotInfo>[]) p.id: p};
    final s = alertSummary(all, AppTime.nowUtc());
    final counts = _counts({l10n.overviewNewAlerts: s.newCount, l10n.overviewSeenAlerts: s.seen});
    return InsetGroup(
      header: l10n.alertsTitle,
      footer: counts.isEmpty ? null : counts,
      children: [
        if (s.open.isEmpty)
          ListTile(
            leading: const Icon(Icons.check_circle_outline),
            title: Text(l10n.overviewNoAlerts),
          ),
        for (final a in s.open.take(_shown))
          ListTile(
            leading: Icon(categoryIcon(a.category), color: statusColor(a.status)),
            title: Text(alertTitle(a, subtypes, language, l10n)),
            subtitle: Text(
              [
                ?plots[a.plotId]?.name,
                AppTime.formatDateTime(a.ts, locale),
                if (a.severity != null) l10n.alertSeverityShort(a.severity!),
              ].join(' · '),
            ),
            onTap: () => context.push('/alerts/${a.id}'),
          ),
        if (s.open.length > _shown)
          InsetRow(
            title: l10n.overviewAllAlerts(s.open.length),
            onTap: () => context.go('/alerts'),
          ),
        InsetRow(
          icon: Icons.add,
          title: l10n.overviewReportAlert,
          onTap: () => context.push('/alerts/new'),
        ),
      ],
    );
  }
}

class _TasksBlock extends ConsumerWidget {
  const _TasksBlock();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final language = Localizations.localeOf(context).languageCode;
    final tasks = ref.watch(tasksProvider).value ?? const [];
    final progress = ref.watch(taskProgressProvider);
    final types = ref.watch(workTypesProvider).value ?? const [];
    final today = berlinToday();
    final pending = pendingTasks(tasks, progress, today);
    int count(TaskUrgency u) => pending.where((t) => taskUrgency(t, today) == u).length;
    final counts = _counts({
      l10n.overviewOverdue: count(TaskUrgency.overdue),
      l10n.overviewDueToday: count(TaskUrgency.today),
      l10n.overviewDueThisWeek: count(TaskUrgency.thisWeek),
    });
    final error = Theme.of(context).colorScheme.error;
    return InsetGroup(
      header: l10n.tasksTitle,
      footer: counts.isEmpty ? null : counts,
      children: [
        if (pending.isEmpty)
          ListTile(
            leading: const Icon(Icons.check_circle_outline),
            title: Text(l10n.overviewNoTasks),
          ),
        for (final t in pending.take(_shown))
          ListTile(
            leading: Icon(
              taskStatusIcon(progress[t.id]?.status ?? TaskStatus.open),
              color: taskUrgency(t, today) == TaskUrgency.overdue ? error : null,
            ),
            title: Text(
              [
                taskTitle(t, types, language, l10n),
                if (t.priority == TaskPriority.high) l10n.taskPriorityHigh,
              ].join(' · '),
            ),
            subtitle: Text(
              [
                if (t.dueDate case final due?) l10n.taskDue(formatDate(due, locale)),
                taskAreaText(l10n, progress[t.id], locale),
              ].join(' · '),
            ),
            onTap: () => context.push('/tasks/${t.id}'),
          ),
        if (pending.length > _shown)
          InsetRow(title: l10n.overviewAllTasks(pending.length), onTap: () => context.go('/tasks')),
      ],
    );
  }
}

class _SprayBlock extends ConsumerWidget {
  const _SprayBlock();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final plans = openSprayPlans(ref.watch(sprayPlansProvider).value ?? const []);
    final products = {
      for (final p in ref.watch(productsProvider).value ?? const <ProductInfo>[]) p.id: p,
    };
    return InsetGroup(
      header: l10n.sprayAreaTitle,
      children: [
        if (plans.isEmpty)
          ListTile(
            leading: const Icon(Icons.check_circle_outline),
            title: Text(l10n.overviewNoSprayPlans),
          ),
        for (final plan in plans.take(_shown))
          ListTile(
            leading: Icon(
              plan.status == SprayPlanStatus.draft ? Icons.edit_note : Icons.playlist_add_check,
            ),
            title: Text(
              [for (final item in plan.items) products[item.productId]?.name ?? l10n.sprayUnknown]
                  .join(' + '),
            ),
            subtitle: Text(
              [
                formatDate(plan.plannedDate, locale),
                l10n.sprayPlotsCount(plan.plotIds.length),
                sprayStatusText(l10n, plan.status),
              ].join(' · '),
            ),
            onTap: () => context.push('/spray-plans/${plan.id}'),
          ),
        if (plans.length > _shown)
          InsetRow(
            title: l10n.overviewAllSprayPlans(plans.length),
            onTap: () => context.go('/spray-plans'),
          ),
      ],
    );
  }
}

class _StockBlock extends ConsumerWidget {
  const _StockBlock();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final stock = ref.watch(stockProvider).value;
    if (stock == null) return const SizedBox.shrink();
    final plots = {for (final p in ref.watch(plotsProvider).value ?? const <PlotInfo>[]) p.id: p};
    final products = {
      for (final p in ref.watch(productsProvider).value ?? const <ProductInfo>[]) p.id: p,
    };
    final plans = openSprayPlans(ref.watch(sprayPlansProvider).value ?? const []);
    final shortages = [
      for (final s in stockShortages(stock, [
        for (final p in plans) tankOf(draftOf(p), plots).products,
      ]))
        if (products.containsKey(s.productId)) s,
    ];
    final error = Theme.of(context).colorScheme.error;
    return InsetGroup(
      header: l10n.stockTitle,
      children: [
        if (shortages.isEmpty)
          ListTile(
            leading: const Icon(Icons.check_circle_outline),
            title: Text(l10n.overviewStockOk),
          ),
        for (final s in shortages)
          ListTile(
            leading: Icon(Icons.inventory_2_outlined, color: error),
            title: Text(products[s.productId]!.name),
            subtitle: Text(() {
              final unit = products[s.productId]!.unit;
              final available = quantityText(s.available, unit, l10n, locale);
              return s.needed > 0
                  ? l10n.overviewStockShort(available, quantityText(s.needed, unit, l10n, locale))
                  : l10n.overviewStockNegative(available);
            }()),
            onTap: () => context.push('/products/${s.productId}'),
          ),
      ],
    );
  }
}

class _MachinesBlock extends ConsumerWidget {
  const _MachinesBlock();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final machines = ref.watch(machinesProvider).value;
    if (machines == null) return const SizedBox.shrink();
    final items = ref.watch(maintenanceItemsProvider).value ?? const [];
    final valid = ref.watch(validMachineEventsProvider);
    final meters = ref.watch(hourMetersProvider);
    final now = AppTime.nowUtc();
    var due = 0;
    var soon = 0;
    var defects = 0;
    for (final m in machines.where((m) => m.active)) {
      defects += openDefects(m.id, valid).length;
      final meter = meters[m.id];
      if (meter == null) continue;
      for (final item in items.where((i) => i.machineId == m.id && i.active)) {
        switch (maintenanceState(item, valid, meter, now).due) {
          case MaintenanceDue.due:
            due++;
          case MaintenanceDue.soon:
            soon++;
          case MaintenanceDue.ok || MaintenanceDue.notRecorded:
            break;
        }
      }
    }
    final counts = _counts({
      l10n.overviewOpenDefects: defects,
      l10n.overviewMaintenanceDue: due,
      l10n.overviewMaintenanceSoon: soon,
    });
    final ok = counts.isEmpty;
    return InsetGroup(
      header: l10n.machinesTitle,
      children: [
        ListTile(
          leading: Icon(
            ok ? Icons.check_circle_outline : Icons.build_circle_outlined,
            color: ok
                ? null
                : dueColor(due > 0 || defects > 0 ? MaintenanceDue.due : MaintenanceDue.soon),
          ),
          title: Text(ok ? l10n.overviewMachinesOk : counts),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.go('/machines'),
        ),
      ],
    );
  }
}

class _SeasonBlock extends ConsumerWidget {
  const _SeasonBlock();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final today = berlinToday();
    final season = seasonOf(today);
    final (from, _) = seasonBounds(season);
    final report = ref.watch(reportProvider((from: from, to: today, includeTransit: true)));
    final figures = switch (report.value) {
      final d? => seasonFigures(d),
      null => null,
    };
    return InsetGroup(
      header: l10n.overviewSeasonSoFar(season),
      footer: report.hasError
          ? l10n.overviewOnlineOnly
          : (figures?.incomplete ?? false)
          ? l10n.overviewIncomplete
          : null,
      dividerIndent: 16,
      children: [
        if (figures == null && !report.hasError)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          ),
        if (figures != null) ...[
          InsetRow(
            title: l10n.reportHours,
            value: formatMetric(ReportMetric.hours, figures.hours, locale),
            chevron: false,
          ),
          InsetRow(
            title: l10n.reportTotalCost,
            value: formatMetric(ReportMetric.totalCost, figures.totalCost, locale),
            chevron: false,
          ),
          InsetRow(
            title: l10n.reportCostPerHa,
            value: formatMetric(ReportMetric.costPerHa, figures.costPerHa, locale),
            chevron: false,
          ),
          InsetRow(
            title: l10n.reportTransitShare,
            value: formatMetric(ReportMetric.transitSharePct, figures.transitSharePct, locale),
            chevron: false,
          ),
          InsetRow(
            title: l10n.reportAreaHa,
            value: formatMetric(ReportMetric.areaHa, figures.areaHa, locale),
            chevron: false,
          ),
        ],
        InsetRow(title: l10n.overviewToReports, onTap: () => context.go('/reports')),
      ],
    );
  }
}
