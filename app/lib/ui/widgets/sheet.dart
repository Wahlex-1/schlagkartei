import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../l10n/gen/app_localizations.dart';

/// iPhone, iPad and Mac get Apple's own controls (ADR-042).
bool get isApple =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.iOS || defaultTargetPlatform == TargetPlatform.macOS);

/// From this width forms open as a card in the middle, like on the iPad.
const _centredFromWidth = 700.0;

/// What always stays free above a sheet on phones, so that a tap beside it
/// closes it (ADR-121).
const _freeAbove = 48.0;

/// Opens a form as a sheet from below (phone) or a card in the middle
/// (tablet, web). Above the tab bar; closes with [Navigator.pop] as before.
/// [builder] gives a [SheetForm], a [SheetList] or another widget with a visible
/// way out.
Future<T?> showAppSheet<T>(BuildContext context, {required WidgetBuilder builder}) {
  if (MediaQuery.sizeOf(context).width >= _centredFromWidth) {
    return showDialog<T>(
      context: context,
      builder: (context) => Dialog(
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 560,
            maxHeight: MediaQuery.sizeOf(context).height * 0.85,
          ),
          child: builder(context),
        ),
      ),
    );
  }
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: false,
    builder: (context) => LayoutBuilder(
      builder: (context, constraints) => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: math.max(0, constraints.maxHeight - _freeAbove)),
        child: Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
          child: builder(context),
        ),
      ),
    ),
  );
}

/// The parts of a button given as a dialog action.
({VoidCallback? onPressed, Widget child}) _parts(Widget action) => switch (action) {
  final ButtonStyleButton b => (onPressed: b.onPressed, child: b.child ?? const SizedBox()),
  _ => (onPressed: null, child: action),
};

/// Text of the buttons in a sheet's bar, in the app's font.
TextStyle? _barText(BuildContext context, FontWeight weight) =>
    Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: 17, fontWeight: weight);

/// The main action top right in a sheet's bar.
Widget _mainAction(BuildContext context, ({VoidCallback? onPressed, Widget child}) action) =>
    TextButton(
      onPressed: action.onPressed,
      style: TextButton.styleFrom(
        padding: _barPadding,
        textStyle: _barText(context, FontWeight.w700),
      ),
      child: action.child,
    );

/// Narrow side padding leaves the title room between the bar's buttons.
const _barPadding = EdgeInsets.symmetric(horizontal: 10);

/// "Cancel" top left in a sheet: closes it without choosing or saving.
class SheetCancel extends StatelessWidget {
  const SheetCancel({this.label, this.onPressed, super.key});

  /// Instead of "Cancel".
  final Widget? label;

  /// Instead of just closing.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onPressed ?? () => Navigator.pop(context),
    style: TextButton.styleFrom(
      padding: _barPadding,
      textStyle: _barText(context, FontWeight.w400),
    ),
    child: label ?? Text(AppLocalizations.of(context).cancel),
  );
}

/// Bar of a sheet: "Cancel" left, title in the middle, the main action right.
/// With large text the title gets a line of its own, so that it never pushes the
/// way out aside.
class SheetHeader extends StatelessWidget {
  const SheetHeader({this.leading, this.title, this.trailing, super.key});

  final Widget? leading;
  final Widget? title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final large = MediaQuery.textScalerOf(context).scale(1) > 1.2;
    Widget named(Widget child) => DefaultTextStyle.merge(
      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
      maxLines: large ? 2 : 1,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.center,
      child: Semantics(header: true, child: child),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 56,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: large
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      leading ?? const SizedBox(),
                      if (trailing != null)
                        Flexible(
                          child: FittedBox(fit: BoxFit.scaleDown, child: trailing),
                        ),
                    ],
                  )
                : NavigationToolbar(
                    middleSpacing: 8,
                    leading: leading,
                    middle: switch (title) {
                      // Slightly long titles shrink a little before they are cut.
                      final title? => named(FittedBox(fit: BoxFit.scaleDown, child: title)),
                      null => null,
                    },
                    trailing: trailing,
                  ),
          ),
        ),
        if (large)
          if (title case final title?)
            Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: named(title)),
        Divider(height: 0.5, color: theme.dividerColor),
      ],
    );
  }
}

/// A form in a sheet, built like an [AlertDialog] so dialogs move over with
/// their content unchanged: the last action becomes the main button top
/// right, the one before it "Cancel" top left, any others (e.g. "Delete")
/// go below the form. There is always a way out top left: with fewer than two
/// actions, or while the form's own "Cancel" is switched off, the sheet adds it.
class SheetForm extends StatelessWidget {
  const SheetForm({this.title, this.content, this.actions = const [], super.key});

  final Widget? title;
  final Widget? content;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final primary = actions.isEmpty ? null : _parts(actions.last);
    final cancel = actions.length < 2 ? null : _parts(actions[actions.length - 2]);
    final extras = [
      for (final a in actions.take(actions.length < 2 ? 0 : actions.length - 2)) _parts(a),
    ];
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SheetHeader(
            leading: SheetCancel(
              onPressed: cancel?.onPressed,
              // Next to a lone "Done" there is nothing to cancel.
              label: cancel?.child ?? (primary == null ? null : Text(l10n.close)),
            ),
            title: title,
            trailing: primary == null ? null : _mainAction(context, primary),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ?content,
                  for (final e in extras) ...[
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed: e.onPressed,
                      style: TextButton.styleFrom(foregroundColor: scheme.error),
                      child: e.child,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A list to choose from in a sheet, in place of a [SimpleDialog].
class SheetList extends StatelessWidget {
  const SheetList({required this.children, this.title, this.action, super.key});

  final Widget? title;

  /// Top right, where several entries are ticked and then taken over.
  final Widget? action;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SheetHeader(
            leading: const SheetCancel(),
            title: title,
            trailing: action == null ? null : _mainAction(context, _parts(action!)),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: children,
            ),
          ),
        ],
      ),
    );
  }
}

/// A short question such as "Reverse?": Apple's alert on Apple devices,
/// otherwise the usual one. The last action is the answer that acts.
class AppAlert extends StatelessWidget {
  const AppAlert({
    this.title,
    this.content,
    this.actions = const [],
    this.destructive = false,
    super.key,
  });

  final Widget? title;
  final Widget? content;
  final List<Widget> actions;

  /// The acting answer deletes or reverses something; shown in red.
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    if (!isApple) {
      final scheme = Theme.of(context).colorScheme;
      return AlertDialog(
        // Its answers stay in view on a small phone with large text.
        scrollable: true,
        title: title,
        content: content,
        actions: [
          for (final (i, a) in actions.indexed)
            if (destructive && i == actions.length - 1)
              switch (_parts(a)) {
                final p => FilledButton(
                  onPressed: p.onPressed,
                  style: FilledButton.styleFrom(
                    backgroundColor: scheme.error,
                    foregroundColor: scheme.onError,
                  ),
                  child: p.child,
                ),
              }
            else
              a,
        ],
      );
    }
    return CupertinoAlertDialog(
      title: title,
      content: content,
      actions: [
        for (final (i, a) in actions.indexed)
          switch (_parts(a)) {
            final p => CupertinoDialogAction(
              onPressed: p.onPressed,
              isDefaultAction: i == actions.length - 1 && !destructive,
              isDestructiveAction: i == actions.length - 1 && destructive,
              child: p.child,
            ),
          },
      ],
    );
  }
}

/// A day, with Apple's wheels on Apple devices and the calendar elsewhere.
/// Same arguments as [showDatePicker]; the day comes back at midnight.
Future<DateTime?> pickDate({
  required BuildContext context,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
  Locale? locale,
}) {
  if (!isApple) {
    return showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      locale: locale,
    );
  }
  DateTime day(DateTime d) => DateTime(d.year, d.month, d.day);
  final first = day(firstDate);
  final last = day(lastDate);
  var value = day(initialDate);
  if (value.isBefore(first)) value = first;
  if (value.isAfter(last)) value = last;
  return _wheelSheet<DateTime>(
    context,
    picker: CupertinoDatePicker(
      mode: CupertinoDatePickerMode.date,
      initialDateTime: value,
      minimumDate: first,
      maximumDate: last,
      onDateTimeChanged: (d) => value = day(d),
    ),
    result: () => value,
  );
}

/// From one day to another. The page always shows its close button; the text
/// grows only as far as the dates still fit a small phone.
Future<DateTimeRange?> pickDateRange({
  required BuildContext context,
  required DateTimeRange initial,
  required DateTime firstDate,
  required DateTime lastDate,
}) => showDateRangePicker(
  context: context,
  initialDateRange: initial,
  firstDate: firstDate,
  lastDate: lastDate,
  locale: Locale(Localizations.localeOf(context).languageCode),
  builder: (context, child) =>
      MediaQuery.withClampedTextScaling(maxScaleFactor: 1.2, child: child!),
);

/// A time of day, with Apple's wheels on Apple devices. Same arguments as
/// [showTimePicker]; always 24 hours.
Future<TimeOfDay?> pickTime({required BuildContext context, required TimeOfDay initialTime}) {
  if (!isApple) {
    return showTimePicker(
      context: context,
      initialTime: initialTime,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
  }
  var value = initialTime;
  return _wheelSheet<TimeOfDay>(
    context,
    picker: CupertinoDatePicker(
      mode: CupertinoDatePickerMode.time,
      use24hFormat: true,
      initialDateTime: DateTime(2000, 1, 1, initialTime.hour, initialTime.minute),
      onDateTimeChanged: (d) => value = TimeOfDay(hour: d.hour, minute: d.minute),
    ),
    result: () => value,
  );
}

Future<T?> _wheelSheet<T>(
  BuildContext context, {
  required Widget picker,
  required T Function() result,
}) => showModalBottomSheet<T>(
  context: context,
  useRootNavigator: true,
  showDragHandle: false,
  builder: (context) {
    final l10n = AppLocalizations.of(context);
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SheetHeader(
            leading: const SheetCancel(),
            trailing: TextButton(
              onPressed: () => Navigator.pop(context, result()),
              style: TextButton.styleFrom(
                padding: _barPadding,
                textStyle: _barText(context, FontWeight.w700),
              ),
              child: Text(l10n.done),
            ),
          ),
          SizedBox(height: 216, child: picker),
        ],
      ),
    );
  },
);
