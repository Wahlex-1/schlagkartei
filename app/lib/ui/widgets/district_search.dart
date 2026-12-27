import 'package:flutter/material.dart';

import '../../api/plot_admin_api.dart';

/// Finds a cadastral district by its name. The hits stand below the field, not in
/// an overlay: with a screen reader in the browser, opening one moves the page in
/// the accessibility tree, and the field loses the focus after two letters.
class DistrictSearch extends StatefulWidget {
  const DistrictSearch({
    required this.search,
    required this.onSelected,
    required this.decoration,
    super.key,
  });

  final Future<List<District>> Function(String text) search;
  final ValueChanged<District> onSelected;
  final InputDecoration decoration;

  @override
  State<DistrictSearch> createState() => _DistrictSearchState();
}

class _DistrictSearchState extends State<DistrictSearch> {
  final _text = TextEditingController();
  List<District> _hits = const [];

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _changed(String value) async {
    final text = value.trim();
    var hits = const <District>[];
    if (text.length >= 2) {
      try {
        hits = await widget.search(text);
      } on Object {
        // Offline: no hits, the next letter tries again.
      }
    }
    // An answer to what is no longer in the field is dropped.
    if (mounted && _text.text == value) setState(() => _hits = hits);
  }

  void _select(District district) {
    _text.value = TextEditingValue(
      text: district.name,
      selection: TextSelection.collapsed(offset: district.name.length),
    );
    setState(() => _hits = const []);
    widget.onSelected(district);
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TextField(
        controller: _text,
        decoration: widget.decoration,
        onChanged: _changed,
        onSubmitted: (_) {
          if (_hits.isNotEmpty) _select(_hits.first);
        },
      ),
      if (_hits.isNotEmpty)
        Card(
          margin: const EdgeInsets.only(top: 4),
          clipBehavior: Clip.antiAlias,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 240),
            child: ListView(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              children: [
                for (final d in _hits)
                  ListTile(
                    title: Text(d.name),
                    subtitle: Text('${d.number} · ${d.county}'),
                    onTap: () => _select(d),
                  ),
              ],
            ),
          ),
        ),
    ],
  );
}
