import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:schlagkartei/alerts/alert.dart';
import 'package:schlagkartei/api/api_client.dart';
import 'package:schlagkartei/assistant/assistant.dart';
import 'package:schlagkartei/auth/app_services.dart';
import 'package:schlagkartei/auth/auth_controller.dart';
import 'package:schlagkartei/auth/session.dart';
import 'package:schlagkartei/data/database.dart';
import 'package:schlagkartei/farm/farm_type.dart';
import 'package:schlagkartei/farm/modules.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/machines/machine_upkeep.dart';
import 'package:schlagkartei/plots/plot.dart';
import 'package:schlagkartei/products/product.dart';
import 'package:schlagkartei/reports/report.dart';
import 'package:schlagkartei/spray/spray_application.dart';
import 'package:schlagkartei/spray/spray_plan.dart';
import 'package:schlagkartei/sync/server_features.dart';
import 'package:schlagkartei/tasks/task.dart';
import 'package:schlagkartei/ui/alerts/alert_texts.dart';
import 'package:schlagkartei/ui/fertilising/fert_texts.dart';
import 'package:schlagkartei/ui/machines/machine_texts.dart';
import 'package:schlagkartei/ui/overview/backup_notice.dart';
import 'package:schlagkartei/ui/overview/overview_screen.dart';
import 'package:schlagkartei/ui/overview/overview_state.dart';
import 'package:schlagkartei/ui/overview/setup_checklist.dart';
import 'package:schlagkartei/ui/plots/plots_screen.dart';
import 'package:schlagkartei/ui/products/product_texts.dart';
import 'package:schlagkartei/ui/products/products_screen.dart';
import 'package:schlagkartei/ui/reports/reports_screen.dart';
import 'package:schlagkartei/ui/shell/app_shell.dart';
import 'package:schlagkartei/ui/shell/farm_switcher.dart';
import 'package:schlagkartei/ui/spray/application_texts.dart';
import 'package:schlagkartei/ui/spray/spray_texts.dart';
import 'package:schlagkartei/ui/stock/stock_section.dart';
import 'package:schlagkartei/ui/tasks/task_texts.dart';
import 'package:schlagkartei/ui/theme.dart';
import 'package:schlagkartei/ui/work/work_session_texts.dart';
import 'package:schlagkartei/work/live_work.dart';
import 'package:schlagkartei/work/work_master.dart';
import 'package:schlagkartei/work/work_session.dart';

/// A farm made of plain lists, to show the overview without server or database.
class OverviewFarm {
  OverviewFarm({
    this.role = Role.admin,
    this.phone = true,
    this.modules = const FarmModules(research: false),
    this.farm = FarmType.all,
    this.synced = true,
    this.tasks = const [],
    this.events = const [],
    this.alerts = const [],
    this.plots = const [],
    this.machines = const [],
    this.maintenance = const [],
    this.machineEvents = const [],
    this.products = const [],
    this.stock = const {},
    this.plans = const [],
    this.applications = const [],
    this.live,
    this.backup,
    this.checklist,
    this.report,
    this.alertStream,
    this.stockStream,
  });

  final Role role;

  /// The mobile app with its database; otherwise the browser.
  final bool phone;
  final FarmModules modules;
  final FarmType farm;
  final bool synced;
  final List<TaskInfo> tasks;
  final List<TaskEventInfo> events;
  final List<AlertInfo> alerts;
  final List<PlotInfo> plots;
  final List<MachineInfo> machines;
  final List<MaintenanceItemInfo> maintenance;
  final List<MachineEventInfo> machineEvents;
  final List<ProductInfo> products;
  final Map<String, double> stock;
  final List<SprayPlanInfo> plans;
  final List<SprayApplicationInfo> applications;
  final LiveWork? live;
  final BackupTrouble? backup;
  final SetupChecklist? checklist;

  /// Null fails, as without a connection.
  final ReportData? report;

  /// Replace [alerts] and [stock], e.g. to keep them loading or let them fail.
  final Stream<List<AlertInfo>> Function()? alertStream;
  final Stream<Map<String, double>> Function()? stockStream;

  /// What was sent to the server.
  final sent = <(String, Object?)>[];

  late final AppServices services = _Services(this);

  List<Override> get overrides {
    final user = services.session.user;
    return [
      servicesProvider.overrideWithValue(services),
      currentUserProvider.overrideWithValue(user),
      openFarmLabelProvider.overrideWithValue(null),
      assistantStatusProvider.overrideWith((ref) => throw StateError('off')),
      farmModulesProvider.overrideWith((ref) => Stream.value(modules)),
      farmTypeProvider.overrideWith((ref) => Stream.value(farm)),
      serverFeaturesProvider.overrideWith((ref) => Stream.value({ServerFeature.doneTasks})),
      overviewOnWebProvider.overrideWithValue(!phone),
      overviewSyncedProvider.overrideWith((ref) => Stream.value(synced)),
      tasksProvider.overrideWith(
        (ref) => Stream.value([
          for (final t in tasks)
            if (t.visibleTo(
              userId: user.id,
              admin: role == Role.admin,
              seasonal: role == Role.seasonal,
            ))
              t,
        ]),
      ),
      taskEventsProvider.overrideWith((ref) => Stream.value(events)),
      workSessionsProvider.overrideWith((ref) => Stream.value(const <WorkSessionInfo>[])),
      workTypesProvider.overrideWith((ref) => Stream.value(workTypes)),
      liveWorkProvider.overrideWith((ref) => Stream.value(live)),
      alertsProvider.overrideWith((ref) => alertStream?.call() ?? Stream.value(alerts)),
      alertSubtypesProvider.overrideWith((ref) => Stream.value(const [])),
      plotsProvider.overrideWithValue(AsyncData(plots)),
      machinesProvider.overrideWith((ref) => Stream.value(machines)),
      maintenanceItemsProvider.overrideWith((ref) => Stream.value(maintenance)),
      machineEventsProvider.overrideWith((ref) => Stream.value(machineEvents)),
      productsProvider.overrideWith((ref) => Stream.value(products)),
      stockProvider.overrideWith((ref) => stockStream?.call() ?? Stream.value(stock)),
      sprayPlansProvider.overrideWith((ref) => Stream.value(plans)),
      sprayApplicationsProvider.overrideWith((ref) => Stream.value(applications)),
      fertPlansProvider.overrideWith((ref) => Stream.value(const [])),
      fertRecordedPlotsProvider.overrideWith((ref) => Stream.value(const {})),
      fertRecordsProvider.overrideWith((ref, season) => Stream.value(const [])),
      backupTroubleProvider.overrideWith((ref) async => role == Role.admin ? backup : null),
      setupChecklistProvider.overrideWith((ref) async => role == Role.admin ? checklist : null),
      reportProvider.overrideWith((ref, query) async => report ?? (throw StateError('offline'))),
    ];
  }

  /// The page as in the app: tab bar on phones, sidebar on wide screens. Other
  /// places show their path.
  Widget app({
    ThemeMode theme = ThemeMode.light,
    double textScale = 1,
    Locale locale = const Locale('de'),
  }) => ProviderScope(
    retry: (_, _) => null,
    overrides: overrides,
    child: MaterialApp.router(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: theme,
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      routerConfig: GoRouter(
        initialLocation: '/overview',
        errorBuilder: (_, state) => Scaffold(body: Text('${state.uri}')),
        routes: [
          ShellRoute(
            builder: (_, state, child) => AppShell(location: state.uri.path, child: child),
            routes: [GoRoute(path: '/overview', builder: (_, _) => const OverviewScreen())],
          ),
        ],
      ),
    ),
  );
}

class _Services extends Fake implements AppServices {
  _Services(this.farm);

  final OverviewFarm farm;

  @override
  late final session = Session(
    server: Uri.parse('https://hof.invalid'),
    deviceId: 'd',
    user: SessionUser(id: 'me', displayName: 'Erika Muster', role: farm.role, language: 'de'),
  );
  @override
  late final AppDatabase? db = farm.phone ? _Database() : null;
  @override
  late final LiveWorkStore? liveWork = farm.phone ? _LiveWorkStore() : null;
  @override
  late final ApiClient api = _Api(farm);
}

class _Database extends Fake implements AppDatabase {}

class _LiveWorkStore extends Fake implements LiveWorkStore {}

class _Api extends Fake implements ApiClient {
  _Api(this.farm);

  final OverviewFarm farm;

  @override
  Future<dynamic> put(String path, {Object? body}) async {
    farm.sent.add((path, body));
    return null;
  }
}

/// Calendar day [days] from today.
DateTime inDays(int days) => berlinToday().add(Duration(days: days));

const workTypes = [
  WorkTypeInfo(
    id: 'pruning',
    key: 'pruning',
    names: {'de': 'Rebschnitt'},
    category: WorkCategory.manual,
    countsArea: true,
    active: true,
    version: 1,
  ),
  WorkTypeInfo(
    id: 'mowing',
    key: 'mulching',
    names: {'de': 'Gassen mulchen'},
    category: WorkCategory.manual,
    countsArea: true,
    active: true,
    version: 1,
  ),
  WorkTypeInfo(
    id: 'plant_protection',
    key: 'plant_protection',
    names: {'de': 'Pflanzenschutz'},
    category: WorkCategory.manual,
    countsArea: true,
    active: true,
    version: 1,
  ),
];

TaskInfo task(
  String id, {
  int? due,
  String? title,
  String type = 'pruning',
  List<String> plots = const ['p1'],
  List<String> assigned = const ['me'],
  TaskPriority priority = TaskPriority.normal,
  bool released = true,
}) => TaskInfo(
  id: id,
  title: title ?? id,
  workTypeId: type,
  plotIds: plots,
  assignedUserIds: assigned,
  dueDate: due == null ? null : inDays(due),
  priority: priority,
  released: released,
  active: true,
  version: 1,
);

PlotInfo plot(String id, String name, {PlotKind kind = PlotKind.vineyard, double m2 = 8000}) =>
    PlotInfo(
      id: id,
      name: name,
      kind: kind,
      polygons: const [],
      areaM2Calc: m2,
      status: PlotStatus.active,
      validFrom: DateTime.utc(2020),
      needsReview: false,
      version: 1,
    );

AlertInfo alert(
  String id, {
  String? text,
  int? severity,
  Duration age = const Duration(days: 3),
  AlertCategory category = AlertCategory.damage,
  String? plotId,
  AlertEventKind? event,
}) => AlertInfo(
  id: id,
  ts: DateTime.now().toUtc().subtract(age),
  category: category,
  createdBy: 'u1',
  subtypeText: text ?? id,
  severity: severity,
  plotId: plotId,
  events: [
    if (event != null)
      AlertEventInfo(
        id: 'e$id',
        alertId: id,
        kind: event,
        ts: DateTime.now().toUtc(),
        createdBy: 'u1',
      ),
  ],
);

SprayPlanInfo sprayPlan(String id, int day, Map<String, double> doses, {bool draft = false}) =>
    SprayPlanInfo(
      id: id,
      plannedDate: inDays(day),
      plotIds: const ['p1', 'p2'],
      treatedSharePct: 100,
      waterLPerHa: 400,
      tankVolumeL: 1000,
      status: draft ? SprayPlanStatus.draft : SprayPlanStatus.released,
      items: [
        for (final (i, MapEntry(:key, :value)) in doses.entries.indexed)
          SprayPlanItemInfo(productId: key, dosePerHa: value, position: i),
      ],
      version: 1,
    );

ProductInfo product(String id, String name) => ProductInfo(
  id: id,
  kind: ProductKind.ppp,
  name: name,
  unit: ProductUnit.kg,
  isFromBvl: false,
  version: 1,
  active: true,
);

MachineInfo machine(String id, String name) =>
    MachineInfo(id: id, name: name, active: true, version: 1);

MachineEventInfo defect(String id, String machineId, String text) => MachineEventInfo(
  id: id,
  machineId: machineId,
  kind: MachineEventKind.defect,
  ts: DateTime.now().toUtc().subtract(const Duration(days: 2)),
  createdBy: 'u1',
  text: text,
);

/// Tyre pressure every 30 days, last done [ago] days ago.
(MaintenanceItemInfo, MachineEventInfo) upkeep(
  String id,
  String machineId,
  String title,
  int ago,
) => (
  MaintenanceItemInfo(
    id: id,
    machineId: machineId,
    title: title,
    intervalDays: 30,
    active: true,
    version: 1,
  ),
  MachineEventInfo(
    id: 'done-$id',
    machineId: machineId,
    kind: MachineEventKind.maintenanceDone,
    ts: DateTime.now().toUtc().subtract(Duration(days: ago)),
    createdBy: 'u1',
    maintenanceItemId: id,
  ),
);

SetupChecklist checklist(int done, {bool hidden = false}) => SetupChecklist(
  hidden: hidden,
  steps: [
    for (final (i, key) in [
      'farm',
      'plots',
      'outlines',
      'products',
      'machines',
      'devices',
      'backup',
    ].indexed)
      SetupStep(key: key, done: i < done, manual: false, count: key == 'outlines' ? 3 : null),
  ],
);

ReportData report() => ReportData.fromJson({
  'first_day': '2026-11-01',
  'last_day': '2026-12-26',
  'include_transit': true,
  'labour': [
    {
      'plot_id': 'p1',
      'work_type_id': 'pruning',
      'field_time_s': 312 * 3600,
      'transit_time_s': 24 * 3600,
      'worked_area_m2': 80000,
      'cost': 6240,
      'hours_without_rate': 0,
    },
  ],
  'machines': <Object>[],
  'material': <Object>[],
  'plots': [
    {'id': 'p1', 'name': 'Kirchberg', 'variety_id': null, 'area_m2': 123400},
  ],
  'varieties': <String, String>{},
  'work_types': <String, Map<String, String>>{},
  'machine_names': <String, String>{},
  'products': <String, Map<String, String>>{},
});
