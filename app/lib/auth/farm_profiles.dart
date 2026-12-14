import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// One farm this device is signed in to (ADR-103). Each farm has its own server,
/// tokens, local database and photos; only one is open at a time.
class FarmProfile {
  const FarmProfile({
    required this.id,
    required this.server,
    required this.userName,
    this.farmName,
    this.pending = 0,
  });

  factory FarmProfile.fromJson(Map<String, dynamic> j) => FarmProfile(
    id: j['id'] as String,
    server: Uri.parse(j['server'] as String),
    userName: j['user_name'] as String? ?? '',
    farmName: j['farm_name'] as String?,
    pending: j['pending'] as int? ?? 0,
  );

  /// [legacyId] for the farm of an installation from before ADR-103, which keeps
  /// its storage keys and folder; a random id for every farm added later.
  final String id;
  final Uri server;
  final String userName;

  /// From the server's farm details; null until known or on an older server.
  final String? farmName;

  /// Entries not sent when the person last left this farm.
  final int pending;

  /// The farm's name, else the server's host.
  String get label => farmName?.trim().isNotEmpty ?? false ? farmName!.trim() : server.host;

  FarmProfile copyWith({String? farmName, String? userName, int? pending}) => FarmProfile(
    id: id,
    server: server,
    userName: userName ?? this.userName,
    farmName: farmName ?? this.farmName,
    pending: pending ?? this.pending,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'server': server.toString(),
    'user_name': userName,
    'farm_name': ?farmName,
    'pending': pending,
  };
}

/// All farms of the device and the open one.
class FarmProfiles {
  const FarmProfiles(this.all, this.activeId);

  static const empty = FarmProfiles([], null);

  final List<FarmProfile> all;
  final String? activeId;

  FarmProfile? get active => all.where((p) => p.id == activeId).firstOrNull;

  FarmProfile? byServer(Uri server) => all.where((p) => sameServer(p.server, server)).firstOrNull;

  FarmProfiles withActive(String? id) => FarmProfiles(all, id);

  FarmProfiles put(FarmProfile profile) => FarmProfiles([
    for (final p in all)
      if (p.id != profile.id) p,
    profile,
  ], activeId);

  FarmProfiles update(String id, FarmProfile Function(FarmProfile) change) =>
      FarmProfiles([for (final p in all) p.id == id ? change(p) : p], activeId);

  FarmProfiles remove(String id) => FarmProfiles([
    for (final p in all)
      if (p.id != id) p,
  ], activeId == id ? null : activeId);

  Map<String, dynamic> toJson() => {
    'active': activeId,
    'profiles': [for (final p in all) p.toJson()],
  };

  factory FarmProfiles.fromJson(Map<String, dynamic> j) => FarmProfiles([
    for (final p in j['profiles'] as List<dynamic>) FarmProfile.fromJson(p as Map<String, dynamic>),
  ], j['active'] as String?);
}

/// The id of the farm an installation had before ADR-103.
const legacyId = 'main';

bool sameServer(Uri a, Uri b) => a.origin == b.origin;

String newProfileId() {
  final random = Random.secure();
  return List.generate(12, (_) => random.nextInt(16).toRadixString(16)).join();
}

/// Key-value storage for secrets; the platform's keychain on mobile.
abstract class SecretStorage {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class KeychainStorage implements SecretStorage {
  KeychainStorage([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) => _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

/// Tests: kept in memory.
class MemorySecretStorage implements SecretStorage {
  final values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);
}

/// The list of farms in the keychain, next to their tokens.
class FarmProfileStore {
  FarmProfileStore(this.storage);

  final SecretStorage storage;

  static const _key = 'farm_profiles';

  /// Before ADR-103 there was one session under fixed keys; it becomes the first
  /// farm without moving anything.
  Future<FarmProfiles> read() async {
    final raw = await storage.read(_key);
    if (raw != null) return FarmProfiles.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    final legacy = await storage.read(sessionKey(legacyId));
    if (legacy == null) return FarmProfiles.empty;
    final session = jsonDecode(legacy) as Map<String, dynamic>;
    final user = session['user'] as Map<String, dynamic>;
    final profiles = FarmProfiles([
      FarmProfile(
        id: legacyId,
        server: Uri.parse(session['server'] as String),
        userName: user['display_name'] as String? ?? '',
      ),
    ], legacyId);
    await write(profiles);
    return profiles;
  }

  Future<void> write(FarmProfiles profiles) => storage.write(_key, jsonEncode(profiles.toJson()));

  Future<void> clear() => storage.delete(_key);

  static String sessionKey(String id) => id == legacyId ? 'session' : 'session.$id';

  static String refreshKey(String id) => id == legacyId ? 'refresh_token' : 'refresh_token.$id';
}
