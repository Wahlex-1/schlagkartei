import 'package:flutter/material.dart';

import '../../l10n/gen/app_localizations.dart';

/// Asks before a form with unsaved input is left by the back arrow or the
/// back gesture, so a half-written entry is not lost by a slip of the thumb.
/// Saving closes the page with `pop()`, which does not ask.
class DiscardGuard extends StatelessWidget {
  const DiscardGuard({required this.dirty, required this.child, super.key});

  /// True once the person has entered something.
  final bool dirty;
  final Widget child;

  @override
  Widget build(BuildContext context) => PopScope<Object?>(
    canPop: !dirty,
    onPopInvokedWithResult: (didPop, _) async {
      if (didPop) return;
      if (await confirmDiscard(context) && context.mounted) Navigator.of(context).pop();
    },
    child: child,
  );
}

Future<bool> confirmDiscard(BuildContext context) async {
  final l10n = AppLocalizations.of(context);
  return await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: Text(l10n.discardTitle),
          content: Text(l10n.discardBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.discardKeep),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(
                l10n.discardConfirm,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          ],
        ),
      ) ??
      false;
}
