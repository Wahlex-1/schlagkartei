/// An hourly rate of a role, a person, a machine or the helpers without a name
/// from a day on (docs/SPEC.md §9, ADR-034, ADR-049); `admin` only, online.
enum CostSubject { role, user, machine, helper }

class CostRateInfo {
  const CostRateInfo({
    required this.id,
    required this.subjectType,
    required this.ratePerHour,
    required this.validFrom,
    required this.version,
    this.role,
    this.userId,
    this.machineId,
  });

  factory CostRateInfo.fromJson(Map<String, dynamic> j) => CostRateInfo(
    id: j['id'] as String,
    subjectType: CostSubject.values.byName(j['subject_type'] as String),
    role: j['role'] as String?,
    userId: j['user_id'] as String?,
    machineId: j['machine_id'] as String?,
    ratePerHour: switch (j['rate_per_hour']) {
      final num v => v.toDouble(),
      final String v => double.parse(v),
      _ => 0,
    },
    validFrom: DateTime.parse('${j['valid_from']}T00:00:00Z'),
    version: j['version'] as int,
  );

  final String id;
  final CostSubject subjectType;
  final String? role;
  final String? userId;
  final String? machineId;
  final double ratePerHour;
  final DateTime validFrom;
  final int version;

  /// The subject the rate belongs to: role name, user or machine id.
  String get subject => role ?? userId ?? machineId ?? '';
}

String isoDay(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';
