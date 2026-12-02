import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/auth_controller.dart';
import '../../auth/session.dart';
import '../../core/time.dart';
import '../../l10n/gen/app_localizations.dart';
import '../widgets/inset_group.dart';

/// The nightly backup is failing (ADR-078): since when, and the last good one.
@immutable
class BackupTrouble {
  const BackupTrouble({required this.since, this.lastSuccess});

  final DateTime since;
  final DateTime? lastSuccess;
}

/// Null while backups succeed or none is set up on this server.
BackupTrouble? backupTroubleFromJson(Map<String, dynamic> j) {
  final since = DateTime.tryParse(j['failing_since'] as String? ?? '');
  if (j['configured'] != true || since == null) return null;
  return BackupTrouble(
    since: since.toUtc(),
    lastSuccess: DateTime.tryParse(j['last_success'] as String? ?? '')?.toUtc(),
  );
}

final backupTroubleProvider = FutureProvider.autoDispose<BackupTrouble?>((ref) async {
  final services = ref.watch(servicesProvider);
  if (services == null || services.session.user.role != Role.admin) return null;
  try {
    final json = await services.api.get('/api/v1/admin/backup-status');
    return json is Map<String, dynamic> ? backupTroubleFromJson(json) : null;
  } on Object {
    // Older servers have no such endpoint; offline says nothing about the backup.
    return null;
  }
});

/// Small notice on the overview of the web app for the farm manager; the phones
/// do not show it, the farm manager looks after the server from the browser.
class BackupNotice extends ConsumerWidget {
  const BackupNotice({super.key, this.web = kIsWeb});

  final bool web;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trouble = web ? ref.watch(backupTroubleProvider).value : null;
    if (trouble == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final colors = Theme.of(context).colorScheme;
    final last = trouble.lastSuccess;
    return InsetGroup(
      children: [
        ListTile(
          dense: true,
          leading: Icon(Icons.cloud_off, color: colors.error),
          title: Text(l10n.backupFailingSince(AppTime.formatDate(trouble.since, locale))),
          subtitle: Text(
            last == null
                ? l10n.backupNeverSucceeded
                : l10n.backupLastSuccess(AppTime.formatDate(last, locale)),
          ),
        ),
      ],
    );
  }
}
