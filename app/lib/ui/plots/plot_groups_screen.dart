import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/api_exception.dart';
import '../../auth/auth_controller.dart';
import '../../core/time.dart';
import '../../core/units.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../../plots/plot_group.dart';
import '../messages.dart';
import '../spray/spray_texts.dart';
import 'plot_picker_dialog.dart';
import 'plots_screen.dart';

final plotGroupsProvider = StreamProvider<List<PlotGroupInfo>>((ref) {
  final groups = ref.watch(servicesProvider)?.plotGroups;
  return groups?.watchAll() ?? Stream.value(const []);
});

/// Own groups followed by the derived ones (variety, planted this year).
final allPlotGroupsProvider = Provider<List<PlotGroupInfo>>((ref) {
  final own = ref.watch(plotGroupsProvider).value ?? const <PlotGroupInfo>[];
  final plots = ref.watch(plotsProvider).value ?? const <PlotInfo>[];
  return [...own, ...autoPlotGroups(plots, AppTime.toBerlin(AppTime.nowUtc()).year)];
});

String groupName(AppLocalizations l10n, PlotGroupInfo g) =>
    g.auto == AutoGroup.newPlanting ? l10n.plotGroupNewPlanting(g.name) : g.name;

String plotGroupErrorText(AppLocalizations l10n, Object error) => switch (error) {
  ApiException(code: 'plot_group_exists') => l10n.plotGroupExists,
  ApiException(code: 'version_conflict') => l10n.sprayVersionConflict,
  _ => errorText(l10n, error),
};

/// Current plots of [group], in list order.
List<PlotInfo> groupPlots(PlotGroupInfo group, List<PlotInfo> plots) {
  final ids = group.plotIds.toSet();
  return [
    for (final p in plots)
      if (ids.contains(p.id)) p,
  ];
}

/// Plot groups of the farm; admin only, online (ADR-027).
class PlotGroupsScreen extends ConsumerWidget {
  const PlotGroupsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final groups = ref.watch(plotGroupsProvider);
    final plots = ref.watch(plotsProvider).value ?? const <PlotInfo>[];
    final auto = [
      for (final g in ref.watch(allPlotGroupsProvider))
        if (g.auto != null) g,
    ];
    Widget tile(PlotGroupInfo g) {
      final members = groupPlots(g, plots);
      final area = members.fold<double>(0, (s, p) => s + plotAreaM2(p));
      return ListTile(
        leading: CircleAvatar(backgroundColor: g.displayColor, radius: 12),
        title: Text(groupName(l10n, g)),
        subtitle: Text(
          [
            l10n.sprayPlotsCount(members.length),
            Units.area(area, locale),
            if (members.isNotEmpty) members.map((p) => p.name).join(', '),
          ].join(' · '),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: g.auto == null ? null : const Icon(Icons.auto_awesome_outlined),
        onTap: g.auto == null ? () => _edit(context, ref, g, plots) : null,
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.plotGroupsTitle)),
      body: groups.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(errorText(l10n, e))),
        data: (own) => ListView(
          padding: const EdgeInsets.only(bottom: 88),
          children: [
            _Header(l10n.plotGroupsOwn),
            if (own.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Text(l10n.plotGroupsEmpty),
              ),
            for (final g in own) tile(g),
            if (auto.isNotEmpty) ...[
              _Header(l10n.plotGroupsAuto),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(l10n.plotGroupsAutoHint, style: Theme.of(context).textTheme.bodySmall),
              ),
              for (final g in auto) tile(g),
            ],
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(context, ref, null, plots),
        icon: const Icon(Icons.add),
        label: Text(l10n.plotGroupAdd),
      ),
    );
  }

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    PlotGroupInfo? group,
    List<PlotInfo> plots,
  ) async {
    final changed = await showDialog<bool>(
      context: context,
      builder: (context) => _GroupDialog(group: group, plots: plots),
    );
    if (!(changed ?? false)) return;
    final services = ref.read(servicesProvider);
    await services?.plotGroups.refresh();
    await services?.scheduler?.runNow();
  }
}

class _GroupDialog extends ConsumerStatefulWidget {
  const _GroupDialog({required this.group, required this.plots});

  final PlotGroupInfo? group;
  final List<PlotInfo> plots;

  @override
  ConsumerState<_GroupDialog> createState() => _GroupDialogState();
}

class _GroupDialogState extends ConsumerState<_GroupDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.group?.name);
  late var _color = widget.group?.color ?? plotGroupColors.first;
  late var _plotIds = [
    for (final p
        in widget.group == null ? const <PlotInfo>[] : groupPlots(widget.group!, widget.plots))
      p.id,
  ];
  var _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    final l10n = AppLocalizations.of(context);
    final api = ref.read(servicesProvider)?.plotAdmin;
    if (api == null) return;
    setState(() => _busy = true);
    try {
      final group = widget.group;
      if (group == null) {
        await api.createGroup(_name.text.trim(), _color, _plotIds);
      } else {
        // Closed periods stay in the group for evaluations (ADR-027).
        final current = {for (final p in widget.plots) p.id};
        final closed = [
          for (final id in group.plotIds)
            if (!current.contains(id)) id,
        ];
        await api.updateGroup(group.id, group.version, {
          'name': _name.text.trim(),
          'color': _color,
          'plot_ids': [...closed, ..._plotIds],
        });
      }
      if (mounted) Navigator.pop(context, true);
    } on Object catch (e) {
      if (mounted) showSnack(context, plotGroupErrorText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final group = widget.group!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(l10n.plotGroupDeleteConfirm(group.name)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.plotGroupDelete),
          ),
        ],
      ),
    );
    if (!(confirmed ?? false) || !mounted) return;
    try {
      await ref.read(servicesProvider)?.plotAdmin.updateGroup(group.id, group.version, {
        'active': false,
      });
      if (mounted) Navigator.pop(context, true);
    } on Object catch (e) {
      if (mounted) showSnack(context, plotGroupErrorText(l10n, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final byId = {for (final p in widget.plots) p.id: p};
    return AlertDialog(
      title: Text(widget.group == null ? l10n.plotGroupAdd : l10n.plotGroupEdit),
      content: SizedBox(
        width: 480,
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: _name,
                  autofocus: widget.group == null,
                  decoration: InputDecoration(labelText: l10n.plotGroupName),
                  maxLength: 100,
                  validator: (v) => (v ?? '').trim().isEmpty ? l10n.plotGroupNameRequired : null,
                ),
                Text(l10n.plotGroupColor, style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final c in plotGroupColors)
                      InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => setState(() => _color = c),
                        child: CircleAvatar(
                          radius: 16,
                          backgroundColor: Color(int.parse(c.substring(1), radix: 16) | 0xFF000000),
                          child: c == _color ? const Icon(Icons.check, color: Colors.white) : null,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${l10n.plotGroupPlots} (${_plotIds.length})',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                    TextButton.icon(
                      icon: const Icon(Icons.checklist),
                      label: Text(l10n.sprayPlotsChoose),
                      onPressed: () async {
                        final chosen = await showPlotPicker(
                          context,
                          plots: widget.plots,
                          selected: _plotIds,
                          title: l10n.plotGroupPlots,
                        );
                        if (chosen != null) setState(() => _plotIds = chosen);
                      },
                    ),
                  ],
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    for (final id in _plotIds)
                      InputChip(
                        label: Text(byId[id]?.name ?? l10n.sprayUnknown),
                        onDeleted: () => setState(() => _plotIds = [..._plotIds]..remove(id)),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        if (widget.group != null)
          TextButton(onPressed: _busy ? null : _delete, child: Text(l10n.plotGroupDelete)),
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(onPressed: _busy ? null : _save, child: Text(l10n.save)),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
    child: Text(text, style: Theme.of(context).textTheme.titleSmall),
  );
}
