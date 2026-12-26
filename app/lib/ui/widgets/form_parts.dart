import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/time.dart';
import '../../l10n/gen/app_localizations.dart';
import '../theme.dart';
import 'readable.dart';

/// The body of a form: every field exists at all times, also those out of view.
/// In a lazy list a field scrolled away is neither checked nor kept (ADR-119).
class FormBody extends StatelessWidget {
  const FormBody({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: Readable.padding(
      context,
      EdgeInsets.fromLTRB(16, 8, 16, 32 + MediaQuery.paddingOf(context).bottom),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
  );
}

/// A titled block of a form with even room between its parts.
class FormSection extends StatelessWidget {
  const FormSection({required this.title, required this.children, this.trailing, super.key});

  final String title;

  /// Usually the button that adds something to the block.
  final Widget? trailing;
  final List<Widget> children;

  static const _gap = 12.0;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12, bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
        ),
        for (final child in children) ...[const SizedBox(height: _gap), child],
      ],
    ),
  );
}

/// Fields side by side while each keeps [minWidth], else one below the other.
class FieldRow extends StatelessWidget {
  const FieldRow({required this.children, this.minWidth = 165, super.key});

  final List<Widget> children;
  final double minWidth;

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

/// A value chosen in a dialog, such as a day; looks like the fields around it.
class PickField extends StatelessWidget {
  const PickField({
    required this.label,
    required this.value,
    required this.onTap,
    this.icon = Icons.event,
    this.helper,
    this.onClear,
    this.clearTooltip,
    super.key,
  });

  final String label;

  /// Null while nothing is chosen.
  final String? value;
  final IconData icon;
  final String? helper;

  /// Null shows the value without changing it.
  final VoidCallback? onTap;
  final VoidCallback? onClear;
  final String? clearTooltip;

  @override
  Widget build(BuildContext context) => Semantics(
    button: onTap != null,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: InputDecorator(
        isEmpty: value == null,
        decoration: InputDecoration(
          labelText: label,
          helperText: helper,
          enabled: onTap != null,
          suffixIcon: onClear == null || value == null
              ? (onTap == null ? null : Icon(icon))
              : IconButton(
                  tooltip: clearTooltip,
                  icon: const Icon(Icons.close),
                  onPressed: onClear,
                ),
        ),
        child: value == null ? null : Text(value!, style: Theme.of(context).textTheme.bodyLarge),
      ),
    ),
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

/// Optional details that are rarely needed, folded. Open from the start when
/// one of them holds a value, and opened by [checkForm] when one has an error.
/// Nothing required belongs here.
class MoreDetails extends StatefulWidget {
  const MoreDetails({required this.children, this.filled = false, this.title, super.key});

  /// Whether one of the fields already holds a value.
  final bool filled;
  final String? title;
  final List<Widget> children;

  @override
  State<MoreDetails> createState() => MoreDetailsState();
}

class MoreDetailsState extends State<MoreDetails> {
  late var _open = widget.filled;

  bool get isOpen => _open;

  void open() => setState(() => _open = true);

  @override
  void didUpdateWidget(MoreDetails oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A value that arrives later must not stay hidden.
    if (widget.filled && !oldWidget.filled) _open = true;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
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
                title: Text(widget.title ?? l10n.formMore, style: theme.textTheme.titleMedium),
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
                    children: [
                      for (final (i, c) in widget.children.indexed) ...[
                        if (i > 0) const SizedBox(height: 12),
                        c,
                      ],
                    ],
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

/// Checks the form; if something is missing, opens what hides it, scrolls to the
/// first error and says so. True when it may be saved.
bool checkForm(BuildContext context, GlobalKey<FormState> form) {
  final invalid = form.currentState?.validateGranularly() ?? const <FormFieldState<Object?>>{};
  if (invalid.isEmpty) return form.currentState != null;
  MoreDetailsState? fold(BuildContext c) => c.findAncestorStateOfType<MoreDetailsState>();
  double top(FormFieldState<Object?> f) {
    // A folded field has no place of its own; its fold stands for it.
    final hidden = fold(f.context);
    final at = hidden != null && !hidden.isOpen ? hidden.context : f.context;
    return (at.findRenderObject()! as RenderBox).localToGlobal(Offset.zero).dy;
  }

  final first = invalid.reduce((a, b) => top(b) < top(a) ? b : a);
  for (final f in invalid) {
    fold(f.context)?.open();
  }
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!first.context.mounted) return;
    Scrollable.ensureVisible(
      first.context,
      alignment: 0.15,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  });
  ScaffoldMessenger.maybeOf(context)
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).formCheck(invalid.length))));
  return false;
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

/// "Heute", "Gestern", "Morgen", else the date.
String nearDayText(AppLocalizations l10n, DateTime day, String locale, {DateTime? today}) {
  final now = today ?? AppTime.toBerlin(AppTime.nowUtc());
  final days = DateTime.utc(
    day.year,
    day.month,
    day.day,
  ).difference(DateTime.utc(now.year, now.month, now.day)).inDays;
  return switch (days) {
    0 => l10n.dayToday,
    -1 => l10n.dayYesterday,
    1 => l10n.dayTomorrow,
    _ => DateFormat.yMd(locale).format(day),
  };
}

/// The same with the date for forms and records: "Heute, 26.12.2026".
String fullDayText(AppLocalizations l10n, DateTime day, String locale) {
  final date = DateFormat.yMd(locale).format(day);
  final words = nearDayText(l10n, day, locale);
  return words == date ? date : '$words, $date';
}

/// A moment with its day in words where it is near: "Heute, 26.12.2026 14:30".
String momentText(AppLocalizations l10n, DateTime utc, String locale) {
  final date = AppTime.formatDate(utc, locale);
  final day = nearDayText(l10n, AppTime.toBerlin(utc), locale);
  return [if (day != date) day, AppTime.formatDateTime(utc, locale)].join(', ');
}
