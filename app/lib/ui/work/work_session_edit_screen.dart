import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/auth_controller.dart';
import '../../core/time.dart';
import '../../core/units.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../../work/work_master.dart';
import '../../work/work_session.dart';
import '../../work/work_session_repository.dart';
import '../messages.dart';
import '../plots/plot_groups_screen.dart';
import '../plots/plot_picker_dialog.dart';
import '../plots/plots_screen.dart';
import '../products/product_texts.dart';
import '../spray/spray_texts.dart';
import 'work_session_texts.dart';

/// Enters work afterwards for oneself or a crew, always with from-to times
/// (ADR-031). Writes locally on mobile (rule 1).
class WorkSessionEditScreen extends ConsumerWidget {
  const WorkSessionEditScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final types = ref.watch(workTypesProvider);
    final plots = ref.watch(plotsProvider);
    final machines = ref.watch(machinesProvider);
    final ready = types.hasValue && plots.hasValue && machines.hasValue;
    final error = types.error ?? plots.error ?? machines.error;

    if (!ready) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.workAdd)),
        body: Center(
          child: error != null ? Text(errorText(l10n, error)) : const CircularProgressIndicator(),
        ),
      );
    }
    return _WorkForm(types: types.value!, plots: plots.value!, machines: machines.value!);
  }
}

/// One plot (or a time span without plot) in the form.
class _Segment {
  _Segment({required this.start, required this.end, this.plot});

  final PlotInfo? plot;
  TimeOfDay start;
  TimeOfDay end;
  var mode = AreaMode.full;
  final amount = TextEditingController();

  void dispose() => amount.dispose();
}

int _minutes(TimeOfDay t) => t.hour * 60 + t.minute;

TimeOfDay _plusMinutes(TimeOfDay t, int minutes) {
  final m = (_minutes(t) + minutes).clamp(0, 23 * 60 + 59);
  return TimeOfDay(hour: m ~/ 60, minute: m % 60);
}

class _WorkForm extends ConsumerStatefulWidget {
  const _WorkForm({required this.types, required this.plots, required this.machines});

  final List<WorkTypeInfo> types;
  final List<PlotInfo> plots;
  final List<MachineInfo> machines;

  @override
  ConsumerState<_WorkForm> createState() => _WorkFormState();
}

class _WorkFormState extends ConsumerState<_WorkForm> {
  WorkTypeInfo? _type;
  String? _machineId;
  String? _implementId;
  late DateTime _day = _today();
  late final _crew = <String>[ref.read(servicesProvider)!.session.user.id];
  final _segments = <_Segment>[];
  final _note = TextEditingController();
  var _busy = false;
  var _submitted = false;

  late final _plotById = {for (final p in widget.plots) p.id: p};

  static DateTime _today() {
    final now = AppTime.toBerlin(AppTime.nowUtc());
    return DateTime.utc(now.year, now.month, now.day);
  }

  @override
  void dispose() {
    _note.dispose();
    for (final s in _segments) {
      s.dispose();
    }
    super.dispose();
  }

  DateTime _at(TimeOfDay t) =>
      AppTime.fromBerlin(_day.year, _day.month, _day.day, t.hour, t.minute);

  List<WorkSegment> get _workSegments => [
    for (final s in _segments)
      WorkSegment(
        plotId: s.plot?.id,
        plotAreaM2: s.plot == null ? null : plotAreaM2(s.plot!),
        plotRowCount: s.plot?.rowCount,
        startedAt: _at(s.start),
        endedAt: _at(s.end),
        areaMode: s.mode,
        rows: s.mode == AreaMode.rows ? int.tryParse(s.amount.text.trim()) : null,
        sharePct: s.mode == AreaMode.share ? Units.parse(s.amount.text) : null,
      ),
  ];

  /// New segments start where the latest one ended.
  TimeOfDay get _nextStart {
    if (_segments.isEmpty) return const TimeOfDay(hour: 7, minute: 0);
    return _segments.map((s) => s.end).reduce((a, b) => _minutes(a) >= _minutes(b) ? a : b);
  }

  Future<void> _addPlots() async {
    final taken = {for (final s in _segments) ?s.plot?.id};
    final chosen = await showPlotPicker(
      context,
      plots: widget.plots,
      selected: const [],
      groups: ref.read(allPlotGroupsProvider),
    );
    if (chosen == null) return;
    setState(() {
      for (final id in chosen) {
        final plot = _plotById[id];
        if (plot == null || taken.contains(id)) continue;
        final start = _nextStart;
        _segments.add(_Segment(plot: plot, start: start, end: _plusMinutes(start, 60)));
      }
    });
  }

  void _addTimeSpan() => setState(() {
    final start = _nextStart;
    _segments.add(_Segment(start: start, end: _plusMinutes(start, 60)));
  });

  Future<void> _pickDay() async {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(_day.year, _day.month, _day.day),
      firstDate: DateTime(_day.year - 1),
      lastDate: DateTime(_today().year, _today().month, _today().day),
      locale: Locale(locale.split('-').first),
    );
    if (picked != null) setState(() => _day = DateTime.utc(picked.year, picked.month, picked.day));
  }

  Future<void> _pickTime(_Segment s, {required bool start}) async {
    final picked = await showTimePicker(context: context, initialTime: start ? s.start : s.end);
    if (picked == null) return;
    setState(() {
      if (start) {
        s.start = picked;
      } else {
        s.end = picked;
      }
    });
  }

  Future<void> _chooseCrew(List<CrewMember> candidates) async {
    final chosen = await showDialog<List<String>>(
      context: context,
      builder: (_) => _CrewPicker(candidates: candidates, selected: _crew),
    );
    if (chosen == null || chosen.isEmpty) return;
    setState(() {
      _crew
        ..clear()
        ..addAll(chosen);
    });
  }

  Future<void> _save() async {
    setState(() => _submitted = true);
    final type = _type;
    final segments = _workSegments;
    if (type == null || segments.isEmpty || _crew.isEmpty) return;
    if (checkSegments(segments, countsArea: type.countsArea).isNotEmpty) return;
    final l10n = AppLocalizations.of(context);
    final services = ref.read(servicesProvider);
    if (services == null) return;
    final session = WorkBookings(userId: services.session.user.id).create(
      crewUserIds: _crew,
      workTypeId: type.id,
      machineId: _machineId,
      implementId: _implementId,
      note: _note.text.trim().isEmpty ? null : _note.text.trim(),
      segments: segments,
    );
    setState(() => _busy = true);
    try {
      await services.workSessions.record(session);
      if (!mounted) return;
      showSnack(context, l10n.workSaved);
      context.pushReplacement('/work/${session.id}');
    } on Object catch (e) {
      if (mounted) showSnack(context, workSessionErrorText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final language = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final error = theme.colorScheme.error;
    final candidates = ref.watch(crewCandidatesProvider).value ?? const <CrewMember>[];
    final names = {for (final c in candidates) c.id: c.name};
    final type = _type;
    final segments = _workSegments;
    final problems = type == null
        ? const <SegmentProblem>[]
        : checkSegments(segments, countsArea: type.countsArea);
    final fieldTime = segments.fold(Duration.zero, (s, x) => s + x.endedAt.difference(x.startedAt));
    final area = segments.fold<double>(0, (s, x) => s + (x.workedAreaM2 ?? 0));
    final types = [...widget.types]
      ..sort((a, b) {
        final c = a.category.index.compareTo(b.category.index);
        return c != 0 ? c : a.nameIn(language).compareTo(b.nameIn(language));
      });

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.workAdd),
        actions: [TextButton(onPressed: _busy ? null : _save, child: Text(l10n.save))],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButtonFormField<WorkTypeInfo>(
            initialValue: _type,
            decoration: InputDecoration(
              labelText: l10n.workType,
              errorText: _submitted && type == null ? l10n.workTypeRequired : null,
            ),
            items: [
              for (final t in types) DropdownMenuItem(value: t, child: Text(t.nameIn(language))),
            ],
            onChanged: (v) => setState(() => _type = v),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            icon: const Icon(Icons.event),
            label: Text('${l10n.workDay}: ${formatDate(_day, locale)}'),
            onPressed: _pickDay,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Text(l10n.workCrew, style: theme.textTheme.titleMedium),
              const Spacer(),
              if (candidates.length > 1)
                TextButton.icon(
                  icon: const Icon(Icons.group_add_outlined),
                  label: Text(l10n.workCrewChoose),
                  onPressed: () => _chooseCrew(candidates),
                ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final id in _crew)
                InputChip(
                  avatar: const Icon(Icons.person_outline, size: 18),
                  label: Text(names[id] ?? l10n.sprayUnknown),
                  onDeleted: _crew.length > 1 ? () => setState(() => _crew.remove(id)) : null,
                ),
            ],
          ),
          if (_crew.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(l10n.workCrewHint, style: theme.textTheme.bodySmall),
            ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              SizedBox(
                width: 260,
                child: _MachineField(
                  label: l10n.workMachine,
                  machines: widget.machines,
                  value: _machineId,
                  onChanged: (v) => setState(() => _machineId = v),
                ),
              ),
              SizedBox(
                width: 260,
                child: _MachineField(
                  label: l10n.workImplement,
                  machines: widget.machines,
                  value: _implementId,
                  onChanged: (v) => setState(() => _implementId = v),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Text(l10n.workSegments, style: theme.textTheme.titleMedium),
              const Spacer(),
              if (type != null && !type.countsArea)
                TextButton.icon(
                  icon: const Icon(Icons.more_time),
                  label: Text(l10n.workAddTimeSpan),
                  onPressed: _addTimeSpan,
                ),
              TextButton.icon(
                icon: const Icon(Icons.add_location_alt_outlined),
                label: Text(l10n.workAddPlots),
                onPressed: _addPlots,
              ),
            ],
          ),
          if (_segments.isEmpty)
            Text(
              l10n.workSegmentsRequired,
              style: _submitted ? TextStyle(color: error) : theme.textTheme.bodySmall,
            ),
          for (final (i, s) in _segments.indexed)
            _segmentCard(
              s,
              [
                for (final p in problems)
                  if (p.index == i) p,
              ],
              l10n,
              locale,
              theme,
            ),
          if (segments.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              [
                l10n.workFieldTime(formatHours(fieldTime)),
                if (_crew.length > 1) l10n.workCrewTime(formatHours(fieldTime * _crew.length)),
                if (area > 0) Units.area(area, locale),
              ].join(' · '),
              style: theme.textTheme.titleSmall,
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _note,
            decoration: InputDecoration(labelText: l10n.sprayNotes),
            minLines: 1,
            maxLines: 4,
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _segmentCard(
    _Segment s,
    List<SegmentProblem> problems,
    AppLocalizations l10n,
    String locale,
    ThemeData theme,
  ) {
    final plot = s.plot;
    final segment = _workSegments[_segments.indexOf(s)];
    final duration = segment.endedAt.difference(segment.startedAt);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 4, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    [
                      plot?.name ?? l10n.workNoPlot,
                      if (plot != null) Units.area(plotAreaM2(plot), locale),
                    ].join(' · '),
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(() {
                    _segments.remove(s);
                    s.dispose();
                  }),
                ),
              ],
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                OutlinedButton(
                  onPressed: () => _pickTime(s, start: true),
                  child: Text('${l10n.workFrom} ${s.start.format(context)}'),
                ),
                OutlinedButton(
                  onPressed: () => _pickTime(s, start: false),
                  child: Text('${l10n.workTo} ${s.end.format(context)}'),
                ),
                if (duration > Duration.zero) Text(formatHours(duration)),
              ],
            ),
            if (plot != null) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SegmentedButton<AreaMode>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(value: AreaMode.full, label: Text(l10n.workAreaFull)),
                      ButtonSegment(
                        value: AreaMode.rows,
                        label: Text(l10n.workAreaRows),
                        enabled: plot.rowCount != null,
                      ),
                      ButtonSegment(value: AreaMode.share, label: Text(l10n.workAreaShare)),
                    ],
                    selected: {s.mode},
                    onSelectionChanged: (v) => setState(() {
                      s
                        ..mode = v.single
                        ..amount.clear();
                    }),
                  ),
                  if (s.mode != AreaMode.full)
                    SizedBox(
                      width: 140,
                      child: TextField(
                        controller: s.amount,
                        decoration: InputDecoration(
                          labelText: s.mode == AreaMode.rows
                              ? l10n.workRowsOf(plot.rowCount ?? 0)
                              : l10n.workSharePct,
                        ),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  if (segment.workedAreaM2 case final m2? when s.mode != AreaMode.full)
                    Text(Units.area(m2, locale)),
                ],
              ),
            ],
            for (final p in problems)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(switch (p) {
                  EndNotAfterStart() => l10n.workEndNotAfterStart,
                  SegmentOverlap() => l10n.workOverlap,
                  PlotMissing() => l10n.workPlotMissing,
                  RowsInvalid() => l10n.workRowsInvalid(plot?.rowCount ?? 0),
                  ShareInvalid() => l10n.sprayShareInvalid,
                }, style: TextStyle(color: theme.colorScheme.error)),
              ),
          ],
        ),
      ),
    );
  }
}

class _MachineField extends StatelessWidget {
  const _MachineField({
    required this.label,
    required this.machines,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final List<MachineInfo> machines;
  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DropdownButtonFormField<String?>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        DropdownMenuItem(value: null, child: Text(l10n.workMachineNone)),
        for (final m in machines) DropdownMenuItem(value: m.id, child: Text(m.name)),
      ],
      onChanged: onChanged,
    );
  }
}

class _CrewPicker extends StatefulWidget {
  const _CrewPicker({required this.candidates, required this.selected});

  final List<CrewMember> candidates;
  final List<String> selected;

  @override
  State<_CrewPicker> createState() => _CrewPickerState();
}

class _CrewPickerState extends State<_CrewPicker> {
  late final _chosen = <String>{...widget.selected};

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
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
