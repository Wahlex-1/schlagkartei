import 'package:flutter/material.dart';

import '../../l10n/gen/app_localizations.dart';

/// How many helpers without a name worked along (ADR-049).
class HelperCounter extends StatelessWidget {
  const HelperCounter({required this.count, required this.onChanged, super.key});

  final int count;
  final ValueChanged<int> onChanged;

  static const max = 100;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.person_add_alt_outlined),
      title: Text(l10n.workHelpers),
      subtitle: Text(l10n.workHelpersHint, style: theme.textTheme.bodySmall),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: l10n.workHelpersLess,
            icon: const Icon(Icons.remove_circle_outline),
            onPressed: count > 0 ? () => onChanged(count - 1) : null,
          ),
          SizedBox(
            width: 28,
            child: Text('$count', textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
          ),
          IconButton(
            tooltip: l10n.workHelpersMore,
            icon: const Icon(Icons.add_circle_outline),
            onPressed: count < max ? () => onChanged(count + 1) : null,
          ),
        ],
      ),
    );
  }
}

/// The names of the crew, and the helpers without a name behind them.
String crewText(AppLocalizations l10n, List<String> names, int helpers) =>
    [...names, if (helpers > 0) '+ ${l10n.workHelpersCount(helpers)}'].join(', ');
