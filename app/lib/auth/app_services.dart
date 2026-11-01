import 'dart:ui' show Locale;

import 'package:flutter/foundation.dart';

import '../api/admin_api.dart';
import '../api/api_client.dart';
import '../api/plot_admin_api.dart';
import '../api/product_admin_api.dart';
import '../api/report_api.dart';
import '../api/spray_plan_admin_api.dart';
import '../api/task_admin_api.dart';
import '../api/work_admin_api.dart';
import '../data/database.dart';
import '../data/database_files.dart';
import '../data/probe_repository.dart';
import '../l10n/gen/app_localizations.dart';
import '../plots/plot_group_repository.dart';
import '../plots/plot_repository.dart';
import '../products/product_repository.dart';
import '../spray/spray_application_repository.dart';
import '../spray/spray_plan_repository.dart';
import '../stock/stock_repository.dart';
import '../sync/sync_api.dart';
import '../sync/sync_scheduler.dart';
import '../sync/sync_service.dart';
import '../tasks/task_repository.dart';
import '../work/geolocator_source.dart';
import '../work/gps_live.dart';
import '../work/live_work.dart';
import '../work/work_repository.dart';
import '../work/work_session_repository.dart';
import 'session.dart';
import 'token_store.dart';

/// Everything that belongs to one signed-in session. Created on sign-in and
/// disposed on logout or revocation.
class AppServices {
  AppServices._({
    required this.session,
    required this.api,
    required this.admin,
    required this.probes,
    required this.plotAdmin,
    required this.plots,
    required this.plotGroups,
    required this.productAdmin,
    required this.products,
    required this.stock,
    required this.sprayPlanAdmin,
    required this.sprayPlans,
    required this.sprayApplications,
    required this.workAdmin,
    required this.work,
    required this.workSessions,
    required this.taskAdmin,
    required this.tasks,
    required this.reports,
    this.liveWork,
    this.tracks,
    this.gpsRecorder,
    this.location,
    this.db,
    this.sync,
    this.scheduler,
  });

  final Session session;
  final ApiClient api;
  final AdminApi admin;
  final ProbeRepository probes;
  final PlotAdminApi plotAdmin;
  final PlotRepository plots;
  final PlotGroupRepository plotGroups;
  final ProductAdminApi productAdmin;
  final ProductRepository products;
  final StockRepository stock;
  final SprayPlanAdminApi sprayPlanAdmin;
  final SprayPlanRepository sprayPlans;
  final SprayApplicationRepository sprayApplications;
  final WorkAdminApi workAdmin;
  final WorkRepository work;
  final WorkSessionRepository workSessions;
  final TaskAdminApi taskAdmin;
  final TaskRepository tasks;
  final ReportApi reports;

  /// Live work runs only on mobile, where it survives restarts (ADR-032).
  final LiveWorkStore? liveWork;

  /// GPS live work, mobile only (ADR-035).
  final TrackStore? tracks;
  final GpsRecorder? gpsRecorder;
  final LocationSource? location;

  /// Only on mobile; the web client has no local database (ADR-013).
  final AppDatabase? db;
  final SyncService? sync;
  final SyncScheduler? scheduler;

  static Future<AppServices> create({
    required Session session,
    required TokenStore tokens,
    required RevokedHandler onRevoked,
    String? accessToken,
    int? expiresIn,
  }) async {
    final api = ApiClient(
      server: session.server,
      tokens: tokens,
      onRevoked: onRevoked,
      useRefreshCookie: kIsWeb,
    );
    if (accessToken != null && expiresIn != null) api.setAccessToken(accessToken, expiresIn);
    final admin = AdminApi(api);
    final plotAdmin = PlotAdminApi(api);
    final productAdmin = ProductAdminApi(api);
    final sprayPlanAdmin = SprayPlanAdminApi(api);
    final workAdmin = WorkAdminApi(api);
    final taskAdmin = TaskAdminApi(api);

    if (kIsWeb) {
      return AppServices._(
        session: session,
        api: api,
        admin: admin,
        probes: RemoteProbeRepository(api: api, userId: session.user.id),
        plotAdmin: plotAdmin,
        plots: RemotePlotRepository(plotAdmin, enabled: session.isAdmin),
        plotGroups: RemotePlotGroupRepository(plotAdmin, enabled: session.isAdmin),
        productAdmin: productAdmin,
        products: RemoteProductRepository(productAdmin, enabled: session.isAdmin),
        stock: RemoteStockRepository(api, enabled: session.isAdmin),
        sprayPlanAdmin: sprayPlanAdmin,
        sprayPlans: RemoteSprayPlanRepository(sprayPlanAdmin, enabled: session.isAdmin),
        sprayApplications: RemoteSprayApplicationRepository(api, enabled: session.isAdmin),
        workAdmin: workAdmin,
        work: RemoteWorkRepository(workAdmin, enabled: session.isAdmin),
        workSessions: RemoteWorkSessionRepository(api),
        taskAdmin: taskAdmin,
        tasks: RemoteTaskRepository(api),
        reports: ReportApi(api),
      );
    }

    final db = await openAppDatabase();
    final sync = SyncService(db: db, api: HttpSyncApi(api));
    final scheduler = SyncScheduler(sync);
    final probes = LocalProbeRepository(
      db: db,
      userId: session.user.id,
      deviceId: session.deviceId,
      onWritten: scheduler.requestSoon,
    );
    final stock = LocalStockRepository(
      db: db,
      deviceId: session.deviceId,
      onWritten: scheduler.requestSoon,
    );
    scheduler.start();
    final liveWork = LiveWorkStore(db);
    final tracks = TrackStore(db);
    final l10n = lookupAppLocalizations(
      AppLocalizations.supportedLocales.firstWhere(
        (l) => l.languageCode == session.user.language,
        orElse: () => const Locale('de'),
      ),
    );
    final location = GeolocatorSource(
      notificationTitle: l10n.gpsNotificationTitle,
      notificationText: l10n.gpsNotificationText,
    );
    final gpsRecorder = GpsRecorder(liveWork: liveWork, tracks: tracks, source: location)..start();
    return AppServices._(
      session: session,
      api: api,
      admin: admin,
      probes: probes,
      plotAdmin: plotAdmin,
      plots: LocalPlotRepository(db),
      plotGroups: LocalPlotGroupRepository(db),
      productAdmin: productAdmin,
      products: LocalProductRepository(db),
      stock: stock,
      sprayPlanAdmin: sprayPlanAdmin,
      sprayPlans: LocalSprayPlanRepository(db),
      sprayApplications: LocalSprayApplicationRepository(
        db: db,
        deviceId: session.deviceId,
        stock: stock,
        onWritten: scheduler.requestSoon,
      ),
      workAdmin: workAdmin,
      work: LocalWorkRepository(db),
      workSessions: LocalWorkSessionRepository(
        db: db,
        userId: session.user.id,
        deviceId: session.deviceId,
        onWritten: scheduler.requestSoon,
      ),
      taskAdmin: taskAdmin,
      tasks: LocalTaskRepository(
        db: db,
        deviceId: session.deviceId,
        onWritten: scheduler.requestSoon,
      ),
      reports: ReportApi(api),
      liveWork: liveWork,
      tracks: tracks,
      gpsRecorder: gpsRecorder,
      location: location,
      db: db,
      sync: sync,
      scheduler: scheduler,
    );
  }

  Future<void> dispose() async {
    await gpsRecorder?.dispose();
    scheduler?.dispose();
    plots.dispose();
    plotGroups.dispose();
    products.dispose();
    stock.dispose();
    sprayPlans.dispose();
    sprayApplications.dispose();
    work.dispose();
    workSessions.dispose();
    tasks.dispose();
    await sync?.dispose();
    await db?.close();
    api.close();
  }
}
