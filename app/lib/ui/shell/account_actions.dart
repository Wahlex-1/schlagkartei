import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/auth_controller.dart';
import '../../core/languages.dart';
import '../../l10n/gen/app_localizations.dart';
import '../messages.dart';
import '../widgets/sheet.dart';
import 'farm_switcher.dart';

/// Lets the person pick their own UI language; needs the network (ADR-040).
Future<void> chooseLanguage(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final current = ref.read(servicesProvider)?.session.user.language;
  final chosen = await showAppSheet<String>(
    context,
    builder: (context) => SheetList(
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

/// Plot names after the Gewanne or the unit name; needs the network (ADR-052).
Future<void> choosePlotNaming(BuildContext context, WidgetRef ref, {required bool byField}) async {
  final l10n = AppLocalizations.of(context);
  try {
    await ref.read(authControllerProvider.notifier).setPlotsByField(byField);
  } on Object {
    if (context.mounted) showSnack(context, l10n.plotNamingNeedsNetwork);
  }
}

/// Logout deletes all local data, so it asks first (docs/SPEC.md §6).
Future<void> confirmLogout(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final pending = await ref.read(servicesProvider)?.db?.pendingCount() ?? 0;
  // With several farms only the open one goes (ADR-103).
  final open = ref.read(openFarmLabelProvider);
  if (!context.mounted) return;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AppAlert(
      destructive: true,
      title: Text(l10n.logoutConfirmTitle),
      content: Text(
        pending > 0
            ? l10n.logoutPendingBody(pending)
            : open != null
            ? l10n.logoutFarmBody(open)
            : l10n.logoutConfirmBody,
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l10n.menuLogout)),
      ],
    ),
  );
  if (confirmed ?? false) await ref.read(authControllerProvider.notifier).logout();
}
