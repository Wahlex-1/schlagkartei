import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../assistant/prefill.dart';
import '../../auth/auth_controller.dart';
import '../../auth/session.dart';
import '../../farm/modules.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../sync/server_features.dart';
import '../tasks/task_texts.dart';
import '../theme.dart';
import '../widgets/readable.dart';
import '../work/live_work_banner.dart';

/// What is recorded day by day, one tap from the start page (ADR-117).
enum QuickAction {
  startWork('/live/start', Icons.play_arrow_rounded),
  addWork('/work/new', Icons.edit_calendar_outlined),
  addDone('/tasks/new', Icons.task_alt),
  addTask('/tasks/new', Icons.add_task),
  addLoad('/harvest/loads/new', Icons.local_shipping_outlined),
  reportAlert('/alerts/new', Icons.report_outlined);

  const QuickAction(this.path, this.icon);

  final String path;
  final IconData icon;

  String label(AppLocalizations l10n) => switch (this) {
    startWork => l10n.liveStart,
    addWork => l10n.workAdd,
    addLoad => l10n.harvestAdd,
    addDone => l10n.taskAddDone,
    addTask => l10n.taskAdd,
    reportAlert => l10n.overviewReportAlert,
  };

  void open(BuildContext context) =>
      context.push(path, extra: this == addDone ? const TaskPrefill(done: true) : null);
}

/// [live] is live work on this device: phones only (ADR-032). [create] is whether
/// this person creates tasks here (ADR-126), [done] whether also finished ones.
List<QuickAction> quickActionsFor({
  required FarmModules modules,
  required bool live,
  required bool create,
  required bool done,
  bool working = false,
  bool harvest = false,
}) => [
  // While work runs, that work stands above instead.
  if (live && !working) QuickAction.startWork,
  QuickAction.addWork,
  if (create && done) QuickAction.addDone,
  if (create) QuickAction.addTask,
  if (harvest && modules.harvest) QuickAction.addLoad,
  if (modules.alerts) QuickAction.reportAlert,
];

/// How many tiles go into each row: as even as possible, the larger tiles on top.
List<int> tileRows(int count, int perRow) {
  if (count <= 0) return const [];
  final rows = (count / perRow).ceil();
  final base = count ~/ rows;
  final extra = count % rows;
  return [for (var i = 0; i < rows; i++) base + (i >= rows - extra ? 1 : 0)];
}

class QuickActions extends ConsumerWidget {
  const QuickActions({super.key});

  static const _gap = 10.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final services = ref.watch(servicesProvider);
    final modules = ref.watch(farmModulesProvider);
    final work = ref.watch(liveWorkProvider);
    final features = ref.watch(serverFeaturesProvider);
    // Which tiles there are is known only with the modules; until then their place
    // stays free, so that nobody hits a tile that moves away.
    final known = [modules, work, features].every((v) => v.hasValue || v.hasError);
    final l10n = AppLocalizations.of(context);
    final actions = quickActionsFor(
      modules: modules.value ?? FarmModules.defaults,
      live: services?.liveWork != null,
      create: ref.watch(mayCreateTasksProvider),
      done: features.value?.contains(ServerFeature.doneTasks) ?? false,
      working: work.value != null,
      // Seasonal workers record no harvest (ADR-131).
      harvest: (services?.session.user.role ?? Role.seasonal) != Role.seasonal,
    );
    final style = Theme.of(context).textTheme.labelLarge!
        .copyWith(fontSize: 13, height: 1.2, letterSpacing: 0, fontWeight: FontWeight.w600);

    return Padding(
      padding: Readable.padding(context, const EdgeInsets.fromLTRB(16, 4, 16, 10)),
      child: Column(
        children: [
          if (work.value != null)
            Padding(
              padding: const EdgeInsets.only(bottom: _gap),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: const LiveWorkBanner(),
              ),
            ),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              // The longest word decides how narrow a tile may get.
              final word = _longestWord(context, [for (final a in actions) a.label(l10n)], style);
              final inOneRow = (width - _gap * (actions.length - 1)) / actions.length;
              final wide = inOneRow >= math.max(170, word * 1.2 + 70);
              final perRow = wide
                  ? actions.length
                  : ((width + _gap) / (word + 12 + _gap)).floor().clamp(1, 3);
              // One tile per row reads better with the icon beside the text.
              final beside = wide || perRow == 1;
              var start = 0;
              return Visibility(
                visible: known,
                maintainSize: true,
                maintainAnimation: true,
                maintainState: true,
                child: Column(
                  spacing: _gap,
                  children: [
                    for (final n in tileRows(actions.length, perRow))
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: _gap,
                          children: [
                            for (final a in actions.sublist(start, start += n))
                              Expanded(
                                child: _Tile(action: a, style: style, beside: beside),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  static double _longestWord(BuildContext context, List<String> labels, TextStyle style) {
    var longest = 0.0;
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    );
    for (final word in {for (final l in labels) ...l.split(' ')}) {
      painter
        ..text = TextSpan(text: word, style: style)
        ..layout();
      longest = math.max(longest, painter.width);
    }
    painter.dispose();
    return longest.ceilToDouble();
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.action, required this.style, required this.beside});

  final QuickAction action;
  final TextStyle style;

  /// Icon beside the text instead of above it.
  final bool beside;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // Starting work is what phones are taken out for.
    final main = action == QuickAction.startWork;
    final foreground = main ? scheme.onPrimary : scheme.onSurface;
    final icon = Icon(action.icon, size: 28, color: main ? scheme.onPrimary : scheme.primary);
    final label = Text(
      action.label(AppLocalizations.of(context)),
      textAlign: beside ? TextAlign.start : TextAlign.center,
      style: style.copyWith(color: foreground, fontSize: beside ? 15 : null),
    );
    return Semantics(
      button: true,
      child: Material(
        color: main ? scheme.primary : AppTheme.groupedCell(context),
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => action.open(context),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: beside ? 60 : 84),
            child: Padding(
              padding: beside
                  ? const EdgeInsets.symmetric(horizontal: 14, vertical: 8)
                  : const EdgeInsets.symmetric(horizontal: 5, vertical: 12),
              child: beside
                  ? Row(
                      children: [
                        icon,
                        const SizedBox(width: 12),
                        Expanded(child: label),
                      ],
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [icon, const SizedBox(height: 6), label],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
