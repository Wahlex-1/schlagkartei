import 'dart:convert';

import 'farm_profiles.dart';
import 'session.dart';

/// Persists the session of a mobile device. The web client keeps nothing here:
/// its refresh token lives in an httpOnly cookie (ADR-013).
abstract class TokenStore {
  Future<StoredSession?> read();
  Future<void> write(StoredSession session);
  Future<void> updateRefreshToken(String refreshToken);

  /// Keeps the refresh token, which may have rotated meanwhile.
  Future<void> updateSession(Session session);
  Future<void> clear();
}

class StoredSession {
  const StoredSession({required this.session, required this.refreshToken});

  final Session session;
  final String? refreshToken;
}

/// The session of one farm in the keychain (ADR-103).
class SecureTokenStore implements TokenStore {
  SecureTokenStore(this._storage, this.profileId);

  final SecretStorage _storage;
  final String profileId;

  String get _sessionKey => FarmProfileStore.sessionKey(profileId);
  String get _refreshKey => FarmProfileStore.refreshKey(profileId);

  @override
  Future<StoredSession?> read() async {
    final raw = await _storage.read(_sessionKey);
    if (raw == null) return null;
    final session = Session.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    return StoredSession(session: session, refreshToken: await _storage.read(_refreshKey));
  }

  @override
  Future<void> write(StoredSession stored) async {
    await _storage.write(_sessionKey, jsonEncode(stored.session.toJson()));
    if (stored.refreshToken != null) await _storage.write(_refreshKey, stored.refreshToken!);
  }

  @override
  Future<void> updateRefreshToken(String refreshToken) => _storage.write(_refreshKey, refreshToken);

  @override
  Future<void> updateSession(Session session) =>
      _storage.write(_sessionKey, jsonEncode(session.toJson()));

  /// Only this farm's keys; the other farms stay signed in.
  @override
  Future<void> clear() async {
    await _storage.delete(_sessionKey);
    await _storage.delete(_refreshKey);
  }
}

/// Web and tests: nothing survives a reload.
class MemoryTokenStore implements TokenStore {
  StoredSession? _stored;

  @override
  Future<StoredSession?> read() async => _stored;

  @override
  Future<void> write(StoredSession session) async => _stored = session;

  @override
  Future<void> updateRefreshToken(String refreshToken) async {
    final stored = _stored;
    if (stored != null) {
      _stored = StoredSession(session: stored.session, refreshToken: refreshToken);
    }
  }

  @override
  Future<void> updateSession(Session session) async {
    final stored = _stored;
    if (stored != null) {
      _stored = StoredSession(session: session, refreshToken: stored.refreshToken);
    }
  }

  @override
  Future<void> clear() async => _stored = null;
}
