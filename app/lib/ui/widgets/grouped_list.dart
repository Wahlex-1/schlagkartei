import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../l10n/gen/app_localizations.dart';
import '../theme.dart';
import 'readable.dart';

/// A long list as one rounded block on the grey ground (ADR-042), built lazily.
class GroupedList extends StatelessWidget {
  const GroupedList({required this.itemCount, required this.itemBuilder, this.header, super.key});

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  /// A line above the block, e.g. a count or a total.
  final String? header;

  @override
  Widget build(BuildContext context) {
    final offset = header == null ? 0 : 1;
    return ListView.builder(
      padding: EdgeInsets.only(top: 8, bottom: 24 + MediaQuery.paddingOf(context).bottom),
      itemCount: itemCount + offset,
      itemBuilder: (context, i) {
        if (i < offset) return GroupHeader(header!);
        final index = i - offset;
        return GroupedCell(
          first: index == 0,
          last: index == itemCount - 1,
          child: itemBuilder(context, index),
        );
      },
    );
  }
}

/// The small grey caption above a block.
class GroupHeader extends StatelessWidget {
  const GroupHeader(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: Readable.padding(context, const EdgeInsets.fromLTRB(32, 10, 32, 6)),
      child: Text(
        text.toUpperCase(),
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

/// One row of a block: rounded at the ends, hairline above all but the first.
class GroupedCell extends StatelessWidget {
  const GroupedCell({required this.first, required this.last, required this.child, super.key});

  final bool first;
  final bool last;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    const radius = Radius.circular(12);
    return Padding(
      padding: Readable.padding(context, EdgeInsets.fromLTRB(16, 0, 16, last ? 12 : 0)),
      child: Material(
        color: AppTheme.groupedCell(context),
        borderRadius: BorderRadius.vertical(
          top: first ? radius : Radius.zero,
          bottom: last ? radius : Radius.zero,
        ),
        clipBehavior: Clip.antiAlias,
        child: ListTileTheme.merge(
          shape: const RoundedRectangleBorder(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [if (!first) const Divider(indent: 56, height: 0.5), child],
          ),
        ),
      ),
    );
  }
}

/// Swipe a row to the left to reverse it, as in Apple's lists (rule 2: the
/// entry stays, a reversal is booked). Asks first, like the detail page.
class SwipeToReverse extends StatelessWidget {
  const SwipeToReverse({
    required super.key,
    required this.enabled,
    required this.onReverse,
    required this.child,
  });

  final bool enabled;
  final Future<void> Function() onReverse;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      customSemanticsActions: {CustomSemanticsAction(label: l10n.applReverse): onReverse},
      child: Dismissible(
        key: key!,
        direction: DismissDirection.endToStart,
        background: ColoredBox(
          color: scheme.error,
          child: Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.undo, color: scheme.onError),
                  const SizedBox(width: 6),
                  Text(
                    l10n.applReverse,
                    style: TextStyle(color: scheme.onError, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ),
        ),
        confirmDismiss: (_) async {
          await onReverse();
          return false;
        },
        child: child,
      ),
    );
  }
}
