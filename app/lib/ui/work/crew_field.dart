import 'package:flutter/material.dart';

import '../../l10n/gen/app_localizations.dart';
import '../../work/work_session_repository.dart';
import '../widgets/sheet.dart';
import 'helper_counter.dart';

/// Who worked: named people of the crew plus helpers without a name
/// (ADR-031, ADR-049). Used by live work and by the manual entry.
class CrewField extends StatelessWidget {
  const CrewField({
    required this.candidates,
    required this.crew,
    required this.helpers,
    required this.onCrewChanged,
    required this.onHelpersChanged,
    this.showHint = false,
    this.showTitle = true,
    super.key,
  });

  /// Everyone this person may put into a crew; one entry means only themselves.
  final List<CrewMember> candidates;
  final List<String> crew;
  final int helpers;
  final ValueChanged<List<String>> onCrewChanged;
  final ValueChanged<int> onHelpersChanged;

  /// Explains that every person gets the same plots and times.
  final bool showHint;

  /// False below a heading that says so already.
  final bool showTitle;

  Future<void> _choose(BuildContext context) async {
    final chosen = await showAppSheet<List<String>>(
      context,
      builder: (_) => _CrewSheet(candidates: candidates, selected: crew),
    );
    if (chosen != null && chosen.isNotEmpty) onCrewChanged(chosen);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final names = {for (final c in candidates) c.id: c.name};
    final canLead = candidates.length > 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showTitle) ...[
          Text(l10n.workCrew, style: theme.textTheme.titleMedium),
          const SizedBox(height: 6),
        ],
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final id in crew)
              if (crew.length > 1)
                InputChip(
                  avatar: const Icon(Icons.person_outline, size: 18),
                  label: Text(names[id] ?? l10n.sprayUnknown),
                  onDeleted: () => onCrewChanged([
                    for (final c in crew)
                      if (c != id) c,
                  ]),
                )
              else
                Chip(
                  avatar: const Icon(Icons.person_outline, size: 18),
                  label: Text(names[id] ?? l10n.sprayUnknown),
                ),
            if (canLead)
              ActionChip(
                avatar: Icon(Icons.group_add_outlined, size: 18, color: theme.colorScheme.primary),
                label: Text(l10n.workCrewChoose),
                labelStyle: TextStyle(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
                onPressed: () => _choose(context),
              ),
          ],
        ),
        if (canLead) HelperCounter(count: helpers, onChanged: onHelpersChanged),
        if (showHint && crew.length + helpers > 1)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(l10n.workCrewHint, style: theme.textTheme.bodySmall),
          ),
      ],
    );
  }
}

/// Picks people from the candidates; returns them in the candidates' order.
class _CrewSheet extends StatefulWidget {
  const _CrewSheet({required this.candidates, required this.selected});

  final List<CrewMember> candidates;
  final List<String> selected;

  @override
  State<_CrewSheet> createState() => _CrewSheetState();
}

class _CrewSheetState extends State<_CrewSheet> {
  late final _chosen = <String>{...widget.selected};

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SheetForm(
      title: Text(l10n.workCrewChoose),
      content: SizedBox(
        width: 360,
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final c in widget.candidates)
              CheckboxListTile(
                value: _chosen.contains(c.id),
                title: Text(c.name),
                onChanged: (v) =>
                    setState(() => v == true ? _chosen.add(c.id) : _chosen.remove(c.id)),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(
          onPressed: _chosen.isEmpty
              ? null
              : () => Navigator.pop(context, [
                  for (final c in widget.candidates)
                    if (_chosen.contains(c.id)) c.id,
                ]),
          child: Text(l10n.workCrewApply(_chosen.length)),
        ),
      ],
    );
  }
}
