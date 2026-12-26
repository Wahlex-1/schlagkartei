import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/auth_controller.dart';
import '../../auth/session.dart';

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

/// Kept, so that coming back to the overview shows it at once; the page asks again.
final backupTroubleProvider = FutureProvider<BackupTrouble?>((ref) async {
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
