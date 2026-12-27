import 'dart:convert';
import 'dart:typed_data';

import '../plots/crop_purpose.dart';
import '../plots/geometry.dart';
import '../plots/plot.dart';
import '../plots/plot_group.dart';
import '../plots/plot_import.dart';
import 'api_client.dart';
import 'api_exception.dart';

class District {
  const District({required this.number, required this.name, required this.county});

  factory District.fromJson(Map<String, dynamic> j) => District(
    number: j['number'] as String,
    name: j['name'] as String,
    county: j['county'] as String,
  );

  final String number;
  final String name;
  final String county;
}

/// Official parcel from the cadastre (server-only reference data, ADR-020).
class CadastralParcel {
  const CadastralParcel({
    required this.id,
    required this.districtNumber,
    required this.flur,
    required this.label,
    required this.areaM2,
    required this.polygons,
  });

  factory CadastralParcel.fromJson(Map<String, dynamic> j) => CadastralParcel(
    id: j['id'] as String,
    districtNumber: j['district_number'] as String,
    flur: j['flur'] as int,
    label: j['label'] as String,
    areaM2: (j['area_m2_official'] as num).toDouble(),
    polygons: parsePolygons(j['geometry']),
  );

  final String id;
  final String districtNumber;
  final int flur;
  final String label;
  final double areaM2;
  final List<PolygonRings> polygons;
}

class Variety {
  const Variety({required this.id, required this.name, required this.isRed, required this.active});

  factory Variety.fromJson(Map<String, dynamic> j) => Variety(
    id: j['id'] as String,
    name: j['name'] as String,
    isRed: j['color'] == 'red',
    active: j['active'] as bool,
  );

  final String id;
  final String name;
  final bool isRed;
  final bool active;
}

/// A known variety to pick from; [varietyId] is the farm's when it has it already.
class CatalogueVariety {
  const CatalogueVariety({
    required this.name,
    required this.isRed,
    this.otherNames = const [],
    this.varietyId,
  });

  factory CatalogueVariety.fromJson(Map<String, dynamic> j) => CatalogueVariety(
    name: j['name'] as String,
    isRed: j['color'] == 'red',
    otherNames: [for (final n in j['other_names'] as List<dynamic>) n as String],
    varietyId: j['variety_id'] as String?,
  );

  final String name;
  final bool isRed;
  final List<String> otherNames;
  final String? varietyId;
}

/// Online-only plot management for `admin` (CLAUDE.md rule 4).
/// A crop of the BVL code list.
class BvlCropHit {
  const BvlCropHit({required this.code, required this.name});

  factory BvlCropHit.fromJson(Map<String, dynamic> j) =>
      BvlCropHit(code: j['code'] as String, name: j['name'] as String);

  final String code;
  final String name;
}

class PlotAdminApi {
  PlotAdminApi(this._api);

  final ApiClient _api;

  Future<List<District>> districts(String query) async => [
    for (final d in await _api.get('/api/v1/admin/districts', query: {'q': query}) as List<dynamic>)
      District.fromJson(d as Map<String, dynamic>),
  ];

  /// Fills in the Gewann of plots without one from the land's cadastre (ADR-084):
  /// how many got one, and whether the service failed.
  Future<({int filled, bool failed})> fillFieldNames() async {
    final json = await _api.post(
      '/api/v1/admin/plots/fill-field-names',
      body: const {},
    ) as Map<String, dynamic>;
    return (filled: json['filled'] as int, failed: json['failed'] as bool);
  }

  Future<(List<CadastralParcel>, List<String>)> lookupParcels(
    String districtNumber,
    List<String> numbers,
  ) async {
    final json = await _api.post(
      '/api/v1/admin/cadastral-parcels/lookup',
      body: {'district_number': districtNumber, 'parcel_numbers': numbers},
    ) as Map<String, dynamic>;
    return (
      [
        for (final p in json['found'] as List<dynamic>)
          CadastralParcel.fromJson(p as Map<String, dynamic>),
      ],
      [for (final m in json['missing'] as List<dynamic>) m as String],
    );
  }

  /// Parcel outlines for the map; [bbox] is west, south, east, north.
  Future<List<CadastralParcel>> parcelsIn((double, double, double, double) bbox) async => [
    for (final p in await _api.get(
      '/api/v1/admin/cadastral-parcels',
      query: {'bbox': '${bbox.$1},${bbox.$2},${bbox.$3},${bbox.$4}'},
    ) as List<dynamic>)
      CadastralParcel.fromJson(p as Map<String, dynamic>),
  ];

  Future<List<Variety>> varieties() async => [
    for (final v in await _api.get('/api/v1/admin/varieties') as List<dynamic>)
      Variety.fromJson(v as Map<String, dynamic>),
  ];

  /// Empty from a server without the list (older version), then only the
  /// farm's own varieties are offered.
  Future<List<CatalogueVariety>> varietyCatalogue() async {
    try {
      return [
        for (final v in await _api.get('/api/v1/admin/varieties/catalogue') as List<dynamic>)
          CatalogueVariety.fromJson(v as Map<String, dynamic>),
      ];
    } on ApiException {
      return const [];
    }
  }

  Future<Variety> createVariety(String name, {required bool isRed}) async => Variety.fromJson(
    await _api.post(
      '/api/v1/admin/varieties',
      body: {'name': name, 'color': isRed ? 'red' : 'white'},
    ) as Map<String, dynamic>,
  );

  Future<Map<String, (String, bool)>> _varietyNames() async => {
    for (final v in await varieties()) v.id: (v.name, v.isRed),
  };

  Future<List<PlotInfo>> plots() async {
    final names = await _varietyNames();
    return [
      for (final p in await _api.get('/api/v1/admin/plots') as List<dynamic>)
        PlotInfo.fromJson(p as Map<String, dynamic>, names),
    ];
  }

  /// Plots whose period has ended or that were taken out.
  Future<List<PlotInfo>> formerPlots() async {
    final names = await _varietyNames();
    return [
      for (final p in await _api.get(
        '/api/v1/admin/plots',
        query: {'include_closed': 'true'},
      ) as List<dynamic>)
        if (p case {'valid_to': String()} || {'active': false})
          PlotInfo.fromJson(p as Map<String, dynamic>, names),
    ];
  }

  Future<PlotInfo> plot(String id) async => PlotInfo.fromJson(
    await _api.get('/api/v1/admin/plots/$id') as Map<String, dynamic>,
    await _varietyNames(),
  );

  Future<PlotInfo> _plotResult(Future<Object?> request) async {
    final json = await request as Map<String, dynamic>;
    return PlotInfo.fromJson(json, await _varietyNames());
  }

  /// [fields] as in the API (`name`, `kind`, `variety_id`, …); [parcels] from [PlotParcelInfo.toInput].
  Future<PlotInfo> createPlot(
    Map<String, Object?> fields,
    List<Map<String, Object?>> parcels, {
    Map<String, Object>? geometry,
  }) => _plotResult(
    _api.post('/api/v1/admin/plots', body: {...fields, 'parcels': parcels, 'geometry': ?geometry}),
  );

  Future<PlotInfo> updatePlot(String id, int version, Map<String, Object?> changes) =>
      _plotResult(_api.patch('/api/v1/admin/plots/$id', body: {'version': version, ...changes}));

  /// Corrects the outline; null resets it to the union of the parcels.
  Future<PlotInfo> setGeometry(String id, int version, Map<String, Object>? geometry) =>
      _plotResult(
        _api.put(
          '/api/v1/admin/plots/$id/geometry',
          body: {'version': version, 'geometry': geometry},
        ),
      );

  Future<PlotInfo> setParcels(String id, int version, List<Map<String, Object?>> parcels) =>
      _plotResult(
        _api.put('/api/v1/admin/plots/$id/parcels', body: {'version': version, 'parcels': parcels}),
      );

  Future<PlotInfo> startSuccessor(
    String id,
    int version,
    DateTime validFrom,
    Map<String, Object?> fields,
  ) => _plotResult(
    _api.post(
      '/api/v1/admin/plots/$id/successor',
      body: {'version': version, 'valid_from': _isoDate(validFrom), ...fields},
    ),
  );

  Future<void> addCrop(String plotId, int season, CropKey crop) => _api.post(
    '/api/v1/admin/plots/$plotId/crops',
    body: {
      'season': season,
      'crop_eppo_code': crop.code,
      'crop_name': crop.name,
      'purpose': crop.purpose,
    },
  );

  /// The intended use of a season's crop; null takes the entry back (ADR-113).
  Future<void> setCropPurpose(String cropId, int version, String? purpose) => _api.patch(
    '/api/v1/admin/plot-crops/$cropId',
    body: {'version': version, 'purpose': purpose},
  );

  /// Crops of the BVL code list by name or EPPO code (ADR-109).
  Future<List<BvlCropHit>> searchBvlCrops(String query) async => [
    for (final c in await _api.get('/api/v1/admin/bvl/crops', query: {'q': query}) as List<dynamic>)
      BvlCropHit.fromJson(c as Map<String, dynamic>),
  ];

  Future<void> removeCrop(String cropId, int version) =>
      _api.patch('/api/v1/admin/plot-crops/$cropId', body: {'version': version, 'active': false});

  Future<List<PlotGroupInfo>> groups() async => [
    for (final g in await _api.get('/api/v1/admin/plot-groups') as List<dynamic>)
      PlotGroupInfo.fromJson(g as Map<String, dynamic>),
  ];

  Future<PlotGroupInfo> createGroup(String name, String color, List<String> plotIds) async =>
      PlotGroupInfo.fromJson(
        await _api.post(
          '/api/v1/admin/plot-groups',
          body: {'name': name, 'color': color, 'plot_ids': plotIds},
        ) as Map<String, dynamic>,
      );

  /// Plots proposed from the PDFs of the FNN and the Weinbaukartei (ADR-057).
  Future<ImportPreview> importPreview({Uint8List? fnn, Uint8List? wip}) async =>
      ImportPreview.fromJson(
        await _api.post(
          '/api/v1/admin/plot-import/preview',
          body: {
            if (fnn != null) 'fnn_pdf': base64Encode(fnn),
            if (wip != null) 'wip_pdf': base64Encode(wip),
          },
        ) as Map<String, dynamic>,
      );

  /// Creates the chosen proposals; returns how many plots were created.
  Future<int> importApply(List<ImportProposal> proposals) async {
    final json = await _api.post(
      '/api/v1/admin/plot-import/apply',
      body: {
        'proposals': [for (final p in proposals) p.json],
      },
    ) as Map<String, dynamic>;
    return json['created'] as int;
  }

  /// [changes] as in the API: `name`, `color`, `plot_ids`, `active`.
  Future<PlotGroupInfo> updateGroup(String id, int version, Map<String, Object?> changes) async =>
      PlotGroupInfo.fromJson(
        await _api.patch('/api/v1/admin/plot-groups/$id', body: {'version': version, ...changes})
            as Map<String, dynamic>,
      );
}

String _isoDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';
