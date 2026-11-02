import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/auth_controller.dart';
import '../../core/units.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../machines/machine_upkeep.dart';
import '../../work/work_master.dart';
import '../work/work_session_texts.dart';

/// All machine events with photos, also reversed ones (ADR-039).
final machineEventsProvider = StreamProvider<List<MachineEventInfo>>((ref) {
  final upkeep = ref.watch(servicesProvider)?.machineUpkeep;
  return upkeep?.watchEvents() ?? Stream.value(const []);
});

final maintenanceItemsProvider = StreamProvider<List<MaintenanceItemInfo>>((ref) {
  final upkeep = ref.watch(servicesProvider)?.machineUpkeep;
  return upkeep?.watchItems() ?? Stream.value(const []);
});

/// Events still valid, oldest first.
final validMachineEventsProvider = Provider<List<MachineEventInfo>>(
  (ref) => validMachineEvents(ref.watch(machineEventsProvider).value ?? const []),
);

/// The hour meter per machine; only meaningful where all work is known (admin, staff).
final hourMetersProvider = Provider<Map<String, HourMeter>>((ref) {
  final machines = ref.watch(machinesProvider).value ?? const <MachineInfo>[];
  final valid = ref.watch(validMachineEventsProvider);
  final sessions = ref.watch(workSessionsProvider).value ?? const [];
  return {
    for (final m in machines)
      m.id: HourMeter(
        machineId: m.id,
        startHours: m.hourMeterStart,
        valid: valid,
        sessions: sessions,
      ),
  };
});

/// "1.234,5 h".
String formatMeter(double hours, String locale) => '${Units.decimal(hours, locale, digits: 1)} h';

String machineEventLabel(AppLocalizations l10n, MachineEventKind kind) => switch (kind) {
  MachineEventKind.hourMeterReading => l10n.machineReading,
  MachineEventKind.maintenanceDone => l10n.machineMaintenanceDone,
  MachineEventKind.defect => l10n.machineDefect,
  MachineEventKind.defectResolved => l10n.machineDefectResolved,
};

IconData machineEventIcon(MachineEventKind kind) => switch (kind) {
  MachineEventKind.hourMeterReading => Icons.speed,
  MachineEventKind.maintenanceDone => Icons.build_circle_outlined,
  MachineEventKind.defect => Icons.report_problem_outlined,
  MachineEventKind.defectResolved => Icons.check_circle_outline,
};

Color dueColor(MaintenanceDue due) => switch (due) {
  MaintenanceDue.due => Colors.red.shade700,
  MaintenanceDue.soon => Colors.orange.shade700,
  MaintenanceDue.ok => Colors.green.shade700,
  MaintenanceDue.notRecorded => Colors.grey.shade600,
};

/// "Ölwechsel: fällig · 12 h drüber" and the like.
String dueText(AppLocalizations l10n, MaintenanceState s, String locale) {
  final parts = <String>[
    switch (s.due) {
      MaintenanceDue.due => l10n.maintenanceDue,
      MaintenanceDue.soon => l10n.maintenanceSoon,
      MaintenanceDue.ok => l10n.maintenanceOk,
      MaintenanceDue.notRecorded => l10n.maintenanceNotRecorded,
    },
    if (s.hoursLeft case final h?)
      h >= 0
          ? l10n.maintenanceHoursLeft(Units.decimal(h, locale, digits: 0))
          : l10n.maintenanceHoursOver(Units.decimal(-h, locale, digits: 0)),
    if (s.daysLeft case final d?)
      d >= 0 ? l10n.maintenanceDaysLeft(d) : l10n.maintenanceDaysOver(-d),
  ];
  return parts.join(' · ');
}

/// "alle 250 h / 365 Tage".
String intervalText(AppLocalizations l10n, MaintenanceItemInfo item, String locale) =>
    l10n.maintenanceEvery(
      [
        if (item.intervalHours case final h?) '${Units.decimal(h, locale, digits: 0)} h',
        if (item.intervalDays case final d?) l10n.maintenanceDays(d),
      ].join(' / '),
    );
