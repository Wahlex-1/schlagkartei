import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../fertilising/fertilising_api.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../products/product.dart';
import '../products/add_product.dart';
import '../widgets/sheet.dart';
import 'fert_settings_screens.dart';
import 'fert_texts.dart';

/// Choice of a fertiliser; `admin` can add a new one without leaving the form, from
/// the RLP list or an own one (ADR-110). It is chosen at once, also before the lists
/// have caught up with it.
class FertiliserField extends ConsumerStatefulWidget {
  const FertiliserField({
    required this.options,
    required this.value,
    required this.onChanged,
    super.key,
  });

  final List<ProductInfo> options;

  /// Id of the chosen fertiliser.
  final String? value;
  final ValueChanged<ProductInfo> onChanged;

  @override
  ConsumerState<FertiliserField> createState() => _FertiliserFieldState();
}

class _FertiliserFieldState extends ConsumerState<FertiliserField> {
  final _added = <ProductInfo>[];
  var _busy = false;
  String? _error;

  Future<void> _add({required bool catalog}) async {
    final l10n = AppLocalizations.of(context);
    final api = ref.read(fertilisingApiProvider);
    if (api == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    Fertiliser? saved;
    try {
      // Says at once that there is no connection, not after everything was typed in.
      final have = {
        for (final f in await api.fertilisers())
          if (f.active) f.name,
      };
      final list = catalog ? (await api.catalog()).fertilisers : const <CatalogFertiliser>[];
      if (!mounted) return;
      setState(() => _busy = false);
      if (catalog) {
        final names = await showAppSheet<List<String>>(
          context,
          builder: (_) => CatalogPicker(
            single: true,
            fertilisers: [
              for (final f in list)
                if (!have.contains(f.name)) f,
            ],
          ),
        );
        if (names != null && names.isNotEmpty) saved = (await api.addFromCatalog(names)).first;
      } else {
        saved = await showAppSheet<Fertiliser>(
          context,
          builder: (_) => const FertiliserForm(fertiliser: null),
        );
      }
    } on Object catch (e) {
      if (mounted) setState(() => _error = addProductErrorText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (saved == null || !mounted) return;
    final product = saved.toProduct();
    setState(() => _added.add(product));
    refreshFertilising(ref);
    refreshProducts(ref);
    widget.onChanged(product);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final known = {for (final p in widget.options) p.id};
    final options = [
      ...widget.options,
      for (final p in _added)
        if (!known.contains(p.id)) p,
    ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<String>(
          // The field keeps its own value: built anew when another one is set from here.
          key: ValueKey(widget.value),
          initialValue: options.any((p) => p.id == widget.value) ? widget.value : null,
          isExpanded: true,
          decoration: InputDecoration(labelText: l10n.fertFertiliser),
          items: [for (final p in options) DropdownMenuItem(value: p.id, child: Text(p.name))],
          validator: (v) => v == null ? l10n.fertFertiliserRequired : null,
          onChanged: (v) {
            final chosen = options.where((p) => p.id == v).firstOrNull;
            if (chosen != null) widget.onChanged(chosen);
          },
        ),
        AddNewButton(
          busy: _busy,
          error: _error,
          choices: [
            (Icons.library_add_outlined, l10n.fertFromCatalog, () => _add(catalog: true)),
            (Icons.edit_outlined, l10n.fertFertiliserAdd, () => _add(catalog: false)),
          ],
        ),
      ],
    );
  }
}
