import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../auth/session.dart';
import '../../farm/farm_type.dart';
import '../../farm/modules.dart';
import '../../l10n/gen/app_localizations.dart';

/// The areas of the app, from which tab bar, sidebar, "More" and the settings
/// page are built (ADR-042, ADR-116). Admin-only areas match the router's guard
/// in app.dart.
enum Area {
  overview,
  plots,
  work,
  spray,
  // Products and stock where plant protection is switched off (ADR-093).
  products,
  alerts,
  machines,
  land,
  fertilising,
  harvest,
  reports,
  settings,
  probes,
  more,
  // From here on: entries of the settings page.
  farm,
  modules,
  users,
  cadastre,
  workTypes,
  alertSubtypes,
  costRates,
  research,
  guidance,
  assistant,
  server,
  advanced,
  gps;

  String label(AppLocalizations l10n) => switch (this) {
    overview => l10n.navOverview,
    plots => l10n.navPlots,
    work => l10n.navWork,
    spray => l10n.navSpray,
    products => l10n.navProductsStock,
    alerts => l10n.navAlerts,
    machines => l10n.machinesTitle,
    land => l10n.landTitle,
    fertilising => l10n.fertTitle,
    harvest => l10n.harvestTitle,
    reports => l10n.reportsTitle,
    costRates => l10n.costRatesTitle,
    users => l10n.adminUsersTitle,
    settings => l10n.settingsTitle,
    farm => l10n.settingsFarm,
    modules => l10n.modulesTitle,
    cadastre => l10n.cadastreTitle,
    guidance => l10n.settingsGuidance,
    assistant => l10n.assistantTitle,
    server => l10n.serverTitle,
    advanced => l10n.settingsAdvanced,
    gps => l10n.gpsSettingsTitle,
    workTypes => l10n.workTypesTitle,
    alertSubtypes => l10n.alertSubtypesTitle,
    research => l10n.researchTitle,
    probes => l10n.menuProbes,
    more => l10n.navMore,
  };

  /// The longer name where there is room, e.g. in the sidebar.
  String title(AppLocalizations l10n) => this == spray ? l10n.sprayAreaTitle : label(l10n);

  /// What is behind an entry of the settings page, in a few plain words.
  String? hint(AppLocalizations l10n) => switch (this) {
    farm => l10n.settingsFarmHint,
    modules => l10n.settingsModulesHint,
    users => l10n.settingsUsersHint,
    cadastre => l10n.cadastreHint,
    workTypes => l10n.settingsWorkTypesHint,
    alertSubtypes => l10n.settingsAlertSubtypesHint,
    costRates => l10n.settingsCostRatesHint,
    research => l10n.settingsResearchHint,
    guidance => l10n.guidanceHint,
    assistant => l10n.assistantSettingsHint,
    server => l10n.serverHint,
    advanced => l10n.settingsAdvancedHint,
    gps => l10n.settingsGpsHint,
    _ => null,
  };

  IconData get icon => switch (this) {
    overview => Icons.dashboard_outlined,
    plots => Icons.map_outlined,
    work => Icons.schedule_outlined,
    spray => Icons.water_drop_outlined,
    products => Icons.inventory_2_outlined,
    alerts => Icons.report_outlined,
    machines => Icons.agriculture_outlined,
    land => Icons.handshake_outlined,
    fertilising => Icons.grass_outlined,
    harvest => Icons.local_shipping_outlined,
    reports => Icons.bar_chart_outlined,
    costRates => Icons.euro_outlined,
    users => Icons.people_outline,
    settings => Icons.settings_outlined,
    farm => Icons.storefront_outlined,
    modules => Icons.toggle_on_outlined,
    cadastre => Icons.grid_on_outlined,
    guidance => Icons.navigation_outlined,
    assistant => Icons.auto_awesome_outlined,
    server => Icons.dns_outlined,
    advanced => Icons.tune,
    gps => Icons.satellite_alt_outlined,
    workTypes => Icons.category_outlined,
    alertSubtypes => Icons.checklist_outlined,
    research => Icons.volunteer_activism_outlined,
    probes => Icons.science_outlined,
    more => Icons.more_horiz,
  };

  IconData get selectedIcon => switch (this) {
    overview => Icons.dashboard,
    plots => Icons.map,
    work => Icons.schedule,
    spray => Icons.water_drop,
    products => Icons.inventory_2,
    alerts => Icons.report,
    machines => Icons.agriculture,
    land => Icons.handshake,
    fertilising => Icons.grass,
    harvest => Icons.local_shipping,
    reports => Icons.bar_chart,
    settings => Icons.settings,
    probes => Icons.science,
    _ => icon,
  };

  String get path => switch (this) {
    overview => '/overview',
    plots => '/',
    work => '/tasks',
    spray => '/spray-applications',
    products => '/products',
    alerts => '/alerts',
    machines => '/machines',
    land => '/admin/land',
    fertilising => '/fertilising',
    harvest => '/harvest',
    reports => '/reports',
    costRates => '/admin/cost-rates',
    users => '/admin',
    settings => '/settings',
    farm => '/admin/farm',
    modules => '/admin/farm/modules',
    cadastre => '/admin/farm/cadastre',
    guidance => '/admin/farm/guidance',
    assistant => '/admin/farm/assistant',
    server => '/admin/farm/server',
    advanced => '/admin/advanced',
    gps => '/admin/gps',
    workTypes => '/admin/work-types',
    alertSubtypes => '/admin/alert-subtypes',
    research => '/admin/research',
    probes => '/probes',
    more => '/more',
  };

  bool visibleTo(Role role) => switch (this) {
    // Admin and staff record fertilising; seasonal workers do not (ADR-091).
    spray || products || fertilising || harvest => role != Role.seasonal,
    land ||
    reports ||
    costRates ||
    users ||
    farm ||
    modules ||
    cadastre ||
    guidance ||
    assistant ||
    advanced ||
    gps ||
    workTypes ||
    alertSubtypes => role == Role.admin,
    // The data donation is decided in the web app only (ADR-058).
    // So are backup and updates of the server (ADR-092).
    research || server => kIsWeb && role == Role.admin,
    // Test entries of phase 0 (sync check); only in debug builds, not for farms.
    probes => kDebugMode,
    _ => true,
  };

  /// The area a location belongs to, for highlighting it.
  static Area? of(String location, {FarmModules modules = FarmModules.defaults}) {
    bool under(String prefix) => location == prefix || location.startsWith('$prefix/');
    if (under('/products') && !modules.spray) return products;
    if (under('/overview')) return overview;
    if (location == '/' || under('/plots')) return plots;
    if (under('/tasks') || under('/work') || under('/live')) return work;
    if (under('/spray-applications') || under('/products')) return spray;
    if (under('/alerts')) return alerts;
    if (under('/machines') || under('/admin/machines')) return machines;
    if (under('/reports')) return reports;
    if (under('/admin/land')) return land;
    if (under('/fertilising')) return fertilising;
    if (under('/harvest')) return harvest;
    // Everything set up once, whichever address it has (ADR-116).
    if (under('/settings') ||
        under('/admin') ||
        under('/more/maps') ||
        under('/more/sources') ||
        under('/assistant/connections')) {
      return settings;
    }
    if (under('/probes')) return probes;
    if (under('/more')) return more;
    return null;
  }
}

/// At most five tabs on the phone, as Apple recommends. Where plant protection
/// takes the fourth tab, alerts move to "More"; the overview lists the open
/// ones and reports new ones (ADR-067).
List<Area> tabsFor(Role role, {FarmModules modules = FarmModules.defaults}) => [
  Area.overview,
  Area.plots,
  Area.work,
  if (modules.spray && Area.spray.visibleTo(role)) Area.spray else if (modules.alerts) Area.alerts,
  Area.more,
];

/// Whether a switchable module hides an area (ADR-089, ADR-091, ADR-093).
bool _switchedOn(Area a, FarmModules m) => switch (a) {
  Area.land => m.leases,
  Area.fertilising => m.fertilising,
  Area.harvest => m.harvest,
  Area.spray => m.spray,
  Area.products => !m.spray && m.stock,
  Area.alerts || Area.alertSubtypes => m.alerts,
  Area.machines => m.machines,
  Area.costRates => m.costs,
  // The only thing under "Advanced" so far.
  Area.gps || Area.advanced => m.gps,
  Area.research => m.research,
  Area.assistant => m.assistant,
  _ => true,
};

/// The places where a tab's own list starts; elsewhere the tab bar steps aside.
const tabRoots = {
  '/overview',
  '/',
  '/tasks',
  '/work',
  '/spray-applications',
  '/products',
  '/fertilising',
  '/harvest',
  '/alerts',
  '/more',
};

/// Groups of the sidebar and of "More": daily work and the evaluations. What is
/// set up once is on the settings page (ADR-116).
List<List<Area>> groupsFor(
  Role role, {
  required bool withTabs,
  FarmModules modules = FarmModules.defaults,
}) => [
  for (final group in const [
    [
      Area.overview,
      Area.plots,
      Area.work,
      Area.spray,
      Area.products,
      Area.fertilising,
      Area.harvest,
      Area.alerts,
      Area.machines,
      Area.land,
    ],
    [Area.reports],
    [Area.probes],
  ])
    [
      for (final a in group)
        if (a.visibleTo(role) &&
            (withTabs || !tabsFor(role, modules: modules).contains(a)) &&
            _switchedOn(a, modules))
          a,
    ],
].where((g) => g.isNotEmpty).toList();

/// Blocks of the settings page below the own account (ADR-116).
enum SettingsGroup {
  farm([Area.farm, Area.modules, Area.users, Area.cadastre]),
  work([Area.workTypes, Area.alertSubtypes, Area.costRates]),
  connections([Area.guidance, Area.assistant, Area.research, Area.server]),
  // Always last: nothing the farm needs day to day.
  advanced([Area.advanced]);

  const SettingsGroup(this.areas);

  final List<Area> areas;

  String? header(AppLocalizations l10n) => switch (this) {
    farm => l10n.farmTitle,
    work => l10n.settingsSectionWork,
    connections => l10n.settingsSectionConnections,
    advanced => null,
  };
}

/// What a person finds in the settings besides the own account; empty groups
/// are left out, so seasonal workers and staff see none.
Map<SettingsGroup, List<Area>> settingsFor(
  Role role, {
  FarmType farm = FarmType.all,
  FarmModules modules = FarmModules.defaults,
}) => {
  for (final group in SettingsGroup.values)
    if (group.areas
            .where(
              (a) =>
                  a.visibleTo(role) &&
                  // Data donation and comparison cover vineyards only (ADR-058, ADR-061).
                  (a != Area.research || farm.vineyard) &&
                  _switchedOn(a, modules),
            )
            .toList()
        case final areas when areas.isNotEmpty)
      group: areas,
};
