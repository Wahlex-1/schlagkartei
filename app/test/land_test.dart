import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/land/land.dart';

LandParcel _parcel(String id, Tenure tenure) => LandParcel(
  id: id,
  districtNumber: '9001',
  district: 'Testdorf',
  parcelNumber: id,
  tenure: tenure,
  version: 1,
);

Lease _lease(String parcel, {LeaseStatus status = LeaseStatus.running, String? agreement}) => Lease(
  id: 'lease-$parcel',
  landParcelId: parcel,
  status: status,
  agreementId: agreement,
  version: 1,
);

PloughSwap _swap(String id, String? given, String? received, {bool ended = false}) =>
    PloughSwap(id: id, givenParcelId: given, receivedParcelId: received, ended: ended, version: 1);

void main() {
  test('reads the overview of the server', () {
    final data = LandData.fromJson({
      'parcels': [
        {
          'id': 'p1',
          'cadastral_parcel_id': null,
          'district_number': '9001',
          'district': 'Testdorf',
          'flur': 0,
          'parcel_number': '100',
          'area_m2': '1234.5',
          'tenure': 'swapped_in',
          'note': null,
          'geometry': null,
          'plots': ['Kreuz'],
          'version': 1,
        },
      ],
      'lessors': <Object>[],
      'agreements': [
        {
          'id': 'a1',
          'kind': 'oral',
          'title': 'Handschlag',
          'partner': null,
          'concluded_on': '2019-10-03',
          'note': null,
          'superseded': false,
          'files': <Object>[],
          'version': 1,
        },
      ],
      'leases': [
        {
          'id': 'l1',
          'land_parcel_id': 'p1',
          'lessor_id': null,
          'agreement_id': 'a1',
          'starts_on': null,
          'ends_on': '2020-11-11',
          'renews_years': 1,
          'notice_months': null,
          'rent_per_a': '6.000000',
          'rent_per_year': null,
          'leased_area_m2': null,
          'note': null,
          'version': 2,
          'status': 'renewed',
          'current_end': '2027-11-11',
          'notice_by': null,
          'yearly_rent': '74.07',
        },
      ],
      'swaps': <Object>[],
      'today': '2026-12-10',
    });
    final parcel = data.parcels.single;
    expect(parcel.tenure, Tenure.swappedIn);
    expect(parcel.areaM2, 1234.5);
    expect(parcel.label, 'Testdorf 100');
    expect(data.agreements.single.kind, AgreementKind.oral);
    final lease = data.leases.single;
    expect(lease.status, LeaseStatus.renewed);
    expect(lease.yearlyRent, 74.07);
    expect(lease.currentEnd, DateTime(2027, 11, 11));
    expect(Tenure.swappedIn.json, 'swapped_in');
    expect(dateJson(DateTime(2027, 1, 5)), '2027-01-05');
  });

  test('a swap shows its whole chain, in order', () {
    final data = LandData(
      parcels: [
        _parcel('own', Tenure.owned),
        _parcel('middle', Tenure.swappedIn),
        _parcel('worked', Tenure.swappedIn),
      ],
      lessors: const [],
      agreements: const [],
      leases: const [],
      swaps: [
        _swap('second', 'middle', 'worked'),
        _swap('first', 'own', 'middle'),
        _swap('other', 'x', 'y'),
      ],
    );
    for (final s in data.swaps.take(2)) {
      expect([for (final c in data.chainOf(s)) c.id], ['first', 'second']);
    }
    expect([for (final c in data.chainOf(data.swaps.last)) c.id], ['other']);
    expect(data.swapsOf('middle').map((s) => s.id).toSet(), {'first', 'second'});
  });

  test('a chain that closes on itself ends', () {
    final data = LandData(
      parcels: const [],
      lessors: const [],
      agreements: const [],
      leases: const [],
      swaps: [_swap('a', 'p1', 'p2'), _swap('b', 'p2', 'p1')],
    );
    expect(data.chainOf(data.swaps.first), hasLength(2));
  });

  test('the map colours each parcel by what is known of it', () {
    final data = LandData(
      parcels: [
        _parcel('owned', Tenure.owned),
        _parcel('given', Tenure.owned),
        _parcel('leased', Tenure.leased),
        _parcel('ending', Tenure.leased),
        _parcel('oral', Tenure.leased),
        _parcel('missing', Tenure.leased),
        _parcel('ended', Tenure.leased),
        _parcel('worked', Tenure.swappedIn),
      ],
      lessors: const [],
      agreements: const [],
      leases: [
        _lease('leased', agreement: 'a'),
        _lease('ending', status: LeaseStatus.ending, agreement: 'a'),
        _lease('oral'),
        _lease('ended', status: LeaseStatus.ended, agreement: 'a'),
      ],
      swaps: [_swap('s', 'given', 'worked'), _swap('old', 'owned', 'worked', ended: true)],
    );
    ParcelState state(String id) => data.stateOf(data.parcel(id)!);
    expect(state('owned'), ParcelState.owned);
    expect(state('given'), ParcelState.swappedOut);
    expect(state('leased'), ParcelState.leased);
    expect(state('ending'), ParcelState.leaseEnding);
    expect(state('oral'), ParcelState.leaseWithoutContract);
    expect(state('missing'), ParcelState.leaseMissing);
    expect(state('ended'), ParcelState.leaseMissing);
    expect(state('worked'), ParcelState.swappedIn);
  });
}
