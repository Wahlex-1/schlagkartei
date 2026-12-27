import 'package:flutter/material.dart';

import '../../core/units.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../products/product.dart';
import '../widgets/app_page.dart';
import '../widgets/form_parts.dart';
import 'fertiliser_field.dart';

/// One of several fertilisers with its amount in kg/ha, which can be taken out again.
class FertiliserLine extends StatelessWidget {
  const FertiliserLine({
    required this.options,
    required this.value,
    required this.amount,
    required this.onChanged,
    required this.onRemove,
    this.twice = false,
    this.allowZero = false,
    this.notices = const [],
    super.key,
  });

  final List<ProductInfo> options;

  /// Id of the chosen fertiliser.
  final String? value;
  final TextEditingController amount;
  final ValueChanged<ProductInfo> onChanged;
  final VoidCallback onRemove;

  /// The fertiliser is in a line above already.
  final bool twice;
  final bool allowZero;

  /// Below the fertiliser they are about.
  final List<Widget> notices;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: spaced([
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: FertiliserField(options: options, value: value, onChanged: onChanged),
            ),
            IconButton(
              tooltip: l10n.fertMoreRemove,
              icon: const Icon(Icons.close),
              onPressed: onRemove,
            ),
          ],
        ),
        if (twice) FieldCheck(always: true, error: l10n.fertTwice),
        ...notices,
        TextFormField(
          controller: amount,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: l10n.fertAmountPerHa, suffixText: 'kg/ha'),
          validator: (v) {
            final x = Units.parse(v ?? '');
            return x == null || x < 0 || (x == 0 && !allowZero) ? l10n.fertAmountRequired : null;
          },
        ),
      ]),
    );
  }
}
