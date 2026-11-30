import 'api_client.dart';

/// Online-only user and device management for `admin` (rule 4).
class AdminUser {
  const AdminUser({
    required this.id,
    required this.displayName,
    required this.role,
    required this.language,
    required this.active,
    required this.version,
    this.canLeadCrew = false,
    this.username,
  });

  factory AdminUser.fromJson(Map<String, dynamic> json) => AdminUser(
    id: json['id'] as String,
    username: json['username'] as String?,
    displayName: json['display_name'] as String,
    role: json['role'] as String,
    language: json['language'] as String,
    canLeadCrew: json['can_lead_crew'] as bool? ?? false,
    active: json['active'] as bool,
    version: json['version'] as int,
  );

  final String id;
  final String? username;
  final String displayName;
  final String role;
  final String language;

  /// Seasonal workers may record for a crew only with this (ADR-031).
  final bool canLeadCrew;
  final bool active;
  final int version;
}

class AdminDevice {
  const AdminDevice({
    required this.id,
    required this.name,
    required this.platform,
    required this.createdAt,
    this.lastSeenAt,
    this.revokedAt,
    this.tokenReusedAt,
  });

  factory AdminDevice.fromJson(Map<String, dynamic> json) => AdminDevice(
    id: json['id'] as String,
    name: json['name'] as String,
    platform: json['platform'] as String,
    createdAt: DateTime.parse(json['created_at'] as String),
    lastSeenAt: _date(json['last_seen_at']),
    revokedAt: _date(json['revoked_at']),
    tokenReusedAt: _date(json['token_reused_at']),
  );

  final String id;
  final String name;
  final String platform;
  final DateTime createdAt;
  final DateTime? lastSeenAt;
  final DateTime? revokedAt;

  /// Last time an outdated sign-in of this device was presented, maybe a copy (ADR-065).
  final DateTime? tokenReusedAt;
}

class EnrollmentCode {
  const EnrollmentCode({required this.url, required this.expiresAt});

  final String url;
  final DateTime expiresAt;
}

DateTime? _date(Object? value) => value == null ? null : DateTime.parse(value as String);

class AdminApi {
  AdminApi(this._api);

  final ApiClient _api;

  Future<List<AdminUser>> users() async => [
    for (final u in await _api.get('/api/v1/admin/users') as List<dynamic>)
      AdminUser.fromJson(u as Map<String, dynamic>),
  ];

  Future<AdminUser> createUser({
    required String displayName,
    required String role,
    required String language,
  }) async => AdminUser.fromJson(
    await _api.post(
      '/api/v1/admin/users',
      body: {'display_name': displayName, 'role': role, 'language': language},
    ) as Map<String, dynamic>,
  );

  Future<AdminUser> setCanLeadCrew(AdminUser user, bool value) async => AdminUser.fromJson(
    await _api.patch(
      '/api/v1/admin/users/${user.id}',
      body: {'version': user.version, 'can_lead_crew': value},
    ) as Map<String, dynamic>,
  );

  /// Switching off signs out all devices of the person.
  Future<AdminUser> setActive(AdminUser user, bool value) async => AdminUser.fromJson(
    await _api.patch(
      '/api/v1/admin/users/${user.id}',
      body: {'version': user.version, 'active': value},
    ) as Map<String, dynamic>,
  );

  /// Removes the person from the list; their records keep the name (ADR-043).
  Future<void> deleteUser(String userId) => _api.delete('/api/v1/admin/users/$userId');

  Future<EnrollmentCode> createEnrollmentCode(String userId) async {
    final json =
        await _api.post('/api/v1/admin/users/$userId/enrollment-tokens') as Map<String, dynamic>;
    return EnrollmentCode(
      url: json['enroll_url'] as String,
      expiresAt: DateTime.parse(json['expires_at'] as String),
    );
  }

  Future<List<AdminDevice>> devices(String userId) async => [
    for (final d
        in await _api.get('/api/v1/admin/devices', query: {'user_id': userId}) as List<dynamic>)
      AdminDevice.fromJson(d as Map<String, dynamic>),
  ];

  Future<void> revokeDevice(String deviceId) => _api.post('/api/v1/admin/devices/$deviceId/revoke');
}
