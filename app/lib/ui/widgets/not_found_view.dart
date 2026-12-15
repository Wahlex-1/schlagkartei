import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/gen/app_localizations.dart';

/// Shown when a detail page is opened for an entry that does not exist (a
/// deleted entry, an old link). Offers a way out, since a page opened by a
/// link has nothing to go back to.
class NotFoundView extends StatelessWidget {
  const NotFoundView({required this.fallback, super.key});

  /// Where the button leads, e.g. the list of the entry's kind.
  final String fallback;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search_off, size: 48, color: Theme.of(context).colorScheme.onSurfaceVariant),
            const SizedBox(height: 12),
            Text(l10n.entryNotFound, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.tonal(
              onPressed: () => context.canPop() ? context.pop() : context.go(fallback),
              child: Text(l10n.entryNotFoundBack),
            ),
          ],
        ),
      ),
    );
  }
}
