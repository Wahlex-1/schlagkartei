// The parts of every form (ADR-118, ADR-119): titled blocks in the order one
// thinks in, rare details folded, errors at their field, and saving goes to the
// first one.

import 'package:flutter/material.dart';

import '../../l10n/gen/app_localizations.dart';
import '../day_text.dart';
import '../products/product_texts.dart';
import '../theme.dart';
import 'app_page.dart';
import 'readable.dart';
import 'sheet.dart';

/// The body of a form page. Every field exists at all times, also those out of
/// view: in a lazy list a field scrolled away is neither checked nor kept.
class FormBody extends StatelessWidget {
  const FormBody({required this.children, this.bottom, super.key});

  final List<Widget> children;

  /// An action that has to stay in reach, such as starting work with gloves on.
  /// A form that is saved ends with [SaveAtEnd] instead.
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final fields = SingleChildScrollView(
      padding: Readable.padding(
        context,
        EdgeInsets.fromLTRB(
          16,
          16,
          16,
          24 + (bottom == null ? MediaQuery.paddingOf(context).bottom : 0),
        ),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
    );
    if (bottom == null) return fields;
    return Column(
      children: [
        Expanded(child: fields),
        const Divider(height: 0.5),
        SafeArea(
          top: false,
          child: Padding(
            padding: Readable.padding(
              context,
              const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            ),
            child: SizedBox(width: double.infinity, child: bottom),
          ),
        ),
      ],
    );
  }
}

/// A titled block of related fields with even room between them.
class FormSection extends StatelessWidget {
  const FormSection({required this.children, this.title, this.hint, this.trailing, super.key});

  final String? title;

  /// Only where the title does not say enough.
  final String? hint;

  /// Beside the title, usually the button that adds something to the block.
  final Widget? trailing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null)
            // The button goes below the title where both do not fit side by side.
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    title!,
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                ?trailing,
              ],
            ),
          if (hint != null)
            Padding(padding: const EdgeInsets.only(top: 2), child: FieldNote(hint!)),
          if (title != null || hint != null) const SizedBox(height: 10),
          ...spaced(children),
        ],
      ),
    );
  }
}

/// A line that explains the field above it, or says what is wrong with it.
class FieldNote extends StatelessWidget {
  const FieldNote(this.text, {this.error = false, super.key});

  final String text;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      style: theme.textTheme.bodySmall?.copyWith(
        color: error ? theme.colorScheme.error : theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}

/// Something to know about the field above that does not keep from saving.
class FieldNotice extends StatelessWidget {
  const FieldNotice(this.text, {this.action, super.key});

  final String text;

  /// The direct way to put it right.
  final Widget? action;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber, size: 18, color: Theme.of(context).colorScheme.error),
          const SizedBox(width: 6),
          Expanded(child: Text(text)),
        ],
      ),
      ?action,
    ],
  );
}

/// Something required that is no field, such as at least one plot: its error
/// stands below [child] and takes part in the check of the [Form].
class FieldCheck extends StatelessWidget {
  const FieldCheck({required this.error, this.child, this.always = false, super.key});

  /// What is missing or wrong now; null when all is well.
  final String? error;

  /// Shown at once, not only after the attempt to save.
  final bool always;
  final Widget? child;

  @override
  Widget build(BuildContext context) => FormField<void>(
    validator: (_) => error,
    builder: (field) {
      final scheme = Theme.of(context).colorScheme;
      final text = error;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ?child,
          if (text != null && (always || field.hasError))
            Padding(
              padding: EdgeInsets.only(top: child == null ? 0 : 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.error_outline, size: 18, color: scheme.error),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(text, style: TextStyle(color: scheme.error)),
                  ),
                ],
              ),
            ),
        ],
      );
    },
  );
}

/// "More details": rarely used, optional fields, folded away. Starts open when
/// one of them holds a value; [checkForm] and
/// [showFirstError] open it for an error.
/// Never put something required in here without an error that opens it.
class MoreFields extends StatefulWidget {
  const MoreFields({
    required this.children,
    required this.contents,
    this.hasValue = false,
    this.title,
    super.key,
  });

  final List<Widget> children;

  /// What is inside, e.g. "Title, priority, note"; shown while folded.
  final String contents;

  /// Whether a field inside holds something when the form opens.
  final bool hasValue;

  /// Instead of "More details".
  final String? title;

  @override
  State<MoreFields> createState() => MoreFieldsState();
}

class MoreFieldsState extends State<MoreFields> {
  late var _open = widget.hasValue;

  bool get isOpen => _open;

  void open() {
    if (!_open) setState(() => _open = true);
  }

  @override
  void didUpdateWidget(MoreFields oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A value that arrives later must not stay hidden.
    if (widget.hasValue && !oldWidget.hasValue) _open = true;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Material(
        color: AppTheme.groupedCell(context),
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              expanded: _open,
              child: ListTile(
                minTileHeight: 52,
                shape: const RoundedRectangleBorder(),
                title: Text(
                  widget.title ?? AppLocalizations.of(context).formMore,
                  style: theme.textTheme.titleMedium,
                ),
                subtitle: _open ? null : FieldNote(widget.contents),
                trailing: Icon(_open ? Icons.expand_less : Icons.expand_more),
                onTap: () => setState(() => _open = !_open),
              ),
            ),
            // Kept while folded, so its fields keep their input and are checked.
            Offstage(
              offstage: !_open,
              child: ExcludeFocus(
                excluding: !_open,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: spaced(widget.children),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Opens the folds that hide the fields in [wrong], scrolls to the first of them
/// and says how many there are. The one way every form deals with errors.
void _showErrors(BuildContext context, List<BuildContext> wrong) {
  MoreFieldsState? fold(BuildContext c) => c.findAncestorStateOfType<MoreFieldsState>();
  double top(BuildContext c) {
    // A folded field has no place of its own; its fold stands for it.
    final hidden = fold(c);
    final at = hidden != null && !hidden.isOpen ? hidden.context : c;
    return (at.findRenderObject()! as RenderBox).localToGlobal(Offset.zero).dy;
  }

  final first = wrong.reduce((a, b) => top(b) < top(a) ? b : a);
  for (final c in wrong) {
    fold(c)?.open();
  }
  WidgetsBinding.instance
    ..addPostFrameCallback((_) {
      if (!first.mounted) return;
      Scrollable.ensureVisible(
        first,
        alignment: 0.15,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    })
    ..ensureVisualUpdate();
  // Behind an open sheet nobody would see the bar; there the fields are close.
  if (ModalRoute.of(context) is PopupRoute) return;
  ScaffoldMessenger.maybeOf(context)
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).formCheck(wrong.length))));
}

/// Checks a [Form]; if something is wrong, shows the first error. True when it
/// may be saved.
bool checkForm(BuildContext context, GlobalKey<FormState> form) {
  final state = form.currentState;
  if (state == null) return false;
  final wrong = state.validateGranularly();
  if (wrong.isEmpty) return true;
  _showErrors(context, [for (final f in wrong) f.context]);
  return false;
}

/// The same for forms that keep their errors themselves: whether any of the
/// fields is wrong.
bool showFirstError(BuildContext context, Map<GlobalKey, bool> errors) {
  final wrong = [
    for (final MapEntry(key: field, value: wrong) in errors.entries)
      if (wrong) ?field.currentContext,
  ];
  if (wrong.isNotEmpty) _showErrors(context, wrong);
  return errors.containsValue(true);
}

/// A field whose value is chosen elsewhere: a day, plots, a variety. For one
/// entry of a list use `SelectField`.
class PickField extends StatelessWidget {
  const PickField({
    required this.label,
    required this.value,
    required this.onTap,
    this.icon = Icons.event,
    this.onClear,
    this.helper,
    this.error,
    this.maxLines,
    this.focusNode,
    super.key,
  });

  final String label;

  /// Null shows the label in place of a value.
  final String? value;
  final IconData icon;

  /// Null shows the value without letting it be changed.
  final VoidCallback? onTap;

  /// Set where the choice may be taken back.
  final VoidCallback? onClear;
  final String? helper;
  final String? error;

  /// Longer values end in "…"; null shows them in full.
  final int? maxLines;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final clear = value == null ? null : onClear;
    return Semantics(
      button: onTap != null,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        focusNode: focusNode,
        onTap: onTap,
        child: InputDecorator(
          isEmpty: value == null,
          decoration: InputDecoration(
            labelText: label,
            helperText: helper,
            errorText: error,
            enabled: onTap != null,
            suffixIcon: clear == null
                ? (onTap == null ? null : Icon(icon))
                : IconButton(
                    tooltip: l10n.formClear(label),
                    icon: const Icon(Icons.close),
                    onPressed: clear,
                  ),
          ),
          child: value == null
              ? null
              : Text(
                  value!,
                  maxLines: maxLines,
                  overflow: maxLines == null ? null : TextOverflow.ellipsis,
                ),
        ),
      ),
    );
  }
}

/// A calendar day as UTC midnight, "Today" and the like in words.
class DateField extends StatelessWidget {
  const DateField({
    required this.label,
    required this.value,
    required this.first,
    required this.last,
    required this.onChanged,
    this.onClear,
    this.helper,
    this.error,
    super.key,
  });

  final String label;
  final DateTime? value;
  final DateTime first;
  final DateTime last;

  /// Null shows the day without letting it be changed.
  final ValueChanged<DateTime>? onChanged;
  final VoidCallback? onClear;
  final String? helper;
  final String? error;

  Future<void> _pick(BuildContext context) async {
    final initial = value ?? berlinToday();
    final picked = await pickDate(
      context: context,
      initialDate: DateTime(initial.year, initial.month, initial.day),
      firstDate: DateTime(first.year, first.month, first.day),
      lastDate: DateTime(last.year, last.month, last.day),
      locale: Locale(Localizations.localeOf(context).languageCode),
    );
    if (picked != null) onChanged!(DateTime.utc(picked.year, picked.month, picked.day));
  }

  @override
  Widget build(BuildContext context) => PickField(
    label: label,
    value: switch (value) {
      final day? => longDay(
        AppLocalizations.of(context),
        day,
        Localizations.localeOf(context).toLanguageTag(),
      ),
      null => null,
    },
    icon: Icons.event,
    helper: helper,
    error: error,
    onTap: onChanged == null ? null : () => _pick(context),
    onClear: onChanged == null ? null : onClear,
  );
}

/// Fields side by side while each keeps [minWidth], else one below the other.
class FieldRow extends StatelessWidget {
  const FieldRow({required this.children, this.minWidth = 165, super.key});

  final List<Widget> children;
  final double minWidth;

  /// For names chosen from a list, e.g. machines: one below the other on phones.
  static const nameWidth = 210.0;

  static const _gap = 12.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final each = (constraints.maxWidth - _gap * (children.length - 1)) / children.length;
      // Large text needs more room.
      if (each < MediaQuery.textScalerOf(context).scale(minWidth)) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, c) in children.indexed) ...[if (i > 0) const SizedBox(height: _gap), c],
          ],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (i, c) in children.indexed) ...[
            if (i > 0) const SizedBox(width: _gap),
            Expanded(child: c),
          ],
        ],
      );
    },
  );
}

/// Adds a part to a form: over the full width while there is none, else as a
/// quiet button next to the title of its [FormSection].
class AddPartButton extends StatelessWidget {
  const AddPartButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    required this.empty,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool empty;

  @override
  Widget build(BuildContext context) => empty
      ? OutlinedButton.icon(onPressed: onPressed, icon: Icon(icon), label: Text(label))
      : TextButton.icon(onPressed: onPressed, icon: Icon(icon), label: Text(label));
}

/// "Save" once more at the end of a long form on the phone; next to the sidebar
/// the one at the top is always in view.
class SaveAtEnd extends StatelessWidget {
  const SaveAtEnd({required this.label, required this.onPressed, super.key});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Readable.isWide(context)
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 16),
          child: FilledButton(onPressed: onPressed, child: Text(label)),
        );
}

/// Character counters only near the limit; for `buildCounter` of a text field.
Widget? counterNearLimit(
  BuildContext context, {
  required int currentLength,
  required bool isFocused,
  required int? maxLength,
}) => maxLength == null || currentLength < maxLength * 0.8
    ? null
    : Text('$currentLength/$maxLength', style: Theme.of(context).textTheme.bodySmall);
