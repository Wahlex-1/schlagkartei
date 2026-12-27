import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/time.dart';
import '../../farm/modules.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../tasks/done_task.dart';
import '../../work/work_master.dart';
import '../../work/work_session_repository.dart';
import '../products/product_texts.dart';
import '../widgets/form_parts.dart';
import '../widgets/sheet.dart';
import '../work/crew_field.dart';
import '../work/work_session_edit_screen.dart';
import '../work/work_session_texts.dart';

/// What the form of a finished task holds beyond type and plots (ADR-112).
class DoneInput {
  DoneInput({required String me}) : crew = [me];

  /// Its ids stay the same while the form is open.
  final sender = DoneTaskSender();
  var day = berlinToday();
  List<String> crew;
  var helpers = 0;
  String? machineId;
  String? implementId;

  /// From-to rather than a number of hours.
  var span = true;
  TimeOfDay? from;
  TimeOfDay? to;
  final hours = TextEditingController();

  void dispose() => hours.dispose();

  String get fingerprint => [
    day,
    crew.join(','),
    helpers,
    machineId,
    implementId,
    span,
    from,
    to,
    hours.text.trim(),
  ].join('|');

  DateTime at(TimeOfDay t) => AppTime.fromBerlin(day.year, day.month, day.day, t.hour, t.minute);

  /// The time as entered; null when left empty.
  DoneTime? get time {
    if (!span) {
      final perPerson = parseHours(hours.text);
      return perPerson == null ? null : DoneHours(perPerson);
    }
    final (start, end) = (from, to);
    return start == null || end == null ? null : DoneSpan(at(start), at(end));
  }

  /// Why the time cannot be saved; empty is allowed.
  String? problem(AppLocalizations l10n) {
    if (!span) {
      return hours.text.trim().isNotEmpty && parseHours(hours.text) == null
          ? l10n.doneHoursInvalid
          : null;
    }
    if (from == null && to == null) return null;
    return switch (time) {
      DoneSpan(:final start, :final end) when !end.isAfter(start) => l10n.workEndNotAfterStart,
      DoneSpan(:final end) when end.isAfter(AppTime.nowUtc()) => l10n.taskDoneFuture,
      null => l10n.taskDoneSpanIncomplete,
      _ => null,
    };
  }
}

/// Day, people, machine and time of a task that is already done.
class DoneFields extends ConsumerWidget {
  const DoneFields({
    required this.input,
    required this.people,
    required this.plotCount,
    required this.hasRecord,
    required this.onChanged,
    this.leading,
    this.timeKey,
    super.key,
  });

  /// Above the day, e.g. the choice "already done".
  final Widget? leading;

  /// Where a wrong time is, to scroll there on saving.
  final Key? timeKey;
  final DoneInput input;
  final List<CrewMember> people;
  final int plotCount;

  /// An application or fertiliser record follows; work is then only kept with a time.
  final bool hasRecord;
  final VoidCallback onChanged;

  Future<void> _pickTime(BuildContext context, {required bool start}) async {
    final picked = await pickTime(
      context: context,
      initialTime:
          (start ? input.from : input.to ?? input.from) ?? const TimeOfDay(hour: 7, minute: 0),
    );
    if (picked == null) return;
    start ? input.from = picked : input.to = picked;
    onChanged();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final machines = ref.watch(machinesProvider).value ?? const <MachineInfo>[];
    final withMachines =
        (ref.watch(farmModulesProvider).value ?? FarmModules.defaults).machines &&
        machines.isNotEmpty;
    final problem = input.problem(l10n);
    final time = problem == null ? input.time : null;
    final perPerson = switch (time) {
      DoneSpan(:final start, :final end) => end.difference(start),
      DoneHours(:final perPerson) => perPerson,
      null => null,
    };
    final count = input.crew.length + input.helpers;
    final today = berlinToday();
    VoidCallback? clear(TimeOfDay? t) => t == null
        ? null
        : () {
            input
              ..from = null
              ..to = null;
            onChanged();
          };
    ButtonSegment<bool> way(bool span, String text) => ButtonSegment(
      value: span,
      label: FittedBox(fit: BoxFit.scaleDown, child: Text(text)),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FormSection(
          title: l10n.formWhen,
          children: [
            ?leading,
            DateField(
              label: l10n.taskDoneOnLabel,
              value: input.day,
              first: DateTime(today.year - 2),
              last: today,
              onChanged: (d) {
                input.day = d;
                onChanged();
              },
            ),
            Column(
              key: timeKey,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.taskDoneTime, style: theme.textTheme.titleSmall),
                FieldNote(hasRecord ? l10n.taskDoneTimeOptionalRecord : l10n.taskDoneTimeOptional),
                const SizedBox(height: 8),
                SegmentedButton<bool>(
                  showSelectedIcon: false,
                  segments: [way(true, l10n.taskDoneTimeSpan), way(false, l10n.taskDoneTimeHours)],
                  selected: {input.span},
                  onSelectionChanged: (v) {
                    input.span = v.single;
                    onChanged();
                  },
                ),
                const SizedBox(height: 12),
                if (input.span)
                  FieldRow(
                    minWidth: 120,
                    children: [
                      PickField(
                        label: l10n.timeFrom,
                        value: input.from?.format(context),
                        icon: Icons.schedule,
                        onTap: () => _pickTime(context, start: true),
                        onClear: clear(input.from),
                      ),
                      PickField(
                        label: l10n.timeTo,
                        value: input.to?.format(context),
                        icon: Icons.schedule,
                        onTap: () => _pickTime(context, start: false),
                        onClear: clear(input.to),
                      ),
                    ],
                  )
                else
                  TextField(
                    controller: input.hours,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: l10n.doneHoursPerPerson,
                      suffixText: 'h',
                    ),
                    onChanged: (_) => onChanged(),
                  ),
                if (problem != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: FieldNote(problem, error: true),
                  ),
                if (perPerson != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      [
                        l10n.workFieldTime(formatHours(perPerson)),
                        if (count > 1) l10n.workCrewTime(formatHours(perPerson * count)),
                        if (plotCount > 1) l10n.taskDoneTimeSplit,
                      ].join(' · '),
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
              ],
            ),
          ],
        ),
        FormSection(
          title: l10n.formWho,
          children: [
            CrewField(
              candidates: people,
              crew: input.crew,
              helpers: input.helpers,
              onCrewChanged: (crew) {
                input.crew = crew;
                onChanged();
              },
              onHelpersChanged: (v) {
                input.helpers = v;
                onChanged();
              },
              showHint: true,
              showTitle: false,
            ),
          ],
        ),
        if (withMachines)
          FormSection(
            title: l10n.formWithWhat,
            children: [
              FieldRow(
                minWidth: FieldRow.nameWidth,
                children: [
                  MachineField(
                    label: l10n.workMachine,
                    machines: machines,
                    value: input.machineId,
                    onChanged: (v) {
                      input.machineId = v;
                      onChanged();
                    },
                  ),
                  MachineField(
                    label: l10n.workImplement,
                    machines: machines,
                    value: input.implementId,
                    onChanged: (v) {
                      input.implementId = v;
                      onChanged();
                    },
                  ),
                ],
              ),
            ],
          ),
      ],
    );
  }
}
