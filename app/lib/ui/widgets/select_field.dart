// The one way to choose an entry from a list (ADR-121). A dropdown menu covers a
// whole phone screen when it is long, and an iPhone has no back button to leave
// it. Here the list opens as a sheet that always offers "Cancel".

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/search_text.dart';
import '../../l10n/gen/app_localizations.dart';
import 'form_parts.dart';
import 'sheet.dart';

/// An entry to choose. "None" is an entry with the value null.
class SelectOption<T> {
  const SelectOption(this.value, this.label, {this.group, this.leading});

  final T value;
  final String label;

  /// Heading above the first entry of each run with the same group; also found
  /// by the search.
  final String? group;

  /// Such as the colour of a plot group.
  final Widget? leading;
}

/// From this many entries on the list can be searched.
const _searchFrom = 12;

/// Lets one of [options] be chosen in a sheet; null when it is left without
/// choosing. [title] is usually the label of the field.
Future<SelectOption<T>?> pickOption<T>(
  BuildContext context, {
  required String title,
  required List<SelectOption<T>> options,
  T? current,
}) => showAppSheet<SelectOption<T>>(
  context,
  builder: (_) => _OptionSheet<T>(title: title, options: options, current: current),
);

/// A field of a form whose value is one entry of a list. Takes part in the check
/// of the [Form] like any other field.
class SelectField<T> extends FormField<T> {
  SelectField({
    required this.label,
    required T? value,
    required this.options,
    required this.onChanged,
    this.valueText,
    this.helper,
    this.error,
    super.validator,
    super.autovalidateMode,
    super.key,
  }) : super(initialValue: value, builder: (field) => (field as _SelectFieldState<T>)._field());

  final String label;
  final List<SelectOption<T?>> options;

  /// Null shows the value without letting it be changed.
  final ValueChanged<T?>? onChanged;

  /// Names a value that is no longer among [options], such as a machine that was
  /// switched off. It stays shown and chosen until another one is picked.
  final String? valueText;
  final String? helper;

  /// For forms that keep their errors themselves; others use [validator].
  final String? error;

  @override
  FormFieldState<T> createState() => _SelectFieldState<T>();
}

class _SelectFieldState<T> extends FormFieldState<T> {
  final _focus = FocusNode();

  @override
  SelectField<T> get widget => super.widget as SelectField<T>;

  @override
  void didUpdateWidget(SelectField<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Follows a value set from outside.
    if (oldWidget.initialValue != widget.initialValue) setValue(widget.initialValue);
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  /// The entries, and before them a chosen one that is no longer among them.
  List<SelectOption<T?>> _options(AppLocalizations l10n) => [
    if (value != null && !widget.options.any((o) => o.value == value))
      SelectOption(value, widget.valueText ?? l10n.selectMissing),
    ...widget.options,
  ];

  Future<void> _pick() async {
    // A text field left behind must not bring the keyboard back afterwards.
    _focus.requestFocus();
    final picked = await pickOption<T?>(
      context,
      title: widget.label,
      options: _options(AppLocalizations.of(context)),
      current: value,
    );
    if (picked == null || !mounted) return;
    didChange(picked.value);
    widget.onChanged?.call(picked.value);
  }

  Widget _field() => PickField(
    label: widget.label,
    value: _options(AppLocalizations.of(context)).where((o) => o.value == value).firstOrNull?.label,
    icon: Icons.arrow_drop_down,
    helper: widget.helper,
    error: widget.error ?? errorText,
    focusNode: _focus,
    maxLines: 3,
    onTap: widget.onChanged == null ? null : _pick,
  );
}

/// The same choice as a small button, above a list or an evaluation.
class SelectButton<T> extends StatelessWidget {
  const SelectButton({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.placeholder,
    this.leading,
    super.key,
  });

  /// Title of the list; the button itself shows only what is chosen.
  final String label;
  final T? value;
  final List<SelectOption<T?>> options;
  final ValueChanged<T?> onChanged;

  /// Shown while [value] is none of [options].
  final String? placeholder;
  final Widget? leading;

  Future<void> _pick(BuildContext context) async {
    final picked = await pickOption<T?>(context, title: label, options: options, current: value);
    if (picked != null && context.mounted) onChanged(picked.value);
  }

  @override
  Widget build(BuildContext context) {
    final chosen = options.where((o) => o.value == value).firstOrNull;
    return OutlinedButton(
      onPressed: () => _pick(context),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          ?leading,
          Flexible(child: Text(chosen?.label ?? placeholder ?? label)),
          const Icon(Icons.arrow_drop_down),
        ],
      ),
    );
  }
}

class _OptionSheet<T> extends StatefulWidget {
  const _OptionSheet({required this.title, required this.options, required this.current});

  final String title;
  final List<SelectOption<T>> options;
  final T? current;

  @override
  State<_OptionSheet<T>> createState() => _OptionSheetState<T>();
}

class _OptionSheetState<T> extends State<_OptionSheet<T>> {
  final _query = TextEditingController();
  final _currentRow = GlobalKey();

  bool get _searchable => widget.options.length >= _searchFrom;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final row = _currentRow.currentContext;
      if (row != null) Scrollable.ensureVisible(row, alignment: 0.4);
    });
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _choose(SelectOption<T> option) => Navigator.pop(context, option);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final query = _query.text.trim();
    final found = [
      for (final o in widget.options)
        if (query.isEmpty || matchesSearch(query, [o.label, o.group])) o,
    ];

    final rows = <Widget>[];
    String? group;
    for (final o in found) {
      if (o.group != null && o.group != group) {
        rows.add(
          Semantics(
            header: true,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
              child: Text(
                o.group!,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        );
      }
      group = o.group;
      final chosen = o.value == widget.current;
      rows.add(
        ListTile(
          key: chosen ? _currentRow : null,
          minTileHeight: 48,
          leading: o.leading,
          title: Text(o.label, style: chosen ? const TextStyle(fontWeight: FontWeight.w700) : null),
          // Not by colour alone.
          trailing: chosen ? const Icon(Icons.check) : null,
          selected: chosen,
          onTap: () => _choose(o),
        ),
      );
    }

    final list = SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows),
    );
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SheetHeader(leading: const SheetCancel(), title: Text(widget.title)),
          if (!_searchable)
            Flexible(child: list)
          else ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: TextField(
                controller: _query,
                // On phones the keyboard would hide the list at once.
                autofocus: switch (defaultTargetPlatform) {
                  TargetPlatform.macOS || TargetPlatform.windows || TargetPlatform.linux => true,
                  _ => false,
                },
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: l10n.selectSearch,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  suffixIcon: _query.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: l10n.formClear(l10n.selectSearch),
                          icon: const Icon(Icons.close),
                          onPressed: () => setState(_query.clear),
                        ),
                ),
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) {
                  if (query.isNotEmpty && found.length == 1) _choose(found.single);
                },
              ),
            ),
            // Keeps its height while the search shortens the list.
            Expanded(
              child: found.isEmpty
                  ? Align(
                      alignment: Alignment.topCenter,
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: Semantics(
                          liveRegion: true,
                          child: Text(l10n.selectNoMatch(query), textAlign: TextAlign.center),
                        ),
                      ),
                    )
                  : list,
            ),
          ],
        ],
      ),
    );
  }
}
