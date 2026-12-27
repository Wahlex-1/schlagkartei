import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/api_exception.dart';
import '../../api/product_admin_api.dart';
import '../../auth/auth_controller.dart';
import '../../core/units.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../products/product.dart';
import '../../sync/server_features.dart';
import '../messages.dart';
import '../widgets/form_parts.dart';
import '../widgets/sheet.dart';
import 'product_texts.dart';

String productErrorText(AppLocalizations l10n, Object error) => switch (error) {
  ApiException(code: 'product_exists') => l10n.productExists,
  ApiException(code: 'version_conflict') => l10n.productVersionConflict,
  _ => errorText(l10n, error),
};

/// Creates an own product (fertiliser, other, or plant protection outside the BVL data).
/// Returns the new product, or null if cancelled.
Future<ProductInfo?> showManualProductDialog(BuildContext context, ProductAdminApi api) =>
    showAppSheet<ProductInfo>(context, builder: (context) => _ProductDialog(api: api));

/// `admin` edits name, unit, density and notes, then the lists read it again.
Future<void> editProduct(
  BuildContext context,
  WidgetRef ref,
  ProductInfo product, {
  bool focusDensity = false,
}) async {
  final services = ref.read(servicesProvider);
  if (services == null) return;
  final l10n = AppLocalizations.of(context);
  final saved = await showAppSheet<ProductInfo>(
    context,
    builder: (_) =>
        _ProductDialog(api: services.productAdmin, product: product, focusDensity: focusDensity),
  );
  if (saved == null) return;
  try {
    await services.products.refresh();
    await services.scheduler?.runNow();
    if (context.mounted) showSnack(context, l10n.saved);
  } on Object catch (e) {
    if (context.mounted) showSnack(context, productErrorText(l10n, e));
  }
}

/// Whether the amounts of this fertiliser stay without stock and cost for want of
/// its density (ADR-110).
bool densityMissing(ProductInfo p) =>
    p.kind == ProductKind.fertilizer && p.unit == ProductUnit.l && p.densityKgPerL == null;

/// Says that kg of [product] cannot be converted; `admin` can enter the density here.
class DensityNotice extends ConsumerWidget {
  const DensityNotice({required this.product, super.key});

  final ProductInfo product;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final isAdmin = ref.watch(servicesProvider)?.session.isAdmin ?? false;
    return FieldNotice(
      product.unit == ProductUnit.pcs ? l10n.productPiecesNoStock : l10n.productDensityMissing,
      action: isAdmin && densityMissing(product)
          ? TextButton(
              onPressed: () => editProduct(context, ref, product, focusDensity: true),
              child: Text(l10n.productDensityEnter),
            )
          : null,
    );
  }
}

class _ProductDialog extends ConsumerStatefulWidget {
  const _ProductDialog({required this.api, this.product, this.focusDensity = false});

  final ProductAdminApi api;
  final ProductInfo? product;
  final bool focusDensity;

  @override
  ConsumerState<_ProductDialog> createState() => _ProductDialogState();
}

class _ProductDialogState extends ConsumerState<_ProductDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.product?.name);
  late final _registration = TextEditingController(text: widget.product?.registrationNumber);
  late final _manufacturer = TextEditingController(text: widget.product?.manufacturer);
  late final _notes = TextEditingController(text: widget.product?.notes);
  late final _packageSize = TextEditingController(
    text: widget.product?.packageSize
        ?.toString()
        .replaceFirst(RegExp(r'\.0$'), '')
        .replaceAll('.', ','),
  );
  late final _density = TextEditingController(
    text: plainNumber(widget.product?.densityKgPerL, digits: 3),
  );
  late var _kind = widget.product?.kind ?? ProductKind.fertilizer;
  late var _unit = widget.product?.unit ?? ProductUnit.kg;
  var _busy = false;

  bool get _editing => widget.product != null;

  /// Fertiliser in litres is planned in kg: its density converts it (ADR-110).
  bool get _withDensity =>
      _kind == ProductKind.fertilizer &&
      _unit == ProductUnit.l &&
      (ref.read(serverFeaturesProvider).value?.contains(ServerFeature.materialCosts) ?? false);

  @override
  void dispose() {
    _name.dispose();
    _registration.dispose();
    _manufacturer.dispose();
    _notes.dispose();
    _packageSize.dispose();
    _density.dispose();
    super.dispose();
  }

  String? _trimmed(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final product = widget.product;
      final saved = product == null
          ? await widget.api.create(
              kind: _kind,
              name: _name.text.trim(),
              unit: _unit,
              packageSize: Units.parse(_packageSize.text),
              densityKgPerL: _withDensity ? Units.parse(_density.text) : null,
              registrationNumber: _trimmed(_registration),
              manufacturer: _trimmed(_manufacturer),
              notes: _trimmed(_notes),
            )
          : await widget.api.update(product.id, product.version, {
              'name': _name.text.trim(),
              'unit': _unit.name,
              'package_size': Units.parse(_packageSize.text),
              if (_withDensity) 'density_kg_per_l': Units.parse(_density.text),
              'manufacturer': _trimmed(_manufacturer),
              'notes': _trimmed(_notes),
            });
      if (mounted) Navigator.pop(context, saved);
    } on Object catch (e) {
      if (mounted) showSheetError(context, productErrorText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final fromBvl = widget.product?.isFromBvl ?? false;
    ref.watch(serverFeaturesProvider);
    return SheetForm(
      title: Text(_editing ? l10n.productEdit : l10n.productAddManual),
      content: SizedBox(
        width: 480,
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!_editing) ...[
                  Text(l10n.productKind, style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 4),
                  SegmentedButton<ProductKind>(
                    segments: [
                      for (final k in ProductKind.values)
                        ButtonSegment(value: k, label: Text(productKindText(l10n, k))),
                    ],
                    selected: {_kind},
                    onSelectionChanged: (v) => setState(() => _kind = v.single),
                  ),
                  const SizedBox(height: 12),
                ],
                TextFormField(
                  controller: _name,
                  decoration: InputDecoration(labelText: l10n.productName),
                  maxLength: 200,
                  buildCounter: counterNearLimit,
                  validator: (v) => (v ?? '').trim().isEmpty ? l10n.productNameRequired : null,
                ),
                if (!_editing && _kind == ProductKind.ppp) ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _registration,
                    decoration: InputDecoration(labelText: l10n.productRegistrationNumber),
                    maxLength: 16,
                    buildCounter: counterNearLimit,
                    // Mandatory record field (docs/SPEC.md §8, CLAUDE.md rule 8).
                    validator: (v) =>
                        (v ?? '').trim().isEmpty ? l10n.productRegistrationRequired : null,
                  ),
                ],
                if (!fromBvl) ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _manufacturer,
                    decoration: InputDecoration(labelText: l10n.productManufacturer),
                    maxLength: 200,
                    buildCounter: counterNearLimit,
                  ),
                ],
                const SizedBox(height: 16),
                Text(l10n.productUnit, style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 4),
                SegmentedButton<ProductUnit>(
                  segments: [
                    for (final u in ProductUnit.values)
                      ButtonSegment(value: u, label: Text(productUnitText(l10n, u))),
                  ],
                  selected: {_unit},
                  onSelectionChanged: (v) => setState(() => _unit = v.single),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _packageSize,
                  decoration: InputDecoration(
                    labelText: l10n.productPackageSize(productUnitText(l10n, _unit)),
                    helperText: l10n.productPackageSizeHint,
                  ),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  validator: (v) {
                    if ((v ?? '').trim().isEmpty) return null;
                    final size = Units.parse(v!);
                    return size == null || size <= 0 ? l10n.stockInvalidNumber : null;
                  },
                ),
                if (_withDensity) ...[
                  const SizedBox(height: 12),
                  DensityField(controller: _density, autofocus: widget.focusDensity),
                ],
                const SizedBox(height: 12),
                TextFormField(
                  controller: _notes,
                  decoration: InputDecoration(labelText: l10n.productNotes),
                  minLines: 1,
                  maxLines: 4,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(onPressed: _busy ? null : _save, child: Text(l10n.save)),
      ],
    );
  }
}

/// Density of a fertiliser kept in litres, optional (ADR-110).
class DensityField extends StatelessWidget {
  const DensityField({required this.controller, this.autofocus = false, super.key});

  final TextEditingController controller;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return TextFormField(
      controller: controller,
      autofocus: autofocus,
      decoration: InputDecoration(
        labelText: l10n.productDensity,
        helperText: l10n.productDensityHint,
        helperMaxLines: 3,
      ),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      validator: (v) {
        if ((v ?? '').trim().isEmpty) return null;
        final value = Units.parse(v!);
        // The server's limits: beyond them it is a typo, such as 1280 for 1.28.
        return value == null || value < 0.1 || value > 10 ? l10n.stockInvalidNumber : null;
      },
    );
  }
}
