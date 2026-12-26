import 'package:flutter/material.dart';

import '../../l10n/gen/app_localizations.dart';
import '../../spray/bbch_scales.dart';
import '../widgets/sheet.dart';
import 'treatment_choice_view.dart';

String bbchScaleText(AppLocalizations l10n, BbchScale scale) => switch (scale) {
  BbchScale.vine => l10n.bbchScaleVine,
  BbchScale.cereals => l10n.cropGroupCereals,
  BbchScale.maize => l10n.cropGroupMaize,
  BbchScale.beet => l10n.bbchScaleBeet,
  BbchScale.rape => l10n.bbchScaleRape,
  BbchScale.potato => l10n.bbchScalePotato,
  BbchScale.general => l10n.bbchScaleGeneral,
};

/// Growth stage: chosen from the list with descriptions for the crop, or typed in as
/// two digits, also where the list does not describe the code (ADR-111).
class BbchField extends StatefulWidget {
  const BbchField({
    required this.controller,
    required this.crops,
    required this.label,
    this.required = true,
    this.onChanged,
    super.key,
  });

  final TextEditingController controller;

  /// Crops of the chosen plots, the largest area first; it decides on the scale.
  final List<CropArea> crops;
  final String label;
  final bool required;

  /// Called after a choice from the list; typing goes through the form.
  final VoidCallback? onChanged;

  @override
  State<BbchField> createState() => _BbchFieldState();
}

class _BbchFieldState extends State<BbchField> {
  /// Chosen by hand; null follows the crops.
  BbchScale? _own;

  List<BbchScale> get _scales =>
      {for (final c in widget.crops) bbchScaleOf(c.code), BbchScale.general}.toList();

  BbchScale get _scale {
    final scales = _scales;
    return scales.contains(_own) ? _own! : scales.first;
  }

  Future<void> _pick() async {
    final picked = await showAppSheet<(BbchScale, String)>(
      context,
      builder: (_) =>
          _StageSheet(scales: _scales, initial: _scale, selected: widget.controller.text.trim()),
    );
    if (picked == null || !mounted) return;
    setState(() => _own = picked.$1);
    widget.controller.text = picked.$2;
    widget.onChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final small = Theme.of(context).textTheme.bodySmall;
    final code = widget.controller.text.trim();
    final valid = RegExp(r'^\d{2}$').hasMatch(code);
    final several = {for (final c in widget.crops) bbchScaleOf(c.code)}.length > 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: widget.controller,
          decoration: InputDecoration(
            labelText: widget.label,
            helperText: l10n.applBbchHint,
            suffixIcon: IconButton(
              tooltip: l10n.bbchPick,
              icon: const Icon(Icons.arrow_drop_down),
              onPressed: _pick,
            ),
          ),
          keyboardType: TextInputType.number,
          maxLength: 2,
          // Two digits need no counter.
          buildCounter: (_, {required currentLength, required isFocused, required maxLength}) =>
              null,
          validator: (v) {
            final text = (v ?? '').trim();
            if (text.isEmpty && !widget.required) return null;
            return RegExp(r'^\d{2}$').hasMatch(text) ? null : l10n.applBbchInvalid;
          },
        ),
        if (valid)
          Text(bbchText(_scale, code) ?? l10n.bbchNotListed(code, bbchScaleText(l10n, _scale))),
        if (valid || several) Text(l10n.bbchScaleLabel(bbchScaleText(l10n, _scale)), style: small),
        if (several) Text(l10n.bbchSeveral(widget.crops.first.name), style: small),
      ],
    );
  }
}

class _StageSheet extends StatefulWidget {
  const _StageSheet({required this.scales, required this.initial, required this.selected});

  final List<BbchScale> scales;
  final BbchScale initial;
  final String selected;

  @override
  State<_StageSheet> createState() => _StageSheetState();
}

class _StageSheetState extends State<_StageSheet> {
  late var _scale = widget.initial;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final headings = bbchHeadings(_scale);
    final stages = bbchStages(_scale);
    return SheetList(
      title: Text(l10n.bbchPick),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Wrap(
            spacing: 6,
            children: [
              for (final s in widget.scales)
                ChoiceChip(
                  label: Text(bbchScaleText(l10n, s)),
                  selected: s == _scale,
                  onSelected: (_) => setState(() => _scale = s),
                ),
            ],
          ),
        ),
        for (final MapEntry(key: principal, value: heading) in headings.entries)
          ExpansionTile(
            key: ValueKey((_scale, principal)),
            initiallyExpanded: widget.selected.startsWith('$principal'),
            title: Text('$principal · $heading'),
            children: [
              for (final s in stages)
                if (s.principal == principal)
                  ListTile(
                    dense: true,
                    leading: Text(s.code, style: theme.textTheme.titleMedium),
                    title: Text(s.text),
                    selected: s.code == widget.selected,
                    onTap: () => Navigator.pop(context, (_scale, s.code)),
                  ),
            ],
          ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(l10n.bbchSource, style: theme.textTheme.bodySmall),
        ),
      ],
    );
  }
}
