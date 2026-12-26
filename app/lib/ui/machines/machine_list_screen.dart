import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/auth_controller.dart';
import '../../auth/session.dart';
import '../../core/time.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../machines/machine_upkeep.dart';
import '../widgets/app_page.dart';
import '../widgets/grouped_list.dart';
import '../work/work_session_texts.dart';
import '../work/work_texts.dart';
import 'machine_texts.dart';

/// The machines with hours, open defects and due maintenance (ADR-039).
/// Seasonal workers see the machines and their defects, without hours.
class MachineListScreen extends ConsumerWidget {
  const MachineListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final services = ref.watch(servicesProvider);
    final staff = services?.session.user.role != Role.seasonal;
    final machines = ref.watch(machinesProvider);
    final valid = ref.watch(validMachineEventsProvider);
    final items = ref.watch(maintenanceItemsProvider).value ?? const <MaintenanceItemInfo>[];
    final meters = ref.watch(hourMetersProvider);
    final now = AppTime.nowUtc();

    final list = [...?machines.value?.where((m) => m.active)]
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    return AppPage(
      title: l10n.machinesTitle,
      backTo: '/more',
      actions: [
        if (services?.session.isAdmin ?? false)
          PageAction(
            label: l10n.machinesMasterData,
            icon: Icons.edit_note,
            onPressed: () => context.push('/admin/machines'),
          ),
      ],
      body: machines.value == null
          ? const Center(child: CircularProgressIndicator())
          : list.isEmpty
          ? EmptyState(
              icon: Icons.agriculture_outlined,
              text: l10n.machinesIntro,
              actionLabel: (services?.session.isAdmin ?? false) ? l10n.machineAdd : null,
              onAction: () => context.push('/admin/machines'),
            )
          : GroupedList(
              itemCount: list.length,
              itemBuilder: (context, i) {
                final m = list[i];
                final defects = openDefects(m.id, valid).length;
                final meter = meters[m.id];
                final states = [
                  if (staff && meter != null)
                    for (final item in items.where((it) => it.machineId == m.id))
                      maintenanceState(item, valid, meter, now),
                ];
                final due = states.where((s) => s.due == MaintenanceDue.due).length;
                final soon = states.where((s) => s.due == MaintenanceDue.soon).length;
                return ListTile(
                  leading: const Icon(Icons.agriculture),
                  title: Text(m.name),
                  subtitle: Text(
                    [
                      machineKindText(l10n, m.kind),
                      if (staff && meter != null) formatMeter(meter.at(now), locale),
                    ].join(' · '),
                  ),
                  trailing: Wrap(
                    spacing: 6,
                    children: [
                      if (defects > 0)
                        _Badge(
                          Icons.report_problem,
                          '$defects',
                          Colors.red.shade700,
                          l10n.machineOpenDefects,
                        ),
                      if (due > 0)
                        _Badge(
                          Icons.build,
                          '$due',
                          dueColor(MaintenanceDue.due),
                          l10n.maintenanceDue,
                        ),
                      if (soon > 0)
                        _Badge(
                          Icons.build,
                          '$soon',
                          dueColor(MaintenanceDue.soon),
                          l10n.maintenanceSoon,
                        ),
                    ],
                  ),
                  onTap: () => context.push('/machines/${m.id}'),
                );
              },
            ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.icon, this.count, this.color, this.tooltip);

  final IconData icon;
  final String count;
  final Color color;
  final String tooltip;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: color),
        Text(
          count,
          style: TextStyle(color: color, fontWeight: FontWeight.bold),
        ),
      ],
    ),
  );
}
