import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/gen/app_localizations.dart';
import '../widgets/app_page.dart';
import '../widgets/inset_group.dart';
import '../widgets/readable.dart';

/// One source of public data and the notice its licence asks for (ADR-085).
class DataSource {
  const DataSource({required this.use, required this.notice, this.licence});

  /// What the app uses it for, in the user's language.
  final String Function(AppLocalizations l10n) use;

  /// The notice as the licensor words it; not translated.
  final String Function(int year) notice;
  final Uri? licence;
}

final _dlDe = Uri.parse('https://www.govdata.de/dl-de/by-2-0');

final dataSources = <DataSource>[
  DataSource(
    use: (l10n) => l10n.sourceLvermgeo,
    notice: (year) =>
        '© GeoBasis-DE / LVermGeoRP $year, dl-de/by-2-0, www.lvermgeo.rlp.de [Daten bearbeitet]',
    licence: _dlDe,
  ),
  DataSource(
    use: (l10n) => l10n.sourceBasemap,
    notice: (year) => 'basemap.de © GeoBasis-DE / BKG $year, CC BY 4.0',
    licence: Uri.parse('https://creativecommons.org/licenses/by/4.0/deed.de'),
  ),
  DataSource(
    use: (l10n) => l10n.sourceGn250,
    notice: (year) => 'GN250 © GeoBasis-DE / BKG $year, dl-de/by-2-0',
    licence: _dlDe,
  ),
  DataSource(
    use: (l10n) => l10n.sourceFertiliser,
    notice: (year) => 'Belastete Gebiete nach DüV © LfU RLP / DLR $year, dl-de/by-2-0',
    licence: _dlDe,
  ),
  DataSource(
    use: (l10n) => l10n.sourceBvl,
    notice: (_) =>
        'Quelle: Bundesamt für Verbraucherschutz und Lebensmittelsicherheit (BVL), '
        'Datenbank der zugelassenen Pflanzenschutzmittel',
  ),
  DataSource(
    use: (l10n) => l10n.sourceBbch,
    notice: (_) =>
        'U. Meier (Bearb.): Entwicklungsstadien mono- und dikotyler Pflanzen. BBCH Monografie. '
        'Julius Kühn-Institut, Quedlinburg 2018, doi:10.5073/20180906-075119, CC BY 4.0 '
        '[gekürzt und neu formuliert]',
    licence: Uri.parse('https://creativecommons.org/licenses/by/4.0/deed.de'),
  ),
];

/// Where public data in the app comes from, with the required notices (ADR-085).
class DataSourcesScreen extends StatelessWidget {
  const DataSourcesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final year = DateTime.now().year;
    return AppPage(
      title: l10n.sourcesTitle,
      backTo: '/settings',
      large: false,
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          Padding(
            padding: Readable.padding(context, const EdgeInsets.fromLTRB(16, 8, 16, 8)),
            child: Text(l10n.sourcesIntro, style: theme.textTheme.bodyMedium),
          ),
          InsetGroup(
            dividerIndent: 16,
            children: [
              for (final s in dataSources)
                ListTile(
                  title: Text(s.use(l10n)),
                  subtitle: Text(s.notice(year)),
                  trailing: s.licence == null ? null : const Icon(Icons.open_in_new, size: 18),
                  onTap: s.licence == null
                      ? null
                      : () => launchUrl(s.licence!, mode: LaunchMode.externalApplication),
                ),
            ],
          ),
          InsetGroup(
            children: [
              InsetRow(
                icon: Icons.code,
                title: l10n.sourcesSoftware,
                onTap: () => showLicensePage(context: context, applicationName: 'Schlagkartei'),
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
