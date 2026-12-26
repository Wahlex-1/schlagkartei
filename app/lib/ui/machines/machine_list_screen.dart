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
    final theme = Theme.of(context);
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
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        [
                          machineKindText(l10n, m.kind),
                          if (staff && meter != null) formatMeter(meter.at(now), locale),
                        ].join(' · '),
                      ),
                      if (defects > 0)
                        _Notice(
                          Icons.report_problem,
                          l10n.machineDefectsCount(defects),
                          theme.colorScheme.error,
                        ),
                      if (due > 0)
                        _Notice(
                          Icons.build,
                          l10n.machineMaintenanceDueCount(due),
                          theme.colorScheme.error,
                        ),
                      if (soon > 0)
                        _Notice(Icons.build, l10n.machineMaintenanceSoonCount(soon), null),
                    ],
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/machines/${m.id}'),
                );
              },
            ),
    );
  }
}

/// What needs attention, in words with its icon.
class _Notice extends StatelessWidget {
  const _Notice(this.icon, this.text, this.color);

  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 2),
    child: Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: TextStyle(color: color, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}
