import 'package:flutter/material.dart';

import '../theme.dart';
import 'readable.dart';

/// A block of rows with rounded corners on a grouped page, like iOS settings
/// (ADR-042). Rows are separated by a hairline that starts after the icon.
class InsetGroup extends StatelessWidget {
  const InsetGroup({
    required this.children,
    this.header,
    this.footer,
    this.dividerIndent = 56,
    super.key,
  });

  final String? header;

  /// Where the hairline starts: after the icon, or at the text for [FactRow]s.
  final double dividerIndent;
  final String? footer;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    return Padding(
      padding: Readable.padding(context, const EdgeInsets.symmetric(horizontal: 16, vertical: 10)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (header != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
              child: Text(header!.toUpperCase(), style: muted?.copyWith(letterSpacing: 0.5)),
            ),
          Material(
            color: AppTheme.groupedCell(context),
            borderRadius: BorderRadius.circular(12),
            clipBehavior: Clip.antiAlias,
            child: ListTileTheme.merge(
              shape: const RoundedRectangleBorder(),
              child: Column(
                // Every row over the full width, also a short text of its own.
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, child) in children.indexed) ...[
                    if (i > 0) Divider(indent: dividerIndent, height: 0.5),
                    child,
                  ],
                ],
              ),
            ),
          ),
          if (footer != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
              child: Text(footer!, style: muted),
            ),
        ],
      ),
    );
  }
}

/// A row of an [InsetGroup]: icon tile, title, a line below it, value, chevron.
class InsetRow extends StatelessWidget {
  const InsetRow({
    required this.title,
    this.subtitle,
    this.icon,
    this.value,
    this.onTap,
    this.chevron = true,
    this.destructive = false,
    super.key,
  });

  final String title;

  /// What is behind it, in a few plain words.
  final String? subtitle;
  final IconData? icon;
  final String? value;
  final VoidCallback? onTap;
  final bool chevron;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      minTileHeight: 52,
      shape: const RoundedRectangleBorder(),
      leading: icon == null
          ? null
          : Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, size: 20, color: destructive ? scheme.error : scheme.primary),
            ),
      title: Text(title, style: destructive ? TextStyle(color: scheme.error) : null),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Capped so a long value (a farm name, large text) can never take
          // the whole tile: ListTile asserts and the page fails to lay out.
          if (value != null)
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.4),
              child: Text(
                value!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
                style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
              ),
            ),
          if (chevron && onTap != null) ...[
            const SizedBox(width: 4),
            Icon(Icons.chevron_right, color: scheme.onSurfaceVariant.withValues(alpha: 0.6)),
          ],
        ],
      ),
      onTap: onTap,
    );
  }
}

/// One fact of a detail page: label left, value right; long values go below
/// the label. The value can be selected and copied.
class FactRow extends StatelessWidget {
  const FactRow(this.label, this.value, {this.valueColor, super.key});

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyLarge?.copyWith(
      color: valueColor ?? theme.colorScheme.onSurfaceVariant,
    );
    // Below the label when both do not fit in one line of a phone.
    final room = 40 / MediaQuery.textScalerOf(context).scale(1);
    final long = value.length > 28 || value.contains('\n') || label.length + value.length > room;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      child: long
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: theme.textTheme.bodyLarge),
                const SizedBox(height: 2),
                SelectableText(value, style: muted),
              ],
            )
          : Row(
              children: [
                Text(label, style: theme.textTheme.bodyLarge),
                const SizedBox(width: 16),
                Expanded(
                  child: SelectableText(value, textAlign: TextAlign.end, style: muted),
                ),
              ],
            ),
    );
  }
}

/// A block of [FactRow]s.
class FactGroup extends StatelessWidget {
  const FactGroup(this.facts, {this.header, this.footer, super.key});

  final List<(String, String)> facts;
  final String? header;
  final String? footer;

  @override
  Widget build(BuildContext context) => InsetGroup(
    header: header,
    footer: footer,
    dividerIndent: 16,
    children: [for (final (label, value) in facts) FactRow(label, value)],
  );
}

/// A coloured note at the top of a detail page, e.g. "Reversed" or "Rejected".
class StatusBanner extends StatelessWidget {
  const StatusBanner({required this.text, this.error = false, super.key});

  final String text;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: Readable.padding(context, const EdgeInsets.symmetric(horizontal: 16, vertical: 10)),
      child: Material(
        color: error ? scheme.errorContainer : scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Icon(
                error ? Icons.error_outline : Icons.info_outline,
                color: error ? scheme.onErrorContainer : scheme.onSecondaryContainer,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(
                    color: error ? scheme.onErrorContainer : scheme.onSecondaryContainer,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
