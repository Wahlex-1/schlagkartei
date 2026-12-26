import 'dart:async';

import 'package:flutter/material.dart';

import '../../api/plot_admin_api.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/crop_catalog.dart';
import '../widgets/sheet.dart';

/// A crop as stored with a plot: EPPO code and German name.
typedef PickedCrop = ({String code, String name});

String cropGroupText(AppLocalizations l10n, CropGroup group) => switch (group) {
  CropGroup.cereals => l10n.cropGroupCereals,
  CropGroup.maize => l10n.cropGroupMaize,
  CropGroup.rootCrops => l10n.cropGroupRootCrops,
  CropGroup.oilseeds => l10n.cropGroupOilseeds,
  CropGroup.legumes => l10n.cropGroupLegumes,
  CropGroup.forage => l10n.cropGroupForage,
  CropGroup.other => l10n.cropGroupOther,
};

/// Opens the searchable crop list; null when cancelled. [searchBvl] looks up what the
/// list lacks on the server.
Future<PickedCrop?> pickCrop(
  BuildContext context, {
  required Future<List<BvlCropHit>> Function(String query) searchBvl,
}) => showAppSheet<PickedCrop>(context, builder: (_) => _CropSheet(searchBvl: searchBvl));

class _CropSheet extends StatefulWidget {
  const _CropSheet({required this.searchBvl});

  final Future<List<BvlCropHit>> Function(String query) searchBvl;

  @override
  State<_CropSheet> createState() => _CropSheetState();
}

class _CropSheetState extends State<_CropSheet> {
  var _query = '';
  var _more = const <BvlCropHit>[];
  var _failed = false;
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _search(String text) {
    final query = text.trim();
    setState(() {
      _query = query;
      _more = const [];
      _failed = false;
    });
    _debounce?.cancel();
    if (query.length < 2) return;
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      try {
        final found = await widget.searchBvl(query);
        if (mounted && query == _query) setState(() => _more = found);
      } on Object {
        // Offline or a server without the search: the list itself still works.
        if (mounted && query == _query) setState(() => _failed = true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final found = searchCrops(_query);
    final listed = {for (final c in arableCrops) c.code};
    final more = [
      for (final c in _more)
        if (!listed.contains(c.code)) c,
    ];
    Widget header(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Text(text, style: Theme.of(context).textTheme.labelLarge),
    );
    Widget tile(String code, String name) => ListTile(
      title: Text(name),
      trailing: Text(code, style: Theme.of(context).textTheme.bodySmall),
      onTap: () => Navigator.pop(context, (code: code, name: name)),
    );
    return SheetList(
      title: Text(l10n.plotCropName),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: l10n.cropSearch,
            ),
            onChanged: _search,
          ),
        ),
        for (final group in CropGroup.values)
          if (found.any((c) => c.group == group)) ...[
            header(cropGroupText(l10n, group)),
            for (final c in found)
              if (c.group == group) tile(c.code, c.name),
          ],
        if (more.isNotEmpty) ...[
          header(l10n.cropSearchBvl),
          for (final c in more) tile(c.code, c.name),
        ],
        if (_failed)
          ListTile(leading: const Icon(Icons.cloud_off), title: Text(l10n.cropSearchBvlFailed)),
        if (found.isEmpty && more.isEmpty && !_failed && _query.isNotEmpty)
          ListTile(title: Text(l10n.cropSearchNone)),
      ],
    );
  }
}

/// A form field that opens the crop list.
class CropField extends StatelessWidget {
  const CropField({
    required this.value,
    required this.searchBvl,
    required this.onChanged,
    this.helper,
    this.error,
    super.key,
  });

  final PickedCrop? value;
  final Future<List<BvlCropHit>> Function(String query) searchBvl;
  final ValueChanged<PickedCrop> onChanged;
  final String? helper;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return InkWell(
      onTap: () async {
        final picked = await pickCrop(context, searchBvl: searchBvl);
        if (picked != null) onChanged(picked);
      },
      child: InputDecorator(
        isEmpty: value == null,
        decoration: InputDecoration(
          labelText: l10n.plotCropName,
          helperText: helper,
          helperMaxLines: 3,
          errorText: error,
          suffixIcon: const Icon(Icons.search),
        ),
        child: value == null ? null : Text('${value!.name} (${value!.code})'),
      ),
    );
  }
}
