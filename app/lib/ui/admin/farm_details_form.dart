import 'package:flutter/material.dart';

import '../../l10n/gen/app_localizations.dart';

/// Name, address and farm number of the farm (ADR-041), as entered on the
/// farm screen and on the first sign-in (ADR-061).
class FarmDetailsForm {
  final name = TextEditingController();
  final address = TextEditingController();
  final number = TextEditingController();

  static const _keys = ('name', 'address', 'farm_number');

  /// Fills the fields from the server's `details`.
  void fill(Map<String, dynamic> details) {
    name.text = details[_keys.$1] as String;
    address.text = details[_keys.$2] as String;
    number.text = details[_keys.$3] as String;
  }

  /// The `details` to save; with [keep], an empty field keeps the stored value.
  Map<String, String> toJson({Map<String, dynamic>? keep}) {
    String value(TextEditingController c, String key) {
      final text = c.text.trim();
      return text.isEmpty && keep != null ? keep[key] as String : text;
    }

    return {
      _keys.$1: value(name, _keys.$1),
      _keys.$2: value(address, _keys.$2),
      _keys.$3: value(number, _keys.$3),
    };
  }

  List<Widget> fields(AppLocalizations l10n) => [
    TextField(
      controller: name,
      maxLength: 200,
      decoration: InputDecoration(labelText: l10n.farmName),
    ),
    TextField(
      controller: address,
      maxLength: 500,
      minLines: 2,
      maxLines: 4,
      decoration: InputDecoration(labelText: l10n.farmAddress),
    ),
    TextField(
      controller: number,
      maxLength: 50,
      decoration: InputDecoration(labelText: l10n.farmNumber),
    ),
  ];

  void dispose() {
    name.dispose();
    address.dispose();
    number.dispose();
  }
}
