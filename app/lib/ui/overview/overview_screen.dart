import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/auth_controller.dart';
import '../../auth/session.dart';
import '../../farm/modules.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../overview/overview.dart';
import '../../products/product.dart';
import '../../reports/report.dart';
import '../../spray/spray_plan.dart';
import '../../tasks/task.dart';
import '../assistant/assistant_chat.dart';
import '../products/product_texts.dart';
import '../products/products_screen.dart';
import '../reports/reports_screen.dart';
import '../shell/farm_switcher.dart';
import '../spray/spray_texts.dart';
import '../tasks/task_texts.dart';
import '../theme.dart';
import '../widgets/app_page.dart';
import '../widgets/inset_group.dart';
import '../widgets/readable.dart';
import '../work/work_session_texts.dart';
import 'attention_section.dart';
import 'backup_notice.dart';
import 'overview_state.dart';
import 'plot_season_notice.dart';
import 'quick_actions.dart';
import 'setup_checklist.dart';
import 'update_notice.dart';

/// How many entries a block lists before "All …".
const _shown = 3;

/// From this width of the page on (beside the sidebar) there are two columns.
const _twoColumns = 900.0;
const _maxWidth = 1240.0;

/// The start page (ADR-067, ADR-117): what to record, what needs doing, then the
/// rest. Built from the local data, so it works offline; only the season figures
/// need the server.
class OverviewScreen extends ConsumerStatefulWidget {
  const OverviewScreen({super.key});

  @override
  ConsumerState<OverviewScreen> createState() => _OverviewScreenState();
}

class _OverviewScreenState extends ConsumerState<OverviewScreen> {
  // The app stays open overnight: "due today" follows the day.
  late final _lifecycle = AppLifecycleListener(
    onResume: () => ref.invalidate(overviewStateProvider),
  );

  @override
  void initState() {
    super.initState();
    _lifecycle;
    // Back on the overview, e.g. after a step of the setup: ask again.
    for (final provider in [setupChecklistProvider, backupTroubleProvider]) {
      if (ref.exists(provider)) {
        unawaited(
          Future.microtask(() {
            if (mounted) ref.invalidate(provider);
          }),
        );
      }
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final role = ref.watch(servicesProvider)?.session.user.role ?? Role.seasonal;
    final modules = ref.watch(farmModulesProvider).value ?? FarmModules.defaults;
    final state = ref.watch(overviewStateProvider);
    final admin = role == Role.admin;
    // With several farms on the device the open one is named (ADR-103).
    final title = ref.watch(openFarmLabelProvider) ?? l10n.navOverview;
    const actions = [
      AssistantButton(page: {'page': 'overview'}),
    ];
    // Asked right away, so that the figures are there with the rest if possible.
    if (admin) ref.watch(seasonReportProvider);

    final notices = <Widget>[
      if (!state.loading) ...[
        if (admin && modules.plotDescription) const PlotSeasonNotice(),
        SetupChecklistCard(web: ref.watch(overviewOnWebProvider)),
      ],
    ];
    final other = !state.loading && state.other.isNotEmpty ? const _OtherTasksBlock() : null;
    final drafts = !state.loading && state.drafts.isNotEmpty ? const _DraftsBlock() : null;
    final plans = !state.loading && state.plans.isNotEmpty ? const _SprayBlock() : null;
    final season = !state.loading && admin ? const _SeasonBlock() : null;

    return LayoutBuilder(
      builder: (context, constraints) {
        final bottom = 24 + MediaQuery.paddingOf(context).bottom;
        if (constraints.maxWidth < _twoColumns) {
          return AppPage(
            title: title,
            actions: actions,
            body: ListView(
              padding: EdgeInsets.only(top: 8, bottom: bottom),
              children: [
                const QuickActions(),
                const AttentionSection(),
                ...notices,
                const UpdateNotice(),
                ?other,
                ?drafts,
                ?plans,
                ?season,
              ],
            ),
          );
        }
        // Without anything of its own the right column takes the other tasks.
        final side = [...notices, ?drafts, ?plans, ?season];
        final free = plans == null && !admin;
        return _WidePage(
          title: title,
          actions: actions,
          bottom: bottom,
          top: const QuickActions(),
          left: [const AttentionSection(), const UpdateNotice(), if (!free) ?other],
          right: [
            if (state.loading) const OverviewPlaceholder(lines: 2),
            ...side,
            if (free) ?other,
          ],
        );
      },
    );
  }
}

/// The page on wide screens. Not an [AppPage]: that keeps its title in line with
/// lists in the middle (see [Readable]), while this one uses the width.
class _WidePage extends StatelessWidget {
  const _WidePage({
    required this.title,
    required this.actions,
    required this.top,
    required this.left,
    required this.right,
    required this.bottom,
  });

  final String title;
  final List<Widget> actions;
  final Widget top;
  final List<Widget> left;
  final List<Widget> right;
  final double bottom;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.groupedBackground(context),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          primary: true,
          padding: EdgeInsets.only(top: 28, bottom: bottom),
          child: Center(
            child: SizedBox(
              width: _maxWidth,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: Text(title, style: Theme.of(context).textTheme.headlineMedium),
                          ),
                        ),
                        ...actions,
                      ],
                    ),
                  ),
                  // Each part takes its own width as given.
                  _Column(children: [top]),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 3, child: _Column(children: left)),
                      Expanded(flex: 2, child: _Column(children: right)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A column whose blocks fill it: the shell's inset of [Readable] is for the page.
class _Column extends StatelessWidget {
  const _Column({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => UnconstrainedBox(
      constrainedAxis: Axis.vertical,
      child: Readable(
        child: SizedBox(
          width: constraints.maxWidth,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
        ),
      ),
    ),
  );
}

/// "All …" at the end of a block.
class _AllRow extends StatelessWidget {
  const _AllRow({required this.title, required this.onTap});

  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    title: Text(
      title,
      style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w600),
    ),
    trailing: const Icon(Icons.chevron_right),
    onTap: onTap,
  );
}

/// Open tasks without a date or due later.
class _OtherTasksBlock extends ConsumerWidget {
  const _OtherTasksBlock();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final language = Localizations.localeOf(context).languageCode;
    final state = ref.watch(overviewStateProvider);
    final progress = ref.watch(taskProgressProvider);
    final types = ref.watch(workTypesProvider).value ?? const [];
    return InsetGroup(
      header: l10n.overviewOtherTasks,
      children: [
        for (final t in state.other.take(_shown))
          ListTile(
            leading: Icon(taskStatusIcon(progress[t.id]?.status ?? TaskStatus.open)),
            title: Text(
              [
                taskTitle(t, types, language, l10n),
                if (t.priority == TaskPriority.high) l10n.taskPriorityHigh,
              ].join(' · '),
            ),
            subtitle: Text(
              [
                if (t.dueDate case final due?) l10n.taskDue(formatDate(due, locale)),
                if (taskDetails(context, ref, t) case final details when details.isNotEmpty)
                  details,
              ].join(' · '),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/tasks/${t.id}'),
          ),
        if (state.other.length > _shown)
          _AllRow(title: l10n.overviewAllTasks(state.openTasks), onTap: () => context.go('/tasks')),
      ],
    );
  }
}

/// Tasks still to be released (ADR-124); nothing about them is due.
class _DraftsBlock extends ConsumerWidget {
  const _DraftsBlock();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final language = Localizations.localeOf(context).languageCode;
    final drafts = ref.watch(overviewStateProvider).drafts;
    final types = ref.watch(workTypesProvider).value ?? const [];
    return InsetGroup(
      header: l10n.taskDrafts,
      children: [
        for (final t in drafts.take(_shown))
          ListTile(
            leading: const Icon(Icons.edit_note),
            title: Text(taskTitle(t, types, language, l10n)),
            subtitle: Text(
              [
                if (t.dueDate case final due?) l10n.taskDue(formatDate(due, locale)),
                if (taskDetails(context, ref, t) case final details when details.isNotEmpty)
                  details,
              ].join(' · '),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/tasks/${t.id}'),
          ),
        if (drafts.length > _shown)
          _AllRow(title: l10n.taskDraftsAll(drafts.length), onTap: () => context.go('/tasks')),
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
    final plans = ref.watch(overviewStateProvider).plans;
    final products = {
      for (final p in ref.watch(productsProvider).value ?? const <ProductInfo>[]) p.id: p,
    };
    return InsetGroup(
      header: l10n.overviewOpenSprayPlans,
      children: [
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
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/spray-plans/${plan.id}'),
          ),
        if (plans.length > _shown)
          _AllRow(
            title: l10n.overviewAllSprayPlans(plans.length),
            onTap: () => context.go('/spray-plans'),
          ),
      ],
    );
  }
}

/// The report of the running season up to today.
final seasonReportProvider = Provider.autoDispose<AsyncValue<ReportData?>>((ref) {
  final today = berlinToday();
  final (from, _) = seasonBounds(seasonOf(today));
  return ref.watch(reportProvider((from: from, to: today, includeTransit: true)));
});

class _SeasonBlock extends ConsumerWidget {
  const _SeasonBlock();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);
    final report = ref.watch(seasonReportProvider);
    // As in the evaluation: no costs where the farm does not keep them (ADR-093).
    final costs = (ref.watch(farmModulesProvider).value ?? FarmModules.defaults).costs;
    final figures = switch (report.value) {
      final d? => seasonFigures(d),
      null => null,
    };
    final failed = figures == null && (report.hasError || report.hasValue);
    String text(ReportMetric m, double? Function(SeasonFigures f) value) =>
        figures == null ? '…' : formatMetric(m, value(figures), locale);
    final cells = [
      (l10n.reportHours, text(ReportMetric.hours, (f) => f.hours)),
      (l10n.reportAreaHa, text(ReportMetric.areaHa, (f) => f.areaHa)),
      (l10n.reportTransitShare, text(ReportMetric.transitSharePct, (f) => f.transitSharePct)),
      if (costs) ...[
        (l10n.reportTotalCost, text(ReportMetric.totalCost, (f) => f.totalCost)),
        (l10n.reportCostPerHa, text(ReportMetric.costPerHa, (f) => f.costPerHa)),
      ],
    ];
    return InsetGroup(
      header: l10n.overviewSeasonSoFar(seasonOf(berlinToday())),
      footer: costs && (figures?.incomplete ?? false) ? l10n.overviewIncomplete : null,
      dividerIndent: 16,
      children: [
        if (failed)
          Padding(padding: const EdgeInsets.all(16), child: Text(l10n.overviewOnlineOnly))
        else
          Padding(
            padding: const EdgeInsets.all(16),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final scale = MediaQuery.textScalerOf(context).scale(1);
                final columns = (constraints.maxWidth / (100 * scale)).floor().clamp(2, 3);
                return Wrap(
                  runSpacing: 14,
                  children: [
                    for (final (label, value) in cells)
                      SizedBox(
                        width: constraints.maxWidth / columns,
                        child: MergeSemantics(
                          child: Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  label,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  value,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        _AllRow(title: l10n.overviewToReports, onTap: () => context.go('/reports')),
      ],
    );
  }
}
