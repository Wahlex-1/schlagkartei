import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/time.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../../work/live_work.dart';
import '../../work/work_master.dart';
import '../plots/plots_screen.dart';
import '../tasks/task_texts.dart';
import 'work_session_texts.dart';

/// Shows running live work on the overview screens; tapping opens it.
class LiveWorkBanner extends ConsumerWidget {
  const LiveWorkBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final work = ref.watch(liveWorkProvider).value;
    if (work == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final types = ref.watch(workTypesProvider).value ?? const <WorkTypeInfo>[];
    final plots = {for (final p in ref.watch(plotsProvider).value ?? const <PlotInfo>[]) p.id: p};
    final plot = work.current?.plotId;
    return Material(
      color: theme.colorScheme.primaryContainer,
      child: ListTile(
        leading: Icon(
          work.check
              ? Icons.checklist
              : !work.running
              ? Icons.pause_circle
              : work.gps
              ? Icons.gps_fixed
              : Icons.play_circle,
        ),
        title: Text(
          [
            workTypeName(types, work.workTypeId, language, l10n),
            if (plot != null) plots[plot]?.name ?? l10n.sprayUnknown,
            if (!work.running && !work.check) l10n.livePaused,
          ].join(' · '),
        ),
        subtitle: work.check
            ? Text(work.checked.isEmpty ? l10n.checkTapPlot : l10n.checkCount(work.checked.length))
            : LiveElapsed(work: work),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.go('/live'),
      ),
    );
  }
}

/// Elapsed working time, updated every second.
class LiveElapsed extends StatefulWidget {
  const LiveElapsed({required this.work, this.style, super.key});

  final LiveWork work;
  final TextStyle? style;

  @override
  State<LiveElapsed> createState() => _LiveElapsedState();
}

class _LiveElapsedState extends State<LiveElapsed> {
  // Started right away; a lazy field would only start on dispose.
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.work.elapsedAt(AppTime.nowUtc());
    final text =
        '${d.inHours}:${(d.inMinutes % 60).toString().padLeft(2, '0')}:'
        '${(d.inSeconds % 60).toString().padLeft(2, '0')}';
    return Text(text, style: widget.style);
  }
}
