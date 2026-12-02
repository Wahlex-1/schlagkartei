import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/l10n/gen/app_localizations_de.dart';
import 'package:schlagkartei/plots/plot.dart';
import 'package:schlagkartei/plots/plot_import.dart';
import 'package:schlagkartei/ui/plots/plot_import_screen.dart';

Map<String, dynamic> _proposal({bool creatable = true}) => {
  'key': 'wip-1',
  'kind': 'vineyard',
  'name': 'Sonnenberg Weißer Riesling',
  'field_name': 'Sonnenberg',
  'variety': 'Weißer Riesling',
  'variety_is_new': true,
  'variety_red': false,
  'rootstock': 'SO 4',
  'planting_year': 2015,
  'crops': <dynamic>[],
  'parcels': [
    {
      'district_number': '9010',
      'district': 'Testdorf',
      'parcel_number': '100',
      'share_m2': '8100.0',
    },
    {'district_number': '9010', 'parcel_number': '101', 'share_m2': 5000, 'taken_by': 'Alt'},
  ],
  'notes': null,
  'warnings': ['parcel_taken', 'variety_new'],
  'creatable': creatable,
};

void main() {
  test('reads a proposal and keeps its JSON for creating it', () {
    final json = _proposal();
    final p = ImportProposal.fromJson(json);

    expect(p.kind, PlotKind.vineyard);
    expect(p.variety, 'Weißer Riesling');
    expect(p.varietyIsNew, isTrue);
    expect(p.plantingYear, 2015);
    expect(p.parcels.map((x) => x.number), ['100', '101']);
    // Only the parcel not yet in another plot counts.
    expect(p.areaM2, 8100);
    expect(identical(p.json, json), isTrue);
  });

  test('reads the preview with crops and skipped uses', () {
    final preview = ImportPreview.fromJson({
      'fnn_year': 2026,
      'wip_year': null,
      'proposals': [
        {
          ..._proposal(),
          'key': 'fnn-1',
          'kind': 'arable',
          'variety': null,
          'crops': [
            {'season': 2025, 'crop_eppo_code': 'TRZAW', 'crop_name': 'Winterweichweizen'},
            {'season': 2026, 'crop_eppo_code': 'ZEAMX', 'crop_name': 'Mais'},
          ],
        },
        _proposal(creatable: false),
      ],
      'skipped_uses': ['981 Hof-, Wege- und Gebäudefläche'],
    });

    expect(preview.fnnYear, 2026);
    expect(preview.proposals.first.crops.map((c) => (c.season, c.name)), [
      (2025, 'Winterweichweizen'),
      (2026, 'Mais'),
    ]);
    expect(preview.proposals.last.creatable, isFalse);
    expect(preview.skippedUses, hasLength(1));
    // Older servers send no districts.
    expect(preview.loadedDistricts, isEmpty);
  });

  test('reads the districts the server fetched for the preview', () {
    final preview = ImportPreview.fromJson({
      'fnn_year': 2026,
      'wip_year': null,
      'proposals': <dynamic>[],
      'skipped_uses': <dynamic>[],
      'loaded_districts': ['Billigheim', 'Mühlhofen'],
      'failed_districts': ['5384'],
    });

    expect(preview.loadedDistricts, ['Billigheim', 'Mühlhofen']);
    expect(preview.failedDistricts, ['5384']);
  });

  test('every warning of the server has a text', () {
    final l10n = AppLocalizationsDe();
    for (final code in [
      'parcel_not_in_cadastre',
      'partial_parcel',
      'parcel_taken',
      'variety_colour_unknown',
      'variety_missing',
      'crop_unknown',
      'no_geometry',
      'vine_cleared',
    ]) {
      expect(plotImportWarningText(l10n, code), isNot(code), reason: code);
    }
  });
}
