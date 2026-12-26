import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/gen/app_localizations.dart';
import '../widgets/app_page.dart';

enum SprayPart { plans, applications, products }

/// Plans, applications and products share the plant protection tab; this
/// switches between them at the top, like Apple's segmented control (ADR-042).
class SprayAreaSwitcher extends StatelessWidget implements PreferredSizeWidget {
  const SprayAreaSwitcher({required this.current, super.key});

  final SprayPart current;

  @override
  Size get preferredSize => const Size.fromHeight(60);

  static String _path(SprayPart part) => switch (part) {
    SprayPart.plans => '/spray-plans',
    SprayPart.applications => '/spray-applications',
    SprayPart.products => '/products',
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PageTabs<SprayPart>(
      tabs: {
        SprayPart.plans: l10n.sprayTabPlans,
        SprayPart.applications: l10n.navApplications,
        SprayPart.products: l10n.navProducts,
      },
      current: current,
      onChanged: (part) => context.go(_path(part)),
    );
  }
}
