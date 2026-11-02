import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/gen/app_localizations.dart';

enum SprayPart { plans, applications, products }

/// Plans, applications and products share the plant protection tab; this
/// switches between them at the top, like Apple's segmented control (ADR-042).
class SprayAreaSwitcher extends StatelessWidget implements PreferredSizeWidget {
  const SprayAreaSwitcher({required this.current, super.key});

  final SprayPart current;

  @override
  Size get preferredSize => const Size.fromHeight(52);

  static String _path(SprayPart part) => switch (part) {
    SprayPart.plans => '/spray-plans',
    SprayPart.applications => '/spray-applications',
    SprayPart.products => '/products',
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      child: SizedBox(
        width: double.infinity,
        child: SegmentedButton<SprayPart>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(value: SprayPart.plans, label: Text(l10n.sprayTabPlans)),
            ButtonSegment(value: SprayPart.applications, label: Text(l10n.navApplications)),
            ButtonSegment(value: SprayPart.products, label: Text(l10n.navProducts)),
          ],
          selected: {current},
          onSelectionChanged: (s) => context.go(_path(s.first)),
        ),
      ),
    );
  }
}
