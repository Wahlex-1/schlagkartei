import 'package:flutter/material.dart';

import '../theme.dart';

/// A block of rows with rounded corners on a grouped page, like iOS settings
/// (ADR-042). Rows are separated by a hairline that starts after the icon.
class InsetGroup extends StatelessWidget {
  const InsetGroup({required this.children, this.header, this.footer, super.key});

  final String? header;
  final String? footer;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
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
            child: Column(
              children: [
                for (final (i, child) in children.indexed) ...[
                  if (i > 0) const Divider(indent: 56, height: 0.5),
                  child,
                ],
              ],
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

/// A row of an [InsetGroup]: coloured icon tile, title, optional value, chevron.
class InsetRow extends StatelessWidget {
  const InsetRow({
    required this.title,
    this.icon,
    this.iconColor,
    this.value,
    this.onTap,
    this.chevron = true,
    this.destructive = false,
    super.key,
  });

  final String title;
  final IconData? icon;
  final Color? iconColor;
  final String? value;
  final VoidCallback? onTap;
  final bool chevron;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      minTileHeight: 48,
      shape: const RoundedRectangleBorder(),
      leading: icon == null
          ? null
          : Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: iconColor ?? scheme.primary,
                borderRadius: BorderRadius.circular(7),
              ),
              child: Icon(icon, size: 18, color: Colors.white),
            ),
      title: Text(title, style: destructive ? TextStyle(color: scheme.error) : null),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (value != null) Text(value!, style: TextStyle(color: scheme.onSurfaceVariant)),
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
