import 'package:flutter/material.dart';

import '../../core/time.dart';
import '../../core/units.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../products/product.dart';
import '../../stock/stock.dart';
import '../products/product_texts.dart';
import '../widgets/sheet.dart';
import 'stock_texts.dart';

enum BookingMode { purchase, giveBack, disposal, inventory }

/// Asks for one booking of [product]; returns it, or null if cancelled or nothing to book.
/// [booked] is the current stock, needed for the inventory difference.
Future<StockMovement?> showBookingDialog(
  BuildContext context, {
  required BookingMode mode,
  required ProductInfo product,
  required StockBookings bookings,
  required double booked,
}) => showAppSheet<StockMovement>(
  context,
  builder: (context) =>
      _BookingDialog(mode: mode, product: product, bookings: bookings, booked: booked),
);

/// Confirms the reversal of [movement]; returns true if confirmed.
Future<bool> confirmReversal(BuildContext context, StockMovement movement, ProductUnit unit) async {
  final l10n = AppLocalizations.of(context);
  final locale = Localizations.localeOf(context).toLanguageTag();
  final text = [
    movementKindText(l10n, movement.kind),
    signedQuantityText(l10n, movement.quantity, unit, locale),
    AppTime.formatDate(movement.ts, locale),
  ].join(' · ');
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AppAlert(
      destructive: true,
      content: Text(l10n.stockReverseConfirm(text)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l10n.stockReverse)),
      ],
    ),
  );
  return confirmed ?? false;
}

class _BookingDialog extends StatefulWidget {
  const _BookingDialog({
    required this.mode,
    required this.product,
    required this.bookings,
    required this.booked,
  });

  final BookingMode mode;
  final ProductInfo product;
  final StockBookings bookings;
  final double booked;

  @override
  State<_BookingDialog> createState() => _BookingDialogState();
}

class _BookingDialogState extends State<_BookingDialog> {
  final _form = GlobalKey<FormState>();
  final _count = TextEditingController(text: '1');
  late final _size = TextEditingController(text: _plain(widget.product.packageSize));
  final _amount = TextEditingController();
  final _price = TextEditingController();
  final _notes = TextEditingController();
  late DateTime _day = berlinToday();

  bool get _withPackages =>
      widget.mode == BookingMode.purchase || widget.mode == BookingMode.giveBack;

  static String _plain(double? value) {
    if (value == null) return '';
    final text = value == value.roundToDouble() ? value.toInt().toString() : value.toString();
    return text.replaceAll('.', ',');
  }

  @override
  void dispose() {
    for (final c in [_count, _size, _amount, _price, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _trimmed(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

  int? get _countValue => int.tryParse(_count.text.trim());

  /// Quantity in the product's unit as currently entered, null while incomplete.
  double? get _quantity {
    if (_withPackages) {
      final count = _countValue;
      final size = Units.parse(_size.text);
      return count == null || size == null ? null : roundQuantity(count * size);
    }
    return Units.parse(_amount.text);
  }

  String? _positive(String? v) {
    final value = Units.parse(v ?? '');
    return value == null || value <= 0 ? AppLocalizations.of(context).stockInvalidNumber : null;
  }

  void _save() {
    if (!(_form.currentState?.validate() ?? false)) return;
    final p = widget.product;
    final ts = AppTime.onDay(_day);
    final notes = _trimmed(_notes);
    final b = widget.bookings;
    final movement = switch (widget.mode) {
      BookingMode.purchase || BookingMode.giveBack => b.packages(
        productId: p.id,
        kind: widget.mode == BookingMode.purchase
            ? StockMovementKind.purchase
            : StockMovementKind.giveBack,
        count: _countValue,
        size: Units.parse(_size.text),
        unitPrice: _price.text.trim().isEmpty ? null : Units.parse(_price.text),
        ts: ts,
        notes: notes,
      ),
      BookingMode.disposal => b.disposal(
        productId: p.id,
        quantity: Units.parse(_amount.text)!,
        ts: ts,
        notes: notes,
      ),
      BookingMode.inventory => b.inventory(
        productId: p.id,
        counted: Units.parse(_amount.text)!,
        booked: widget.booked,
        ts: ts,
        notes: notes,
      ),
    };
    Navigator.pop(context, movement);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final unit = productUnitText(l10n, widget.product.unit);
    final quantity = _quantity;
    final title = switch (widget.mode) {
      BookingMode.purchase => l10n.stockPurchase,
      BookingMode.giveBack => l10n.stockGiveBack,
      BookingMode.disposal => l10n.stockDisposal,
      BookingMode.inventory => l10n.stockInventory,
    };
    final difference = quantity == null ? null : roundQuantity(quantity - widget.booked);

    return SheetForm(
      title: Text('$title · ${widget.product.name}'),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _form,
          onChanged: () => setState(() {}),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                OutlinedButton.icon(
                  icon: const Icon(Icons.event),
                  label: Text('${l10n.stockDate}: ${formatDate(_day, locale)}'),
                  onPressed: () async {
                    final today = berlinToday();
                    final picked = await pickDate(
                      context: context,
                      initialDate: _day,
                      firstDate: DateTime(today.year - 2),
                      lastDate: today,
                      locale: Locale(locale.split('-').first),
                    );
                    if (picked != null) {
                      setState(() => _day = DateTime.utc(picked.year, picked.month, picked.day));
                    }
                  },
                ),
                const SizedBox(height: 12),
                if (_withPackages) ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _count,
                          decoration: InputDecoration(labelText: l10n.stockPackageCount),
                          keyboardType: TextInputType.number,
                          validator: (v) => (int.tryParse(v?.trim() ?? '') ?? 0) < 1
                              ? l10n.stockInvalidCount
                              : null,
                        ),
                      ),
                      const Padding(padding: EdgeInsets.fromLTRB(12, 20, 12, 0), child: Text('×')),
                      Expanded(
                        child: TextFormField(
                          controller: _size,
                          decoration: InputDecoration(labelText: l10n.stockPackageSize(unit)),
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          validator: _positive,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.stockTotal(
                      quantity == null
                          ? '–'
                          : quantityText(quantity, widget.product.unit, l10n, locale),
                    ),
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  TextFormField(
                    controller: _price,
                    decoration: InputDecoration(labelText: l10n.stockUnitPrice(unit)),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    validator: (v) {
                      if ((v ?? '').trim().isEmpty) return null;
                      final price = Units.parse(v!);
                      return price == null || price < 0 ? l10n.stockInvalidPrice : null;
                    },
                  ),
                ] else ...[
                  if (widget.mode == BookingMode.inventory)
                    Text(
                      l10n.stockBooked(
                        quantityText(widget.booked, widget.product.unit, l10n, locale),
                      ),
                    ),
                  TextFormField(
                    controller: _amount,
                    autofocus: true,
                    decoration: InputDecoration(
                      labelText: widget.mode == BookingMode.inventory
                          ? l10n.stockCounted(unit)
                          : l10n.stockAmount(unit),
                    ),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    validator: widget.mode == BookingMode.inventory
                        ? (v) {
                            final value = Units.parse(v ?? '');
                            return value == null || value < 0 ? l10n.stockInvalidNumber : null;
                          }
                        : _positive,
                  ),
                  if (widget.mode == BookingMode.inventory && difference != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      difference == 0
                          ? l10n.stockNoDifference
                          : l10n.stockDifference(
                              signedQuantityText(l10n, difference, widget.product.unit, locale),
                            ),
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ],
                ],
                TextFormField(
                  controller: _notes,
                  decoration: InputDecoration(labelText: l10n.stockNotes),
                  minLines: 1,
                  maxLines: 3,
                  maxLength: 2000,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(onPressed: _save, child: Text(l10n.stockBook)),
      ],
    );
  }
}
