enum Role {
  admin,
  staff,
  seasonal;

  static Role parse(String value) => Role.values.byName(value);
}

class SessionUser {
  const SessionUser({
    required this.id,
    required this.displayName,
    required this.role,
    required this.language,
    this.plotsByField = false,
  });

  factory SessionUser.fromJson(Map<String, dynamic> json) => SessionUser(
    id: json['id'] as String,
    displayName: json['display_name'] as String,
    role: Role.parse(json['role'] as String),
    language: json['language'] as String,
    // Sessions stored before ADR-052 have no such field.
    plotsByField: json['plot_naming'] == 'field',
  );

  final String id;
  final String displayName;
  final Role role;
  final String language;

  /// Plots are named after their Gewanne instead of the unit name (ADR-052).
  final bool plotsByField;

  SessionUser withLanguage(String language) => SessionUser(
    id: id,
    displayName: displayName,
    role: role,
    language: language,
    plotsByField: plotsByField,
  );

  SessionUser withPlotsByField(bool byField) => SessionUser(
    id: id,
    displayName: displayName,
    role: role,
    language: language,
    plotsByField: byField,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'display_name': displayName,
    'role': role.name,
    'language': language,
    'plot_naming': plotsByField ? 'field' : 'unit',
  };
}

/// A signed-in device. Stored so the app can start without network (rule 1).
class Session {
  const Session({required this.server, required this.deviceId, required this.user});

  factory Session.fromJson(Map<String, dynamic> json) => Session(
    server: Uri.parse(json['server'] as String),
    deviceId: json['device_id'] as String,
    user: SessionUser.fromJson(json['user'] as Map<String, dynamic>),
  );

  final Uri server;
  final String deviceId;
  final SessionUser user;

  bool get isAdmin => user.role == Role.admin;

  Session withUser(SessionUser user) => Session(server: server, deviceId: deviceId, user: user);

  Map<String, dynamic> toJson() => {
    'server': server.toString(),
    'device_id': deviceId,
    'user': user.toJson(),
  };
}
