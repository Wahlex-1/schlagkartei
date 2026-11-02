import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth_controller.dart';
import '../core/languages.dart';
import '../l10n/gen/app_localizations.dart';
import 'messages.dart';

/// Overflow menu of the main screens: administration, language, test entries, logout.
class AppMenu extends ConsumerWidget {
  const AppMenu({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final services = ref.watch(servicesProvider);
    return PopupMenuButton<String>(
      onSelected: (value) => switch (value) {
        'admin' => context.push('/admin'),
        'work-types' => context.push('/admin/work-types'),
        'machines' => context.push('/machines'),
        'reports' => context.push('/reports'),
        'cost-rates' => context.push('/admin/cost-rates'),
        'gps' => context.push('/admin/gps'),
        'farm' => context.push('/admin/farm'),
        'alert-subtypes' => context.push('/admin/alert-subtypes'),
        'probes' => context.push('/probes'),
        'language' => _language(context, ref),
        'logout' => _logout(context, ref),
        _ => null,
      },
      itemBuilder: (context) => [
        if (services?.session.isAdmin ?? false) ...[
          PopupMenuItem(value: 'admin', child: Text(l10n.menuAdmin)),
          PopupMenuItem(value: 'work-types', child: Text(l10n.workTypesTitle)),
          PopupMenuItem(value: 'reports', child: Text(l10n.reportsTitle)),
          PopupMenuItem(value: 'cost-rates', child: Text(l10n.costRatesTitle)),
          PopupMenuItem(value: 'gps', child: Text(l10n.gpsSettingsTitle)),
          PopupMenuItem(value: 'farm', child: Text(l10n.farmTitle)),
          PopupMenuItem(value: 'alert-subtypes', child: Text(l10n.alertSubtypesTitle)),
        ],
        // Readings and defects come from everyone (ADR-039).
        PopupMenuItem(value: 'machines', child: Text(l10n.machinesTitle)),
        PopupMenuItem(value: 'probes', child: Text(l10n.menuProbes)),
        PopupMenuItem(value: 'language', child: Text(l10n.menuLanguage)),
        PopupMenuItem(value: 'logout', child: Text(l10n.menuLogout)),
      ],
    );
  }

  Future<void> _language(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final current = ref.read(servicesProvider)?.session.user.language;
    final chosen = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(l10n.menuLanguage),
        children: [
          for (final MapEntry(key: code, value: name) in uiLanguages.entries)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, code),
              child: Row(
                children: [
                  Expanded(child: Text(name)),
                  if (code == current) const Icon(Icons.check),
                ],
              ),
            ),
        ],
      ),
    );
    if (chosen == null || chosen == current) return;
    try {
      await ref.read(authControllerProvider.notifier).setLanguage(chosen);
    } on Object {
      if (context.mounted) showSnack(context, l10n.languageNeedsNetwork);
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
