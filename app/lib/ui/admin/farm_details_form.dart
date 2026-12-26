import 'package:flutter/material.dart';

import '../../l10n/gen/app_localizations.dart';
import '../widgets/form_parts.dart';

/// Name, address and Betriebsleitung of the farm (ADR-041, no Betriebsnummer since ADR-070,
/// Betriebsleitung as the person responsible since ADR-076), as entered on the farm screen
/// and on the first sign-in (ADR-061).
class FarmDetailsForm {
  final name = TextEditingController();
  final address = TextEditingController();
  final manager = TextEditingController();

  late final _fields = {'name': name, 'address': address, 'manager': manager};

  /// Fills the fields from the server's `details`; older servers send no manager.
  void fill(Map<String, dynamic> details) {
    for (final MapEntry(:key, :value) in _fields.entries) {
      value.text = details[key] as String? ?? '';
    }
  }

  /// The `details` to save; with [keep], an empty field keeps the stored value.
  Map<String, String> toJson({Map<String, dynamic>? keep}) => {
    for (final MapEntry(:key, :value) in _fields.entries)
      key: switch (value.text.trim()) {
        '' when keep != null => keep[key] as String? ?? '',
        final text => text,
      },
  };

  List<Widget> fields(AppLocalizations l10n) => [
    TextField(
      controller: name,
      maxLength: 200,
      buildCounter: counterNearLimit,
      decoration: InputDecoration(labelText: l10n.farmName),
    ),
    TextField(
      controller: address,
      maxLength: 500,
      buildCounter: counterNearLimit,
      minLines: 2,
      maxLines: 4,
      decoration: InputDecoration(labelText: l10n.farmAddress),
    ),
    TextField(
      controller: manager,
      maxLength: 200,
      buildCounter: counterNearLimit,
      decoration: InputDecoration(labelText: l10n.farmManager, helperText: l10n.farmManagerHint),
    ),
  ];

  void dispose() {
    for (final c in _fields.values) {
      c.dispose();
    }
  }
}
