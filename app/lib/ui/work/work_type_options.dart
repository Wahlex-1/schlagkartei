import 'package:flutter/widgets.dart';

import '../../l10n/gen/app_localizations.dart';
import '../../work/work_master.dart';
import '../widgets/select_field.dart';
import 'work_texts.dart';

/// Work types to choose from by id, under a heading per group (ADR-097): soil,
/// canopy, …, own types last. Without groups (server before ADR-097) a plain list.
List<SelectOption<String?>> workTypeOptions(BuildContext context, List<WorkTypeInfo> types) {
  final l10n = AppLocalizations.of(context);
  final language = Localizations.localeOf(context).languageCode;
  final headed = types.any((t) => t.group != null);
  return [
    for (final group in [...WorkGroup.values, null])
      for (final t in [
        for (final t in types)
          if (t.group == group) t,
      ]..sort((a, b) => a.nameIn(language).compareTo(b.nameIn(language))))
        SelectOption(t.id, t.nameIn(language), group: headed ? workGroupText(l10n, group) : null),
  ];
}
