import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../alerts/alert.dart';
import '../../core/time.dart';
import '../../core/units.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../../tasks/task.dart';
import '../../work/work_master.dart';
import '../alerts/alert_texts.dart';
import '../plots/plots_screen.dart';
import '../products/product_texts.dart';
import '../stock/stock_texts.dart';
import '../tasks/task_texts.dart';
import '../widgets/inset_group.dart';
import '../work/work_session_texts.dart';
import 'overview_state.dart';

/// Lines shown before "Show all".
const _lines = 5;

/// What needs doing, the most urgent first, each with the reason in words (ADR-117).
class AttentionSection extends ConsumerStatefulWidget {
  const AttentionSection({super.key});

  @override
  ConsumerState<AttentionSection> createState() => _AttentionSectionState();
}

class _AttentionSectionState extends ConsumerState<AttentionSection> {
  var _all = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final state = ref.watch(overviewStateProvider);
    if (state.loading) return OverviewPlaceholder(lines: 3, header: l10n.overviewAttention);

    final rows = groupedAttention(state.attention);
    // One line more is shown right away instead of a button for it.
    final short = rows.length > _lines + 1;
    return InsetGroup(
      header: l10n.overviewAttention,
      dividerIndent: 64,
      children: [
        if (state.neverSynced)
          _Line(
            icon: Icons.cloud_download_outlined,
            color: scheme.onSurfaceVariant,
            title: l10n.overviewNeverSynced,
            details: l10n.overviewNeverSyncedHint,
          ),
        if (state.failed.isNotEmpty)
          _Line(
            icon: Icons.sync_problem,
            color: _soonColor(context),
            title: l10n.overviewNotLoaded(_sources(l10n, state.failed)),
            details: l10n.overviewNotLoadedHint,
            trailing: IconButton(
              tooltip: l10n.overviewRetry,
              icon: const Icon(Icons.refresh),
              onPressed: () => retryOverview(ref),
            ),
          ),
        if (state.attention.isEmpty && state.allKnown)
          _Line(
            icon: Icons.check_circle_outline,
            color: scheme.primary,
            title: l10n.overviewNothingDue,
            details: l10n.overviewChecked(
              _sources(
                l10n,
                state.checked.difference(const {
                  OverviewSource.plots,
                  OverviewSource.plans,
                  OverviewSource.records,
                }),
              ),
            ),
          ),
        for (final item in short && !_all ? rows.take(_lines) : rows) _row(context, item),
        if (short)
          ListTile(
            title: Text(
              _all ? l10n.overviewShowLess : l10n.overviewShowAll(state.attention.length),
              style: TextStyle(color: scheme.primary, fontWeight: FontWeight.w600),
            ),
            trailing: Icon(_all ? Icons.expand_less : Icons.expand_more),
            onTap: () => setState(() => _all = !_all),
          ),
      ],
    );
  }

  Widget _row(BuildContext context, AttentionItem item) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final language = Localizations.localeOf(context).languageCode;
    final scheme = Theme.of(context).colorScheme;
    final plots = {for (final p in ref.watch(plotsProvider).value ?? const <PlotInfo>[]) p.id: p};
    final types = ref.watch(workTypesProvider).value ?? const <WorkTypeInfo>[];
    String name(TaskInfo t) => taskTitle(t, types, language, l10n);

    final color = switch (item.kind) {
      AttentionKind.overdue ||
      AttentionKind.backup ||
      AttentionKind.severeAlert ||
      AttentionKind.machine => scheme.error,
      AttentionKind.dueToday ||
      AttentionKind.alert ||
      AttentionKind.recordMissing ||
      AttentionKind.stock => _soonColor(context),
      AttentionKind.dueSoon ||
      AttentionKind.machineSoon ||
      AttentionKind.alertsSeen => scheme.onSurfaceVariant,
    };
    final icon = switch (item.kind) {
      AttentionKind.overdue => Icons.event_busy,
      AttentionKind.dueToday => Icons.today,
      AttentionKind.dueSoon => Icons.event,
      AttentionKind.recordMissing => Icons.assignment_late_outlined,
      AttentionKind.severeAlert || AttentionKind.alert => Icons.report_outlined,
      AttentionKind.alertsSeen => Icons.visibility_outlined,
      AttentionKind.backup => Icons.cloud_off,
      AttentionKind.machine || AttentionKind.machineSoon => Icons.build_circle_outlined,
      AttentionKind.stock => Icons.inventory_2_outlined,
    };

    switch (item) {
      case TaskDue(:final task, :final days):
        return _Line(
          icon: icon,
          color: color,
          title: name(task),
          reason: [
            days < 0
                ? l10n.overviewOverdueSince(-days)
                : days == 0
                ? l10n.overviewDueNow
                : l10n.overviewDueIn(days),
            if (task.priority == TaskPriority.high) l10n.taskPriorityHigh,
          ].join(' · '),
          details: taskDetails(context, ref, task),
          onTap: () => context.push('/tasks/${task.id}'),
        );
      case RecordMissing(:final task, :final plotIds):
        final day = ref.watch(taskProgressProvider)[task.id]?.doneOn;
        return _Line(
          icon: icon,
          color: color,
          title: name(task),
          reason: l10n.recordMissing,
          details: [
            plotNames(plotIds, plots, l10n),
            if (day != null) l10n.taskDoneOn(formatDate(day, locale)),
          ].join(' · '),
          onTap: () => context.push('/tasks/${task.id}'),
        );
      case AlertOpen(:final alert, :final isNew):
        final subtypes = ref.watch(alertSubtypesProvider).value ?? const <AlertSubtypeInfo>[];
        return _Line(
          icon: categoryIcon(alert.category),
          color: color,
          title: alertTitle(alert, subtypes, language, l10n),
          reason: [
            isNew ? l10n.overviewAlertNew : l10n.overviewAlertOpen,
            if (alert.severity case final s?) l10n.alertSeverityShort(s),
          ].join(' · '),
          details: [
            ?plots[alert.plotId]?.name,
            AppTime.formatDateTime(alert.ts, locale),
          ].join(' · '),
          onTap: () => context.push('/alerts/${alert.id}'),
        );
      case AlertsSeen(:final count):
        return _Line(
          icon: icon,
          color: color,
          title: l10n.alertsTitle,
          reason: l10n.overviewSeenAlerts(count),
          onTap: () => context.go('/alerts'),
        );
      case BackupFailing(:final trouble):
        final last = trouble.lastSuccess;
        return _Line(
          icon: icon,
          color: color,
          title: l10n.backupFailingSince(AppTime.formatDate(trouble.since, locale)),
          reason: last == null
              ? l10n.backupNeverSucceeded
              : l10n.backupLastSuccess(AppTime.formatDate(last, locale)),
          onTap: () => context.go('/admin/farm/server'),
        );
      case MachineTrouble(:final machine, :final defects, :final due, :final soon):
        return _Line(
          icon: icon,
          color: color,
          title: machine.name,
          reason: [
            if (defects.isNotEmpty) l10n.overviewOpenDefects(defects.length),
            if (due.isNotEmpty) l10n.overviewMaintenanceDue(due.length),
            if (soon.isNotEmpty) l10n.overviewMaintenanceSoon(soon.length),
          ].join(' · '),
          details: [
            for (final d in defects) ?d.text,
            for (final m in [...due, ...soon]) m.title,
          ].join(', '),
          onTap: () => context.push('/machines/${machine.id}'),
        );
      case StockShort(:final product, :final shortage):
        final available = quantityText(shortage.available, product.unit, l10n, locale);
        return _Line(
          icon: icon,
          color: shortage.negative ? scheme.error : color,
          title: product.name,
          reason: shortage.negative ? l10n.overviewStockBelowZero : l10n.overviewStockTooLow,
          details: shortage.needed > 0
              ? l10n.overviewStockShort(
                  available,
                  quantityText(shortage.needed, product.unit, l10n, locale),
                )
              : l10n.overviewStockNegative(available),
          onTap: () => context.push('/products/${product.id}'),
        );
      case MoreItems(:final kind, :final count):
        return _Line(
          icon: icon,
          color: color,
          title: l10n.overviewMore(count),
          reason: switch (kind) {
            AttentionKind.overdue => l10n.overviewKindOverdue,
            AttentionKind.dueToday => l10n.overviewDueNow,
            AttentionKind.dueSoon => l10n.overviewKindDueSoon,
            AttentionKind.recordMissing => l10n.recordMissing,
            AttentionKind.severeAlert || AttentionKind.alert => l10n.overviewAlertOpen,
            AttentionKind.machine || AttentionKind.machineSoon => l10n.machinesTitle,
            AttentionKind.stock => l10n.overviewStockTooLow,
            // Never more than one line each.
            AttentionKind.backup || AttentionKind.alertsSeen => null,
          },
          onTap: () => context.go(switch (kind) {
            AttentionKind.severeAlert ||
            AttentionKind.alert ||
            AttentionKind.alertsSeen => '/alerts',
            AttentionKind.machine || AttentionKind.machineSoon => '/machines',
            AttentionKind.stock => '/products',
            _ => '/tasks',
          }),
        );
    }
  }
}

String _sources(AppLocalizations l10n, Set<OverviewSource> sources) => [
  for (final s in OverviewSource.values)
    if (sources.contains(s))
      switch (s) {
        OverviewSource.tasks => l10n.tasksTitle,
        OverviewSource.records => l10n.overviewRecords,
        OverviewSource.alerts => l10n.alertsTitle,
        OverviewSource.machines => l10n.machinesTitle,
        OverviewSource.stock => l10n.stockTitle,
        OverviewSource.plans => l10n.overviewOpenSprayPlans,
        OverviewSource.plots => l10n.navPlots,
      },
].join(', ');

/// Amber that stays readable as text on white and on dark grey.
Color _soonColor(BuildContext context) => Theme.of(context).brightness == Brightness.dark
    ? const Color(0xFFFFB74D)
    : const Color(0xFF8F4E00);

/// The first two plots, the others as "+3".
String plotNames(List<String> ids, Map<String, PlotInfo> plots, AppLocalizations l10n) => [
  ids.take(2).map((id) => plots[id]?.name ?? l10n.sprayUnknown).join(', '),
  if (ids.length > 2) '+${ids.length - 2}',
].join(' ');

/// Where and how much: "Kirchberg, Sonnenhang +2 · 1,20 ha", once begun with what is
/// done: "0,50 von 1,20 ha".
String taskDetails(BuildContext context, WidgetRef ref, TaskInfo task) {
  final l10n = AppLocalizations.of(context);
  final locale = Localizations.localeOf(context).toLanguageTag();
  final plots = {for (final p in ref.watch(plotsProvider).value ?? const <PlotInfo>[]) p.id: p};
  final progress = ref.watch(taskProgressProvider)[task.id];
  final total = progress?.totalAreaM2 ?? 0;
  return [
    if (task.plotIds.isNotEmpty) plotNames(task.plotIds, plots, l10n),
    if (total > 0)
      progress!.doneAreaM2 > 0
          ? taskAreaText(l10n, progress, locale)
          : Units.hectares(total, locale),
  ].join(' · ');
}

/// Title, then why it is here, then details.
class _Line extends StatelessWidget {
  const _Line({
    required this.icon,
    required this.color,
    required this.title,
    this.reason,
    this.details,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String? reason;
  final String? details;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final details = this.details;
    return ListTile(
      contentPadding: const EdgeInsetsDirectional.only(start: 16, end: 12),
      horizontalTitleGap: 12,
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(9),
        ),
        child: Icon(icon, size: 21, color: color),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: reason == null && (details == null || details.isEmpty)
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (reason case final reason?)
                  Text(
                    reason,
                    style: TextStyle(color: color, fontWeight: FontWeight.w600),
                  ),
                if (details != null && details.isNotEmpty)
                  Text(details, maxLines: 2, overflow: TextOverflow.ellipsis),
              ],
            ),
      trailing: trailing ?? (onTap == null ? null : const Icon(Icons.chevron_right)),
      onTap: onTap,
    );
  }
}

/// Holds the place of a block while its data load.
class OverviewPlaceholder extends StatelessWidget {
  const OverviewPlaceholder({required this.lines, this.header, super.key});

  final String? header;

  final int lines;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.6);
    Widget bar(double width, double height) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(5)),
    );
    return Semantics(
      label: AppLocalizations.of(context).loading,
      child: InsetGroup(
        header: header,
        dividerIndent: 64,
        children: [
          for (var i = 0; i < lines; i++)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  bar(36, 36),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 10,
                    children: [bar(150, 13), bar(100, 11)],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
