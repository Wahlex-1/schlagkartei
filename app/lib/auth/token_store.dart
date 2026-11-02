import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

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

class SecureTokenStore implements TokenStore {
  SecureTokenStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const _sessionKey = 'session';
  static const _refreshKey = 'refresh_token';

  @override
  Future<StoredSession?> read() async {
    final raw = await _storage.read(key: _sessionKey);
    if (raw == null) return null;
    final session = Session.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    return StoredSession(
      session: session,
      refreshToken: await _storage.read(key: _refreshKey),
    );
  }

  @override
  Future<void> write(StoredSession stored) async {
    await _storage.write(key: _sessionKey, value: jsonEncode(stored.session.toJson()));
    if (stored.refreshToken != null) {
      await _storage.write(key: _refreshKey, value: stored.refreshToken);
    }
  }

  @override
  Future<void> updateRefreshToken(String refreshToken) =>
      _storage.write(key: _refreshKey, value: refreshToken);

  @override
  Future<void> updateSession(Session session) =>
      _storage.write(key: _sessionKey, value: jsonEncode(session.toJson()));

  @override
  Future<void> clear() => _storage.deleteAll();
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
