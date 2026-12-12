import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../auth/token_store.dart';
import 'api_exception.dart';

typedef RevokedHandler = Future<void> Function();

/// HTTP client for the Schlagkartei API.
///
/// Adds the access token, refreshes it when it expires (one refresh at a time)
/// and calls [onRevoked] when the server answers `device_revoked`, so the app
/// can wipe its local data (docs/SPEC.md §6).
class ApiClient {
  ApiClient({
    required this.server,
    required this.tokens,
    required this.onRevoked,
    this.useRefreshCookie = false,
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 20),
  }) : _http = httpClient ?? http.Client();

  final Uri server;
  final RevokedHandler onRevoked;

  /// Web: the refresh token is an httpOnly cookie the browser sends itself (ADR-013).
  final bool useRefreshCookie;

  final TokenStore tokens;
  final http.Client _http;
  final Duration timeout;

  String? _accessToken;
  DateTime? _accessExpiresAt;
  Future<void>? _refreshing;

  void setAccessToken(String token, int expiresInSeconds) {
    _accessToken = token;
    // Refresh a little early so a request does not race the expiry.
    _accessExpiresAt = DateTime.now().add(Duration(seconds: expiresInSeconds - 30));
  }

  Future<Object?> get(String path, {Map<String, String>? query}) =>
      _send('GET', path, query: query);

  /// A file download; [query] values may be lists (repeated parameters).
  Future<Uint8List> getBytes(String path, {Map<String, Object>? query}) async =>
      await _send('GET', path, query: query, bytes: true) as Uint8List;

  Future<Object?> post(String path, {Object? body}) => _send('POST', path, body: body);

  Future<Object?> patch(String path, {Object? body}) => _send('PATCH', path, body: body);

  Future<Object?> put(String path, {Object? body}) => _send('PUT', path, body: body);

  Future<Object?> delete(String path) => _send('DELETE', path);

  /// A file upload as the raw body, e.g. an alert photo (ADR-038).
  Future<Object?> putBytes(String path, Uint8List bytes, {required String contentType}) =>
      _send('PUT', path, body: _Upload(bytes, contentType));

  /// A file upload as the raw body of a POST, e.g. a scanned contract (ADR-089).
  Future<Object?> postBytes(
    String path,
    Uint8List bytes, {
    required String contentType,
    Map<String, Object>? query,
  }) => _send('POST', path, query: query, body: _Upload(bytes, contentType));

  /// Requests that do not need a signed-in device (enroll, login).
  Future<Object?> postAnonymous(String path, {Object? body}) =>
      _send('POST', path, body: body, authenticated: false);

  /// E.g. whether the server still waits for its first farm manager (ADR-092).
  Future<Object?> getAnonymous(String path) => _send('GET', path, authenticated: false);

  Future<Object?> _send(
    String method,
    String path, {
    Map<String, Object>? query,
    Object? body,
    bool authenticated = true,
    bool retried = false,
    bool bytes = false,
  }) async {
    if (authenticated && !_hasValidAccessToken) await refresh();
    final response = await _raw(
      method,
      path,
      query: query,
      body: body,
      accessToken: authenticated ? _accessToken : null,
    );
    if (response.statusCode == 401 && authenticated) {
      final code = _errorCode(response);
      if (code == 'device_revoked') {
        await onRevoked();
        throw const DeviceRevokedException();
      }
      if (!retried && (code == 'token_expired' || code == 'invalid_token')) {
        _accessToken = null;
        await refresh();
        return _send(method, path, query: query, body: body, retried: true, bytes: bytes);
      }
    }
    if (bytes && response.statusCode < 400) return response.bodyBytes;
    return _decode(response);
  }

  bool get _hasValidAccessToken {
    final expiresAt = _accessExpiresAt;
    return _accessToken != null && expiresAt != null && DateTime.now().isBefore(expiresAt);
  }

  /// Gets a new access token. Concurrent callers share one request, because
  /// every refresh rotates the refresh token (ADR-017).
  Future<void> refresh() => _refreshing ??= _refresh().whenComplete(() => _refreshing = null);

  Future<void> _refresh() async {
    Map<String, Object?>? body;
    if (!useRefreshCookie) {
      final refreshToken = (await tokens.read())?.refreshToken;
      if (refreshToken == null) throw const ApiException(401, 'not_authenticated');
      body = {'refresh_token': refreshToken};
    }
    final response = await _raw('POST', '/api/v1/auth/refresh', body: body);
    if (response.statusCode == 401 && _errorCode(response) == 'device_revoked') {
      await onRevoked();
      throw const DeviceRevokedException();
    }
    final json = _decode(response)! as Map<String, dynamic>;
    final newRefresh = json['refresh_token'] as String?;
    if (newRefresh != null) await tokens.updateRefreshToken(newRefresh);
    setAccessToken(json['access_token'] as String, json['expires_in'] as int);
  }

  Future<http.Response> _raw(
    String method,
    String path, {
    Map<String, Object>? query,
    Object? body,
    String? accessToken,
  }) async {
    final request = http.Request(method, server.resolve(path).replace(queryParameters: query))
      ..headers['Accept'] = 'application/json';
    if (accessToken != null) request.headers['Authorization'] = 'Bearer $accessToken';
    if (body case _Upload(:final bytes, :final contentType)) {
      request.headers['Content-Type'] = contentType;
      request.bodyBytes = bytes;
    } else if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    try {
      final streamed = await _http.send(request).timeout(timeout);
      return await http.Response.fromStream(streamed).timeout(timeout);
    } on http.ClientException catch (e) {
      throw NetworkException(e);
    } on TimeoutException catch (e) {
      throw NetworkException(e);
    }
  }

  static String? _errorCode(http.Response response) {
    try {
      final json = jsonDecode(response.body);
      return json is Map<String, dynamic> ? json['code'] as String? : null;
    } on FormatException {
      return null;
    }
  }

  static Object? _decode(http.Response response) {
    if (response.statusCode >= 400) {
      Map<String, dynamic>? json;
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) json = decoded;
      } on FormatException {
        json = null;
      }
      throw ApiException(
        response.statusCode,
        json?['code'] as String? ?? 'http_${response.statusCode}',
        json?['message'] as String?,
      );
    }
    if (response.body.isEmpty) return null;
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  void close() => _http.close();
}

class _Upload {
  const _Upload(this.bytes, this.contentType);

  final Uint8List bytes;
  final String contentType;
}
