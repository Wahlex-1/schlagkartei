import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth_controller.dart';
import '../core/time.dart';
import '../data/database.dart';
import '../l10n/gen/app_localizations.dart';
import '../sync/sync_service.dart';
import 'messages.dart';
import 'text_input_dialog.dart';

final probesProvider = StreamProvider<List<SyncProbe>>((ref) {
  final services = ref.watch(servicesProvider);
  return services?.probes.watchAll() ?? Stream.value(const []);
});

final pendingCountProvider = StreamProvider<int>((ref) {
  final db = ref.watch(servicesProvider)?.db;
  return db?.watchPendingCount() ?? Stream.value(0);
});

final syncReportProvider = StreamProvider<SyncReport>((ref) {
  final sync = ref.watch(servicesProvider)?.sync;
  return sync?.reports ?? const Stream.empty();
});

final userNamesProvider = StreamProvider<Map<String, String>>((ref) {
  final db = ref.watch(servicesProvider)?.db;
  if (db == null) return Stream.value(const {});
  return db
      .select(db.localUsers)
      .watch()
      .map((users) => {for (final u in users) u.id: u.displayName});
});

/// Phase 0: list and create sync test records.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final services = ref.watch(servicesProvider);
    final probes = ref.watch(probesProvider);
    final names = ref.watch(userNamesProvider).value ?? const {};
    final locale = Localizations.localeOf(context).toLanguageTag();

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.homeTitle),
        actions: [
          if (services?.sync != null)
            IconButton(
              tooltip: l10n.syncNow,
              icon: const Icon(Icons.sync),
              onPressed: () => unawaited(services!.scheduler!.runNow()),
            ),
          PopupMenuButton<String>(
            onSelected: (value) => switch (value) {
              'admin' => context.push('/admin'),
              'logout' => _logout(context, ref),
              _ => null,
            },
            itemBuilder: (context) => [
              if (services?.session.isAdmin ?? false)
                PopupMenuItem(value: 'admin', child: Text(l10n.menuAdmin)),
              PopupMenuItem(value: 'logout', child: Text(l10n.menuLogout)),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          if (services?.sync != null) const _SyncStatusBar(),
          Expanded(
            child: probes.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text(errorText(l10n, e))),
              data: (items) => items.isEmpty
                  ? Center(child: Text(l10n.homeEmpty))
                  : ListView.separated(
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, i) {
                        final p = items[i];
                        return ListTile(
                          leading: _SyncIcon(state: p.syncState),
                          title: Text(p.note),
                          subtitle: Text(
                            p.syncState == RowSyncState.rejected
                                ? l10n.probeStatusRejected(p.rejectReason ?? '')
                                : l10n.probeCreatedBy(
                                    AppTime.formatDateTime(p.recordedAt, locale),
                                    names[p.createdBy] ?? '',
                                  ),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: services == null ? null : () => _addProbe(context, ref),
        icon: const Icon(Icons.add),
        label: Text(l10n.probeAdd),
      ),
    );
  }

  Future<void> _addProbe(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final note = await showTextInputDialog(
      context,
      title: l10n.probeAdd,
      label: l10n.probeNoteLabel,
      confirmLabel: l10n.save,
      maxLength: 500,
    );
    if (note == null || note.trim().isEmpty) return;
    try {
      await ref.read(servicesProvider)?.probes.create(note.trim());
    } on Object catch (e) {
      if (context.mounted) showSnack(context, errorText(l10n, e));
    }
  }

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final pending = await ref.read(servicesProvider)?.db?.pendingCount() ?? 0;
    if (!context.mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.logoutConfirmTitle),
        content: Text(pending > 0 ? l10n.logoutPendingBody(pending) : l10n.logoutConfirmBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l10n.menuLogout)),
        ],
      ),
    );
    if (confirmed ?? false) await ref.read(authControllerProvider.notifier).logout();
  }
}

class _SyncIcon extends StatelessWidget {
  const _SyncIcon({required this.state});

  final RowSyncState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return switch (state) {
      RowSyncState.pending => Tooltip(
        message: l10n.probeStatusPending,
        child: const Icon(Icons.cloud_upload_outlined),
      ),
      RowSyncState.synced => Tooltip(
        message: l10n.probeStatusSynced,
        child: Icon(Icons.cloud_done_outlined, color: colors.primary),
      ),
      RowSyncState.rejected => Icon(Icons.error_outline, color: colors.error),
    };
  }
}

class _SyncStatusBar extends ConsumerWidget {
  const _SyncStatusBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final pending = ref.watch(pendingCountProvider).value ?? 0;
    final report = ref.watch(syncReportProvider).value;
    final locale = Localizations.localeOf(context).toLanguageTag();

    final problem = switch (report?.outcome) {
      SyncOutcome.offline => l10n.syncOffline,
      SyncOutcome.failed => l10n.syncFailed,
      _ => null,
    };
    final parts = [?problem, if (pending > 0) l10n.syncPending(pending)];
    final ok = parts.isEmpty;
    final at = report?.at;
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: ListTile(
        dense: true,
        leading: Icon(ok ? Icons.check_circle_outline : Icons.sync_problem),
        title: Text(ok ? l10n.syncAllDone : parts.join(' · ')),
        subtitle: at == null ? null : Text(l10n.syncLastRun(AppTime.formatTime(at, locale))),
      ),
    );
  }
}
