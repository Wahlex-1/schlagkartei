import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../alerts/alert.dart';
import '../../alerts/alert_repository.dart';
import '../../alerts/photo_store.dart';
import '../../auth/auth_controller.dart';
import '../../l10n/gen/app_localizations.dart';
import '../messages.dart';

/// All alerts with events and photos, also reversed ones (ADR-038).
final alertsProvider = StreamProvider<List<AlertInfo>>((ref) {
  final alerts = ref.watch(servicesProvider)?.alerts;
  return alerts?.watchAll() ?? Stream.value(const []);
});

final alertSubtypesProvider = StreamProvider<List<AlertSubtypeInfo>>((ref) {
  final alerts = ref.watch(servicesProvider)?.alerts;
  return alerts?.watchSubtypes() ?? Stream.value(const []);
});

/// The photo file by photo id; null while it is on its way.
final alertPhotoProvider = FutureProvider.autoDispose.family<Uint8List?, AlertPhotoInfo>((
  ref,
  photo,
) async {
  final alerts = ref.watch(servicesProvider)?.alerts;
  return alerts?.photo(photo);
});

String categoryLabel(AppLocalizations l10n, AlertCategory c) => switch (c) {
  AlertCategory.disease => l10n.alertCategoryDisease,
  AlertCategory.pest => l10n.alertCategoryPest,
  AlertCategory.damage => l10n.alertCategoryDamage,
  AlertCategory.infrastructure => l10n.alertCategoryInfrastructure,
  AlertCategory.other => l10n.alertCategoryOther,
};

IconData categoryIcon(AlertCategory c) => switch (c) {
  AlertCategory.disease => Icons.coronavirus_outlined,
  AlertCategory.pest => Icons.bug_report_outlined,
  AlertCategory.damage => Icons.thunderstorm_outlined,
  AlertCategory.infrastructure => Icons.fence,
  AlertCategory.other => Icons.help_outline,
};

String statusLabel(AppLocalizations l10n, AlertStatus s) => switch (s) {
  AlertStatus.open => l10n.alertStatusOpen,
  AlertStatus.seen => l10n.alertStatusSeen,
  AlertStatus.resolved => l10n.alertStatusResolved,
};

Color statusColor(AlertStatus s) => switch (s) {
  AlertStatus.open => const Color(0xFFE53935),
  AlertStatus.seen => const Color(0xFFFFB300),
  AlertStatus.resolved => const Color(0xFF43A047),
};

/// "Peronospora", the free text, or the category.
String alertTitle(
  AlertInfo a,
  List<AlertSubtypeInfo> subtypes,
  String language,
  AppLocalizations l10n,
) {
  final subtype = subtypes.where((s) => s.id == a.subtypeId).firstOrNull;
  return subtype?.nameIn(language) ?? a.subtypeText ?? categoryLabel(l10n, a.category);
}

String alertErrorText(AppLocalizations l10n, Object error) => switch (error) {
  AlertRejected(:final reason) => l10n.alertRejected(reason),
  PhotoNotJpeg() => l10n.alertPhotoNotJpeg,
  _ => errorText(l10n, error),
};

/// Small coloured label with the status.
class AlertStatusChip extends StatelessWidget {
  const AlertStatusChip(this.status, {super.key});

  final AlertStatus status;

  @override
  Widget build(BuildContext context) {
    final color = statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        statusLabel(AppLocalizations.of(context), status),
        style: Theme.of(context).textTheme.labelSmall,
      ),
    );
  }
}

/// A photo of an alert, loaded from the device or the server.
class AlertPhotoView extends ConsumerWidget {
  const AlertPhotoView(this.photo, {this.fit = BoxFit.cover, super.key});

  final AlertPhotoInfo photo;
  final BoxFit fit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bytes = ref.watch(alertPhotoProvider(photo));
    return switch (bytes) {
      AsyncData(value: final b?) => Image.memory(b, fit: fit, gaplessPlayback: true),
      AsyncLoading() => const Center(child: CircularProgressIndicator()),
      _ => Tooltip(
        message: AppLocalizations.of(context).alertPhotoPending,
        child: const Center(child: Icon(Icons.cloud_download_outlined)),
      ),
    };
  }
}
