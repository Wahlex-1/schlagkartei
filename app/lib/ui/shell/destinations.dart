import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../auth/session.dart';
import '../../farm/farm_type.dart';
import '../../farm/modules.dart';
import '../../l10n/gen/app_localizations.dart';

/// The areas of the app, from which tab bar, sidebar and "More" are built
/// (ADR-042). Admin-only areas match the router's guard in app.dart.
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
  reports,
  costRates,
  users,
  farm,
  gps,
  workTypes,
  alertSubtypes,
  research,
  probes,
  more;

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
    reports => l10n.reportsTitle,
    costRates => l10n.costRatesTitle,
    users => l10n.adminUsersTitle,
    farm => l10n.farmTitle,
    gps => l10n.gpsSettingsTitle,
    workTypes => l10n.workTypesTitle,
    alertSubtypes => l10n.alertSubtypesTitle,
    research => l10n.researchTitle,
    probes => l10n.menuProbes,
    more => l10n.navMore,
  };

  /// The longer name where there is room, e.g. in the sidebar.
  String title(AppLocalizations l10n) => this == spray ? l10n.sprayAreaTitle : label(l10n);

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
    reports => Icons.bar_chart_outlined,
    costRates => Icons.euro_outlined,
    users => Icons.people_outline,
    farm => Icons.storefront_outlined,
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
    reports => Icons.bar_chart,
    costRates => Icons.euro,
    users => Icons.people,
    farm => Icons.storefront,
    gps => Icons.satellite_alt,
    workTypes => Icons.category,
    alertSubtypes => Icons.checklist,
    research => Icons.volunteer_activism,
    probes => Icons.science,
    more => Icons.more_horiz,
  };

  String get path => switch (this) {
    overview => '/overview',
    plots => '/',
    work => '/tasks',
    spray => '/spray-plans',
    products => '/products',
    alerts => '/alerts',
    machines => '/machines',
    land => '/admin/land',
    fertilising => '/fertilising',
    reports => '/reports',
    costRates => '/admin/cost-rates',
    users => '/admin',
    farm => '/admin/farm',
    gps => '/admin/gps',
    workTypes => '/admin/work-types',
    alertSubtypes => '/admin/alert-subtypes',
    research => '/admin/research',
    probes => '/probes',
    more => '/more',
  };

  bool visibleTo(Role role) => switch (this) {
    // Admin and staff record fertilising; seasonal workers do not (ADR-091).
    spray || products || fertilising => role != Role.seasonal,
    land ||
    reports ||
    costRates ||
    users ||
    farm ||
    gps ||
    workTypes ||
    alertSubtypes => role == Role.admin,
    // The data donation is decided in the web app only (ADR-058).
    research => kIsWeb && role == Role.admin,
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
    if (under('/spray-plans') || under('/spray-applications') || under('/products')) {
      return spray;
    }
    if (under('/alerts')) return alerts;
    if (under('/machines') || under('/admin/machines')) return machines;
    if (under('/reports')) return reports;
    if (under('/admin/cost-rates')) return costRates;
    if (under('/admin/land')) return land;
    if (under('/fertilising')) return fertilising;
    if (under('/admin/farm')) return farm;
    if (under('/admin/gps')) return gps;
    if (under('/admin/work-types')) return workTypes;
    if (under('/admin/alert-subtypes')) return alertSubtypes;
    if (under('/admin/research')) return research;
    if (under('/admin')) return users;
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
  Area.spray => m.spray,
  Area.products => !m.spray && m.stock,
  Area.alerts || Area.alertSubtypes => m.alerts,
  Area.machines => m.machines,
  Area.costRates => m.costs,
  Area.gps => m.gps,
  Area.research => m.research,
  _ => true,
};

/// The places where a tab's own list starts; elsewhere the tab bar steps aside.
const tabRoots = {
  '/overview',
  '/',
  '/tasks',
  '/work',
  '/spray-plans',
  '/spray-applications',
  '/products',
  '/fertilising',
  '/alerts',
  '/more',
};

/// Groups of the sidebar and of "More": daily work, reports, administration.
List<List<Area>> groupsFor(
  Role role, {
  required bool withTabs,
  FarmType farm = FarmType.all,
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
      Area.alerts,
      Area.machines,
      Area.land,
    ],
    [Area.reports, Area.costRates],
    [Area.users, Area.farm, Area.gps, Area.workTypes, Area.alertSubtypes, Area.research],
    [Area.probes],
  ])
    [
      for (final a in group)
        if (a.visibleTo(role) &&
            (withTabs || !tabsFor(role, modules: modules).contains(a)) &&
            // Data donation and comparison cover vineyards only (ADR-058, ADR-061).
            (a != Area.research || farm.vineyard) &&
            _switchedOn(a, modules))
          a,
    ],
].where((g) => g.isNotEmpty).toList();
