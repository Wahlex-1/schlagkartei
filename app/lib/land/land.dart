import 'dart:typed_data';

import '../api/api_client.dart';
import '../plots/geometry.dart';

/// Land of the farm: parcels with ownership, leases, plough swaps and the
/// agreements behind them (ADR-089). Online only, for `admin`.

enum Tenure {
  owned,
  leased,
  swappedIn,
  other;

  static Tenure parse(String v) => switch (v) {
    'owned' => owned,
    'leased' => leased,
    'swapped_in' => swappedIn,
    _ => other,
  };

  String get json => switch (this) {
    swappedIn => 'swapped_in',
    _ => name,
  };
}

enum LeaseStatus {
  upcoming,
  running,
  ending,
  renewed,
  ended;

  static LeaseStatus parse(String v) =>
      values.firstWhere((s) => s.name == v, orElse: () => running);
}

enum AgreementKind { written, oral }

enum CompensationPayer { farm, partner }

DateTime? _date(Object? v) => v == null ? null : DateTime.parse(v as String);

String? dateJson(DateTime? d) => d == null
    ? null
    : '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

double? _num(Object? v) => switch (v) {
  null => null,
  final num n => n.toDouble(),
  final String s => double.tryParse(s),
  _ => null,
};

class LandParcel {
  const LandParcel({
    required this.id,
    required this.districtNumber,
    required this.district,
    required this.parcelNumber,
    required this.tenure,
    required this.version,
    this.cadastralParcelId,
    this.flur = 0,
    this.areaM2,
    this.note,
    this.polygons = const [],
    this.plots = const [],
  });

  factory LandParcel.fromJson(Map<String, dynamic> j) => LandParcel(
    id: j['id'] as String,
    cadastralParcelId: j['cadastral_parcel_id'] as String?,
    districtNumber: j['district_number'] as String,
    district: j['district'] as String,
    flur: j['flur'] as int? ?? 0,
    parcelNumber: j['parcel_number'] as String,
    areaM2: _num(j['area_m2']),
    tenure: Tenure.parse(j['tenure'] as String),
    note: j['note'] as String?,
    polygons: parsePolygons(j['geometry']),
    plots: [for (final p in j['plots'] as List<dynamic>? ?? const []) p as String],
    version: j['version'] as int,
  );

  final String id;
  final String? cadastralParcelId;
  final String districtNumber;
  final String district;
  final int flur;
  final String parcelNumber;
  final double? areaM2;
  final Tenure tenure;
  final String? note;
  final List<PolygonRings> polygons;

  /// Names of the current plots on the parcel.
  final List<String> plots;
  final int version;

  String get label => '$district $parcelNumber';
}

class Lessor {
  const Lessor({
    required this.id,
    required this.name,
    required this.version,
    this.address,
    this.phone,
    this.email,
    this.note,
  });

  factory Lessor.fromJson(Map<String, dynamic> j) => Lessor(
    id: j['id'] as String,
    name: j['name'] as String,
    address: j['address'] as String?,
    phone: j['phone'] as String?,
    email: j['email'] as String?,
    note: j['note'] as String?,
    version: j['version'] as int,
  );

  final String id;
  final String name;
  final String? address;
  final String? phone;
  final String? email;
  final String? note;
  final int version;
}

class AgreementFile {
  const AgreementFile({
    required this.id,
    required this.agreementId,
    required this.filename,
    required this.contentType,
    required this.sizeBytes,
  });

  factory AgreementFile.fromJson(Map<String, dynamic> j) => AgreementFile(
    id: j['id'] as String,
    agreementId: j['agreement_id'] as String,
    filename: j['filename'] as String,
    contentType: j['content_type'] as String,
    sizeBytes: j['size_bytes'] as int,
  );

  final String id;
  final String agreementId;
  final String filename;
  final String contentType;
  final int sizeBytes;
}

class Agreement {
  const Agreement({
    required this.id,
    required this.kind,
    required this.title,
    required this.version,
    this.partner,
    this.concludedOn,
    this.note,
    this.superseded = false,
    this.files = const [],
  });

  factory Agreement.fromJson(Map<String, dynamic> j) => Agreement(
    id: j['id'] as String,
    kind: j['kind'] == 'oral' ? AgreementKind.oral : AgreementKind.written,
    title: j['title'] as String,
    partner: j['partner'] as String?,
    concludedOn: _date(j['concluded_on']),
    note: j['note'] as String?,
    superseded: j['superseded'] as bool? ?? false,
    files: [
      for (final f in j['files'] as List<dynamic>? ?? const [])
        AgreementFile.fromJson(f as Map<String, dynamic>),
    ],
    version: j['version'] as int,
  );

  final String id;
  final AgreementKind kind;
  final String title;
  final String? partner;
  final DateTime? concludedOn;
  final String? note;
  final bool superseded;
  final List<AgreementFile> files;
  final int version;
}

class Lease {
  const Lease({
    required this.id,
    required this.landParcelId,
    required this.status,
    required this.version,
    this.lessorId,
    this.agreementId,
    this.startsOn,
    this.endsOn,
    this.renewsYears,
    this.noticeMonths,
    this.rentPerA,
    this.rentPerYear,
    this.leasedAreaM2,
    this.note,
    this.currentEnd,
    this.noticeBy,
    this.yearlyRent,
  });

  factory Lease.fromJson(Map<String, dynamic> j) => Lease(
    id: j['id'] as String,
    landParcelId: j['land_parcel_id'] as String,
    lessorId: j['lessor_id'] as String?,
    agreementId: j['agreement_id'] as String?,
    startsOn: _date(j['starts_on']),
    endsOn: _date(j['ends_on']),
    renewsYears: j['renews_years'] as int?,
    noticeMonths: j['notice_months'] as int?,
    rentPerA: _num(j['rent_per_a']),
    rentPerYear: _num(j['rent_per_year']),
    leasedAreaM2: _num(j['leased_area_m2']),
    note: j['note'] as String?,
    status: LeaseStatus.parse(j['status'] as String),
    currentEnd: _date(j['current_end']),
    noticeBy: _date(j['notice_by']),
    yearlyRent: _num(j['yearly_rent']),
    version: j['version'] as int,
  );

  final String id;
  final String landParcelId;
  final String? lessorId;
  final String? agreementId;
  final DateTime? startsOn;
  final DateTime? endsOn;
  final int? renewsYears;
  final int? noticeMonths;
  final double? rentPerA;
  final double? rentPerYear;
  final double? leasedAreaM2;
  final String? note;
  final LeaseStatus status;
  final DateTime? currentEnd;
  final DateTime? noticeBy;
  final double? yearlyRent;
  final int version;

  bool get current => status != LeaseStatus.ended;
}

class PloughSwap {
  const PloughSwap({
    required this.id,
    required this.version,
    this.givenParcelId,
    this.receivedParcelId,
    this.partner,
    this.agreementId,
    this.startsOn,
    this.endsOn,
    this.givenAreaM2,
    this.receivedAreaM2,
    this.compensationPerYear,
    this.compensationPayer,
    this.note,
    this.ended = false,
  });

  factory PloughSwap.fromJson(Map<String, dynamic> j) => PloughSwap(
    id: j['id'] as String,
    givenParcelId: j['given_parcel_id'] as String?,
    receivedParcelId: j['received_parcel_id'] as String?,
    partner: j['partner'] as String?,
    agreementId: j['agreement_id'] as String?,
    startsOn: _date(j['starts_on']),
    endsOn: _date(j['ends_on']),
    givenAreaM2: _num(j['given_area_m2']),
    receivedAreaM2: _num(j['received_area_m2']),
    compensationPerYear: _num(j['compensation_per_year']),
    compensationPayer: switch (j['compensation_payer']) {
      'farm' => CompensationPayer.farm,
      'partner' => CompensationPayer.partner,
      _ => null,
    },
    note: j['note'] as String?,
    ended: j['ended'] as bool? ?? false,
    version: j['version'] as int,
  );

  final String id;
  final String? givenParcelId;
  final String? receivedParcelId;
  final String? partner;
  final String? agreementId;
  final DateTime? startsOn;
  final DateTime? endsOn;
  final double? givenAreaM2;
  final double? receivedAreaM2;
  final double? compensationPerYear;
  final CompensationPayer? compensationPayer;
  final String? note;
  final bool ended;
  final int version;
}

/// Everything of the module at once, as the map and lists need it.
class LandData {
  const LandData({
    required this.parcels,
    required this.lessors,
    required this.agreements,
    required this.leases,
    required this.swaps,
  });

  factory LandData.fromJson(Map<String, dynamic> j) => LandData(
    parcels: [
      for (final p in j['parcels'] as List<dynamic>) LandParcel.fromJson(p as Map<String, dynamic>),
    ],
    lessors: [
      for (final p in j['lessors'] as List<dynamic>) Lessor.fromJson(p as Map<String, dynamic>),
    ],
    agreements: [
      for (final p in j['agreements'] as List<dynamic>)
        Agreement.fromJson(p as Map<String, dynamic>),
    ],
    leases: [
      for (final p in j['leases'] as List<dynamic>) Lease.fromJson(p as Map<String, dynamic>),
    ],
    swaps: [
      for (final p in j['swaps'] as List<dynamic>) PloughSwap.fromJson(p as Map<String, dynamic>),
    ],
  );

  static const empty = LandData(parcels: [], lessors: [], agreements: [], leases: [], swaps: []);

  final List<LandParcel> parcels;
  final List<Lessor> lessors;
  final List<Agreement> agreements;
  final List<Lease> leases;
  final List<PloughSwap> swaps;

  LandParcel? parcel(String? id) => parcels.where((p) => p.id == id).firstOrNull;
  Lessor? lessor(String? id) => lessors.where((l) => l.id == id).firstOrNull;
  Agreement? agreement(String? id) => agreements.where((a) => a.id == id).firstOrNull;

  List<Lease> leasesOf(String parcelId) => [
    for (final l in leases)
      if (l.landParcelId == parcelId) l,
  ];

  List<PloughSwap> swapsOf(String parcelId) => [
    for (final s in swaps)
      if (s.givenParcelId == parcelId || s.receivedParcelId == parcelId) s,
  ];

  /// The whole chain a swap belongs to, in order: a parcel received in one
  /// step and given on in the next continues it. Cycles end where they close.
  List<PloughSwap> chainOf(PloughSwap swap) {
    final seen = {swap.id};
    final before = <PloughSwap>[];
    var first = swap;
    while (true) {
      final earlier = swaps
          .where(
            (s) =>
                !seen.contains(s.id) &&
                first.givenParcelId != null &&
                s.receivedParcelId == first.givenParcelId,
          )
          .firstOrNull;
      if (earlier == null) break;
      seen.add(earlier.id);
      before.insert(0, earlier);
      first = earlier;
    }
    final after = <PloughSwap>[];
    var last = swap;
    while (true) {
      final later = swaps
          .where(
            (s) =>
                !seen.contains(s.id) &&
                last.receivedParcelId != null &&
                s.givenParcelId == last.receivedParcelId,
          )
          .firstOrNull;
      if (later == null) break;
      seen.add(later.id);
      after.add(later);
      last = later;
    }
    return [...before, swap, ...after];
  }

  /// What a parcel shows on the map: its tenure, refined by its leases.
  ParcelState stateOf(LandParcel p) {
    if (p.tenure == Tenure.owned) {
      return swaps.any((s) => s.givenParcelId == p.id && !s.ended)
          ? ParcelState.swappedOut
          : ParcelState.owned;
    }
    if (p.tenure == Tenure.swappedIn) return ParcelState.swappedIn;
    if (p.tenure == Tenure.other) return ParcelState.other;
    final own = leasesOf(p.id).where((l) => l.current).toList();
    if (own.isEmpty) return ParcelState.leaseMissing;
    if (swaps.any((s) => s.givenParcelId == p.id && !s.ended)) return ParcelState.swappedOut;
    if (own.any((l) => l.status == LeaseStatus.ending)) return ParcelState.leaseEnding;
    if (own.every((l) => l.agreementId == null)) return ParcelState.leaseWithoutContract;
    return ParcelState.leased;
  }
}

enum ParcelState {
  owned,
  leased,
  leaseEnding,
  leaseWithoutContract,
  leaseMissing,
  swappedIn,
  swappedOut,
  other,
}

class PaydayLine {
  const PaydayLine({
    required this.name,
    required this.amount,
    required this.leases,
    required this.withoutRent,
    this.lessorId,
  });

  factory PaydayLine.fromJson(Map<String, dynamic> j) => PaydayLine(
    lessorId: j['lessor_id'] as String?,
    name: j['name'] as String?,
    amount: _num(j['amount']) ?? 0,
    leases: j['leases'] as int,
    withoutRent: j['without_rent'] as int,
  );

  final String? lessorId;
  final String? name;
  final double amount;
  final int leases;
  final int withoutRent;
}

class Payday {
  const Payday({required this.day, required this.lines, required this.total});

  factory Payday.fromJson(Map<String, dynamic> j) => Payday(
    day: DateTime.parse(j['day'] as String),
    lines: [
      for (final l in j['lines'] as List<dynamic>) PaydayLine.fromJson(l as Map<String, dynamic>),
    ],
    total: _num(j['total']) ?? 0,
  );

  final DateTime day;
  final List<PaydayLine> lines;
  final double total;
}

/// Calls of the module; every change answers with the saved row.
class LandApi {
  const LandApi(this.api);

  final ApiClient api;

  static const _base = '/api/v1/admin/land';

  Future<LandData> load() async => LandData.fromJson(await api.get(_base) as Map<String, dynamic>);

  Future<Payday> payday({DateTime? on}) async => Payday.fromJson(
    await api.get('$_base/payday', query: {'on': ?dateJson(on)}) as Map<String, dynamic>,
  );

  Future<Map<String, dynamic>> create(String kind, Map<String, Object?> body) async =>
      await api.post('$_base/$kind', body: body) as Map<String, dynamic>;

  Future<Map<String, dynamic>> update(
    String kind,
    String id,
    int version,
    Map<String, Object?> body,
  ) async =>
      await api.patch('$_base/$kind/$id', body: {...body, 'version': version})
          as Map<String, dynamic>;

  Future<void> remove(String kind, String id) => api.delete('$_base/$kind/$id');

  Future<AgreementFile> upload(String agreementId, String filename, Uint8List bytes) async =>
      AgreementFile.fromJson(
        await api.postBytes(
          '$_base/agreements/$agreementId/files',
          bytes,
          contentType: 'application/octet-stream',
          query: {'filename': filename},
        ) as Map<String, dynamic>,
      );

  Future<Uint8List> download(String fileId) => api.getBytes('$_base/files/$fileId');
}
