import 'package:flutter/material.dart';

import '../../l10n/gen/app_localizations.dart';
import '../../plots/crop_purpose.dart';
import '../../products/product.dart';
import '../../spray/treatment_choice.dart';
import '../products/add_product.dart';
import '../products/product_texts.dart';
import '../widgets/sheet.dart';

/// Picks one of [products] or, for `admin`, a new one (ADR-110); returns null if
/// cancelled. With [crops] those without an authorised use for them stay hidden
/// until asked for (ADR-111).
class ProductPickerDialog extends StatefulWidget {
  const ProductPickerDialog({
    required this.products,
    this.crops = const {},
    this.grown = const {},
    this.cropNames = '',
    super.key,
  });

  final List<ProductInfo> products;
  final Set<CropUse> crops;

  /// Crops this device has the authorised uses for.
  final Set<String> grown;

  /// [crops] in words.
  final String cropNames;

  @override
  State<ProductPickerDialog> createState() => _ProductPickerDialogState();
}

class _ProductPickerDialogState extends State<ProductPickerDialog> {
  var _query = '';
  var _onlyFitting = true;

  ProductFit _fit(ProductInfo p) => productFit(p, widget.crops, widget.grown);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final shown = [
      for (final p in widget.products)
        if (_query.isEmpty || p.name.toLowerCase().contains(_query))
          if (!_onlyFitting || _fit(p) != ProductFit.none) p,
    ];
    return SheetForm(
      title: Text(l10n.sprayPickProduct),
      content: SizedBox(
        width: 440,
        height: 480,
        child: Column(
          children: [
            TextField(
              autofocus: true,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: l10n.productsSearch,
                isDense: true,
              ),
              onChanged: (q) => setState(() => _query = q.trim().toLowerCase()),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: AddProductButton(onAdded: (p) => Navigator.pop(context, p)),
            ),
            if (widget.crops.isNotEmpty)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(l10n.pickFitting(widget.cropNames)),
                value: _onlyFitting,
                onChanged: (v) => setState(() => _onlyFitting = v),
              ),
            Expanded(
              child: shown.isEmpty
                  ? Center(child: Text(l10n.productsEmpty))
                  : ListView(
                      children: [
                        for (final p in shown)
                          ListTile(
                            title: Text(p.name),
                            subtitle: Text(
                              [
                                ?p.registrationNumber,
                                productKindText(l10n, p.kind),
                                ?switch (_fit(p)) {
                                  ProductFit.all => null,
                                  ProductFit.some => l10n.pickSome,
                                  ProductFit.none => l10n.pickNone,
                                  ProductFit.unknown => l10n.pickUnknown,
                                },
                              ].join(' · '),
                            ),
                            onTap: () => Navigator.pop(context, p),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
