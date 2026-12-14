import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app.dart';
import '../../auth/auth_controller.dart';
import '../../auth/farm_profiles.dart';
import '../../core/app_config.dart';
import '../../l10n/gen/app_localizations.dart';
import '../messages.dart';
import '../widgets/sheet.dart';

/// Several farms in one app (ADR-103): only mobile apps for every farm, not the
/// web (one server) and not a build for one farm (`SERVER_URL`).
bool get farmsSwitchable => !kIsWeb && AppConfig.server == null;

/// The open farm's name when the device has more than one farm, else null.
final openFarmLabelProvider = Provider<String?>((ref) {
  final profiles = ref.watch(farmProfilesProvider);
  return profiles.all.length > 1 ? profiles.active?.label : null;
});

/// Lists the farms of this device; tapping one opens it, the last row adds one.
Future<void> showFarmSwitcher(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final profiles = ref.read(farmProfilesProvider);
  const add = '';
  final chosen = await showAppSheet<String>(
    context,
    builder: (context) => SheetList(
      title: Text(l10n.farmSwitchTitle),
      children: [
        for (final p in profiles.all)
          ListTile(
            leading: const Icon(Icons.agriculture_outlined),
            title: Text(p.label),
            subtitle: Text(_subtitle(l10n, p)),
            trailing: p.id == profiles.activeId ? const Icon(Icons.check) : null,
            onTap: () => Navigator.pop(context, p.id),
          ),
        ListTile(
          leading: const Icon(Icons.add),
          title: Text(l10n.farmAdd),
          onTap: () => Navigator.pop(context, add),
        ),
      ],
    ),
  );
  if (chosen == null || !context.mounted) return;
  if (chosen == add) {
    await context.push('/farms/add');
    return;
  }
  if (chosen == profiles.activeId) return;
  showSnack(context, l10n.farmSwitching);
  try {
    await ref.read(authControllerProvider.notifier).switchTo(chosen);
    // Start on the overview of the farm just opened.
    ref.read(routerProvider).go('/overview');
  } on FarmSwitchBlocked {
    if (context.mounted) showSnack(context, l10n.farmSwitchBlocked);
  }
}

String _subtitle(AppLocalizations l10n, FarmProfile p) => [
  if (p.userName.isNotEmpty) p.userName,
  if (p.farmName != null) p.server.host,
  if (p.pending > 0) l10n.farmPending(p.pending),
].join(' · ');

/// Says once which farm left the device while another one opened.
String removedFarmText(AppLocalizations l10n, RemovedFarm farm) => switch (farm.reason) {
  SignOutReason.revoked => l10n.farmRemovedRevoked(farm.label),
  SignOutReason.loggedOut => l10n.farmRemovedLoggedOut(farm.label),
};
