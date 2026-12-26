import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/auth_controller.dart';
import '../../auth/session.dart';
import '../../l10n/gen/app_localizations.dart';
import '../messages.dart';
import '../widgets/inset_group.dart';

/// One step of the setup checklist (ADR-092), as the server reports it.
@immutable
class SetupStep {
  const SetupStep({required this.key, required this.done, required this.manual, this.count});

  factory SetupStep.fromJson(Map<String, dynamic> j) => SetupStep(
    key: j['key'] as String,
    done: j['done'] == true,
    manual: j['manual'] == true,
    count: j['count'] as int?,
  );

  final String key;
  final bool done;
  final bool manual;
  final int? count;
}

@immutable
class SetupChecklist {
  const SetupChecklist({required this.hidden, required this.steps});

  factory SetupChecklist.fromJson(Map<String, dynamic> j) => SetupChecklist(
    hidden: j['hidden'] == true,
    steps: [
      for (final s in (j['items'] as List).cast<Map<String, dynamic>>()) SetupStep.fromJson(s),
    ],
  );

  final bool hidden;
  final List<SetupStep> steps;

  int get done => steps.where((s) => s.done).length;
  bool get complete => done == steps.length;

  /// The first step still to do.
  SetupStep? get next => steps.where((s) => !s.done).firstOrNull;
}

const checklistPath = '/api/v1/admin/setup/checklist';

/// Kept, so that coming back to the overview shows it at once; the page asks again.
final setupChecklistProvider = FutureProvider<SetupChecklist?>((ref) async {
  final services = ref.watch(servicesProvider);
  if (services == null || services.session.user.role != Role.admin) return null;
  try {
    final json = await services.api.get(checklistPath);
    return json is Map<String, dynamic> ? SetupChecklist.fromJson(json) : null;
  } on Object {
    // Older servers have no checklist; offline it waits for the next visit.
    return null;
  }
});

/// Where each step is done.
String setupStepRoute(String key) => switch (key) {
  'farm' => '/admin/farm',
  'plots' => '/plots/import',
  'outlines' => '/',
  'products' => '/products',
  'machines' => '/admin/machines',
  'devices' => '/admin',
  'backup' => '/admin/farm/server',
  _ => '/overview',
};

String setupStepTitle(AppLocalizations l10n, SetupStep step) => switch (step.key) {
  'farm' => l10n.setupStepFarm,
  'plots' => l10n.setupStepPlots,
  'outlines' =>
    step.done || (step.count ?? 0) == 0
        ? l10n.setupStepOutlines
        : l10n.setupStepOutlinesOpen(step.count ?? 0),
  'products' => l10n.setupStepProducts,
  'machines' => l10n.setupStepMachines,
  'devices' => l10n.setupStepDevices,
  'backup' => l10n.setupStepBackup,
  _ => step.key,
};

String setupStepHint(AppLocalizations l10n, String key) => switch (key) {
  'farm' => l10n.setupStepFarmHint,
  'plots' => l10n.setupStepPlotsHint,
  'outlines' => l10n.setupStepOutlinesHint,
  'products' => l10n.setupStepProductsHint,
  'machines' => l10n.setupStepMachinesHint,
  'devices' => l10n.setupStepDevicesHint,
  'backup' => l10n.setupStepBackupHint,
  _ => '',
};

/// The first steps of a new farm on the overview of the web app, until all are done
/// or the farm manager hides them (ADR-092): progress and the next step, the others
/// on tap (ADR-117).
class SetupChecklistCard extends ConsumerStatefulWidget {
  const SetupChecklistCard({super.key, this.web = kIsWeb});

  final bool web;

  @override
  ConsumerState<SetupChecklistCard> createState() => _SetupChecklistCardState();
}

class _SetupChecklistCardState extends ConsumerState<SetupChecklistCard> {
  var _all = false;

  Future<void> _update(BuildContext context, Map<String, Object> body) async {
    final api = ref.read(servicesProvider)?.api;
    if (api == null) return;
    try {
      await api.put(checklistPath, body: body);
      ref.invalidate(setupChecklistProvider);
    } on Object catch (e) {
      if (context.mounted) showSnack(context, errorText(AppLocalizations.of(context), e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = widget.web ? ref.watch(setupChecklistProvider).value : null;
    if (list == null || list.hidden || list.complete) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final next = list.next;
    return InsetGroup(
      children: [
        ListTile(
          leading: const Icon(Icons.checklist),
          title: Text(
            l10n.setupChecklistTitle(list.done, list.steps.length),
            style: theme.textTheme.titleMedium,
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 6),
            // The title says it already.
            child: ExcludeSemantics(
              child: LinearProgressIndicator(
                value: list.done / list.steps.length,
                minHeight: 6,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
        ),
        for (final step in list.steps)
          if (_all || step == next)
            ListTile(
              leading: step.manual
                  ? Checkbox(
                      value: step.done,
                      onChanged: (v) => _update(context, {
                        'ticked': {step.key: v ?? false},
                      }),
                    )
                  : Icon(
                      step.done ? Icons.check_circle : Icons.radio_button_unchecked,
                      color: step.done ? theme.colorScheme.primary : theme.colorScheme.outline,
                    ),
              title: Text(
                setupStepTitle(l10n, step),
                style: step.done ? TextStyle(color: theme.colorScheme.onSurfaceVariant) : null,
              ),
              subtitle: step.done ? null : Text(setupStepHint(l10n, step.key)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.go(setupStepRoute(step.key)),
            ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: () => setState(() => _all = !_all),
                  child: Text(_all ? l10n.overviewShowLess : l10n.overviewSetupAll),
                ),
                TextButton(
                  onPressed: () => _update(context, {'hidden': true}),
                  child: Text(l10n.setupChecklistHide),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
