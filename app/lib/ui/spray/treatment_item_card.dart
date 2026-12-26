import 'package:flutter/material.dart';

import '../../l10n/gen/app_localizations.dart';
import '../../plots/crop_purpose.dart';
import '../../products/product.dart';
import '../../spray/plan_checks.dart';
import 'spray_texts.dart';

/// One product of a plan or an application: its amounts first, right below them
/// what speaks against them, then the rules of its authorisation (ADR-119).
/// The warnings are never folded.
class TreatmentItemCard extends StatelessWidget {
  const TreatmentItemCard({
    required this.title,
    required this.removeTooltip,
    required this.onRemove,
    required this.warnings,
    required this.children,
    super.key,
  });

  final String title;
  final String removeTooltip;
  final VoidCallback onRemove;
  final List<PlanWarning> warnings;

  /// The amounts first; the last one is the rules view.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
              IconButton(
                tooltip: removeTooltip,
                icon: const Icon(Icons.close),
                onPressed: onRemove,
              ),
            ],
          ),
          const SizedBox(height: 4),
          ...children.take(children.length - 1),
          if (warnings.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: WarningsView(warnings: warnings),
            ),
          children.last,
        ],
      ),
    ),
  );
}

/// The authorised amounts as buttons that fill in the field.
class AuthorisedDoses extends StatelessWidget {
  const AuthorisedDoses({
    required this.product,
    required this.crops,
    required this.useIds,
    required this.stage,
    required this.onChosen,
    super.key,
  });

  final ProductInfo product;
  final Set<CropUse> crops;
  final List<String> useIds;
  final String stage;
  final ValueChanged<double> onChosen;

  @override
  Widget build(BuildContext context) {
    final doses = doseSuggestions(product, crops, useIds: useIds, stage: stage);
    if (doses.isEmpty) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Wrap(
        spacing: 6,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(l10n.sprayAuthorisedDoses, style: Theme.of(context).textTheme.bodySmall),
          for (final d in doses)
            ActionChip(
              label: Text(formatDose(product, d, l10n, locale)),
              onPressed: () => onChosen(d),
            ),
        ],
      ),
    );
  }
}
