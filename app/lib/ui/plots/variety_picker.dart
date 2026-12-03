import 'package:flutter/material.dart';

import '../../api/plot_admin_api.dart';
import '../../l10n/gen/app_localizations.dart';
import '../widgets/sheet.dart';
import 'plot_layers.dart';

/// One line in the variety list: the farm's own ([id] set) or one of the known ones.
class VarietyOption {
  const VarietyOption({
    required this.name,
    required this.isRed,
    this.id,
    this.otherNames = const [],
  });

  final String? id;
  final String name;
  final bool isRed;
  final List<String> otherNames;

  bool get own => id != null;
}

/// What was picked: no variety, a listed one or a new one typed in.
sealed class VarietyChoice {
  const VarietyChoice();
}

class NoVariety extends VarietyChoice {
  const NoVariety();
}

class PickedVariety extends VarietyChoice {
  const PickedVariety(this.option);

  final VarietyOption option;
}

String _norm(String text) => text.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

/// The farm's active varieties (and [current]) first, then the known ones it lacks;
/// each with its other names, so that "Pinot" finds Spätburgunder as well.
List<VarietyOption> varietyOptions(
  List<Variety> farm,
  List<CatalogueVariety> catalogue, {
  String? current,
}) {
  final byId = {
    for (final c in catalogue)
      if (c.varietyId != null) c.varietyId!: c,
  };
  final own = [
    for (final v in farm)
      if (v.active || v.id == current)
        VarietyOption(
          id: v.id,
          name: v.name,
          isRed: v.isRed,
          otherNames: [
            if (byId[v.id] case final c?)
              for (final n in [c.name, ...c.otherNames])
                if (_norm(n) != _norm(v.name)) n,
          ],
        ),
  ]..sort((a, b) => _norm(a.name).compareTo(_norm(b.name)));
  final ownNames = {for (final v in farm) _norm(v.name)};
  final more = [
    for (final c in catalogue)
      if (c.varietyId == null && !ownNames.contains(_norm(c.name)))
        VarietyOption(name: c.name, isRed: c.isRed, otherNames: c.otherNames),
  ];
  return [...own, ...more];
}

/// Options whose name or other names contain [query]; all for an empty query.
List<VarietyOption> filterVarieties(List<VarietyOption> options, String query) {
  final q = _norm(query);
  if (q.isEmpty) return options;
  return [
    for (final o in options)
      if ([o.name, ...o.otherNames].any((n) => _norm(n).contains(q))) o,
  ];
}

/// Opens the searchable list; null when cancelled.
Future<VarietyChoice?> pickVariety(BuildContext context, List<VarietyOption> options) =>
    showAppSheet<VarietyChoice>(context, builder: (_) => _VarietySheet(options: options));

class _VarietySheet extends StatefulWidget {
  const _VarietySheet({required this.options});

  final List<VarietyOption> options;

  @override
  State<_VarietySheet> createState() => _VarietySheetState();
}

class _VarietySheetState extends State<_VarietySheet> {
  var _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final found = filterVarieties(widget.options, _query);
    final own = found.where((o) => o.own).toList();
    final more = found.where((o) => !o.own).toList();
    final typed = _query.trim().replaceAll(RegExp(r'\s+'), ' ');
    final exact = widget.options.any(
      (o) => [o.name, ...o.otherNames].any((n) => _norm(n) == _norm(typed)),
    );
    Widget tile(VarietyOption o) => ListTile(
      leading: Icon(Icons.circle, size: 14, color: o.isRed ? redVarietyColor : whiteVarietyColor),
      title: Text(o.name),
      subtitle: o.otherNames.isEmpty ? null : Text(o.otherNames.join(', ')),
      onTap: () => Navigator.pop(context, PickedVariety(o)),
    );
    Widget header(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Text(text, style: Theme.of(context).textTheme.labelLarge),
    );
    Widget create(bool red) => ListTile(
      leading: const Icon(Icons.add),
      title: Text(red ? l10n.plotVarietyNewRed(typed) : l10n.plotVarietyNewWhite(typed)),
      onTap: () => Navigator.pop(context, PickedVariety(VarietyOption(name: typed, isRed: red))),
    );
    return SheetList(
      title: Text(l10n.plotVariety),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            autofocus: true,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: l10n.plotVarietySearch,
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        if (typed.isEmpty)
          ListTile(
            leading: const Icon(Icons.block),
            title: Text(l10n.plotVarietyNone),
            onTap: () => Navigator.pop(context, const NoVariety()),
          ),
        if (own.isNotEmpty) ...[header(l10n.plotVarietyOwn), ...own.map(tile)],
        if (more.isNotEmpty) ...[header(l10n.plotVarietyMore), ...more.map(tile)],
        if (typed.isNotEmpty && !exact) ...[create(false), create(true)],
      ],
    );
  }
}
