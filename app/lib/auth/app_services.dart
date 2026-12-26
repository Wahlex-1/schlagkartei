import 'dart:ui' show Locale;

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

import '../alerts/alert_repository.dart';
import '../alerts/photo_store_open.dart';
import '../alerts/photo_uploader.dart';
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
import '../fertilising/fertilising_repository.dart';
import '../l10n/gen/app_localizations.dart';
import '../machines/machine_repository.dart';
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
import '../work/motion.dart';
import '../work/task_tracks.dart';
import '../work/work_repository.dart';
import '../work/work_session_repository.dart';
import 'session.dart';
import 'token_store.dart';

/// Everything that belongs to one signed-in session. Created on sign-in and
/// disposed on logout or revocation.
class AppServices {
  AppServices._({
    required this.profileId,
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
    required this.alerts,
    required this.machineUpkeep,
    required this.fertilising,
    this.liveWork,
    this.tracks,
    this.gpsRecorder,
    this.liveTrackSharer,
    this.location,
    this.db,
    this.sync,
    this.scheduler,
  });

  /// The farm on this device (ADR-103); [legacyId] on the web.
  final String profileId;

  /// Replaced when the person switches their language (ADR-040).
  Session session;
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
  final AlertRepository alerts;

  /// Readings, maintenance and defects of the machines (ADR-039).
  final MachineUpkeepRepository machineUpkeep;

  /// Fertiliser plans and records (ADR-091).
  final FertilisingRepository fertilising;

  /// Live work runs only on mobile, where it survives restarts (ADR-032).
  final LiveWorkStore? liveWork;

  /// GPS live work, mobile only (ADR-035).
  final TrackStore? tracks;
  final GpsRecorder? gpsRecorder;

  /// Sends the running GPS work of a task to the others on it (ADR-087).
  final LiveTrackSharer? liveTrackSharer;

  /// Track lines of a task on the work map (ADR-087).
  TaskTracksApi get taskTracks => HttpTaskTracksApi(api);
  final LocationSource? location;

  /// Only on mobile; the web client has no local database (ADR-013).
  final AppDatabase? db;
  final SyncService? sync;
  final SyncScheduler? scheduler;

  static Future<AppServices> create({
    required String profileId,
    required Session session,
    required TokenStore tokens,
    required RevokedHandler onRevoked,
    String? accessToken,
    int? expiresIn,
    @visibleForTesting bool remoteOnly = kIsWeb,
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

    if (remoteOnly) {
      return AppServices._(
        profileId: profileId,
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
        alerts: RemoteAlertRepository(api, userId: session.user.id, isAdmin: session.isAdmin),
        machineUpkeep: RemoteMachineUpkeepRepository(
          api,
          userId: session.user.id,
          isAdmin: session.isAdmin,
        ),
        fertilising: RemoteFertilisingRepository(api, enabled: session.isAdmin),
      );
    }

    final db = await openAppDatabase(profileId);
    final photos = await openPhotoStore(profileId);
    final uploader = PhotoUploader(
      db: db,
      api: HttpPhotoUploadApi(api),
      store: photos,
      allowed: () => _photoNetworkAllowed(db),
    );
    final sync = SyncService(db: db, api: HttpSyncApi(api), afterPush: uploader.run);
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
    final gpsRecorder = GpsRecorder(
      liveWork: liveWork,
      tracks: tracks,
      source: location,
      motion: SensorsMotionSource(),
    )..start();
    final liveTrackSharer = LiveTrackSharer(
      liveWork: liveWork,
      tracks: tracks,
      api: HttpTaskTracksApi(api),
    )..start();
    return AppServices._(
      profileId: profileId,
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
      alerts: LocalAlertRepository(
        db: db,
        deviceId: session.deviceId,
        store: photos,
        api: api,
        onWritten: scheduler.requestSoon,
      ),
      machineUpkeep: LocalMachineUpkeepRepository(
        db: db,
        deviceId: session.deviceId,
        store: photos,
        onWritten: scheduler.requestSoon,
      ),
      fertilising: LocalFertilisingRepository(
        db: db,
        deviceId: session.deviceId,
        onWritten: scheduler.requestSoon,
      ),
      liveWork: liveWork,
      tracks: tracks,
      gpsRecorder: gpsRecorder,
      liveTrackSharer: liveTrackSharer,
      location: location,
      db: db,
      sync: sync,
      scheduler: scheduler,
    );
  }

  /// Photos go over Wi-Fi, over mobile data only if the person allowed it
  /// (docs/SPEC.md §5, private phones of seasonal workers).
  static Future<bool> _photoNetworkAllowed(AppDatabase db) async {
    if (await db.keyValue(AppDatabase.photosOnMobileDataKey) == 'true') return true;
    final network = await Connectivity().checkConnectivity();
    return network.contains(ConnectivityResult.wifi) ||
        network.contains(ConnectivityResult.ethernet);
  }

  /// `db.close()` first waits until every query stream has delivered its end,
  /// but Riverpod pauses the streams of screens out of sight, and a paused stream
  /// never does. So only the connection to the file is closed; the streams go
  /// with their providers. Logout and a farm switch can then delete or leave the
  /// files (ADR-103).
  @visibleForTesting
  static Future<void> closeDatabase(AppDatabase db) => db.executor.close();

  Future<void> dispose() async {
    await gpsRecorder?.dispose();
    await liveTrackSharer?.dispose();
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
    alerts.dispose();
    machineUpkeep.dispose();
    fertilising.dispose();
    await sync?.dispose();
    if (db case final db?) await closeDatabase(db);
    api.close();
  }
}
