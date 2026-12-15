import 'package:flutter/material.dart';

import '../../l10n/gen/app_localizations.dart';
import '../../work/work_master.dart';
import 'work_texts.dart';

/// Work types for a dropdown, under a heading per group (ADR-097): soil, canopy,
/// …, own types last. Without groups (server before ADR-097) a plain list.
class WorkTypeMenu<T> {
  WorkTypeMenu(BuildContext context, List<WorkTypeInfo> types, T Function(WorkTypeInfo) value) {
    final l10n = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final heading = Theme.of(context).textTheme.labelMedium
        ?.copyWith(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w600);
    final byGroup = <WorkGroup?, List<WorkTypeInfo>>{};
    for (final t in types) {
      byGroup.putIfAbsent(t.group, () => []).add(t);
    }
    final headed = byGroup.keys.any((g) => g != null);
    for (final group in [...WorkGroup.values, null]) {
      final members = byGroup[group];
      if (members == null) continue;
      members.sort((a, b) => a.nameIn(language).compareTo(b.nameIn(language)));
      if (headed) {
        items.add(
          DropdownMenuItem<T>(
            enabled: false,
            child: Text(
              workGroupText(l10n, group),
              style: heading,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        );
        selected.add(const SizedBox.shrink());
      }
      for (final t in members) {
        items.add(
          DropdownMenuItem<T>(
            value: value(t),
            child: Padding(
              padding: EdgeInsets.only(left: headed ? 12 : 0),
              child: Text(t.nameIn(language), overflow: TextOverflow.ellipsis),
            ),
          ),
        );
        // Long names (Polish, large text) end in "…" instead of overflowing;
        // the field needs `isExpanded: true` for that.
        selected.add(Text(t.nameIn(language), maxLines: 1, overflow: TextOverflow.ellipsis));
      }
    }
  }

  final items = <DropdownMenuItem<T>>[];

  /// For `selectedItemBuilder`: the chosen type without indent.
  final selected = <Widget>[];
}
