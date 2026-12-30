import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'assistant/prefill.dart';
import 'auth/auth_controller.dart';
import 'auth/enroll_link.dart';
import 'l10n/gen/app_localizations.dart';
import 'land/land.dart';
import 'tasks/done_task.dart';
import 'tasks/task_record.dart';
import 'ui/admin/cadastre_screen.dart';
import 'ui/admin/farm_screen.dart';
import 'ui/admin/guidance_export_screen.dart';
import 'ui/admin/modules_screen.dart';
import 'ui/admin/server_screen.dart';
import 'ui/admin/user_detail_screen.dart';
import 'ui/admin/users_screen.dart';
import 'ui/alerts/alert_edit_screen.dart';
import 'ui/alerts/alert_screen.dart';
import 'ui/alerts/alert_subtypes_screen.dart';
import 'ui/alerts/alerts_screen.dart';
import 'ui/assistant/assistant_settings_screen.dart';
import 'ui/assistant/connections_screen.dart';
import 'ui/assistant/draft_screen.dart';
import 'ui/enroll_screen.dart';
import 'ui/fertilising/fert_need_screen.dart';
import 'ui/fertilising/fert_record_screen.dart';
import 'ui/fertilising/fert_settings_screens.dart';
import 'ui/fertilising/fert_texts.dart';
import 'ui/fertilising/fertilising_screen.dart';
import 'ui/harvest/harvest_load_screen.dart';
import 'ui/harvest/harvest_plot_screen.dart';
import 'ui/harvest/harvest_screen.dart';
import 'ui/home_screen.dart';
import 'ui/land/land_detail_screens.dart';
import 'ui/land/land_forms.dart';
import 'ui/land/land_screen.dart';
import 'ui/login_screen.dart';
import 'ui/machines/defect_edit_screen.dart';
import 'ui/machines/machine_list_screen.dart';
import 'ui/machines/machine_screen.dart';
import 'ui/overview/overview_screen.dart';
import 'ui/plots/outline_editor_screen.dart';
import 'ui/plots/plot_detail_screen.dart';
import 'ui/plots/plot_edit_screens.dart';
import 'ui/plots/plot_groups_screen.dart';
import 'ui/plots/plot_import_screen.dart';
import 'ui/plots/plot_season_survey_screen.dart';
import 'ui/plots/plots_screen.dart';
import 'ui/products/bvl_search_screen.dart';
import 'ui/products/product_detail_screen.dart';
import 'ui/products/products_screen.dart';
import 'ui/reports/benchmark_screen.dart';
import 'ui/reports/cost_rates_screen.dart';
import 'ui/reports/reports_screen.dart';
import 'ui/research/research_screen.dart';
import 'ui/setup_screen.dart';
import 'ui/shell/app_shell.dart';
import 'ui/shell/data_sources_screen.dart';
import 'ui/shell/map_download_screen.dart';
import 'ui/shell/more_screen.dart';
import 'ui/shell/settings_screen.dart';
import 'ui/splash_screen.dart';
import 'ui/spray/spray_application_edit_screen.dart';
import 'ui/spray/spray_application_screen.dart';
import 'ui/spray/spray_applications_screen.dart';
import 'ui/tasks/task_edit_screen.dart';
import 'ui/tasks/task_screen.dart';
import 'ui/tasks/tasks_screen.dart';
import 'ui/theme.dart';
import 'ui/work/gps_settings_screen.dart';
import 'ui/work/live_work_screen.dart';
import 'ui/work/machines_screen.dart';
import 'ui/work/work_session_edit_screen.dart';
import 'ui/work/work_session_screen.dart';
import 'ui/work/work_sessions_screen.dart';
import 'ui/work/work_types_screen.dart';

/// An enrollment link opened from outside the app (camera app, deep link).
final pendingEnrollLinkProvider = NotifierProvider<PendingEnrollLink, EnrollLink?>(
  PendingEnrollLink.new,
);

class PendingEnrollLink extends Notifier<EnrollLink?> {
  @override
  EnrollLink? build() => null;

  void set(EnrollLink? link) => state = link;
}

/// Where the spray and fertiliser plans were (ADR-124).
const _oldPlanPaths = ['/spray-plans', '/fertilising/plans'];

/// Master data is maintained by `admin` only (CLAUDE.md rule 4).
bool _adminOnly(String path) =>
    !_oldPlanPaths.any(path.startsWith) &&
    (path.startsWith('/admin') ||
        path == '/plots/new' ||
        path == '/plots/groups' ||
        path == '/plots/import' ||
        path == '/products/bvl' ||
        path == '/reports' ||
        path == '/reports/benchmark' ||
        path.endsWith('/edit') ||
        path.endsWith('/parcels') ||
        path.endsWith('/outline') ||
        // Need and settings of fertilising; records are open to staff (ADR-091).
        (path.startsWith('/fertilising/') && !path.startsWith('/fertilising/records')));

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref
    ..listen(authControllerProvider, (_, _) => refresh.value++)
    ..onDispose(refresh.dispose);

  // A link from Claude or ChatGPT (ADR-098) survives the sign-in on the web.
  String? afterSignIn;

  return GoRouter(
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final path = state.matchedLocation;
      if (path == '/assistant/draft' && auth is! SignedIn) afterSignIn = state.uri.toString();
      final signInPath = kIsWeb ? '/login' : '/enroll';
      // The setup link of a new server (ADR-092) works before anyone is signed in.
      final setup = kIsWeb && path == '/setup';
      return switch (auth) {
        AuthLoading() => path == '/splash' || setup ? null : '/splash',
        SignedOut() => path == signInPath || setup ? null : signInPath,
        SignedIn() when setup => '/overview',
        SignedIn(:final session) when _adminOnly(path) && !session.isAdmin => '/',
        SignedIn() when path == '/splash' || path == signInPath => () {
          final target = afterSignIn ?? '/overview';
          afterSignIn = null;
          return target;
        }(),
        SignedIn() => null,
      };
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/enroll', builder: (_, _) => const EnrollScreen()),
      // Another farm next to the open one (ADR-103).
      GoRoute(path: '/farms/add', builder: (_, _) => const EnrollScreen(adding: true)),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(
        path: '/setup',
        builder: (_, state) => SetupScreen(code: state.uri.queryParameters['code']),
      ),
      // Every signed-in page sits in the frame with tab bar or sidebar (ADR-042).
      ShellRoute(
        builder: (_, state, child) => AppShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(path: '/overview', builder: (_, _) => const OverviewScreen()),
          GoRoute(path: '/', builder: (_, _) => const PlotsScreen()),
          GoRoute(path: '/more', builder: (_, _) => const MoreScreen()),
          // The own account for everybody, the farm's settings for admin (ADR-116).
          GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
          GoRoute(path: '/more/maps', builder: (_, _) => const MapDownloadScreen()),
          GoRoute(path: '/more/sources', builder: (_, _) => const DataSourcesScreen()),
          // Claude or ChatGPT with the own subscription (ADR-098).
          GoRoute(path: '/assistant/connections', builder: (_, _) => const ConnectionsScreen()),
          GoRoute(
            path: '/assistant/draft',
            builder: (_, state) => AssistantDraftScreen(data: state.uri.queryParameters['d']),
          ),
          GoRoute(path: '/probes', builder: (_, _) => const HomeScreen()),
          GoRoute(path: '/plots/new', builder: (_, _) => const PlotCreateScreen()),
          GoRoute(path: '/plots/groups', builder: (_, _) => const PlotGroupsScreen()),
          GoRoute(path: '/plots/seasons', builder: (_, _) => const PlotSeasonSurveyScreen()),
          GoRoute(path: '/plots/import', builder: (_, _) => const PlotImportScreen()),
          GoRoute(
            path: '/plots/:id',
            builder: (_, state) => PlotDetailScreen(plotId: state.pathParameters['id']!),
            routes: [
              GoRoute(
                path: 'parcels',
                builder: (_, state) => PlotParcelsScreen(plotId: state.pathParameters['id']!),
              ),
              GoRoute(
                path: 'outline',
                builder: (_, state) => OutlineEditorScreen(plotId: state.pathParameters['id']!),
              ),
            ],
          ),
          GoRoute(
            path: '/products',
            builder: (_, _) => const ProductsScreen(),
            routes: [
              GoRoute(path: 'bvl', builder: (_, _) => const BvlSearchScreen()),
              GoRoute(
                path: ':id',
                builder: (_, state) => ProductDetailScreen(productId: state.pathParameters['id']!),
              ),
            ],
          ),
          // Fertilising after the DüV (ADR-091).
          GoRoute(
            path: '/fertilising',
            builder: (_, _) => const FertilisingScreen(),
            routes: [
              GoRoute(
                path: 'records/new',
                builder: (_, state) => FertRecordScreen(
                  taskId: state.uri.queryParameters['task'],
                  plotIds: state.uri.queryParameters['plots']?.split(','),
                  draft: state.extra is DoneTaskDraft ? state.extra! as DoneTaskDraft : null,
                  stated: state.extra is TaskWork ? state.extra! as TaskWork : null,
                ),
              ),
              GoRoute(
                path: 'records/:id',
                builder: (_, state) => FertRecordScreen(
                  recordId: state.pathParameters['id'],
                  season: int.tryParse(state.uri.queryParameters['season'] ?? ''),
                ),
              ),
              GoRoute(path: 'needs/new', builder: (_, _) => const _FertNeedRoute()),
              GoRoute(
                path: 'needs/:id',
                builder: (_, state) => _FertNeedRoute(
                  needId: state.pathParameters['id'],
                  season: int.tryParse(state.uri.queryParameters['season'] ?? ''),
                ),
              ),
              GoRoute(path: 'fertilisers', builder: (_, _) => const FertilisersScreen()),
              GoRoute(path: 'zones', builder: (_, _) => const FertZonesScreen()),
              GoRoute(path: 'rules', builder: (_, _) => const FertRulesScreen()),
            ],
          ),
          // Loads of the harvest and what each plot gave (ADR-131).
          GoRoute(
            path: '/harvest',
            builder: (_, _) => const HarvestScreen(),
            routes: [
              GoRoute(
                path: 'loads/new',
                builder: (_, state) => HarvestLoadScreen(plotId: state.uri.queryParameters['plot']),
              ),
              GoRoute(
                path: 'loads/:id',
                builder: (_, state) => HarvestLoadScreen(loadId: state.pathParameters['id']),
              ),
              GoRoute(
                path: 'plots/:id',
                builder: (_, state) => HarvestPlotScreen(
                  plotId: state.pathParameters['id']!,
                  season: int.tryParse(state.uri.queryParameters['season'] ?? ''),
                ),
              ),
            ],
          ),
          // Plans are tasks since ADR-124; their old addresses still lead somewhere.
          for (final path in _oldPlanPaths) ...[
            GoRoute(path: path, redirect: (_, _) => '/tasks'),
            GoRoute(path: '$path/:rest(.*)', redirect: (_, _) => '/tasks'),
          ],
          GoRoute(
            path: '/spray-applications',
            builder: (_, _) => const SprayApplicationsScreen(),
            routes: [
              GoRoute(
                path: 'new',
                builder: (_, state) => SprayApplicationEditScreen(
                  taskId: state.uri.queryParameters['task'],
                  plotIds: state.uri.queryParameters['plots']?.split(','),
                  draft: state.extra is DoneTaskDraft ? state.extra! as DoneTaskDraft : null,
                  stated: state.extra is TaskWork ? state.extra! as TaskWork : null,
                ),
              ),
              GoRoute(
                path: ':id',
                builder: (_, state) =>
                    SprayApplicationScreen(applicationId: state.pathParameters['id']!),
              ),
            ],
          ),
          GoRoute(
            path: '/work',
            builder: (_, _) => const WorkSessionsScreen(),
            routes: [
              GoRoute(
                path: 'new',
                builder: (_, state) => WorkSessionEditScreen(
                  taskId: state.uri.queryParameters['task'],
                  prefill: state.extra is WorkPrefill ? state.extra! as WorkPrefill : null,
                ),
              ),
              GoRoute(path: 'deleted', builder: (_, _) => const DeletedWorkScreen()),
              GoRoute(
                path: ':id',
                builder: (_, state) => WorkSessionScreen(sessionId: state.pathParameters['id']!),
                routes: [
                  GoRoute(
                    path: 'edit',
                    builder: (_, state) =>
                        WorkSessionEditScreen(correctsId: state.pathParameters['id']),
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: '/tasks',
            builder: (_, _) => const TasksScreen(),
            routes: [
              GoRoute(
                path: 'new',
                builder: (_, state) => TaskEditScreen(
                  prefill: state.extra is TaskPrefill ? state.extra! as TaskPrefill : null,
                ),
              ),
              GoRoute(
                path: ':id',
                builder: (_, state) => TaskScreen(taskId: state.pathParameters['id']!),
                routes: [
                  GoRoute(
                    path: 'edit',
                    builder: (_, state) => TaskEditScreen(taskId: state.pathParameters['id']),
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: '/live',
            builder: (_, _) => const LiveWorkScreen(),
            routes: [
              GoRoute(
                path: 'start',
                builder: (_, state) => LiveWorkStartScreen(
                  taskId: state.uri.queryParameters['task'],
                  plotId: state.uri.queryParameters['plot'],
                ),
              ),
            ],
          ),
          GoRoute(
            path: '/alerts',
            builder: (_, _) => const AlertsScreen(),
            routes: [
              GoRoute(
                path: 'new',
                builder: (_, state) => AlertEditScreen(
                  plotId: state.uri.queryParameters['plot'],
                  prefill: state.extra is AlertPrefill ? state.extra! as AlertPrefill : null,
                ),
              ),
              GoRoute(
                path: ':id',
                builder: (_, state) => AlertScreen(alertId: state.pathParameters['id']!),
              ),
            ],
          ),
          GoRoute(
            path: '/machines',
            builder: (_, _) => const MachineListScreen(),
            routes: [
              GoRoute(
                path: ':id',
                builder: (_, state) => MachineScreen(machineId: state.pathParameters['id']!),
                routes: [
                  GoRoute(
                    path: 'defect',
                    builder: (_, state) => DefectEditScreen(machineId: state.pathParameters['id']!),
                  ),
                ],
              ),
            ],
          ),
          GoRoute(path: '/reports', builder: (_, _) => const ReportsScreen()),
          GoRoute(path: '/reports/benchmark', builder: (_, _) => const BenchmarkScreen()),
          // The pages of the settings (ADR-116). Side by side and not below
          // /admin, so that a page opened by a link leads back to the settings.
          GoRoute(path: '/admin', builder: (_, _) => const UsersScreen()),
          GoRoute(
            path: '/admin/users/:id',
            builder: (_, state) => UserDetailScreen(userId: state.pathParameters['id']!),
          ),
          GoRoute(path: '/admin/work-types', builder: (_, _) => const WorkTypesScreen()),
          GoRoute(path: '/admin/alert-subtypes', builder: (_, _) => const AlertSubtypesScreen()),
          GoRoute(path: '/admin/machines', builder: (_, _) => const MachinesScreen()),
          GoRoute(path: '/admin/cost-rates', builder: (_, _) => const CostRatesScreen()),
          GoRoute(path: '/admin/research', builder: (_, _) => const ResearchScreen()),
          GoRoute(path: '/admin/farm', builder: (_, _) => const FarmScreen()),
          GoRoute(path: '/admin/farm/modules', builder: (_, _) => const ModulesScreen()),
          // Field boundaries for steering systems (ADR-090).
          GoRoute(path: '/admin/farm/guidance', builder: (_, _) => const GuidanceExportScreen()),
          // Backup target, updates and backup password (ADR-092).
          GoRoute(path: '/admin/farm/server', builder: (_, _) => const ServerScreen()),
          // Districts from the surveying office (ADR-100).
          GoRoute(path: '/admin/farm/cadastre', builder: (_, _) => const CadastreScreen()),
          // KI-Assistent with the farm's own API key (ADR-095).
          GoRoute(
            path: '/admin/farm/assistant',
            builder: (_, _) => const AssistantSettingsScreen(),
          ),
          GoRoute(path: '/admin/advanced', builder: (_, _) => const AdvancedSettingsScreen()),
          GoRoute(path: '/admin/gps', builder: (_, _) => const GpsSettingsScreen()),
          // Leases and plough swaps (ADR-089).
          GoRoute(
            path: '/admin/land',
            builder: (_, _) => const LandScreen(),
            routes: [
              GoRoute(path: 'parcels/new', builder: (_, _) => const LandParcelsAddScreen()),
              GoRoute(
                path: 'parcels/:id',
                builder: (_, state) => LandParcelScreen(parcelId: state.pathParameters['id']!),
              ),
              GoRoute(path: 'lessors/new', builder: (_, _) => const LessorFormScreen()),
              GoRoute(
                path: 'lessors/:id',
                builder: (_, state) => LessorScreen(lessorId: state.pathParameters['id']!),
              ),
              GoRoute(
                path: 'lessors/:id/edit',
                builder: (_, state) => LessorFormScreen(lessorId: state.pathParameters['id']!),
              ),
              GoRoute(
                path: 'leases/new',
                builder: (_, state) =>
                    LeaseFormScreen(parcelId: state.uri.queryParameters['parcel']),
              ),
              GoRoute(
                path: 'leases/:id',
                builder: (_, state) => LeaseFormScreen(leaseId: state.pathParameters['id']!),
              ),
              GoRoute(
                path: 'swaps/new',
                builder: (_, state) =>
                    SwapFormScreen(parcelId: state.uri.queryParameters['parcel']),
              ),
              GoRoute(
                path: 'swaps/:id',
                builder: (_, state) => SwapFormScreen(swapId: state.pathParameters['id']!),
              ),
              GoRoute(
                path: 'agreements/new',
                builder: (_, state) => AgreementScreen(
                  leaseId: state.uri.queryParameters['lease'],
                  swapId: state.uri.queryParameters['swap'],
                  kind: state.uri.queryParameters['kind'] == 'oral'
                      ? AgreementKind.oral
                      : AgreementKind.written,
                ),
              ),
              GoRoute(
                path: 'agreements/:id',
                builder: (_, state) => AgreementScreen(agreementId: state.pathParameters['id']!),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

class SchlagkarteiApp extends ConsumerStatefulWidget {
  const SchlagkarteiApp({super.key});

  @override
  ConsumerState<SchlagkarteiApp> createState() => _SchlagkarteiAppState();
}

class _SchlagkarteiAppState extends ConsumerState<SchlagkarteiApp> {
  StreamSubscription<Uri>? _links;

  @override
  void initState() {
    super.initState();
    if (!kIsWeb) {
      // Also delivers the link the app was started with.
      _links = AppLinks().uriLinkStream.listen((uri) {
        final link = EnrollLink.tryParse(uri.toString(), allowHttp: kDebugMode);
        if (link == null) return;
        ref.read(pendingEnrollLinkProvider.notifier).set(link);
        // Signed in already: the code of another farm adds it (ADR-103).
        final router = ref.read(routerProvider);
        if (ref.read(authControllerProvider) is SignedIn &&
            router.state.matchedLocation != '/farms/add') {
          unawaited(router.push('/farms/add'));
        }
      });
    }
  }

  @override
  void dispose() {
    unawaited(_links?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final language = auth is SignedIn ? auth.session.user.language : null;
    final supported = AppLocalizations.supportedLocales;
    final userLocale = supported.where((l) => l.languageCode == language).firstOrNull;

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      locale: userLocale,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: supported,
      // German is the reference language and the fallback (CLAUDE.md rule 5).
      localeResolutionCallback: (device, supported) =>
          supported.where((l) => l.languageCode == device?.languageCode).firstOrNull ??
          const Locale('de'),
      routerConfig: ref.watch(routerProvider),
    );
  }
}

/// The need form for the season chosen in the fertilising area.
class _FertNeedRoute extends ConsumerWidget {
  const _FertNeedRoute({this.needId, this.season});

  final String? needId;
  final int? season;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      FertNeedScreen(needId: needId, season: season ?? ref.watch(fertSeasonProvider));
}
