// The parts of a form (ADR-118): titled blocks in the order one thinks in,
// rare details folded, errors at their field, and saving goes to the first one.

import 'package:flutter/material.dart';

import '../../l10n/gen/app_localizations.dart';
import '../day_text.dart';
import '../products/product_texts.dart';
import 'app_page.dart';
import 'readable.dart';
import 'sheet.dart';

/// The body of a form page. All fields stay built (no lazy list), so saving
/// checks every one of them and can scroll to those further down.
class FormBody extends StatelessWidget {
  const FormBody({required this.children, this.bottom, super.key});

  final List<Widget> children;

  /// The main action where it is in reach of the thumb, above the keyboard.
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
  const FormSection({required this.children, this.title, this.hint, super.key});

  final String? title;

  /// Only where the title does not say enough.
  final String? hint;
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
            Semantics(
              header: true,
              child: Text(
                title!,
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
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

/// "More details": rarely used, optional fields, folded away. Starts open when
/// one of them holds a value; [showField] and [checkForm] open it for an error.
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

  void open() {
    if (!_open) setState(() => _open = true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: _open,
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => setState(() => _open = !_open),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.title ?? AppLocalizations.of(context).formMoreDetails,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          if (!_open) FieldNote(widget.contents),
                        ],
                      ),
                    ),
                    Icon(
                      _open ? Icons.expand_less : Icons.expand_more,
                      color: theme.colorScheme.primary,
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Kept while folded, so that its fields are still checked on saving.
          Visibility(
            visible: _open,
            maintainState: true,
            child: Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: spaced(widget.children),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Scrolls to a field and opens the folded part it lies in.
void showField(BuildContext? field) {
  if (field == null || !field.mounted) return;
  field.visitAncestorElements((e) {
    if (e is StatefulElement && e.state is MoreFieldsState) (e.state as MoreFieldsState).open();
    return true;
  });
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!field.mounted) return;
    Scrollable.ensureVisible(
      field,
      alignment: 0.15,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  });
  WidgetsBinding.instance.ensureVisualUpdate();
}

/// Goes to the first field with an error, [errors] being in the order of the
/// form; false when all are fine.
bool showFirstError(Map<GlobalKey, bool> errors) {
  for (final MapEntry(key: field, value: wrong) in errors.entries) {
    if (!wrong) continue;
    showField(field.currentContext);
    return true;
  }
  return false;
}

/// Checks a [Form] and goes to its first error; true when all is well.
bool checkForm(GlobalKey<FormState> form) {
  final state = form.currentState;
  if (state == null) return false;
  final wrong = [...state.validateGranularly()];
  if (wrong.isEmpty) return true;
  double top(FormFieldState<Object?> f) =>
      (f.context.findRenderObject()! as RenderBox).localToGlobal(Offset.zero).dy;
  // Several folded parts may hold errors; the topmost field is the first one.
  wrong.sort((a, b) => top(a).compareTo(top(b)));
  showField(wrong.first.context);
  return false;
}

/// A field whose value is chosen elsewhere: a day, plots, a variety.
class PickField extends StatelessWidget {
  const PickField({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
    this.onClear,
    this.helper,
    this.error,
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final clear = value == null ? null : onClear;
    return Semantics(
      button: onTap != null,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: InputDecorator(
          isEmpty: value == null,
          decoration: InputDecoration(
            labelText: label,
            helperText: helper,
            errorText: error,
            enabled: onTap != null,
            suffixIcon: clear == null
                ? Icon(icon)
                : IconButton(
                    tooltip: l10n.formClear(label),
                    icon: const Icon(Icons.close),
                    onPressed: clear,
                  ),
          ),
          child: value == null ? null : Text(value!),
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

/// Two short fields next to each other where there is room, else below.
class FieldPair extends StatelessWidget {
  const FieldPair(this.first, this.second, {this.narrowest = 165, super.key});

  final Widget first;
  final Widget second;

  /// Below this width of one field they stand below each other.
  final double narrowest;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final needed = MediaQuery.textScalerOf(context).scale(narrowest) * 2 + 12;
      return box.maxWidth < needed
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: spaced([first, second]),
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: first),
                const SizedBox(width: 12),
                Expanded(child: second),
              ],
            );
    },
  );
}

/// For `buildCounter`: "187/200" only once the limit is near.
Widget? counterNearLimit(
  BuildContext context, {
  required int currentLength,
  required int? maxLength,
  required bool isFocused,
}) =>
    maxLength == null || currentLength < maxLength * 0.8 ? null : Text('$currentLength/$maxLength');
