import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

import '../../alerts/alert.dart';
import '../../auth/auth_controller.dart';
import '../../auth/session.dart';
import '../../core/season.dart';
import '../../core/time.dart';
import '../../data/database.dart';
import '../../farm/modules.dart';
import '../../machines/machine_upkeep.dart';
import '../../overview/overview.dart';
import '../../products/product.dart';
import '../../spray/spray_plan.dart';
import '../../sync/server_features.dart';
import '../../tasks/task.dart';
import '../../tasks/task_record.dart';
import '../../work/work_master.dart';
import '../alerts/alert_texts.dart';
import '../fertilising/fert_texts.dart';
import '../machines/machine_texts.dart';
import '../plots/plots_screen.dart';
import '../products/product_texts.dart';
import '../products/products_screen.dart';
import '../spray/application_texts.dart';
import '../spray/spray_texts.dart';
import '../stock/material_need_view.dart';
import '../stock/stock_section.dart';
import '../tasks/record_flow.dart';
import '../tasks/task_texts.dart';
import '../work/work_session_texts.dart';
import 'backup_notice.dart';
import 'setup_checklist.dart';

/// What the overview shows (ADR-117), worked out in one place, so that the page
/// appears at once instead of block by block, and so that it can tell "nothing is
/// due" from "not known".

/// Why something needs attention, the most urgent first: this is the order on the page.
enum AttentionKind {
  overdue,
  backup,
  severeAlert,
  dueToday,
  alert,
  recordMissing,
  machine,
  stock,
  dueSoon,
  machineSoon,
  alertsSeen,
}

sealed class AttentionItem {
  const AttentionItem(this.kind);

  final AttentionKind kind;
}

/// An open task due today, earlier, or within the next six days.
class TaskDue extends AttentionItem {
  const TaskDue(super.kind, this.task, this.days);

  final TaskInfo task;

  /// Days until it is due; negative when overdue.
  final int days;
}

/// A finished task without its record (ADR-114).
class RecordMissing extends AttentionItem {
  const RecordMissing(this.task, this.plotIds) : super(AttentionKind.recordMissing);

  final TaskInfo task;
  final List<String> plotIds;
}

class AlertOpen extends AttentionItem {
  const AlertOpen(super.kind, this.alert, {required this.isNew});

  final AlertInfo alert;

  /// Reported within the last 24 hours.
  final bool isNew;
}

/// Alerts somebody looked at but nobody closed.
class AlertsSeen extends AttentionItem {
  const AlertsSeen(this.count) : super(AttentionKind.alertsSeen);

  final int count;
}

class BackupFailing extends AttentionItem {
  const BackupFailing(this.trouble) : super(AttentionKind.backup);

  final BackupTrouble trouble;
}

class MachineTrouble extends AttentionItem {
  const MachineTrouble(
    super.kind,
    this.machine, {
    this.defects = const [],
    this.due = const [],
    this.soon = const [],
  });

  final MachineInfo machine;
  final List<MachineEventInfo> defects;
  final List<MaintenanceItemInfo> due;
  final List<MaintenanceItemInfo> soon;
}

class StockShort extends AttentionItem {
  const StockShort(this.product, this.shortage) : super(AttentionKind.stock);

  final ProductInfo product;
  final StockShortage shortage;
}

/// Stands for [count] more of the same kind.
class MoreItems extends AttentionItem {
  const MoreItems(super.kind, this.count);

  final int count;
}

/// Alerts of this level and above come before what is due today (0 to 5).
const _severe = 4;

List<AttentionItem> taskAttention(
  Iterable<TaskInfo> tasks,
  Map<String, TaskProgressInfo> progress,
  DateTime today,
) => [
  for (final t in pendingTasks(tasks, progress, today))
    if (switch (taskUrgency(t, today)) {
          TaskUrgency.overdue => AttentionKind.overdue,
          TaskUrgency.today => AttentionKind.dueToday,
          TaskUrgency.thisWeek => AttentionKind.dueSoon,
          TaskUrgency.later || TaskUrgency.noDate => null,
        }
        case final kind?)
      TaskDue(kind, t, t.dueDate!.difference(today).inDays),
];

/// Open tasks without a date or due later: those already begun first.
List<TaskInfo> otherTasks(
  Iterable<TaskInfo> tasks,
  Map<String, TaskProgressInfo> progress,
  DateTime today,
) {
  final other = [
    for (final t in pendingTasks(tasks, progress, today))
      if (taskUrgency(t, today) case TaskUrgency.later || TaskUrgency.noDate) t,
  ];
  bool begun(TaskInfo t) => progress[t.id]?.status == TaskStatus.inProgress;
  return [
    ...other.where(begun),
    for (final t in other)
      if (!begun(t)) t,
  ];
}

List<AttentionItem> alertAttention(Iterable<AlertInfo> all, DateTime now) {
  final summary = alertSummary(all, now);
  final since = now.subtract(const Duration(hours: 24));
  return [
    for (final a in summary.open)
      AlertOpen(
        (a.severity ?? 0) >= _severe ? AttentionKind.severeAlert : AttentionKind.alert,
        a,
        isNew: a.ts.isAfter(since),
      ),
    if (summary.seen > 0) AlertsSeen(summary.seen),
  ];
}

List<AttentionItem> machineAttention(
  Iterable<MachineInfo> machines,
  Iterable<MaintenanceItemInfo> items,
  List<MachineEventInfo> valid,
  Map<String, HourMeter> meters,
  DateTime now,
) {
  final result = <AttentionItem>[];
  for (final m in machines.where((m) => m.active)) {
    final defects = openDefects(m.id, valid);
    final due = <MaintenanceItemInfo>[];
    final soon = <MaintenanceItemInfo>[];
    if (meters[m.id] case final meter?) {
      for (final item in items.where((i) => i.machineId == m.id && i.active)) {
        switch (maintenanceState(item, valid, meter, now).due) {
          case MaintenanceDue.due:
            due.add(item);
          case MaintenanceDue.soon:
            soon.add(item);
          case MaintenanceDue.ok || MaintenanceDue.notRecorded:
            break;
        }
      }
    }
    if (defects.isEmpty && due.isEmpty && soon.isEmpty) continue;
    result.add(
      MachineTrouble(
        defects.isEmpty && due.isEmpty ? AttentionKind.machineSoon : AttentionKind.machine,
        m,
        defects: defects,
        due: due,
        soon: soon,
      ),
    );
  }
  return result;
}

/// The most urgent kind first; within a kind the given order stays.
List<AttentionItem> sortedAttention(Iterable<AttentionItem> items) => [
  for (final kind in AttentionKind.values) ...items.where((i) => i.kind == kind),
];

/// At most [perKind] of each kind, the others as one line, so that many tasks do not
/// push everything else away. One more is shown itself instead of "1 more".
List<AttentionItem> groupedAttention(List<AttentionItem> sorted, {int perKind = 3}) => [
  for (final kind in AttentionKind.values)
    if ([
          for (final i in sorted)
            if (i.kind == kind) i,
        ]
        case final same when same.isNotEmpty)
      if (same.length <= perKind + 1)
        ...same
      else ...[
        ...same.take(perKind),
        MoreItems(kind, same.length - perKind),
      ],
];

/// What the overview is built from, for saying what was checked or is missing.
enum OverviewSource { tasks, records, alerts, machines, stock, plans, plots }

@immutable
class OverviewState {
  const OverviewState({
    this.loading = false,
    this.neverSynced = false,
    this.checked = const {},
    this.failed = const {},
    this.attention = const [],
    this.other = const [],
    this.drafts = const [],
    this.openTasks = 0,
    this.plans = const [],
  });

  /// Something has not answered yet; the page shows placeholders until then.
  final bool loading;

  /// This device has not fetched its data from the server yet.
  final bool neverSynced;

  /// What this person sees here and what is known.
  final Set<OverviewSource> checked;

  /// What could not be loaded.
  final Set<OverviewSource> failed;

  /// Sorted by urgency.
  final List<AttentionItem> attention;

  /// Open tasks that are neither due nor overdue soon.
  final List<TaskInfo> other;

  /// Not released yet; only `admin` has any.
  final List<TaskInfo> drafts;
  final int openTasks;
  final List<SprayPlanInfo> plans;

  /// Only then may the page say that nothing is due.
  bool get allKnown => !loading && !neverSynced && failed.isEmpty;
}

/// Whether this is the web app; backup and setup checklist show there only.
final overviewOnWebProvider = Provider<bool>((_) => kIsWeb);

/// False until the first complete sync of this device: its tables are empty because
/// nothing arrived, not because nothing is due.
final overviewSyncedProvider = StreamProvider<bool>((ref) {
  final db = ref.watch(servicesProvider)?.db;
  if (db == null) return Stream.value(true);
  // Stored at the end of every complete pull.
  return db.watchKeyValue(AppDatabase.serverFeaturesKey).map((v) => v != null);
});

/// Not kept: every visit works with the current day.
final overviewStateProvider = Provider.autoDispose<OverviewState>((ref) {
  final services = ref.watch(servicesProvider);
  final role = services?.session.user.role ?? Role.seasonal;
  final modulesState = ref.watch(farmModulesProvider);
  final modules = modulesState.value ?? FarmModules.defaults;
  final now = AppTime.nowUtc();
  final today = berlinToday();
  // In the browser the server gives plans, machines and stock to `admin` only.
  final sees = role == Role.admin || (role == Role.staff && services?.db != null);
  final web = ref.watch(overviewOnWebProvider);
  final synced = ref.watch(overviewSyncedProvider);

  var loading = !_settled(modulesState) || !_settled(synced);
  final checked = <OverviewSource>{};
  final failed = <OverviewSource>{};
  void check(OverviewSource source, List<AsyncValue<Object?>> values) {
    if (values.any((v) => !_settled(v))) loading = true;
    (values.any((v) => !v.hasValue && v.hasError) ? failed : checked).add(source);
  }

  final attention = <AttentionItem>[];

  check(OverviewSource.plots, [ref.watch(plotsProvider)]);
  final tasksState = ref.watch(tasksProvider);
  check(OverviewSource.tasks, [
    tasksState,
    ref.watch(taskEventsProvider),
    ref.watch(workSessionsProvider),
    ref.watch(workTypesProvider),
  ]);
  final tasks = tasksState.value ?? const <TaskInfo>[];
  final progress = ref.watch(taskProgressProvider);
  attention.addAll(taskAttention(tasks, progress, today));

  if (mayRecord(services) && (modules.spray || modules.fertilising)) {
    final records = ref.watch(taskRecordsProvider).values;
    check(OverviewSource.records, [
      ref.watch(serverFeaturesProvider),
      if (records.any((r) => r.kind == RecordKind.spray)) ref.watch(sprayApplicationsProvider),
      if (records.any((r) => r.kind == RecordKind.fertiliser)) ...[
        ref.watch(fertRecordedPlotsProvider),
        for (final y in [seasonOf(today) - 1, seasonOf(today), seasonOf(today) + 1])
          ref.watch(fertRecordsProvider(y)),
      ],
    ]);
    if (!loading && records.any((r) => !r.known)) {
      checked.remove(OverviewSource.records);
      failed.add(OverviewSource.records);
    }
    final missing = ref.watch(missingRecordsProvider);
    // As long as in the task list (ADR-114).
    final since = today.subtract(recordNoticeOnTop);
    attention.addAll([
      for (final t in tasks)
        if (missing[t.id] case final plotIds?)
          if (!progress[t.id]!.doneOn!.isBefore(since)) RecordMissing(t, plotIds),
    ]);
  }

  if (modules.alerts) {
    final alerts = ref.watch(alertsProvider);
    check(OverviewSource.alerts, [alerts, ref.watch(alertSubtypesProvider)]);
    attention.addAll(alertAttention(alerts.value ?? const [], now));
  }

  if (sees && modules.machines) {
    final machines = ref.watch(machinesProvider);
    final items = ref.watch(maintenanceItemsProvider);
    check(OverviewSource.machines, [machines, items, ref.watch(machineEventsProvider)]);
    attention.addAll(
      machineAttention(
        machines.value ?? const [],
        items.value ?? const [],
        ref.watch(validMachineEventsProvider),
        ref.watch(hourMetersProvider),
        now,
      ),
    );
  }

  final products = sees && (modules.spray || modules.stock) ? ref.watch(productsProvider) : null;
  final plansState = sees && modules.spray ? ref.watch(sprayPlansProvider) : null;
  if (ref.watch(stockVisibleProvider)) {
    final stock = ref.watch(stockProvider);
    check(OverviewSource.stock, [
      stock,
      tasksState,
      ?products,
      ?plansState,
      if (modules.spray) ref.watch(sprayApplicationsProvider),
      if (modules.fertilising) ...[
        ref.watch(fertPlansProvider),
        ref.watch(fertRecordedPlotsProvider),
      ],
    ]);
    final byId = {for (final p in products?.value ?? const <ProductInfo>[]) p.id: p};
    // Without the stock figures every open plan would look short.
    if (stock.value case final booked?) {
      attention.addAll([
        // Open tasks and plans, without what is recorded already (ADR-110).
        for (final s in stockShortages(booked, [
          for (final need in ref.watch(openPlanNeedsProvider)) need.quantities,
        ]))
          if (byId[s.productId] case final product?) StockShort(product, s),
      ]);
    }
  }
  if (plansState != null) check(OverviewSource.plans, [plansState, ?products]);

  if (web && role == Role.admin) {
    // Both answer null when they cannot tell, so they only decide about waiting.
    final backup = ref.watch(backupTroubleProvider);
    if (!_settled(backup) || !_settled(ref.watch(setupChecklistProvider))) loading = true;
    if (backup.value case final trouble?) attention.add(BackupFailing(trouble));
  }

  return OverviewState(
    loading: loading,
    neverSynced: synced.value == false,
    checked: checked,
    failed: failed,
    attention: sortedAttention(attention),
    other: otherTasks(tasks, progress, today),
    drafts: draftTasks(tasks, progress),
    openTasks: pendingTasks(tasks, progress, today).length,
    plans: openSprayPlans(plansState?.value ?? const []),
  );
});

/// Answered or failed; a value being loaded again still counts.
bool _settled(AsyncValue<Object?> v) => v.hasValue || v.hasError;

/// Asks again for everything that failed.
void retryOverview(WidgetRef ref) {
  // The plots of the web app come from a list that only its repository renews.
  if (ref.read(plotsProvider).hasError) ref.read(servicesProvider)?.plots.refresh().ignore();
  final sources = <ProviderBase<AsyncValue<Object?>>>[
    tasksProvider,
    taskEventsProvider,
    workSessionsProvider,
    workTypesProvider,
    alertsProvider,
    alertSubtypesProvider,
    machinesProvider,
    maintenanceItemsProvider,
    machineEventsProvider,
    stockProvider,
    productsProvider,
    sprayPlansProvider,
    sprayApplicationsProvider,
    fertPlansProvider,
    fertRecordedPlotsProvider,
  ];
  for (final source in sources) {
    if (ref.exists(source) && ref.read(source).hasError) ref.invalidate(source);
  }
  ref.invalidate(fertRecordsProvider);
}
