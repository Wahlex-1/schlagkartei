import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/gen/app_localizations.dart';
import '../../map/tile_cache.dart';
import '../../map/tile_prefetch.dart';
import '../../plots/geometry.dart';
import '../../plots/plot.dart';
import '../plots/plots_screen.dart';
import '../widgets/app_page.dart';
import '../widgets/inset_group.dart';
import '../widgets/sheet.dart';

/// One download for the whole app, so it goes on when the page is left (ADR-068).
final _prefetch = TilePrefetch(tileHttpClient() ?? (throw UnsupportedError('no tile cache')));

/// URLs around the plots and which of them are still missing on the device.
typedef _Plan = ({int plots, int tiles, List<(Uri, int)> missing});

final _planProvider = FutureProvider.autoDispose<_Plan>((ref) async {
  final plots = ref.watch(plotsProvider).value ?? const <PlotInfo>[];
  final boxes = [for (final p in plots) ?boundsOf(p.polygons)];
  final urls = prefetchUrls(boxes);
  final missing = <(Uri, int)>[];
  for (final u in urls) {
    if (!await tileCached(u.$1)) missing.add(u);
  }
  return (plots: boxes.length, tiles: urls.length, missing: missing);
});

String _megabytes(int bytes) => '${(bytes / 1e6).ceil()} MB';

/// "Save maps offline" under More; Android and iOS only, the web has no own cache.
class MapDownloadScreen extends ConsumerWidget {
  const MapDownloadScreen({super.key});

  Future<void> _start(BuildContext context, WidgetRef ref, _Plan plan) async {
    final l10n = AppLocalizations.of(context);
    final bytes = plan.missing.fold(0, (s, u) => s + u.$2);
    final network = await Connectivity().checkConnectivity();
    final wifi =
        network.contains(ConnectivityResult.wifi) || network.contains(ConnectivityResult.ethernet);
    if (!wifi && context.mounted) {
      final go = await showDialog<bool>(
        context: context,
        builder: (context) => AppAlert(
          content: Text(l10n.mapDownloadNoWifi(_megabytes(bytes))),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.mapDownloadStart),
            ),
          ],
        ),
      );
      if (go != true) return;
    }
    await _prefetch.run([for (final u in plan.missing) u.$1]);
    ref.invalidate(_planProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final plan = ref.watch(_planProvider);
    return AppPage(
      title: l10n.mapDownloadTitle,
      backTo: '/settings',
      large: false,
      body: ValueListenableBuilder(
        valueListenable: _prefetch.progress,
        builder: (context, progress, _) {
          final value = plan.value;
          return ListView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            children: [
              InsetGroup(
                footer: l10n.mapDownloadHint,
                dividerIndent: 16,
                children: [
                  Padding(padding: const EdgeInsets.all(16), child: Text(l10n.mapDownloadIntro)),
                  if (value == null)
                    InsetRow(title: l10n.mapDownloadCounting, chevron: false)
                  else if (value.plots == 0)
                    InsetRow(title: l10n.mapDownloadNoPlots, chevron: false)
                  else ...[
                    InsetRow(title: l10n.mapDownloadPlots, value: '${value.plots}', chevron: false),
                    InsetRow(title: l10n.mapDownloadTiles, value: '${value.tiles}', chevron: false),
                    InsetRow(
                      title: l10n.mapDownloadStored,
                      value: '${value.tiles - value.missing.length}',
                      chevron: false,
                    ),
                    if (!progress.running && value.missing.isNotEmpty)
                      InsetRow(
                        title: l10n.mapDownloadSize,
                        value: _megabytes(value.missing.fold(0, (s, u) => s + u.$2)),
                        chevron: false,
                      ),
                  ],
                ],
              ),
              if (progress.running || progress.finished)
                InsetGroup(
                  dividerIndent: 16,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          LinearProgressIndicator(
                            value: progress.total == 0
                                ? null
                                : (progress.done + progress.failed) / progress.total,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            progress.running
                                ? l10n.mapDownloadProgress(
                                    progress.done + progress.failed,
                                    progress.total,
                                  )
                                : progress.failed > 0
                                ? l10n.mapDownloadFailed(progress.failed)
                                : l10n.mapDownloadDone,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: progress.running
                    ? OutlinedButton.icon(
                        icon: const Icon(Icons.pause),
                        label: Text(l10n.mapDownloadCancel),
                        onPressed: _prefetch.cancel,
                      )
                    : FilledButton.icon(
                        icon: const Icon(Icons.download_for_offline_outlined),
                        label: Text(l10n.mapDownloadStart),
                        onPressed: value == null || value.missing.isEmpty
                            ? null
                            : () => unawaited(_start(context, ref, value)),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
