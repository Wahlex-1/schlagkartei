import 'dart:async';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client.dart';
import '../api/api_exception.dart';
import '../data/database_files.dart';
import 'app_services.dart';
import 'enroll_link.dart';
import 'session.dart';
import 'token_store.dart';

sealed class AuthState {
  const AuthState();
}

class AuthLoading extends AuthState {
  const AuthLoading();
}

enum SignOutReason { loggedOut, revoked }

class SignedOut extends AuthState {
  const SignedOut([this.reason]);

  final SignOutReason? reason;
}

class SignedIn extends AuthState {
  const SignedIn(this.services);

  final AppServices services;

  Session get session => services.session;
}

final tokenStoreProvider = Provider<TokenStore>(
  (ref) => kIsWeb ? MemoryTokenStore() : SecureTokenStore(),
);

final authControllerProvider = NotifierProvider<AuthController, AuthState>(AuthController.new);

/// Services of the current session, or null when signed out.
final servicesProvider = Provider<AppServices?>((ref) {
  final state = ref.watch(authControllerProvider);
  return state is SignedIn ? state.services : null;
});

class AuthController extends Notifier<AuthState> {
  bool _wiping = false;

  TokenStore get _tokens => ref.read(tokenStoreProvider);

  @override
  AuthState build() {
    unawaited(_restore());
    return const AuthLoading();
  }

  Future<void> _restore() async {
    try {
      state = kIsWeb ? await _restoreWeb() : await _restoreMobile();
    } on Object catch (e) {
      debugPrint('restore session failed: $e');
      state = const SignedOut();
    }
  }

  /// Mobile: start from the stored session without network (rule 1).
  Future<AuthState> _restoreMobile() async {
    final stored = await _tokens.read();
    if (stored == null) return const SignedOut();
    return SignedIn(
      await AppServices.create(session: stored.session, tokens: _tokens, onRevoked: handleRevoked),
    );
  }

  /// Web: the httpOnly refresh cookie decides whether we are signed in.
  Future<AuthState> _restoreWeb() async {
    final api = _anonymousApi(webServer);
    try {
      final json = await api.postAnonymous('/api/v1/auth/refresh') as Map<String, dynamic>;
      return SignedIn(await _servicesFromTokenResponse(webServer, json));
    } on ApiException {
      return const SignedOut();
    } finally {
      api.close();
    }
  }

  /// Same origin as the web app (the api serves the web build).
  static Uri get webServer => Uri.parse(Uri.base.origin);

  Future<void> enroll(EnrollLink link) async {
    final api = _anonymousApi(link.server);
    try {
      final json = await api.postAnonymous(
        '/api/v1/auth/enroll',
        body: {
          'token': link.token,
          'device_name': await _deviceName(),
          'platform': defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android',
        },
      ) as Map<String, dynamic>;
      final services = await _servicesFromTokenResponse(link.server, json);
      await _tokens.write(
        StoredSession(session: services.session, refreshToken: json['refresh_token'] as String),
      );
      state = SignedIn(services);
    } finally {
      api.close();
    }
  }

  Future<void> login(String username, String password) async {
    final api = _anonymousApi(webServer);
    try {
      final json = await api.postAnonymous(
        '/api/v1/auth/login',
        body: {'username': username, 'password': password},
      ) as Map<String, dynamic>;
      state = SignedIn(await _servicesFromTokenResponse(webServer, json));
    } finally {
      api.close();
    }
  }

  /// Logout deletes all local data (docs/SPEC.md §6). The caller asks for
  /// confirmation first if the outbox still has unsent entries.
  Future<void> logout() async {
    final current = state;
    if (current is SignedIn) {
      try {
        await current.services.api.post('/api/v1/auth/logout');
      } on Object catch (e) {
        // Offline: wipe anyway; the admin can still revoke the device.
        debugPrint('logout request failed: $e');
      }
    }
    await _wipe(SignOutReason.loggedOut);
  }

  /// Called by the ApiClient when the server answers `device_revoked`.
  Future<void> handleRevoked() => _wipe(SignOutReason.revoked);

  Future<void> _wipe(SignOutReason reason) async {
    if (_wiping) return;
    _wiping = true;
    try {
      final current = state;
      state = SignedOut(reason);
      if (current is SignedIn) await current.services.dispose();
      await deleteAppData();
      await _tokens.clear();
    } finally {
      _wiping = false;
    }
  }

  ApiClient _anonymousApi(Uri server) =>
      ApiClient(server: server, tokens: _tokens, onRevoked: handleRevoked);

  Future<AppServices> _servicesFromTokenResponse(Uri server, Map<String, dynamic> json) {
    final session = Session(
      server: server,
      deviceId: json['device_id'] as String,
      user: SessionUser.fromJson(json['user'] as Map<String, dynamic>),
    );
    return AppServices.create(
      session: session,
      tokens: _tokens,
      onRevoked: handleRevoked,
      accessToken: json['access_token'] as String,
      expiresIn: json['expires_in'] as int,
    );
  }

  static Future<String> _deviceName() async {
    final info = DeviceInfoPlugin();
    try {
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final ios = await info.iosInfo;
        return ios.name;
      }
      final android = await info.androidInfo;
      return '${android.manufacturer} ${android.model}';
    } on Object {
      return defaultTargetPlatform.name;
    }
  }
}
