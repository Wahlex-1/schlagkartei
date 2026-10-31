import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/auth_controller.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../spray/spray_application.dart';
import '../../spray/spray_application_repository.dart';
import '../messages.dart';

final sprayApplicationsProvider = StreamProvider<List<SprayApplicationInfo>>((ref) {
  final applications = ref.watch(servicesProvider)?.sprayApplications;
  return applications?.watchAll() ?? Stream.value(const []);
});

/// Admin and staff, for choosing and showing the applicator.
final applicatorsProvider = FutureProvider<List<Applicator>>((ref) async {
  final services = ref.watch(servicesProvider);
  if (services == null) return const [];
  final list = await services.sprayApplications.applicators();
  final me = services.session.user;
  // The own name is always known, also where the list is not available.
  return [if (!list.any((a) => a.id == me.id)) (id: me.id, name: me.displayName), ...list];
});

String applicationErrorText(AppLocalizations l10n, Object error) => switch (error) {
  SprayApplicationRejected(:final reason) => l10n.applRejected(reason),
  _ => errorText(l10n, error),
};

String applicatorName(AppLocalizations l10n, List<Applicator> applicators, String id) =>
    applicators.where((a) => a.id == id).firstOrNull?.name ?? l10n.sprayUnknown;
